-- Chunky cartoon UI kit: thick ink outlines, saturated gradients with a dotted print pattern, glossy
-- header bars with an overhanging icon, stroked white lettering, 3D lipped buttons, rarity cards.
-- Every window in the game is built from these so the whole UI reads as one hand-made style.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Assets = require(ReplicatedStorage.Shared.Assets)
local Tiers = require(ReplicatedStorage.Shared.Tiers)

local Kit = {}
local C = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)

Kit.tierColor = Tiers.main
Kit.tierDark = Tiers.dark
Kit.tierDeep = Tiers.deep
Kit.tierHot = Tiers.hot
Kit.tierWord = Tiers.words
Kit.INK = C(12, 8, 22)
Kit.FONT = Enum.Font.FredokaOne
Kit.BODY = Enum.Font.GothamBold

-- button / header colours: { light, main, dark }
Kit.colors = {
	green = { C(150, 255, 96), C(60, 214, 54), C(22, 140, 36) },
	red = { C(255, 130, 120), C(240, 52, 60), C(160, 20, 40) },
	blue = { C(120, 200, 255), C(40, 132, 250), C(20, 70, 190) },
	purple = { C(190, 140, 255), C(130, 64, 240), C(78, 30, 170) },
	yellow = { C(255, 240, 120), C(255, 200, 30), C(214, 130, 6) },
	orange = { C(255, 196, 110), C(255, 134, 30), C(200, 80, 10) },
	pink = { C(255, 160, 210), C(250, 80, 160), C(170, 30, 110) },
	teal = { C(130, 250, 230), C(30, 200, 180), C(12, 120, 120) },
	grey = { C(190, 196, 214), C(120, 126, 150), C(70, 74, 96) },
	dark = { C(70, 76, 120), C(40, 42, 84), C(22, 22, 50) },
}
local function shade(color)
	if typeof(color) == "table" then
		return color
	end
	if typeof(color) == "string" then
		return Kit.colors[color] or Kit.colors.orange
	end
	-- derive a light / main / dark triple from a single colour
	local h, s, v = color:ToHSV()
	return { Color3.fromHSV(h, s * 0.55, math.min(1, v * 1.15 + 0.1)), color, Color3.fromHSV(h, math.min(1, s * 1.1), v * 0.62) }
end
Kit.shade = shade

