-- Showcase helpers fired by the /demo chat commands: play any animation clip on a dealer, or wear an aura.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local R = require(ReplicatedStorage.Shared.Remotes)
local Aura = require(script.Parent.Aura)
local Clips = require(script.Parent.Clips)
local Poser = require(script.Parent.Poser)

local lp = Players.LocalPlayer
local DemoFx = {}
local worn

R.Demo.OnClientEvent:Connect(function(what, a, b)
	if what == "pose" and typeof(a) == "Instance" and Clips[b] and typeof(Clips[b]) == "table" then
		local rig = Poser.rig(a)
		rig:play(Clips[b], { fade = 0.3 })
		task.delay(8, function()
			rig:destroy(0.4)
		end)
	elseif what == "aura" then
		if worn then
			worn:destroy(0.3)
			worn = nil
		end
		local tier = tonumber(a) or 5
		if tier >= 1 and lp.Character then
			worn = Aura.attach(lp.Character, tier, 0.7 + 0.12 * tier)
			worn:pulse(2)
			-- a slow orbit so the aura can be seen (and filmed) from every side
			local cam = workspace.CurrentCamera
			local root = lp.Character:FindFirstChild("HumanoidRootPart")
			if root and cam.CameraType ~= Enum.CameraType.Scriptable then
				local kind, t = cam.CameraType, 0
				cam.CameraType = Enum.CameraType.Scriptable
				local from = cam.CFrame
				local conn
				conn = game:GetService("RunService").RenderStepped:Connect(function(dt)
					t += dt
					local a = t * 0.7
					local goal = CFrame.lookAt(root.Position + Vector3.new(math.sin(a) * 11, 2.5, math.cos(a) * 11), root.Position + Vector3.new(0, 1, 0))
					cam.CFrame = from:Lerp(goal, math.min(1, t / 0.8))
					if t > 9 or not root.Parent then
						conn:Disconnect()
						cam.CameraType = kind
					end
				end)
			end
		end
	end
end)

return DemoFx
