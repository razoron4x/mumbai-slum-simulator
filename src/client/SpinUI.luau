-- Dealer window (chunky cartoon style): prize grid with art tiles and odds underneath, big pay buttons.
-- The spin itself plays in the world (see SpinFx); this window hides while it runs.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local Kit = require(script.Parent.Kit)
local SpinFx = require(script.Parent.SpinFx)
local UI = require(script.Parent.UI)

local lp = Players.LocalPlayer
local C = Color3.fromRGB
local make = Kit.make
local SpinUI = {}

local TITLE_ICON = { arms = "🎯", guru = "🥋", weapons = "🗡️", fashion = "💎", ability = "⚡", curry = "🍛" }
local HEADS = {
	guru = { C(255, 150, 40), C(200, 70, 20) }, arms = { C(70, 170, 255), C(30, 90, 200) }, weapons = { C(235, 70, 70), C(160, 25, 50) },
	fashion = { C(235, 90, 220), C(150, 40, 170) }, ability = { C(170, 90, 255), C(90, 40, 190) }, curry = { C(255, 190, 40), C(210, 110, 10) },
}
local function plain(s)
	return (tostring(s):gsub("^[^%w₹]+", ""))
end

local gui = make("ScreenGui", { Name = "SpinWindow", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6 }, lp:WaitForChild("PlayerGui"))
local scaleObj = make("UIScale", { Scale = 1 }, gui)
local function fit()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scaleObj.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 760), 0.6, 1)
end
fit()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end

local win, content, titleLabel = Kit.panel(gui, { size = Vector2.new(600, 640), title = "", emoji = "🥋", tier = 4, headA = C(255, 150, 40), headB = C(200, 70, 20), onClose = function() end })
win:GetPropertyChangedSignal("Visible"):Connect(function()
	Kit.blur(win.Visible)
end)

