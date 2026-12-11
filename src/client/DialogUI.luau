-- Story dialogue: portrait of the NPC who is talking (live 3D bust), name ribbon, typewriter text
-- with talking ticks, progress dots, bobbing continue arrow, keyboard advance.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local R = require(ReplicatedStorage.Shared.Remotes)
local UI = require(script.Parent.UI)
local Kit = require(script.Parent.Kit)

local lp = Players.LocalPlayer
local C = Color3.fromRGB
local DialogUI = {}

local function make(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end

local gui = make("ScreenGui", { Name = "DialogUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 8 }, lp:WaitForChild("PlayerGui"))
local scaleObj = make("UIScale", { Scale = 1 }, gui)
local function fit()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scaleObj.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.6, 1)
end
fit()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end

local root = make("Frame", { Size = UDim2.fromOffset(780, 190), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1.4, 0), BackgroundTransparency = 1, Visible = false }, gui)
local box = make("Frame", { Size = UDim2.new(1, -90, 0, 150), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, -8), BackgroundColor3 = Color3.new(1, 1, 1) }, root)
make("UICorner", { CornerRadius = UDim.new(0, 18) }, box)
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(56, 70, 170), C(26, 24, 78)) }, box)
Kit.stroke(box, 5)
local innerLine = make("Frame", { Size = UDim2.new(1, -12, 1, -12), Position = UDim2.fromOffset(6, 6), BackgroundTransparency = 1 }, box)
make("UICorner", { CornerRadius = UDim.new(0, 13) }, innerLine)
make("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.82, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, innerLine)

-- portrait medallion
local medal = make("Frame", { Size = UDim2.fromOffset(150, 150), Position = UDim2.fromOffset(0, 8), BackgroundColor3 = C(70, 50, 100) }, root)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, medal)
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(255, 214, 120), C(235, 120, 50)) }, medal)
Kit.stroke(medal, 6)
local portrait = make("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = C(190, 180, 200), LightColor = C(255, 240, 220), LightDirection = Vector3.new(-1, -0.6, -1) }, medal)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, portrait)
local initial = make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.FredokaOne, TextSize = 72 }, medal)

-- name ribbon
local ribbon = make("Frame", { Size = UDim2.fromOffset(300, 38), Position = UDim2.fromOffset(120, 0), BackgroundColor3 = Color3.new(1, 1, 1) }, root)
make("UICorner", { CornerRadius = UDim.new(0, 10) }, ribbon)
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(255, 214, 90), C(255, 160, 30), C(220, 100, 20)) }, ribbon)
Kit.stroke(ribbon, 4)
Kit.gloss(ribbon, UDim.new(0, 8))
local nameLabel = Kit.text(ribbon, { Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), Text = "", TextSize = 24, TextScaled = false, TextXAlignment = Enum.TextXAlignment.Left, Outline = 3, ZIndex = 5 })

local text = Kit.text(box, { Size = UDim2.new(1, -140, 0, 78), Position = UDim2.fromOffset(100, 18), Text = "", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 20, TextScaled = false, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Outline = 2 })
local dots = make("Frame", { Size = UDim2.fromOffset(200, 14), Position = UDim2.new(0, 100, 1, -30), BackgroundTransparency = 1 }, box)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center }, dots)
local arrow = make("TextLabel", { Size = UDim2.fromOffset(30, 24), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -22, 1, -14), BackgroundTransparency = 1, Text = "▼", TextColor3 = C(255, 215, 100), TextSize = 20, Font = Enum.Font.GothamBold, Visible = false }, box)
local hint = make("TextLabel", { Size = UDim2.fromOffset(140, 20), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -56, 1, -16), BackgroundTransparency = 1, Text = "Tap or press E", TextColor3 = C(170, 165, 190), TextSize = 12, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Right }, box)
local click = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 10 }, box)

TweenService:Create(arrow, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.new(1, -22, 1, -8) }):Play()

local lines, index, typing, token, open = {}, 0, false, 0, false
local lastTick = 0

