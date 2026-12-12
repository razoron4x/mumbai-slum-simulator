-- Cinematic flythrough camera driven by the Showcase /tour command.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local R = require(ReplicatedStorage.Shared.Remotes)

local player = Players.LocalPlayer
local cam = workspace.CurrentCamera
local hidden = {}
local active = false

local function setUi(show)
	if show then
		for gui in hidden do
			if gui.Parent then
				gui.Enabled = true
			end
		end
		hidden = {}
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, true)
	else
		for _, gui in player.PlayerGui:GetChildren() do
			if gui:IsA("ScreenGui") and gui.Enabled then
				hidden[gui] = true
				gui.Enabled = false
			end
		end
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, false)
	end
end

R.Tour.OnClientEvent:Connect(function(kind, pos, dur)
	if kind == "begin" then
		active = true
		setUi(false)
		cam.CameraType = Enum.CameraType.Scriptable
	elseif kind == "shot" and active then
		local focus = pos + Vector3.new(0, 4, 0)
		local a = CFrame.lookAt(focus + Vector3.new(-26, 14, 30), focus)
		local b = CFrame.lookAt(focus + Vector3.new(30, 10, 22), focus)
		cam.CFrame = a
		TweenService:Create(cam, TweenInfo.new(dur, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CFrame = b }):Play()
	elseif kind == "end" then
		active = false
		cam.CameraType = Enum.CameraType.Custom
		setUi(true)
	end
end)