local chip = make("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = C(14, 10, 40) }, content)
make("UICorner", { CornerRadius = UDim.new(0, 12) }, chip)
Kit.stroke(chip, 3)
local chipText = Kit.text(chip, { Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(10, 0), Text = "", TextSize = 20, TextColor3 = C(255, 230, 120), TextXAlignment = Enum.TextXAlignment.Left, Outline = 2 })

local grid = make("ScrollingFrame", { Size = UDim2.new(1, 0, 0, 300), Position = UDim2.fromOffset(0, 50), BackgroundColor3 = C(10, 8, 30), BackgroundTransparency = 0.35, BorderSizePixel = 0, ScrollBarThickness = 8, ScrollBarImageColor3 = C(255, 200, 80), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, content)
make("UICorner", { CornerRadius = UDim.new(0, 12) }, grid)
Kit.stroke(grid, 3)
make("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, grid)
make("UIGridLayout", { CellSize = UDim2.fromOffset(120, 142), CellPadding = UDim2.fromOffset(8, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, grid)

local note = Kit.text(content, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 356), Text = "", TextSize = 13, TextColor3 = C(200, 205, 235), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Font = Enum.Font.GothamBold, Outline = 1.5 })
local actions = make("Frame", { Size = UDim2.new(1, 0, 0, 170), Position = UDim2.new(0, 0, 1, -170), BackgroundTransparency = 1 }, content)
make("UIListLayout", { Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Bottom }, actions)

local current, busy, token = nil, false, 0

local function fire(method)
	if not current or busy then
		return
	end
	busy = true
	token += 1
	local my = token
	R.Spin:FireServer(current.id, method)
	task.delay(2.5, function() -- no result came back (could not afford it, etc.)
		if token == my and busy and win.Visible then
			busy = false
		end
	end)
end

local function show(data)
	current = data
	titleLabel.Text = plain(data.title)
	local hc = HEADS[data.kind] or HEADS.guru
	local head = titleLabel.Parent
	local g = head:FindFirstChildOfClass("UIGradient")
	if g then
		g.Color = ColorSequence.new(hc[1]:Lerp(Color3.new(1, 1, 1), 0.25), hc[1], hc[2])
	end
	local unit = data.currency == "tickets" and (data.cost > 1 and "Tickets" or "Ticket") or "₹"
	chipText.Text = ("Cost: %s %s     You have: %d%s"):format(data.cost, unit, data.have, data.stock and ("     Stock: " .. data.stock) or "")

	for _, c in grid:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local odds = table.clone(data.odds)
	table.sort(odds, function(a, b)
		if (a.tier or 1) ~= (b.tier or 1) then
			return (a.tier or 1) > (b.tier or 1)
		end
		return a.pct < b.pct
	end)
	for i, o in odds do
		local tier = o.tier or 1
		local cell = make("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = i }, grid)
		make("UICorner", { CornerRadius = UDim.new(0, 14) }, cell)
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Kit.tierDark[tier]:Lerp(Color3.new(0, 0, 0), 0.35), Kit.tierDark[tier]:Lerp(Color3.new(0, 0, 0), 0.65)) }, cell)
		Kit.stroke(cell, 3.5, tier >= 3 and Kit.tierColor[tier]:Lerp(Kit.INK, 0.4) or Kit.INK)
		if o.emoji then
			local tile = Kit.tile(cell, o.icon, o.emoji, tier, UDim2.fromOffset(92, 84))
			tile.AnchorPoint = Vector2.new(0.5, 0)
			tile.Position = UDim2.new(0.5, 0, 0, 8)
			if tier >= 4 then
				TweenService:Create(tile, TweenInfo.new(1.1 + (i % 4) * 0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.new(0.5, 0, 0, 3) }):Play()
			end
		end
		local nm = Kit.text(cell, { Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(4, 96), Text = plain(o.label):gsub("^%s+", ""), TextSize = 12, TextScaled = false, TextColor3 = Color3.new(1, 1, 1), Outline = 1.5 })
		nm.TextTruncate = Enum.TextTruncate.AtEnd
		Kit.text(cell, { Size = UDim2.new(1, -8, 0, 22), Position = UDim2.fromOffset(4, 116), Text = o.pct .. "%", TextSize = 18, TextScaled = false, TextColor3 = tier >= 2 and Kit.tierColor[tier] or C(255, 255, 255), Outline = 2.5 })
	end

	note.Text = data.note or ""
	for _, c in actions:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	if data.methods then
		for i, m in data.methods do
			local first = i == 1
			local b = Kit.button(actions, m.label, UDim2.new(1, 0, 0, first and 58 or 38), first and C(70, 200, 90) or C(70, 140, 230), function()
				fire(m.id)
			end)
			b.TextSize = first and 28 or 17
		end
	else
		Kit.button(actions, "SPIN", UDim2.new(1, 0, 0, 62), C(70, 200, 90), function()
			fire(nil)
		end)
	end
	if not win.Visible then
		win.Visible = true
		local sc = win:FindFirstChild("PopScale") or make("UIScale", { Name = "PopScale", Scale = 1 }, win)
		sc.Scale = 0.8
		TweenService:Create(sc, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end
SpinUI.show = show

function SpinUI.register(register)
	register(win)
end

R.SpinResult.OnClientEvent:Connect(function(kind, labelText, emoji, symbols, data, strip, stripAt, meta)
	task.spawn(function()
		busy = true
		meta = meta or {}
		local cards = {}
		if strip then
			for _, c in strip do
				table.insert(cards, { emoji = c.emoji, icon = c.icon, tier = c.tier or 1 })
			end
		else
			for _, s in symbols or {} do
				table.insert(cards, { emoji = s, tier = 1 })
			end
		end
		local wasOpen = win.Visible
		win.Visible = false
		local info = {
			tier = meta.tier or 1, focus = meta.focus, name = meta.name, kind = kind,
			icon = meta.icon, emoji = emoji, cards = cards, demo = meta.demo, model = meta.model, id = meta.id,
			winner = { emoji = emoji, icon = meta.icon, tier = meta.tier or 1 },
		}
		if meta.focus then
			SpinFx.play(info, labelText)
		else
			UI.notify("🎰 You got: " .. labelText, C(255, 230, 120))
		end
		UI.playSound(Config.Sounds.reveal, 0.5)
		busy = false
		if data and wasOpen then
			show(data)
		end
	end)
end)

return SpinUI
