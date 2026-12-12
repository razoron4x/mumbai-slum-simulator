-- Story intro cinematic: the first time a player talks to Dhoom Dada he welcomes them and the camera
-- takes a short sky tour of the city with one-line captions, then the normal mission dialogue starts.
-- About 18 seconds, skippable. The server sends the shots (focus point + caption) and waits for IntroDone.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local R = require(ReplicatedStorage.Shared.Remotes)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)

local lp = Players.LocalPlayer
local cam = workspace.CurrentCamera
local make = Fx.make
local BLACK = Color3.new(0, 0, 0)
local running = false

local function smooth(a)
	return a * a * (3 - 2 * a)
end

local function play(speaker, shots)
	if running or lp:GetAttribute("Cinematic") then
		R.IntroDone:FireServer()
		return
	end
	running = true
	lp:SetAttribute("Cinematic", true)
	ProximityPromptService.Enabled = false
	local hidden = {}
	for _, g in lp.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled then
			g.Enabled = false
			table.insert(hidden, g)
		end
	end
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
	end)

	local gui = make("ScreenGui", { Name = "Intro", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 70, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, lp.PlayerGui)
	local top = make("Frame", { Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = BLACK, BorderSizePixel = 0 }, gui)
	local bottom = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = BLACK, BorderSizePixel = 0 }, gui)
	Fx.tween(top, 0.5, { Size = UDim2.new(1, 0, 0.1, 0) })
	Fx.tween(bottom, 0.5, { Size = UDim2.new(1, 0, 0.1, 0) })
	local fade = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 9 }, gui)
	local tag = Kit.text(gui, {
		Size = UDim2.fromOffset(420, 30), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.9, -62),
		Text = string.upper(speaker), TextColor3 = Color3.fromRGB(255, 205, 60), TextSize = 22, Outline = 3, ZIndex = 5,
	})
	local caption = Kit.text(gui, {
		Size = UDim2.new(0.8, 0, 0, 56), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.9, -8),
		Text = "", TextSize = 30, TextWrapped = true, Outline = 4, ZIndex = 5,
	})
	local skipped = false
	local skip = Kit.button(gui, "SKIP", UDim2.fromOffset(96, 38), "dark", function()
		skipped = true
	end)
	skip.AnchorPoint = Vector2.new(1, 0)
	skip.Position = UDim2.new(1, -18, 0.1, 12)
	skip.ZIndex = 8
	local keyConn = UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB then
			skipped = true
		end
	end)

	local kind, fov = cam.CameraType, cam.FieldOfView
	cam.CameraType = Enum.CameraType.Scriptable
	for i, shot in shots do
		if skipped then
			break
		end
		local from, to = shot.from, shot.to
		local look = shot.at
		-- captions type on quickly, the way the dialogue box does
		local text = shot.text
		local t, dur = 0, shot.secs
		if i > 1 then
			fade.BackgroundTransparency = 0.6
			Fx.tween(fade, 0.25, { BackgroundTransparency = 1 })
		end
		Fx.sound("whoosh", 0.25, 0.8)
		while t < dur and not skipped do
			local dt = RunService.RenderStepped:Wait()
			t += dt
			local a = smooth(math.clamp(t / dur, 0, 1))
			cam.CFrame = CFrame.lookAt(from:Lerp(to, a), look)
			cam.FieldOfView = 62
			caption.Text = string.sub(text, 1, math.floor(t * 46))
		end
	end

	Fx.tween(fade, 0.3, { BackgroundTransparency = 0 })
	task.wait(0.32)
	keyConn:Disconnect()
	cam.CameraType = kind
	cam.FieldOfView = fov
	for _, g in hidden do
		if g.Parent then
			g.Enabled = true
		end
	end
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, true)
	end)
	lp:SetAttribute("Cinematic", nil)
	ProximityPromptService.Enabled = true
	tag:Destroy()
	caption:Destroy()
	skip:Destroy()
	top:Destroy()
	bottom:Destroy()
	R.IntroDone:FireServer() -- the mission dialogue opens over the fade
	Fx.tween(fade, 0.5, { BackgroundTransparency = 1 })
	task.delay(0.6, function()
		gui:Destroy()
		running = false
	end)
end

R.Demo.OnClientEvent:Connect(function(what, speaker, shots)
	if what == "intro" and typeof(shots) == "table" then
		play(speaker, shots)
	end
end)

return {}