local function make(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end
Kit.make = make

function Kit.tween(inst, secs, props, style, dir)
	local t = TweenService:Create(inst, TweenInfo.new(secs, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

function Kit.corner(parent, r)
	return make("UICorner", { CornerRadius = typeof(r) == "UDim" and r or UDim.new(0, r or 8) }, parent)
end

function Kit.stroke(parent, thick, color)
	return make("UIStroke", { Color = color or Kit.INK, Thickness = thick or 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, parent)
end

-- black outline around text
function Kit.outline(label, thick)
	make("UIStroke", { Color = Kit.INK, Thickness = thick or 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round }, label)
	return label
end

function Kit.text(parent, props)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or Kit.FONT
	props.TextColor3 = props.TextColor3 or WHITE
	local outline, none = props.Outline, props.NoOutline
	props.Outline, props.NoOutline = nil, nil
	local l = make("TextLabel", props, parent)
	if not none then
		Kit.outline(l, outline or 2.5)
	end
	return l
end

-- vertical gradient fill: light on top, main body, optional darker lip along the bottom edge
function Kit.fill(parent, color, lip)
	local c = shade(color)
	local seq
	if lip then
		seq = ColorSequence.new({
			ColorSequenceKeypoint.new(0, c[1]), ColorSequenceKeypoint.new(0.16, c[2]), ColorSequenceKeypoint.new(0.84, c[2]:Lerp(c[3], 0.25)),
			ColorSequenceKeypoint.new(0.86, c[3]), ColorSequenceKeypoint.new(1, c[3]),
		})
	else
		seq = ColorSequence.new({ ColorSequenceKeypoint.new(0, c[1]), ColorSequenceKeypoint.new(0.35, c[2]), ColorSequenceKeypoint.new(1, c[3]) })
	end
	local g = parent:FindFirstChild("Fill") or make("UIGradient", { Name = "Fill", Rotation = 90 }, parent)
	g.Color = seq
	parent.BackgroundColor3 = WHITE
	return g
end

-- dotted print pattern overlay
function Kit.dots(parent, alpha, radius)
	local d = make("ImageLabel", {
		Name = "Dots", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = Assets.get("ui_dots"),
		ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(28, 28), ImageTransparency = alpha or 0.9, ZIndex = parent.ZIndex,
	}, parent)
	if radius then
		Kit.corner(d, radius)
	end
	return d
end

-- soft white shine across the upper half
function Kit.gloss(parent, radius)
	local g = make("Frame", { Name = "Gloss", Size = UDim2.new(1, -8, 0.4, 0), Position = UDim2.fromOffset(4, 3), BackgroundColor3 = WHITE, BackgroundTransparency = 0.72, BorderSizePixel = 0, ZIndex = (parent.ZIndex or 1) + 1 }, parent)
	Kit.corner(g, radius or 6)
	make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.15, 0.85) }, g)
	return g
end

-- strips emoji and other pictographs from server text (art replaces them), keeps letters, digits and the rupee sign
function Kit.clean(text)
	local out = {}
	for _, cp in utf8.codes(tostring(text)) do
		if cp < 0x2000 or cp == 0x20B9 or (cp >= 0x2190 and cp <= 0x21FF) then
			table.insert(out, utf8.char(cp))
		end
	end
	local s = table.concat(out)
	s = string.gsub(s, "%s+", " ")
	return (string.gsub(s, "^%s+", ""))
end

-- ===== buttons: saturated face with a darker bottom lip, ink outline, stroked label, squash on press
function Kit.button(parent, text, size, color, onClick)
	local h = size.Y.Offset
	local b = make("TextButton", {
		Size = size, BackgroundColor3 = WHITE, Text = text, TextColor3 = WHITE, Font = Kit.FONT,
		TextSize = h > 52 and 30 or (h > 40 and 22 or 17), AutoButtonColor = false, TextWrapped = true,
	}, parent)
	Kit.corner(b, h > 44 and 10 or 8)
	Kit.fill(b, color or "orange", true)
	Kit.stroke(b, h > 44 and 3.5 or 3)
	-- a gradient also tints an element's own text, so the caption lives in a child label that mirrors b.Text
	b.TextTransparency = 1
	local pad = math.max(2, math.floor(h * 0.1))
	local label = make("TextLabel", {
		Name = "Label", Size = UDim2.new(1, -8, 1, -pad), Position = UDim2.fromOffset(4, 0), BackgroundTransparency = 1, Text = text,
		TextColor3 = WHITE, Font = Kit.FONT, TextSize = b.TextSize, TextWrapped = true, ZIndex = b.ZIndex + 1,
	}, b)
	make("UIStroke", { Color = Kit.INK, Thickness = h > 44 and 3 or 2.2, LineJoinMode = Enum.LineJoinMode.Round }, label)
	b:GetPropertyChangedSignal("Text"):Connect(function()
		label.Text = b.Text
	end)
	b:GetPropertyChangedSignal("TextSize"):Connect(function()
		label.TextSize = b.TextSize
	end)
	b:GetPropertyChangedSignal("ZIndex"):Connect(function()
		label.ZIndex = b.ZIndex + 1
	end)
	local s = make("UIScale", { Scale = 1 }, b)
	local over = false
	b.MouseEnter:Connect(function()
		over = true
		Kit.tween(s, 0.12, { Scale = 1.05 }, Enum.EasingStyle.Back)
	end)
	b.MouseLeave:Connect(function()
		over = false
		Kit.tween(s, 0.12, { Scale = 1 })
	end)
	b.MouseButton1Down:Connect(function()
		Kit.tween(s, 0.05, { Scale = 0.92 })
	end)
	b.MouseButton1Up:Connect(function()
		Kit.tween(s, 0.25, { Scale = over and 1.05 or 1 }, Enum.EasingStyle.Elastic)
	end)
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b
end

function Kit.recolor(button, color)
	Kit.fill(button, color, true)
end

-- gentle "press me" breathing for the main call to action
function Kit.pulse(button)
	local s = button:FindFirstChildOfClass("UIScale")
	if s then
		TweenService:Create(s, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.06 }):Play()
	end
end

-- ===== art tile: the item's illustration on a rarity plate (emoji fallback until its art exists)
function Kit.tile(parent, iconKey, emoji, tier, size, count)
	tier = Tiers.clamp(tier)
	local f = make("Frame", { Size = size or UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, parent)
	Kit.corner(f, UDim.new(0.16, 0))
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Tiers.dark[tier]:Lerp(Tiers.main[tier], 0.25), Tiers.deep[tier]) }, f)
	Kit.stroke(f, 3)
	make("ImageLabel", {
		Name = "Glow", Size = UDim2.fromScale(1.15, 1.15), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1, Image = Assets.get("glow_soft"), ImageColor3 = Tiers.main[tier], ImageTransparency = 0.15, ZIndex = f.ZIndex,
	}, f)
	local id = Assets.icon(iconKey)
	if id then
		make("ImageLabel", { Name = "Art", Size = UDim2.fromScale(0.92, 0.92), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Image = id, ScaleType = Enum.ScaleType.Fit, ZIndex = f.ZIndex + 2 }, f)
	else
		make("TextLabel", { Name = "Art", Size = UDim2.fromScale(0.7, 0.7), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Text = emoji or "?", TextScaled = true, Font = Kit.FONT, TextColor3 = WHITE, ZIndex = f.ZIndex + 2 }, f)
	end
	if count then
		Kit.text(f, { Size = UDim2.fromScale(0.6, 0.3), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -3, 1, -1), Text = tostring(count), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = f.ZIndex + 4, Outline = 2 })
	end
	return f
