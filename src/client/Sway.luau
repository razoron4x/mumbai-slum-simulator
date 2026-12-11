-- The run-down tower sways gently. Done on the client only, so it costs the server nothing.
local RunService = game:GetService("RunService")

local Sway = {}

function Sway.start()
	task.spawn(function()
		local world = workspace:WaitForChild("World", 60)
		local tower = world and world:WaitForChild("RunDownTower", 60)
		if not tower then
			return
		end
		local base = tower:GetPivot()
		-- Call Center Row towers wobble too (only the ones near the camera, to keep it cheap)
		local wobblers = {}
		local function scan(root)
			for _, m in root:GetDescendants() do
				if m:IsA("Model") and m:GetAttribute("Wobble") then
					table.insert(wobblers, { model = m, base = m:GetPivot(), phase = m:GetAttribute("Phase") or 0 })
				end
			end
		end
		task.spawn(function()
			local row = world:WaitForChild("CallCenterRow", 60)
			if row then
				task.wait(3)
				scan(row)
			end
		end)
		local cam = workspace.CurrentCamera
		RunService.RenderStepped:Connect(function()
			local t = os.clock()
			tower:PivotTo(base * CFrame.Angles(math.sin(t * 0.35) * 0.0045, 0, math.sin(t * 0.27 + 1) * 0.0055))
			for _, w in wobblers do
				if w.model.Parent and (w.base.Position - cam.CFrame.Position).Magnitude < 260 then
					w.model:PivotTo(w.base * CFrame.Angles(math.sin(t * 0.8 + w.phase) * 0.006, 0, math.sin(t * 0.6 + w.phase * 1.7) * 0.009))
				end
			end
		end)
	end)
end

return Sway
