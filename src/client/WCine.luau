-- Story cinematics for the world features: chapter cards, Dhoom Dada flashback comics, the gala ending choice,
-- and the orbit camera that /demo commands use (HUD hidden) so every feature can be filmed with one command.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local WR = require(ReplicatedStorage.Shared.WorldRemotes)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)

local lp = Players.LocalPlayer
local cam = workspace.CurrentCamera
local C = Color3.fromRGB
local make = Kit.make
local WCine = {}

local gui = make("ScreenGui", { Name = "WorldCine", ResetOnSpawn = false, DisplayOrder = 60, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, lp:WaitForChild("PlayerGui"))

-- ===== hide / restore the HUD =====
local hidden = {}
local function hideHud()
	if #hidden > 0 or lp:GetAttribute("Cinematic") then
		return false
	end
	for _, g in lp.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled and g ~= gui then
			g.Enabled = false
			table.insert(hidden, g)
		end
	end
	lp:SetAttribute("Cinematic", true)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
	end)
	return true
end
local function showHud()
	for _, g in hidden do
		if g.Parent then
			g.Enabled = true
		end
	end
	table.clear(hidden)
	lp:SetAttribute("Cinematic", nil)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, true)
	end)
end

-- ===== chapter card =====
local function card(title, sub)
	local f = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(8, 6, 16), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 5 }, gui)
	local t = Kit.text(f, { Size = UDim2.new(0.8, 0, 0, 90), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Text = title, TextScaled = true, TextColor3 = C(255, 222, 90), Outline = 5, TextTransparency = 1, ZIndex = 6 })
	Kit.fit(t, 70, 20)
	local s = Kit.text(f, { Size = UDim2.new(0.7, 0, 0, 40), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56), Text = sub or "", TextScaled = true, Outline = 3, TextTransparency = 1, ZIndex = 6 })
	Kit.fit(s, 28, 12)
	Kit.tween(f, 0.6, { BackgroundTransparency = 0.25 })
	Kit.tween(t, 0.6, { TextTransparency = 0 })
	Kit.tween(s, 0.9, { TextTransparency = 0 })
	Fx.sound("win", 0.35, 1.1)
	task.delay(3.6, function()
		Kit.tween(f, 0.8, { BackgroundTransparency = 1 })
		Kit.tween(t, 0.8, { TextTransparency = 1 })
		Kit.tween(s, 0.8, { TextTransparency = 1 }).Completed:Wait()
		f:Destroy()
	end)
end

