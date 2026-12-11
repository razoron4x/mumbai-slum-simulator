-- Dealer signboards. The server places a board tagged "DealerSign" with the prize list on it; this
-- draws the board with the same chunky UI kit and item art as the windows.
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Tiers = require(ReplicatedStorage.Shared.Tiers)
local Kit = require(script.Parent.Kit)

local make = Kit.make
local C = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local Signs = {}

local LOOK = {
	guru = { "FIGHTING STYLES", "orange", "style:kalari" }, arms = { "GADGETS AND GEAR", "blue", "item:pani_puri_blaster" },
	weapons = { "WEAPONS", "red", "item:kukri" }, fashion = { "RARE FASHION", "pink", "fashion:royal_turban" },
	ability = { "SPECIAL POWERS", "purple", "ability:fireball" },
}

local function build(board)
	if board:FindFirstChild("Sign") then
		return
	end
	local ok, prizes = pcall(function()
		return HttpService:JSONDecode(board:GetAttribute("Prizes") or "[]")
	end)
	if not ok then
		return
	end
	local look = LOOK[board:GetAttribute("Kind")] or LOOK.guru
	local W, H = 900, 504
	local g = make("SurfaceGui", { Name = "Sign", Face = Enum.NormalId.Back, CanvasSize = Vector2.new(W, H), SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, LightInfluence = 0, Brightness = 1.6, ResetOnSpawn = false }, board)
	local body = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, g)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(44, 48, 124), C(16, 14, 46)) }, body)
	Kit.dots(body, 0.94)
	local frame = make("Frame", { Size = UDim2.new(1, -16, 1, -16), Position = UDim2.fromOffset(8, 8), BackgroundTransparency = 1 }, body)
	Kit.stroke(frame, 14)
	local head = make("Frame", { Size = UDim2.new(1, 0, 0, 112), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2 }, body)
	Kit.fill(head, look[2])
	Kit.dots(head, 0.86).ZIndex = 2
	Kit.gloss(head, 0).ZIndex = 3
	make("Frame", { Size = UDim2.new(1, 0, 0, 10), Position = UDim2.new(0, 0, 1, -4), BackgroundColor3 = Kit.INK, BorderSizePixel = 0, ZIndex = 4 }, head)
	Kit.art(head, look[3], "", { Size = UDim2.fromOffset(150, 150), Position = UDim2.fromOffset(14, -16), Rotation = -8, ZIndex = 6 })
	Kit.text(head, { Size = UDim2.new(1, -200, 1, -16), Position = UDim2.fromOffset(180, 4), Text = look[1], TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, Outline = 7, ZIndex = 5 })

	local n = math.min(#prizes, 8)
	local cols = n <= 4 and n or math.ceil(n / 2)
	local rows = n <= 4 and 1 or 2
	local cellW = math.min(190, math.floor((W - 60) / cols) - 12)
	local cellH = rows == 1 and 330 or 170
	local grid = make("Frame", { Size = UDim2.new(1, -40, 1, -146), Position = UDim2.fromOffset(20, 132), BackgroundTransparency = 1 }, body)
	make("UIGridLayout", { CellSize = UDim2.fromOffset(cellW, cellH), CellPadding = UDim2.fromOffset(12, 12), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i = 1, n do
		local p = prizes[i]
		local tier = Tiers.clamp(p.tier)
		local cell = make("Frame", { BackgroundColor3 = WHITE, LayoutOrder = i }, grid)
		Kit.corner(cell, 14)
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Tiers.main[tier]:Lerp(Tiers.dark[tier], 0.4), Tiers.deep[tier]) }, cell)
		Kit.stroke(cell, 6)
		local artSize = math.min(cellW - 16, cellH - 54)
		Kit.art(cell, p.icon, p.emoji, { Size = UDim2.fromOffset(artSize, artSize), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), ZIndex = 2 })
		Kit.text(cell, { Size = UDim2.new(1, -8, 0, 48), Position = UDim2.new(0, 4, 1, -52), Text = p.pct .. "%", TextScaled = true, Outline = 5, ZIndex = 3, TextColor3 = tier >= 3 and Tiers.hot[tier] or WHITE })
	end
end

for _, b in CollectionService:GetTagged("DealerSign") do
	task.spawn(build, b)
end
CollectionService:GetInstanceAddedSignal("DealerSign"):Connect(function(b)
	task.defer(build, b)
end)

return Signs
