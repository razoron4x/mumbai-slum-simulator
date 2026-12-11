-- Chunky cartoon UI kit (thick black outlines, glossy gradients, outlined text, overhanging icon badges).
-- Every window in the game is built from these so the whole UI reads as one hand-made style.
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Kit = {}
local C = Color3.fromRGB

Kit.tierColor = { C(235, 235, 245), C(90, 225, 110), C(70, 165, 255), C(190, 90, 255), C(255, 196, 40) }
Kit.tierDark = { C(120, 122, 150), C(28, 140, 60), C(24, 80, 190), C(100, 36, 170), C(200, 120, 10) }
Kit.tierWord = { "COMMON", "UNCOMMON", "RARE", "EPIC", "LEGENDARY" }
Kit.INK = C(14, 10, 28)

local function make(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end
Kit.make = make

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
	props.Font = props.Font or Enum.Font.FredokaOne
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	local outline, none = props.Outline, props.NoOutline
	props.Outline, props.NoOutline = nil, nil
	local l = make("TextLabel", props, parent)
	if not none then
		Kit.outline(l, outline or 2.5)
	end
	return l
end

-- soft white shine across the upper half
function Kit.gloss(parent, radius)
	local g = make("Frame", { Size = UDim2.new(1, -10, 0.42, 0), Position = UDim2.fromOffset(5, 4), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = (parent.ZIndex or 1) + 1 }, parent)
	make("UICorner", { CornerRadius = radius or UDim.new(0, 10) }, g)
	make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 0.7) }, g)
	return g
end

function Kit.button(parent, text, size, color, onClick)
	local b = make("TextButton", { Size = size, BackgroundColor3 = Color3.new(1, 1, 1), Text = text, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.FredokaOne, TextSize = size.Y.Offset > 44 and 28 or 18, AutoButtonColor = false }, parent)
	make("UICorner", { CornerRadius = UDim.new(0, size.Y.Offset > 44 and 14 or 10) }, b)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.28), color, color:Lerp(Color3.new(0, 0, 0), 0.25)) }, b)
	Kit.stroke(b, 3.5)
	Kit.outline(b, 2.5)
	Kit.gloss(b)
	local s = make("UIScale", { Scale = 1 }, b)
	b.MouseEnter:Connect(function()
		TweenService:Create(s, TweenInfo.new(0.12), { Scale = 1.04 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(s, TweenInfo.new(0.12), { Scale = 1 }):Play()
	end)
	b.MouseButton1Down:Connect(function()
		TweenService:Create(s, TweenInfo.new(0.06), { Scale = 0.95 }):Play()
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(s, TweenInfo.new(0.1), { Scale = 1.04 }):Play()
	end)
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b
end

-- art tile: image if uploaded (Icons module), otherwise emoji on a glowing rarity plate
function Kit.tile(parent, iconKey, emoji, tier, size, count)
	local ok, Icons = pcall(function()
		return require(game:GetService("ReplicatedStorage").Shared.Icons)
	end)
	local id = ok and Icons.get(iconKey) or nil
	tier = tier or 1
	local col = Kit.tierColor[tier]
	local f = make("Frame", { Size = size or UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, parent)
	make("UICorner", { CornerRadius = UDim.new(0.2, 0) }, f)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(col:Lerp(Color3.new(1, 1, 1), 0.2), Kit.tierDark[tier]) }, f)
	Kit.stroke(f, 3)
	local glow = make("Frame", { Size = UDim2.fromScale(0.78, 0.78), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.72, BorderSizePixel = 0 }, f)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, glow)
	make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }) }, glow)
	if id then
		make("ImageLabel", { Size = UDim2.fromScale(0.86, 0.86), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Image = id, ScaleType = Enum.ScaleType.Fit, ZIndex = 3 }, f)
	else
		local t = make("TextLabel", { Size = UDim2.fromScale(0.74, 0.74), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Text = emoji or "?", TextScaled = true, Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1, 1, 1), ZIndex = 3 }, f)
		make("UIStroke", { Color = Kit.INK, Thickness = 1.5, Transparency = 0.6 }, t)
	end
	Kit.gloss(f, UDim.new(0.2, 0))
	if count then
		local c = Kit.text(f, { Size = UDim2.fromScale(0.5, 0.26), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -2), Text = count, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 5 })
		c.TextColor3 = Color3.new(1, 1, 1)
	end
	return f
end

-- Full window: dark body, overhanging colored header with outlined title and icon badge, red close bubble.
-- opts: size (Vector2), title, headA/headB (header gradient colors), icon, emoji, tier, onClose
function Kit.panel(parent, opts)
	local frame = make("Frame", { Size = UDim2.fromOffset(opts.size.X, opts.size.Y), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false }, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 18) }, frame)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(opts.bodyA or C(44, 52, 128), opts.bodyB or C(22, 20, 62)) }, frame)
	Kit.stroke(frame, 5)
	local inner = make("Frame", { Size = UDim2.new(1, -12, 1, -12), Position = UDim2.fromOffset(6, 6), BackgroundTransparency = 1 }, frame)
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, inner)
	make("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.82, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, inner)
	local head = make("Frame", { Size = UDim2.new(1, 14, 0, 66), Position = UDim2.fromOffset(-7, -18), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 4 }, frame)
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, head)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new((opts.headA or C(255, 90, 90)):Lerp(Color3.new(1, 1, 1), 0.25), opts.headA or C(255, 90, 90), opts.headB or C(190, 30, 60)) }, head)
	Kit.stroke(head, 5)
	Kit.gloss(head, UDim.new(0, 12)).ZIndex = 5
	local badgeW = (opts.emoji or opts.icon) and 84 or 0
	local title = Kit.text(head, { Size = UDim2.new(1, -badgeW - 80, 1, -10), Position = UDim2.fromOffset(badgeW + 18, 4), Text = opts.title or "", TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, Outline = 3.5, ZIndex = 6 })
	make("UITextSizeConstraint", { MaxTextSize = 34, MinTextSize = 16 }, title)
	if badgeW > 0 then
		local holder = make("Frame", { Size = UDim2.fromOffset(78, 78), Position = UDim2.fromOffset(2, -10), BackgroundTransparency = 1, Rotation = -8, ZIndex = 7 }, head)
		local t = Kit.tile(holder, opts.icon, opts.emoji, opts.tier or 3)
		for _, d in t:GetDescendants() do
			if d:IsA("GuiObject") then
				d.ZIndex = 8
			end
		end
	end
	local close = Kit.button(head, "X", UDim2.fromOffset(44, 44), C(235, 60, 60), function()
		frame.Visible = false
		if opts.onClose then
			opts.onClose()
		end
	end)
	close.Position = UDim2.new(1, -56, 0.5, -22)
	close.ZIndex = 7
	local content = make("Frame", { Size = UDim2.new(1, -32, 1, -84), Position = UDim2.fromOffset(16, 70), BackgroundTransparency = 1 }, frame)
	return frame, content, title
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
		TweenService:Create(blur, TweenInfo.new(0.2), { Size = 14 }):Play()
	elseif blur then
		local b = blur
		TweenService:Create(b, TweenInfo.new(0.2), { Size = 0 }):Play()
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
