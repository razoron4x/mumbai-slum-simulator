-- Dealer signboards. The server places a board tagged "DealerSign" with the prize list on it; this
-- draws it as a lit bazaar marquee: chasing bulbs round a gold frame, the jackpot prize on a spinning
-- burst, the other prizes on rarity plates with their odds, and a pulsing call to spin.
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Assets = require(ReplicatedStorage.Shared.Assets)
local Tiers = require(ReplicatedStorage.Shared.Tiers)
local Kit = require(script.Parent.Kit)

local make = Kit.make
local C = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local Signs = {}

local LOOK = {
	guru = { "GURU JI", "FIGHTING STYLES", "orange", "style:kalari" },
	arms = { "ARMS DEALER", "GADGETS AND GEAR", "blue", "item:pani_puri_blaster" },
	weapons = { "WEAPON WALLA", "BLADES AND STICKS", "red", "item:kukri" },
	fashion = { "BAZAAR BOUTIQUE", "RARE FASHION", "pink", "fashion:royal_turban" },
	ability = { "SWAMI OF POWERS", "SPECIAL POWERS", "purple", "ability:fireball" },
}
local BULB_ON, BULB_OFF = C(255, 250, 200), C(150, 96, 20)
local W, H, EDGE = 1200, 672, 30
local bulbSets = {} -- every sign's bulbs, flipped together by one loop

local function loop(inst, secs, props, style, reverses)
	TweenService:Create(inst, TweenInfo.new(secs, style or Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, reverses == nil and true or reverses), props):Play()
end

local function bulbs(parent)
	local list = {}
	local function add(x, y)
		local b = make("Frame", { Size = UDim2.fromOffset(18, 18), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), BackgroundColor3 = BULB_ON, BorderSizePixel = 0, ZIndex = 9 }, parent)
		Kit.corner(b, UDim.new(0.5, 0))
		Kit.stroke(b, 3, C(90, 50, 6))
		table.insert(list, b)
	end
	local nx, ny = 24, 13
	for i = 0, nx do
		add(EDGE / 2 + (W - EDGE) * i / nx, EDGE / 2)
	end
	for i = 1, ny - 1 do
		add(W - EDGE / 2, EDGE / 2 + (H - EDGE) * i / ny)
	end
	for i = nx, 0, -1 do
		add(EDGE / 2 + (W - EDGE) * i / nx, H - EDGE / 2)
	end
	for i = ny - 1, 1, -1 do
		add(EDGE / 2, EDGE / 2 + (H - EDGE) * i / ny)
	end
	table.insert(bulbSets, list)
end

local function prizeCell(parent, p, i)
	local tier = Tiers.clamp(p.tier)
	local cell = make("Frame", { BackgroundColor3 = WHITE, LayoutOrder = i }, parent)
	Kit.corner(cell, 16)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Tiers.main[tier]:Lerp(Tiers.dark[tier], 0.3), Tiers.deep[tier]) }, cell)
	Kit.stroke(cell, 6)
	make("ImageLabel", { Size = UDim2.fromScale(1.1, 1.1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), BackgroundTransparency = 1, Image = Assets.get("glow_soft"), ImageColor3 = Tiers.hot[tier], ImageTransparency = 0.35 }, cell)
	local art = Kit.art(cell, p.icon, "", { Size = UDim2.fromOffset(138, 138), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), ZIndex = 2 })
	if art:IsA("TextLabel") then
		art.Text = string.sub(Kit.clean(p.label or "?"), 1, 14)
		art.TextWrapped = true
		Kit.outline(art, 4)
	end
	local strip = make("Frame", { Size = UDim2.new(1, 0, 0, 50), Position = UDim2.new(0, 0, 1, -50), BackgroundColor3 = Kit.INK, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 3 }, cell)
	Kit.corner(strip, 14)
	Kit.text(strip, { Size = UDim2.new(1, -10, 1, -6), Position = UDim2.fromOffset(5, 2), Text = p.pct .. "%", TextScaled = true, Outline = 4, ZIndex = 4, TextColor3 = tier >= 3 and Tiers.hot[tier] or WHITE })
end