-- ===== flashback comic =====
local playing = false
local function flashback(f)
	if playing then
		return
	end
	playing = true
	local owned = hideHud()
	local root = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(24, 18, 12), BorderSizePixel = 0, ZIndex = 10 }, gui)
	local tint = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(255, 200, 120), BackgroundTransparency = 0.82, BorderSizePixel = 0, ZIndex = 30 }, root)
	local title = Kit.text(root, { Size = UDim2.new(0.8, 0, 0, 56), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 40), Text = "FLASHBACK: " .. f.title, TextScaled = true, TextColor3 = C(255, 230, 150), Outline = 4, ZIndex = 12 })
	Kit.fit(title, 44, 16)
	Kit.tween(root, 0.6, { BackgroundTransparency = 0 })
	local panelsFrame = make("Frame", { Size = UDim2.fromScale(0.74, 0.6), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), BackgroundTransparency = 1, ZIndex = 11 }, root)
	Fx.sound("page", 0.5, 0.8)
	for i, p in f.panels do
		local panel = make("Frame", { Size = UDim2.fromScale(0.85, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + 1.2, 0.5), BackgroundColor3 = p.col, Rotation = (i % 2 == 0) and 2 or -2, ZIndex = 12 }, panelsFrame)
		Kit.corner(panel, 14)
		Kit.stroke(panel, 6)
		Kit.dots(panel, 0.88, 14)
		local l = Kit.text(panel, { Size = UDim2.new(1, -60, 0.62, 0), Position = UDim2.fromOffset(30, 20), Text = p.text, TextScaled = true, TextWrapped = true, TextColor3 = C(255, 255, 255), Outline = 4, ZIndex = 14 })
		Kit.fit(l, 44, 18)
		-- a blocky silhouette that bounces, a different shape per panel
		local hero = make("Frame", { Size = UDim2.fromOffset(46, 70), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.2 + 0.3 * ((i - 1) % 3), 0, 0.95, 0), BackgroundColor3 = C(34, 24, 40), ZIndex = 13 }, panel)
		Kit.corner(hero, 10)
		make("Frame", { Size = UDim2.fromOffset(30, 30), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0), BackgroundColor3 = C(34, 24, 40), ZIndex = 13 }, hero)
		Kit.tween(hero, 0.5, { Position = UDim2.new(hero.Position.X.Scale, 0, 0.92, 0) }, Enum.EasingStyle.Bounce)
		-- sticker
		local sticker = make("Frame", { Size = UDim2.fromOffset(150, 46), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, -14), BackgroundColor3 = C(255, 230, 60), Rotation = 8, ZIndex = 16 }, panel)
		Kit.corner(sticker, 10)
		Kit.stroke(sticker, 4)
		local sl = Kit.text(sticker, { Size = UDim2.fromScale(1, 1), Text = (i == #f.panels and f.tag or ("PANEL " .. i)), TextScaled = true, TextColor3 = C(220, 40, 60), Outline = 3, ZIndex = 17 })
		Kit.fit(sl, 32, 12)
		Kit.tween(panel, 0.55, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
		Fx.sound("whoosh", 0.35, 1 + 0.1 * i)
		if i == #f.panels then
			Fx.sound("boom", 0.25, 1.4)
		end
		task.wait(4.4)
		Kit.tween(panel, 0.4, { Position = UDim2.fromScale(0.5 - 1.2, 0.5) })
		task.wait(0.35)
		panel:Destroy()
	end
	Kit.tween(root, 0.7, { BackgroundTransparency = 1 })
	task.wait(0.7)
	root:Destroy()
	if owned then
		showHud()
	end
	playing = false
end

-- ===== branching ending choice =====
local choiceFrame
local function choice(options)
	if choiceFrame and choiceFrame.Parent then
		choiceFrame:Destroy()
	end
	local f = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(8, 6, 20), BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 20 }, gui)
	choiceFrame = f
	local t = Kit.text(f, { Size = UDim2.new(0.8, 0, 0, 60), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.12, 0), Text = "HOW DOES THE NIGHT END?", TextScaled = true, TextColor3 = C(255, 222, 90), Outline = 4, ZIndex = 21 })
	Kit.fit(t, 52, 18)
	local row = make("Frame", { Size = UDim2.fromScale(0.9, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), BackgroundTransparency = 1, ZIndex = 21 }, f)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 16), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center }, row)
	local colors = { "blue", "orange", "green" }
	local picked = false
	for i, o in options do
		local col = make("Frame", { Size = UDim2.fromOffset(250, 280), BackgroundTransparency = 1, LayoutOrder = i, ZIndex = 22 }, row)
		local b = Kit.button(col, o.title, UDim2.new(1, 0, 0, 74), colors[i], function()
			if picked then
				return
			end
			picked = true
			WR.GalaChoice:FireServer(i)
			Kit.tween(f, 0.5, { BackgroundTransparency = 1 })
			task.delay(0.5, function()
				f:Destroy()
			end)
		end)
		b.ZIndex = 23
		local sub = Kit.text(col, { Size = UDim2.new(1, 0, 0, 160), Position = UDim2.fromOffset(0, 86), Text = o.sub, TextWrapped = true, TextSize = 19, Font = Kit.BODY, Outline = 2, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 23 })
		_ = sub
	end
end

-- ===== /demo orbit camera =====
local orbiting = false
local function demoCam(focus, secs, radius, height)
	if orbiting then
		return
	end
	orbiting = true
	local owned = hideHud()
	local prevType = cam.CameraType
	cam.CameraType = Enum.CameraType.Scriptable
	local from = cam.CFrame
	local t = 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		t += dt
		local a = t * 0.38
		local goal = CFrame.lookAt(focus + Vector3.new(math.sin(a) * radius, height, math.cos(a) * radius), focus)
		cam.CFrame = from:Lerp(goal, math.min(1, t / 1.2))
		if t >= secs then
			conn:Disconnect()
			cam.CameraType = prevType
			if owned then
				showHud()
			end
			orbiting = false
		end
	end)
end

WR.Cine.OnClientEvent:Connect(function(kind, a, b, c, d)
	if kind == "card" then
		-- a dialogue hides every ScreenGui, so hold the card until the conversation is over
		task.spawn(function()
			task.wait(0.25)
			local waited = 0
			while lp:GetAttribute("Cinematic") and waited < 40 do
				waited += task.wait(0.25)
			end
			card(a, b)
		end)
	elseif kind == "flashback" then
		task.spawn(flashback, a)
	elseif kind == "choice" then
		choice(a)
	elseif kind == "demoCam" then
		demoCam(a, b, c, d)
	end
end)

return WCine
