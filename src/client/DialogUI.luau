-- Story dialogue. The camera frames whoever is talking (letterbox, blurred background), they gesture
-- while they speak, and the words type out in a chunky cartoon speech panel with a live 3D portrait.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local R = require(ReplicatedStorage.Shared.Remotes)
local Assets = require(ReplicatedStorage.Shared.Assets)
local Clips = require(script.Parent.Clips)
local Fx = require(script.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Poser = require(script.Parent.Poser)
local UI = require(script.Parent.UI)

local lp = Players.LocalPlayer
local C = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local make = Kit.make
local DialogUI = {}

local gui = make("ScreenGui", { Name = "DialogUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 8 }, lp:WaitForChild("PlayerGui"))
local barTop = make("Frame", { Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, gui)
local barBot = make("Frame", { Size = UDim2.fromScale(1, 0), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, gui)

local root = make("Frame", { Size = UDim2.fromOffset(900, 230), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -34), BackgroundTransparency = 1, Visible = false, ZIndex = 2 }, gui)
local rootScale = make("UIScale", { Scale = 1 }, root)
local function fit()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	return math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.55, 1.1)
end

-- speech panel
local box = make("Frame", { Size = UDim2.new(1, -110, 0, 170), AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 2 }, root)
Kit.corner(box, 14)
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(44, 48, 120), C(16, 14, 46)) }, box)
Kit.stroke(box, 5)
Kit.dots(box, 0.94, 14).ZIndex = 2
local trim = make("Frame", { Size = UDim2.new(1, -14, 1, -14), Position = UDim2.fromOffset(7, 7), BackgroundTransparency = 1, ZIndex = 2 }, box)
Kit.corner(trim, 9)
make("UIStroke", { Color = WHITE, Transparency = 0.84, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, trim)

-- portrait: live 3D bust on a sunburst plate, tilted and overhanging the panel
local plate = make("Frame", { Size = UDim2.fromOffset(190, 190), Position = UDim2.fromOffset(0, 30), Rotation = -4, BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 4 }, root)
Kit.corner(plate, 16)
Kit.fill(plate, "orange")
Kit.stroke(plate, 5)
local plateSun = make("ImageLabel", { Size = UDim2.fromScale(1.9, 1.9), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), BackgroundTransparency = 1, Image = Assets.get("sunburst"), ImageColor3 = C(255, 244, 170), ImageTransparency = 0.5, ZIndex = 4 }, plate)
local portrait = make("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = C(200, 190, 205), LightColor = C(255, 244, 226), LightDirection = Vector3.new(-1, -0.7, -1), ZIndex = 5 }, plate)
local initial = Kit.text(plate, { Size = UDim2.fromScale(1, 1), Text = "", TextSize = 110, Outline = 5, ZIndex = 5 })

-- name ribbon
local ribbon = make("Frame", { Size = UDim2.fromOffset(320, 46), Position = UDim2.fromOffset(168, 36), Rotation = -2, BackgroundColor3 = WHITE, ZIndex = 6 }, root)
Kit.corner(ribbon, 10)
Kit.fill(ribbon, "yellow")
Kit.stroke(ribbon, 4.5)
Kit.dots(ribbon, 0.86, 10).ZIndex = 6
Kit.gloss(ribbon, 8).ZIndex = 7
local nameLabel = Kit.text(ribbon, { Size = UDim2.new(1, -24, 1, -4), Position = UDim2.fromOffset(12, 0), Text = "", TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, Outline = 3.5, ZIndex = 8 })
make("UITextSizeConstraint", { MaxTextSize = 28, MinTextSize = 14 }, nameLabel)

local text = Kit.text(box, { Size = UDim2.new(1, -150, 0, 100), Position = UDim2.fromOffset(112, 34), Text = "", TextSize = 25, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Outline = 2.5, ZIndex = 3, LineHeight = 1.08 })
local pips = make("Frame", { Size = UDim2.fromOffset(240, 16), Position = UDim2.new(0, 112, 1, -30), BackgroundTransparency = 1, ZIndex = 3 }, box)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 7), VerticalAlignment = Enum.VerticalAlignment.Center }, pips)
local nextBtn = Kit.button(box, "NEXT", UDim2.fromOffset(104, 40), "green", nil)
nextBtn.AnchorPoint = Vector2.new(1, 1)
nextBtn.Position = UDim2.new(1, -14, 1, -12)
nextBtn.ZIndex = 4
local click = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 9 }, box)

local lines, index, typing, token, open = {}, 0, false, 0, false
local speakerModel, rig, talkLayer = nil, nil, nil
local shot = nil -- camera state while a conversation is framed