end

-- bare illustration with no plate (window badges, reveal hero, orbiting prizes)
function Kit.art(parent, iconKey, emoji, props)
	props = props or {}
	props.BackgroundTransparency = 1
	props.Size = props.Size or UDim2.fromScale(1, 1)
	local id = Assets.icon(iconKey)
	if id then
		props.Image = id
		props.ScaleType = Enum.ScaleType.Fit
		return make("ImageLabel", props, parent)
	end
	props.Text = emoji or "?"
	props.TextScaled = true
	props.Font = Kit.FONT
	props.TextColor3 = WHITE
	return make("TextLabel", props, parent)
end

-- ===== rarity row card (odds lists, shops, inventories)
function Kit.card(parent, tier, size)
	tier = Tiers.clamp(tier)
	local f = make("Frame", { Size = size, BackgroundColor3 = WHITE, BorderSizePixel = 0 }, parent)
	Kit.corner(f, 8)
	make("UIGradient", { Rotation = 0, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Tiers.dark[tier]), ColorSequenceKeypoint.new(0.55, Tiers.main[tier]:Lerp(Tiers.dark[tier], 0.35)), ColorSequenceKeypoint.new(1, Tiers.deep[tier]:Lerp(Tiers.dark[tier], 0.5)),
	}) }, f)
	Kit.stroke(f, 3)
	Kit.dots(f, 0.92, 8)
	return f
end

-- small dark chip with an icon and a value (tickets, rupees)
function Kit.chip(parent, iconKey, emoji, text, size)
	local f = make("Frame", { Size = size or UDim2.fromOffset(120, 36), BackgroundColor3 = C(18, 16, 40), BackgroundTransparency = 0.1, BorderSizePixel = 0 }, parent)
	Kit.corner(f, UDim.new(0.5, 0))
	Kit.stroke(f, 3)
	local h = (size or UDim2.fromOffset(120, 36)).Y.Offset
	Kit.art(f, iconKey, emoji, { Size = UDim2.fromOffset(h + 8, h + 8), Position = UDim2.fromOffset(-6, -4), ZIndex = f.ZIndex + 2 })
	local l = Kit.text(f, { Name = "Value", Size = UDim2.new(1, -h - 10, 1, 0), Position = UDim2.fromOffset(h + 2, 0), Text = text or "", TextSize = math.floor(h * 0.6), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = f.ZIndex + 2 })
	return f, l
end

