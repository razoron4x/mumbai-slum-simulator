-- Client half of /demo auratoggle | missiondismiss | toast | chappal (see server/UxDemo.luau).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local R = require(ReplicatedStorage.Shared.Remotes)
local UI = require(script.Parent.UI)

local lp = Players.LocalPlayer

R.Demo.OnClientEvent:Connect(function(what, a)
	if what == "uxdismiss" then
		UI.dismissObjective(true)
	elseif what == "uxreopen" then
		UI.dismissObjective(false)
	elseif what == "uxchappal" then
		UI.pressHot("chappal")
	elseif what == "uxorbit" then
		-- slow orbit around the player so the aura and the bars are both on screen
		local cam = workspace.CurrentCamera
		local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		local kind = cam.CameraType
		cam.CameraType = Enum.CameraType.Scriptable
		local t0 = os.clock()
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local t = os.clock() - t0
			if t > (a or 20) or not root.Parent then
				conn:Disconnect()
				cam.CameraType = kind
				return
			end
			local ang = t * 0.45
			local focus = root.Position + Vector3.new(0, 1.5, 0)
			cam.CFrame = CFrame.lookAt(focus + Vector3.new(math.sin(ang) * 9, 2, math.cos(ang) * 9), focus)
		end)
	end
end)

return {}
