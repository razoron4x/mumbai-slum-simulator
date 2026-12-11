-- Meditate (press P, or the button on mobile): the server dresses you and floats you; here we only make sure your
-- own walk/idle animations stop fighting the lotus pose, and send the key press.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local R = require(ReplicatedStorage.Shared.Remotes)
local UI = require(script.Parent.UI)

local lp = Players.LocalPlayer

UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.P then
		R.Meditate:FireServer()
	end
end)
pcall(function()
	UI.addAction("🧘\nMeditate", function()
		R.Meditate:FireServer()
	end)
end)

local was = false
RunService.Heartbeat:Connect(function()
	local char = lp.Character
	local on = char and char:GetAttribute("Meditating") == true
	if on then
		local hum = char:FindFirstChildOfClass("Humanoid")
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		local animate = char:FindFirstChild("Animate")
		if animate and animate:IsA("LocalScript") then
			animate.Enabled = false
		end
		if animator then
			for _, tr in animator:GetPlayingAnimationTracks() do
				tr:Stop(0.1)
			end
		end
	elseif was and char then
		local animate = char:FindFirstChild("Animate")
		if animate and animate:IsA("LocalScript") then
			animate.Enabled = true
		end
	end
	was = on
end)

return {}