-- chunky progress bar
function Kit.bar(parent, size, color)
	local back = make("Frame", { Size = size, BackgroundColor3 = C(16, 14, 34), BorderSizePixel = 0 }, parent)
	Kit.corner(back, UDim.new(0.5, 0))
	Kit.stroke(back, 3)
	local fill = make("Frame", { Name = "FillBar", Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, back)
	Kit.corner(fill, UDim.new(0.5, 0))
	Kit.fill(fill, color or "green")
	return back, fill
end

-- text entry box in the same style as chips
function Kit.input(parent, placeholder, size)
	local box = make("TextBox", {
		Size = size, BackgroundColor3 = C(14, 12, 34), PlaceholderText = placeholder or "", PlaceholderColor3 = C(130, 134, 170), Text = "",
		TextColor3 = WHITE, Font = Kit.FONT, TextSize = math.floor(size.Y.Offset * 0.5), ClearTextOnFocus = false, BorderSizePixel = 0,
	}, parent)
	Kit.corner(box, 10)
	local st = Kit.stroke(box, 3)
	box.Focused:Connect(function()
		st.Color = C(255, 214, 60)
	end)
	box.FocusLost:Connect(function()
		st.Color = Kit.INK
	end)
	return box
end

-- keeps scaled text between sensible sizes
function Kit.fit(label, max, min)
	label.TextScaled = true
	make("UITextSizeConstraint", { MaxTextSize = max or 24, MinTextSize = min or 9 }, label)
	return label
end

-- scrolling list or grid with room for the ink outlines. cell (Vector2) makes it a grid.
function Kit.scroller(parent, size, pos, cell, gap)
	local s = make("ScrollingFrame", {
		Size = size, Position = pos or UDim2.new(), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6,
		ScrollBarImageColor3 = C(255, 214, 60), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, parent)
	make("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 5) }, s)
	if cell then
		make("UIGridLayout", { CellSize = UDim2.fromOffset(cell.X, cell.Y), CellPadding = UDim2.fromOffset(gap or 8, gap or 8), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	else
		make("UIListLayout", { Padding = UDim.new(0, gap or 7), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	end
	return s
end

-- removes everything a list built, keeping its layout objects
function Kit.clear(holder)
	for _, c in holder:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

-- plain dark row for lists (stats, quests, shop lines)
function Kit.row(parent, size)
	local f = make("Frame", { Size = size, BackgroundColor3 = WHITE, BorderSizePixel = 0 }, parent)
	Kit.corner(f, 8)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(58, 62, 132), C(34, 34, 88)) }, f)
	Kit.stroke(f, 3)
	return f
end

-- ===== window: dark dotted body, bright glossy header bar, overhanging icon, red close button.
-- opts: size (Vector2), title, color (header colour name or Color3), icon / emoji (badge), onClose, noClose
function Kit.window(parent, opts)
	local frame = make("Frame", {
		Size = UDim2.fromOffset(opts.size.X, opts.size.Y), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = WHITE, Visible = false,
	}, parent)
	Kit.corner(frame, 12)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(opts.bodyA or C(40, 44, 110), opts.bodyB or C(16, 14, 44)) }, frame)
	Kit.stroke(frame, 4.5)
	Kit.dots(frame, 0.95, 12)
	local head = make("Frame", { Name = "Head", Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 4 }, frame)
	Kit.corner(head, 12)
	Kit.fill(head, opts.color or "red")
	Kit.stroke(head, 4)
	Kit.dots(head, 0.88, 12).ZIndex = 4
	Kit.gloss(head, 10).ZIndex = 5
	local hasBadge = opts.icon or opts.emoji
	local title = Kit.text(head, {
		Name = "Title", Size = UDim2.new(1, (hasBadge and -96 or -24) - 62, 1, -8), Position = UDim2.fromOffset(hasBadge and 92 or 18, 3),
		Text = opts.title or "", TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, Outline = 3.5, ZIndex = 6,
	})
	make("UITextSizeConstraint", { MaxTextSize = 34, MinTextSize = 14 }, title)
	if hasBadge then
		local badge = Kit.art(head, opts.icon, opts.emoji, { Name = "Badge", Size = UDim2.fromOffset(92, 92), Position = UDim2.fromOffset(-10, -26), Rotation = -8, ZIndex = 8 })
		TweenService:Create(badge, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 4, Position = UDim2.fromOffset(-10, -32) }):Play()
	end
	if not opts.noClose then
		local close = Kit.button(head, "X", UDim2.fromOffset(42, 42), "red", function()
			frame.Visible = false
			if opts.onClose then
				opts.onClose()
			end
		end)
		close.Name = "Close"
		close.AnchorPoint = Vector2.new(1, 0.5)
		close.Position = UDim2.new(1, -8, 0.5, 0)
		close.ZIndex = 7
	end
	local content = make("Frame", { Name = "Content", Size = UDim2.new(1, -28, 1, -78), Position = UDim2.fromOffset(14, 68), BackgroundTransparency = 1 }, frame)
	Kit.pop(frame)
	return frame, content, title
end
Kit.panel = function(parent, opts)
	opts.color = opts.color or opts.headA
	return Kit.window(parent, opts)
end

-- windows never just appear: they pop in with a little overshoot every time they become visible
function Kit.pop(frame)
	local s = frame:FindFirstChild("Pop") or make("UIScale", { Name = "Pop", Scale = 1 }, frame)
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if frame.Visible then
			s.Scale = 0.82
			Kit.tween(s, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end)
	return s
end

-- blur the world while a window is open
local blur
local refs = 0
function Kit.blur(on)
	refs = math.max(0, refs + (on and 1 or -1))
	if refs > 0 then
		if not blur then
			blur = make("BlurEffect", { Size = 0 }, Lighting)
		end
		Kit.tween(blur, 0.2, { Size = 14 })
	elseif blur then
		local b = blur
		Kit.tween(b, 0.2, { Size = 0 })
		task.delay(0.25, function()
			if refs == 0 and b.Parent then
				b:Destroy()
				if blur == b then
					blur = nil
				end
			end
		end)
	end
end

return Kit