local function setPortrait(speaker)
	portrait:ClearAllChildren()
	portrait.CurrentCamera = nil
	initial.Text = (speaker:match("%a") or "?"):upper()
	initial.Visible = true
	local char = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not char then
		return
	end
	local ok, parts = pcall(function()
		return workspace:GetPartBoundsInRadius(char.Position, 40)
	end)
	if not ok then
		return
	end
	for _, part in parts do
		local m = part:FindFirstAncestorOfClass("Model")
		while m and m.Name ~= speaker and m.Parent do
			m = m.Parent:FindFirstAncestorOfClass("Model")
		end
		if m and m.Name == speaker then
			local head = m:FindFirstChild("Head")
			if not head then
				return
			end
			m.Archivable = true
			local okc, clone = pcall(function()
				return m:Clone()
			end)
			if not okc or not clone then
				return
			end
			for _, d in clone:GetDescendants() do
				if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("BillboardGui") or d:IsA("ProximityPrompt") or d:IsA("Sound") then
					d:Destroy()
				end
			end
			local hc = clone:FindFirstChild("Head")
			clone.Parent = portrait
			local hp = hc.Position
			local cam = make("Camera", { FieldOfView = 28, CFrame = CFrame.lookAt(hp + hc.CFrame.LookVector * 5.2 + Vector3.new(0, 0.35, 0), hp + Vector3.new(0, 0.1, 0)) }, portrait)
			portrait.CurrentCamera = cam
			initial.Visible = false
			return
		end
	end
end

local function dotsFor(n, at)
	for _, c in dots:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	if n <= 1 then
		return
	end
	for i = 1, n do
		local d = make("Frame", { Size = UDim2.fromOffset(i == at and 18 or 8, 8), BackgroundColor3 = i <= at and C(255, 200, 80) or C(90, 84, 110), BorderSizePixel = 0 }, dots)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, d)
	end
end

local function close()
	open = false
	TweenService:Create(root, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(0.5, 0, 1.4, 0) }):Play()
	task.delay(0.28, function()
		if not open then
			root.Visible = false
		end
	end)
end

local function advance()
	if typing then
		token += 1
		text.MaxVisibleGraphemes = -1
		typing = false
		arrow.Visible = true
		return
	end
	index += 1
	if index > #lines then
		close()
		return
	end
	text.Text = lines[index]
	dotsFor(#lines, index)
	arrow.Visible = false
	hint.Text = index == #lines and "Tap to finish" or "Tap or press E"
	token += 1
	local my = token
	typing = true
	task.spawn(function()
		local n = utf8.len(lines[index]) or #lines[index]
		for i = 1, n do
			if token ~= my then
				return
			end
			text.MaxVisibleGraphemes = i
			if i % 3 == 0 and os.clock() - lastTick > 0.045 then
				lastTick = os.clock()
				UI.playSound("rbxasset://sounds/electronicpingshort.wav", 0.08)
			end
			local ch = utf8.char(utf8.codepoint(lines[index], utf8.offset(lines[index], i)))
			task.wait((ch == "." or ch == "!" or ch == "?") and 0.16 or (ch == "," and 0.08 or 0.02))
		end
		if token == my then
			text.MaxVisibleGraphemes = -1
			typing = false
			arrow.Visible = true
		end
	end)
end
click.Activated:Connect(advance)
UserInputService.InputBegan:Connect(function(input, processed)
	if open and not processed and (input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return) then
		advance()
	end
end)

-- portrait idles with a tiny sway so it feels alive
RunService.RenderStepped:Connect(function()
	if open then
		medal.Rotation = math.sin(os.clock() * 1.6) * 1.5
	end
end)

R.Dialog.OnClientEvent:Connect(function(speaker, dlines)
	nameLabel.Text = speaker
	lines, index, typing = dlines, 0, false
	token += 1
	setPortrait(speaker)
	open = true
	root.Visible = true
	root.Position = UDim2.new(0.5, 0, 1.4, 0)
	TweenService:Create(root, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 1, -50) }):Play()
	advance()
end)

return DialogUI
