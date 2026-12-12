-- Compact event toasts (train, night, pickpocket, announcements). Small dark cards on the right edge with a colour accent,
-- a round icon, one short line of text. Slide in, slide out, never more than 3 on screen (extras wait in a queue), and a
-- quiet two-note chime instead of the old harsh ping.
--   Toasts.push(text, colorName?, opts?)   opts: { icon = "ui:quest", secs = 3.4, sound = false }
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)
local Assets = require(game:GetService("ReplicatedStorage").Shared.Assets)

local lp = Players.LocalPlayer
local C = Color3.fromRGB
local make = Kit.make
local Toasts = {}

local MAX_SHOWN, MAX_QUEUE = 3, 6
local W, H = 270, 40

local ACCENT = {
	yellow = C(255, 205, 60), orange = C(255, 150, 50), red = C(240, 80, 80), green = C(90, 220, 110),
	blue = C(80, 160, 255), purple = C(170, 110, 255), teal = C(60, 210, 190), pink = C(255, 110, 180), grey = C(170, 176, 200),
}
local ICON = {
	yellow = "ui:shop", orange = "ui:energy", red = "ui:fist", green = "ui:quest", blue = "ui:map", purple = "ui:lotus", teal = "ui:sprint", pink = "ui:chappal", grey = "ui:quest",
}

local gui = make("ScreenGui", { Name = "ToastsUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 31, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, lp:WaitForChild("PlayerGui"))
local holder = make("Frame", { Name = "Holder", Size = UDim2.fromOffset(W + 20, 140), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0.2, 0), BackgroundTransparency = 1 }, gui)
make("UIListLayout", { Padding = UDim.new(0, 5), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }, holder)
local scale = make("UIScale", { Scale = 1 }, gui)
local function fit()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scale.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.7, 1)
end
fit()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end

local shown, queue, order = 0, {}, 0
local lastText, lastAt = "", 0
local lastChime = 0

-- keep text to one short line: first sentence, trimmed, no emoji
local function shorten(text)
	local s = Kit.clean(text)
	-- up to two short sentences, at most ~80 characters (the card holds two lines)
	local out = ""
	for sentence in string.gmatch(s .. " ", "(.-[%.!%?])%s") do
		if out ~= "" and #out + #sentence + 1 > 80 then
			break
		end
		out = out == "" and sentence or (out .. " " .. sentence)
		if #out >= 30 then
			break
		end
	end
	if out == "" then
		out = s
	end
	if #out > 80 then
		out = string.sub(out, 1, 77) .. "..."
	end
	return out
end

local function chime(accent)
	-- a quiet pair of soft notes, rising for good news and falling for bad; never more than one chime per 0.25s
	local now = os.clock()
	if now - lastChime < 0.25 then
		return
	end
	lastChime = now
	local bad = accent == "red"
	Fx.sound("pop", 0.07, bad and 0.95 or 1.45)
	task.delay(0.08, Fx.sound, "pop", 0.05, bad and 0.75 or 1.9)
end

local show
local function pump()
	while shown < MAX_SHOWN and #queue > 0 do
		show(table.remove(queue, 1))
	end
end

function show(item)
	shown += 1
	order += 1
	local accent = ACCENT[item.color] or ACCENT.yellow
	local wrap = make("Frame", { Name = "Toast", LayoutOrder = order, Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, ClipsDescendants = false }, holder)
	local card = make("Frame", { Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(W + 30, 0), BackgroundColor3 = C(24, 24, 52), BackgroundTransparency = 0.08, BorderSizePixel = 0 }, wrap)
	Kit.corner(card, 9)
	make("UIStroke", { Color = Kit.INK, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(52, 54, 112), C(26, 24, 60)) }, card)
	-- accent strip on the left edge
	local strip = make("Frame", { Size = UDim2.new(0, 5, 1, -8), Position = UDim2.fromOffset(5, 4), BackgroundColor3 = accent, BorderSizePixel = 0 }, card)
	Kit.corner(strip, 3)
	-- round icon
	local dot = make("Frame", { Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(17, 9), BackgroundColor3 = accent:Lerp(C(20, 18, 40), 0.55), BorderSizePixel = 0 }, card)
	Kit.corner(dot, UDim.new(0.5, 0))
	make("UIStroke", { Color = accent, Thickness = 1.5 }, dot)
	local iconKey = item.icon or ICON[item.color] or "ui:quest"
	if Assets.icon(iconKey) then
		Kit.art(dot, iconKey, nil, { Size = UDim2.fromOffset(18, 18), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 3 })
	else
		make("Frame", { Size = UDim2.fromOffset(8, 8), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = accent, BorderSizePixel = 0 }, dot).Name = "Pip"
		Kit.corner(dot.Pip, UDim.new(0.5, 0))
	end
	local label = Kit.text(card, { Size = UDim2.new(1, -52, 1, -8), Position = UDim2.fromOffset(44, 2), Text = item.text, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(240, 242, 255), Outline = 1.5, ZIndex = 3, TextSize = 14, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd })
	-- thin timer line along the bottom
	local timer = make("Frame", { Size = UDim2.new(1, -14, 0, 2), Position = UDim2.new(0, 7, 1, -4), BackgroundColor3 = accent, BackgroundTransparency = 0.35, BorderSizePixel = 0 }, card)
	Kit.tween(card, 0.28, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quint)
	Kit.tween(timer, item.secs, { Size = UDim2.new(0, 0, 0, 2) }, Enum.EasingStyle.Linear)
	if item.sound then
		chime(item.color)
	end
	task.delay(item.secs, function()
		if not wrap.Parent then
			return
		end
		Kit.tween(card, 0.22, { Position = UDim2.fromOffset(W + 30, 0), BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.24, function()
			wrap:Destroy()
			shown -= 1
			pump()
		end)
	end)
end

function Toasts.push(text, colorName, opts)
	opts = opts or {}
	local short = shorten(text)
	if short == "" then
		return
	end
	local now = os.clock()
	if short == lastText and now - lastAt < 2.5 then
		return -- identical toast just fired
	end
	lastText, lastAt = short, now
	if #queue >= MAX_QUEUE then
		table.remove(queue, 1)
	end
	table.insert(queue, { text = short, color = ACCENT[colorName] and colorName or "yellow", icon = opts.icon, secs = opts.secs or 3.4, sound = opts.sound ~= false })
	pump()
end

function Toasts.clear()
	table.clear(queue)
end

_ = Debris
return Toasts
