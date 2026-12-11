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
		RunService.RenderStepped:Connect(function()
			local t = os.clock()
			tower:PivotTo(base * CFrame.Angles(math.sin(t * 0.35) * 0.0045, 0, math.sin(t * 0.27 + 1) * 0.0055))
		end)
	end)
end

return Sway