local function findSpeaker(speaker)
	local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return nil
	end
	local ok, parts = pcall(function()
		return workspace:GetPartBoundsInRadius(hrp.Position, 40)
	end)
	if not ok then
		return nil
	end
	local best, bestDist
	for _, part in parts do
		local m = part:FindFirstAncestorOfClass("Model")
		while m and m.Name ~= speaker and m.Parent do
			m = m.Parent:FindFirstAncestorOfClass("Model")
		end
		if m and m.Name == speaker and m:FindFirstChild("Head") then
			local d = (m:GetPivot().Position - hrp.Position).Magnitude
			if not bestDist or d < bestDist then
				best, bestDist = m, d
			end
		end
	end
	return best
end

local function setPortrait(speaker, model)
	portrait:ClearAllChildren()
	portrait.CurrentCamera = nil
	initial.Text = string.upper(string.match(speaker, "%a") or "?")
	initial.Visible = true
	if not model then
		return
	end
	model.Archivable = true
	local okc, clone = pcall(function()
		return model:Clone()
	end)
	if not okc or not clone then
		return
	end
	for _, d in clone:GetDescendants() do
		if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("BillboardGui") or d:IsA("ProximityPrompt") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("Highlight") then
			d:Destroy()
		end
	end
	local hc = clone:FindFirstChild("Head")
	if not hc then
		return
	end
	clone.Parent = portrait
	local hp = hc.Position
	local look = hc.CFrame.LookVector
	local right = hc.CFrame.RightVector
	local cam = make("Camera", { FieldOfView = 26, CFrame = CFrame.lookAt(hp + look * 5.4 + right * 1.3 + Vector3.new(0, 0.3, 0), hp + Vector3.new(0, 0.05, 0)) }, portrait)
	portrait.CurrentCamera = cam
	initial.Visible = false
end

-- frame the speaker: three-quarter shot from beside the player, eased in, handed back on close
-- a conversation owns the screen: the HUD and chat step aside until it ends
local hiddenHud = {}
local function hideHud()
	if #hiddenHud > 0 or lp:GetAttribute("Cinematic") then
		return
	end
	for _, g in lp.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled and g ~= gui then
			g.Enabled = false
			table.insert(hiddenHud, g)
		end
	end
	lp:SetAttribute("Cinematic", true)
	pcall(function()
		game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
	end)
end
local function showHud()
	if #hiddenHud == 0 then
		return
	end
	for _, g in hiddenHud do
		if g.Parent then
			g.Enabled = true
		end
	end
	table.clear(hiddenHud)
	lp:SetAttribute("Cinematic", nil)
	pcall(function()
		game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All, true)
	end)
end

local function frameShot(model)
	local cam = workspace.CurrentCamera
	local head = model and model:FindFirstChild("Head")
	local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not head or not hrp or cam.CameraType == Enum.CameraType.Scriptable then
		return
	end
	local toPlayer = hrp.Position - head.Position
	toPlayer = Vector3.new(toPlayer.X, 0, toPlayer.Z)
	if toPlayer.Magnitude < 0.5 then
		return
	end
	local dir = toPlayer.Unit
	local side = dir:Cross(Vector3.yAxis)
	local eye = head.Position + dir * 8.6 + side * 2.8 + Vector3.new(0, 0.4, 0)
	local goal = CFrame.lookAt(eye, head.Position + Vector3.new(0, -1.1, 0) - side * 0.9)
	shot = { from = cam.CFrame, goal = goal, fov = cam.FieldOfView, type = cam.CameraType, t = 0, out = false }
	cam.CameraType = Enum.CameraType.Scriptable
	shot.dof = make("DepthOfFieldEffect", { FarIntensity = 0, NearIntensity = 0, FocusDistance = 7.5, InFocusRadius = 5 }, game:GetService("Lighting"))
	Fx.tween(shot.dof, 0.6, { FarIntensity = 0.6 })
	local s = fit()
	Fx.tween(barTop, 0.4, { Size = UDim2.fromScale(1, 0.085 * s) })
	Fx.tween(barBot, 0.4, { Size = UDim2.fromScale(1, 0.085 * s) })
end

RunService.RenderStepped:Connect(function(dt)
	if open then
		plate.Rotation = -4 + math.sin(os.clock() * 1.6) * 1.2
		plateSun.Rotation += dt * 12
	end
	if shot then
		local cam = workspace.CurrentCamera
		shot.t = math.clamp(shot.t + (shot.out and -dt or dt) / 0.6, 0, 1)
		local u = Fx.ease.smooth(shot.t)
		local drift = CFrame.new(math.sin(os.clock() * 0.5) * 0.12, math.sin(os.clock() * 0.37) * 0.08, 0)
		cam.CFrame = shot.from:Lerp(shot.goal * drift, u)
		cam.FieldOfView = shot.fov + (44 - shot.fov) * u
		if shot.out and shot.t <= 0 then
			cam.CameraType = shot.type == Enum.CameraType.Scriptable and Enum.CameraType.Custom or shot.type
			cam.FieldOfView = shot.fov
			shot.dof:Destroy()
			shot = nil
		end
	end
end)