local function build(board)
	if board:FindFirstChild("Sign") then
		return
	end
	local ok, prizes = pcall(function()
		return HttpService:JSONDecode(board:GetAttribute("Prizes") or "[]")
	end)
	if not ok or #prizes == 0 then
		return
	end
	local look = LOOK[board:GetAttribute("Kind")] or LOOK.guru
	local g = make("SurfaceGui", {
		Name = "Sign", Face = Enum.NormalId.Back, CanvasSize = Vector2.new(W, H), SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
		LightInfluence = 0, Brightness = 1.5, MaxDistance = 320, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ResetOnSpawn = false,
	}, board)

	-- gold marquee frame with chasing bulbs
	local frame = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, g)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, C(255, 232, 120)), ColorSequenceKeypoint.new(0.5, C(240, 160, 20)), ColorSequenceKeypoint.new(1, C(170, 90, 6)),
	}) }, frame)
	bulbs(frame)

	-- inner board
	local body = make("Frame", { Size = UDim2.new(1, -EDGE * 2, 1, -EDGE * 2), Position = UDim2.fromOffset(EDGE, EDGE), BackgroundColor3 = WHITE, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 2 }, frame)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(52, 44, 140), C(14, 10, 40)) }, body)
	Kit.stroke(body, 7)
	Kit.dots(body, 0.93)
	local rays = make("ImageLabel", { Size = UDim2.fromOffset(1500, 1500), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 230, 0, 370), BackgroundTransparency = 1, Image = Assets.get("sunburst"), ImageColor3 = Kit.shade(look[3])[2], ImageTransparency = 0.82 }, body)
	loop(rays, 40, { Rotation = 360 }, Enum.EasingStyle.Linear, false)

	-- header: dealer name on a glossy band, what they deal underneath
	local head = make("Frame", { Size = UDim2.new(1, 0, 0, 128), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3 }, body)
	Kit.fill(head, look[3])
	Kit.dots(head, 0.86)
	Kit.gloss(head, 0)
	make("Frame", { Size = UDim2.new(1, 0, 0, 8), Position = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Kit.INK, BorderSizePixel = 0, ZIndex = 4 }, head)
	local badge = Kit.art(head, look[4], "", { Size = UDim2.fromOffset(170, 170), Position = UDim2.fromOffset(12, -22), Rotation = -10, ZIndex = 6 })
	loop(badge, 1.7, { Rotation = 6, Position = UDim2.fromOffset(12, -12) })
	Kit.text(head, { Size = UDim2.new(1, -420, 0, 92), Position = UDim2.fromOffset(196, 2), Text = look[1], TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, Outline = 8, ZIndex = 5 })
	local tag = make("Frame", { Size = UDim2.fromOffset(330, 44), Position = UDim2.fromOffset(196, 92), BackgroundColor3 = WHITE, BorderSizePixel = 0, Rotation = -1.5, ZIndex = 6 }, head)
	Kit.corner(tag, 10)
	Kit.fill(tag, "yellow", true)
	Kit.stroke(tag, 5)
	Kit.text(tag, { Size = UDim2.new(1, -16, 1, -10), Position = UDim2.fromOffset(8, 2), Text = look[2], TextScaled = true, Outline = 4, ZIndex = 7 })
	-- spin call, top right
	local call = make("Frame", { Size = UDim2.fromOffset(250, 84), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -150, 0, 62), BackgroundColor3 = WHITE, BorderSizePixel = 0, Rotation = 3, ZIndex = 6 }, head)
	Kit.corner(call, 16)
	Kit.fill(call, "green", true)
	Kit.stroke(call, 6)
	Kit.gloss(call, 12)
	Kit.text(call, { Size = UDim2.new(1, -16, 1, -18), Position = UDim2.fromOffset(8, 2), Text = "SPIN HERE!", TextScaled = true, Outline = 5, ZIndex = 8 })
	loop(make("UIScale", { Scale = 1 }, call), 0.55, { Scale = 1.1 })

	-- jackpot: the rarest prize, big, on its own spinning burst
	local top = prizes[1]
	local tier = Tiers.clamp(top.tier)
	local stage = make("Frame", { Size = UDim2.fromOffset(410, 440), Position = UDim2.fromOffset(18, 150), BackgroundTransparency = 1, ZIndex = 3 }, body)
	local burst = make("ImageLabel", { Size = UDim2.fromOffset(470, 470), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), BackgroundTransparency = 1, Image = Assets.get("sunburst"), ImageColor3 = Tiers.main[tier], ImageTransparency = 0.15 }, stage)
	loop(burst, 14, { Rotation = 360 }, Enum.EasingStyle.Linear, false)
	make("ImageLabel", { Size = UDim2.fromOffset(400, 400), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), BackgroundTransparency = 1, Image = Assets.get("glow_soft"), ImageColor3 = Tiers.hot[tier], ImageTransparency = 0.1 }, stage)
	local hero = Kit.art(stage, top.icon, "", { Size = UDim2.fromOffset(290, 290), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.43), Rotation = -6, ZIndex = 3 })
	if hero:IsA("TextLabel") then
		hero.Text = Kit.clean(top.label or "?")
		hero.TextWrapped = true
		Kit.outline(hero, 6)
	end
	loop(hero, 1.3, { Position = UDim2.fromScale(0.5, 0.39), Rotation = 6 })
	for i = 1, 5 do
		local star = make("ImageLabel", { Size = UDim2.fromOffset(0, 0), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.12 + 0.19 * i, i % 2 == 0 and 0.16 or 0.7), BackgroundTransparency = 1, Image = Assets.get("star4"), ImageColor3 = WHITE, ZIndex = 4 }, stage)
		task.delay(i * 0.27, function()
			loop(star, 0.5 + i * 0.08, { Size = UDim2.fromOffset(64, 64), Rotation = 90 })
		end)
	end
	local jack = make("Frame", { Size = UDim2.fromOffset(190, 50), Position = UDim2.fromOffset(4, 8), BackgroundColor3 = WHITE, BorderSizePixel = 0, Rotation = -9, ZIndex = 5 }, stage)
	Kit.corner(jack, 10)
	Kit.fill(jack, "red", true)
	Kit.stroke(jack, 5)
	Kit.text(jack, { Size = UDim2.new(1, -12, 1, -12), Position = UDim2.fromOffset(6, 2), Text = "JACKPOT", TextScaled = true, Outline = 4, ZIndex = 6 })
	local ribbon = make("Frame", { Size = UDim2.fromOffset(390, 66), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), BackgroundColor3 = WHITE, BorderSizePixel = 0, Rotation = -2, ZIndex = 5 }, stage)
	Kit.corner(ribbon, 12)
	Kit.fill(ribbon, { Tiers.hot[tier], Tiers.main[tier], Tiers.dark[tier] }, true)
	Kit.stroke(ribbon, 6)
	Kit.text(ribbon, { Size = UDim2.new(1, -20, 1, -16), Position = UDim2.fromOffset(10, 2), Text = Tiers.words[tier] .. "  " .. top.pct .. "%", TextScaled = true, Outline = 5, ZIndex = 6 })

	-- the rest of the prizes
	local n = math.min(#prizes - 1, 6)
	local grid = make("Frame", { Size = UDim2.fromOffset(680, 440), Position = UDim2.fromOffset(440, 150), BackgroundTransparency = 1, ZIndex = 3 }, body)
	make("UIGridLayout", { CellSize = UDim2.fromOffset(n <= 4 and 300 or 204, 204), CellPadding = UDim2.fromOffset(18, 18), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i = 1, n do
		prizeCell(grid, prizes[i + 1], i)
	end

	-- a slow shine that sweeps the whole board
	local shine = make("Frame", { Size = UDim2.fromOffset(120, 1100), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, -200, 0.5, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.82, BorderSizePixel = 0, Rotation = 24, ZIndex = 8 }, body)
	TweenService:Create(shine, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, false, 3.2), { Position = UDim2.new(1, 200, 0.5, 0) }):Play()
end

for _, b in CollectionService:GetTagged("DealerSign") do
	task.spawn(build, b)
end
CollectionService:GetInstanceAddedSignal("DealerSign"):Connect(function(b)
	task.defer(build, b)
end)

-- chase lights: every other bulb lit, swapping
task.spawn(function()
	local phase = 0
	while true do
		task.wait(0.4)
		phase = 1 - phase
		for _, list in bulbSets do
			for i, b in list do
				b.BackgroundColor3 = (i + phase) % 2 == 0 and BULB_ON or BULB_OFF
			end
		end
	end
end)

return Signs
