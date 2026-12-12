-- The run-down tower sways gently. Done on the client only, so it costs the server nothing.
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local Sway = {}

function Sway.start()
	task.spawn(function()
		local world = workspace:WaitForChild("World", 60)
		local tower = world and world:WaitForChild("RunDownTower", 60)
		if not tower then
			return
		end
		local base = tower:GetPivot()
		-- Call Center Row towers wobble too (tagged "Wobble"; picked up as they stream in, only near the camera)
		local wobblers = {} -- [model] = { base, phase }
		local function add(m)
			if m:IsA("Model") then
				wobblers[m] = { base = m:GetPivot(), phase = m:GetAttribute("Phase") or 0 }
			end
		end
		for _, m in CollectionService:GetTagged("Wobble") do
			add(m)
		end
		CollectionService:GetInstanceAddedSignal("Wobble"):Connect(add)
		CollectionService:GetInstanceRemovedSignal("Wobble"):Connect(function(m)
			wobblers[m] = nil
		end)
		local cam = workspace.CurrentCamera
		RunService.RenderStepped:Connect(function()
			local t = os.clock()
			tower:PivotTo(base * CFrame.Angles(math.sin(t * 0.35) * 0.0045, 0, math.sin(t * 0.27 + 1) * 0.0055))
			for model, w in wobblers do
				if model.Parent and (w.base.Position - cam.CFrame.Position).Magnitude < 260 then
					model:PivotTo(w.base * CFrame.Angles(math.sin(t * 0.8 + w.phase) * 0.006, 0, math.sin(t * 0.6 + w.phase * 1.7) * 0.009))
				end
			end
		end)
	end)
end

return Sway