local function dotsFor(n, at)
	for _, c in pips:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	if n <= 1 then
		return
	end
	for i = 1, n do
		local d = make("Frame", { Size = UDim2.fromOffset(i == at and 26 or 12, 12), BackgroundColor3 = i <= at and C(255, 206, 60) or C(70, 66, 110), BorderSizePixel = 0, ZIndex = 3 }, pips)
		Kit.corner(d, UDim.new(1, 0))
		Kit.stroke(d, 2.5)
	end
end

local function stopTalking()
	if rig and talkLayer then
		rig:stop(talkLayer, 0.35)
		talkLayer = nil
	end
end

local function close()
	open = false
	stopTalking()
	if rig then
		local r = rig
		r:play(Clips.nod, { fade = 0.15 })
		task.delay(0.7, function()
			if not open then
				r:destroy(0.25)
			end
		end)
		rig = nil
	end
	Kit.tween(rootScale, 0.2, { Scale = 0.6 * fit() }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	Kit.tween(root, 0.2, { Position = UDim2.new(0.5, 0, 1.5, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Fx.tween(barTop, 0.3, { Size = UDim2.fromScale(1, 0) })
	Fx.tween(barBot, 0.3, { Size = UDim2.fromScale(1, 0) })
	if shot then
		shot.out = true
		shot.from = workspace.CurrentCamera.CFrame:Lerp(shot.from, 1) -- glide back to where the player's camera was
		Fx.tween(shot.dof, 0.4, { FarIntensity = 0 })
	end
	task.delay(0.25, function()
		if not open then
			showHud()
			root.Visible = false
		end
	end)
end

local function finishLine()
	text.MaxVisibleGraphemes = -1
	typing = false
	stopTalking()
	nextBtn.Text = index >= #lines and "OK!" or "NEXT"
	Kit.recolor(nextBtn, index >= #lines and "yellow" or "green")
end

local function advance()
	if not open then
		return
	end
	if typing then
		token += 1
		finishLine()
		return
	end
	index += 1
	if index > #lines then
		Fx.sound("pop", 0.4, 1.2)
		close()
		return
	end
	local line = Kit.clean(lines[index])
	text.Text = line
	text.MaxVisibleGraphemes = 0
	dotsFor(#lines, index)
	nextBtn.Text = "SKIP"
	Kit.recolor(nextBtn, "grey")
	token += 1
	local my = token
	typing = true
	if rig and not talkLayer then
		talkLayer = rig:play(Clips.talk, { fade = 0.3, at = (index * 0.9) % 3 })
	end
	task.spawn(function()
		local n = utf8.len(line) or #line
		local lastBlip = 0
		for i = 1, n do
			if token ~= my then
				return
			end
			text.MaxVisibleGraphemes = i
			local ch = utf8.char(utf8.codepoint(line, utf8.offset(line, i)))
			if ch ~= " " and os.clock() - lastBlip > 0.05 then
				lastBlip = os.clock()
				Fx.volume = math.clamp(UI.sfxVolume * 2.2, 0, 1.2)
				Fx.sound("tick", 0.16, 0.85 + (string.byte(ch) % 7) * 0.035)
			end
			task.wait((ch == "." or ch == "!" or ch == "?") and 0.2 or (ch == "," and 0.1 or 0.022))
		end
		if token == my then
			finishLine()
		end
	end)
end
click.Activated:Connect(advance)
UserInputService.InputBegan:Connect(function(input, processed)
	if open and not processed and (input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return) then
		advance()
	end
end)

R.Dialog.OnClientEvent:Connect(function(speaker, dlines)
	local shown = Kit.clean(string.gsub(speaker, "%s*%b()", ""))
	nameLabel.Text = shown
	lines, index, typing = dlines, 0, false
	token += 1
	speakerModel = findSpeaker(speaker)
	setPortrait(speaker, speakerModel)
	if rig then
		rig:destroy(0.2)
		rig, talkLayer = nil, nil
	end
	if speakerModel then
		rig = Poser.rig(speakerModel)
		if not shot then
			frameShot(speakerModel)
		end
	end
	open = true
	hideHud()
	root.Visible = true
	local s = fit()
	root.Position = UDim2.new(0.5, 0, 1.5, 0)
	rootScale.Scale = 0.7 * s
	Kit.tween(rootScale, 0.35, { Scale = s }, Enum.EasingStyle.Back)
	TweenService:Create(root, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 1, -34 - 70 * s) }):Play()
	Fx.volume = math.clamp(UI.sfxVolume * 2.2, 0, 1.2)
	Fx.sound("page", 0.5, 1.1)
	advance()
end)

return DialogUI
