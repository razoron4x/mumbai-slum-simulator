-- Dealer window: the chase prize on show at the left, every prize as a rarity card with its odds at
-- the right, and one big SPIN button. The spin itself plays in the world (SpinShow).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Assets = require(ReplicatedStorage.Shared.Assets)
local R = require(ReplicatedStorage.Shared.Remotes)
local Tiers = require(ReplicatedStorage.Shared.Tiers)
local Kit = require(script.Parent.Kit)
local SpinShow = require(script.Parent.SpinShow)
local UI = require(script.Parent.UI)

local lp = Players.LocalPlayer
local C = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local make = Kit.make
local SpinUI = {}

-- header colour, badge art and short name per dealer
local LOOK = {
	guru = { color = "orange", icon = "style:kalari", emoji = "🥋", name = "GURU JI", sub = "Fighting styles" },
	arms = { color = "blue", icon = "item:pani_puri_blaster", emoji = "🎯", name = "ARMS DEALER", sub = "Gadgets and gear" },
	weapons = { color = "red", icon = "item:kukri", emoji = "🗡️", name = "WEAPON WALLA", sub = "Blades and sticks" },
	fashion = { color = "pink", icon = "fashion:royal_turban", emoji = "💎", name = "BAZAAR BOUTIQUE", sub = "Outfits you cannot buy" },
	ability = { color = "purple", icon = "ability:fireball", emoji = "⚡", name = "SWAMI OF POWERS", sub = "Special abilities" },
	curry = { color = "yellow", icon = "item:paneer_curry", emoji = "🍛", name = "CURRY WALLA", sub = "Lucky dip curries" },
}

local gui = make("ScreenGui", { Name = "SpinWindow", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6 }, lp:WaitForChild("PlayerGui"))
local scaleObj = make("UIScale", { Scale = 1 }, gui)
local function fit()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scaleObj.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 760), 0.55, 1.1)
end
fit()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end

local win, content, titleLabel = Kit.window(gui, { size = Vector2.new(820, 600), title = "", color = "orange", icon = "style:kalari", emoji = "🥋" })
win:GetPropertyChangedSignal("Visible"):Connect(function()
	Kit.blur(win.Visible)
end)
local head = win.Head
local subLabel = Kit.text(head, { Size = UDim2.fromOffset(300, 20), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -64, 1, -8), Text = "", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C(255, 244, 200), Outline = 2, ZIndex = 6 })

-- ===== left: the chase prize
local left = make("Frame", { Size = UDim2.new(0, 290, 1, -96), BackgroundColor3 = WHITE, BorderSizePixel = 0, ClipsDescendants = true }, content)
Kit.corner(left, 10)
local leftFill = make("UIGradient", { Rotation = 90 }, left)
Kit.stroke(left, 3.5)
local sun = make("ImageLabel", { Size = UDim2.fromOffset(520, 520), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 150), BackgroundTransparency = 1, Image = Assets.get("sunburst"), ImageTransparency = 0.6 }, left)
local sunGlow = make("ImageLabel", { Size = UDim2.fromOffset(330, 330), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 150), BackgroundTransparency = 1, Image = Assets.get("glow_soft"), ImageTransparency = 0.1 }, left)
local chaseHolder = make("Frame", { Size = UDim2.fromOffset(210, 210), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 150), BackgroundTransparency = 1, ZIndex = 3 }, left)
TweenService:Create(chaseHolder, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.new(0.5, 0, 0, 138), Rotation = 4 }):Play()
local chaseTag = make("Frame", { Size = UDim2.fromOffset(150, 30), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Rotation = -3, BackgroundColor3 = WHITE, ZIndex = 5 }, left)
Kit.corner(chaseTag, 8)
Kit.stroke(chaseTag, 3)
local chaseTagText = Kit.text(chaseTag, { Size = UDim2.fromScale(1, 1), Text = "RAREST PRIZE", TextSize = 17, Outline = 2.5, ZIndex = 6 })
local chaseName = Kit.text(left, { Size = UDim2.new(1, -16, 0, 52), Position = UDim2.new(0, 8, 1, -96), Text = "", TextScaled = true, TextWrapped = true, Outline = 3.5, ZIndex = 5 })
make("UITextSizeConstraint", { MaxTextSize = 28, MinTextSize = 14 }, chaseName)
local chasePct = Kit.text(left, { Size = UDim2.new(1, -16, 0, 34), Position = UDim2.new(0, 8, 1, -42), Text = "", TextSize = 28, Outline = 3.5, ZIndex = 5 })
RunService.RenderStepped:Connect(function(dt)
	if win.Visible then
		sun.Rotation += dt * 14
	end
end)

-- ===== right: every prize with its odds
local list = make("ScrollingFrame", {
	Size = UDim2.new(1, -302, 1, -96), Position = UDim2.fromOffset(302, 0), BackgroundColor3 = C(8, 6, 24), BackgroundTransparency = 0.35, BorderSizePixel = 0,
	ScrollBarThickness = 8, ScrollBarImageColor3 = C(255, 255, 255), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, content)
Kit.corner(list, 10)
Kit.stroke(list, 3.5)
make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 14) }, list)
make("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, list)

-- ===== bottom: wallet, note, buttons
local bottom = make("Frame", { Size = UDim2.new(1, 0, 0, 86), Position = UDim2.new(0, 0, 1, -86), BackgroundTransparency = 1 }, content)
local wallet = make("Frame", { Size = UDim2.fromOffset(290, 86), BackgroundTransparency = 1 }, bottom)
local _, ticketText = Kit.chip(wallet, "item:bazaar_ticket", "🎟️", "0", UDim2.fromOffset(136, 36))
local rupeeChip, rupeeText = Kit.chip(wallet, "item:gold_coin", "₹", "0", UDim2.fromOffset(136, 36))
rupeeChip.Position = UDim2.fromOffset(152, 0)
ticketText.Parent.Position = UDim2.fromOffset(6, 0)
local note = make("TextLabel", { Size = UDim2.fromOffset(290, 44), Position = UDim2.fromOffset(0, 42), BackgroundTransparency = 1, Text = "", TextSize = 12, TextColor3 = C(190, 196, 232), TextWrapped = true, Font = Kit.BODY, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, wallet)
local actions = make("Frame", { Size = UDim2.new(1, -302, 1, 0), Position = UDim2.fromOffset(302, 0), BackgroundTransparency = 1 }, bottom)

local current, busy, token, lastMethod = nil, false, 0, nil
local show

local function fire(method)
	if not current or busy then
		return
	end
	busy = true
	token += 1
	local my = token
	lastMethod = method
	R.Spin:FireServer(current.id, method)
	task.delay(2.5, function() -- no result came back (could not afford it, etc.)
		if token == my and busy then
			busy = false
		end
	end)
end

local METHOD = {
	tickets = function()
		return "SPIN", "green"
	end,
	rupees = function(m)
		return Kit.clean(m.label), "yellow"
	end,
	goods = function()
		return "GIVE A RARE ITEM", "purple"
	end,
	glove = function(m)
		local left = string.match(m.label, "%((%d+) left")
		return "GLOVE ROLL" .. (left and (" (" .. left .. ")") or ""), "orange"
	end,
	free = function(m)
		local ready = string.find(m.label, "FREE") ~= nil
		return ready and "FREE SPIN!" or Kit.clean(m.label), ready and "teal" or "grey"
	end,
}

show = function(data)
	current = data
	local look = LOOK[data.kind] or LOOK.guru
	titleLabel.Text = look.name
	subLabel.Text = look.sub
	Kit.fill(head, look.color)
	local badge = head:FindFirstChild("Badge")
	if badge then
		badge:Destroy()
	end
	local nb = Kit.art(head, look.icon, look.emoji, { Name = "Badge", Size = UDim2.fromOffset(92, 92), Position = UDim2.fromOffset(-10, -26), Rotation = -8, ZIndex = 8 })
	TweenService:Create(nb, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 4, Position = UDim2.fromOffset(-10, -32) }):Play()

	ticketText.Text = tostring(data.currency == "tickets" and data.have or (UI.state.items and UI.state.items.bazaar_ticket or 0))
	rupeeText.Text = tostring(UI.state.rupees or 0)
	note.Text = Kit.clean(data.note or "") .. (data.stock and ("  In stock: " .. data.stock) or "")

	for _, c in list:GetChildren() do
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
		local tier = Tiers.clamp(o.tier)
		local card = Kit.card(list, tier, UDim2.new(1, 0, 0, 62))
		card.LayoutOrder = i
		local tile = Kit.tile(card, o.icon, o.emoji, tier, UDim2.fromOffset(52, 52))
		tile.Position = UDim2.fromOffset(6, 5)
		tile.ZIndex = 2
		local nm = Kit.text(card, { Size = UDim2.new(1, -190, 0, 28), Position = UDim2.fromOffset(68, 5), Text = Kit.clean(o.label), TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left, Outline = 2.5, ZIndex = 3 })
		nm.TextTruncate = Enum.TextTruncate.AtEnd
		Kit.text(card, { Size = UDim2.new(1, -190, 0, 20), Position = UDim2.fromOffset(68, 33), Text = Tiers.names[tier], TextSize = 15, TextColor3 = Tiers.hot[tier], TextXAlignment = Enum.TextXAlignment.Left, Outline = 2, ZIndex = 3 })
		Kit.text(card, { Size = UDim2.fromOffset(112, 40), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Text = o.pct .. "%", TextSize = 28, TextXAlignment = Enum.TextXAlignment.Right, Outline = 3, ZIndex = 3 })
	end

	-- chase prize = the rarest thing this dealer has
	local chase = odds[1]
	for _, c in chaseHolder:GetChildren() do
		c:Destroy()
	end
	if chase then
		local tier = Tiers.clamp(chase.tier)
		leftFill.Color = ColorSequence.new(Tiers.dark[tier], Tiers.deep[tier])
		sun.ImageColor3 = Tiers.main[tier]
		sunGlow.ImageColor3 = Tiers.main[tier]
		Kit.art(chaseHolder, chase.icon, chase.emoji, { ZIndex = 4 })
		Kit.fill(chaseTag, { Tiers.hot[tier], Tiers.main[tier], Tiers.dark[tier] })
		chaseTagText.Text = Tiers.words[tier]
		chaseName.Text = Kit.clean(chase.label)
		chasePct.Text = chase.pct .. "% chance"
		chasePct.TextColor3 = Tiers.hot[tier]
	end

	for _, c in actions:GetChildren() do
		c:Destroy()
	end
	local methods = data.methods or { { id = nil, label = "SPIN" } }
	local main = methods[1]
	local mainText, mainColor = "SPIN", "green"
	if main.id and METHOD[main.id] then
		mainText, mainColor = METHOD[main.id](main)
	end
	if data.currency == "rupees" then
		mainText = "ROLL  ₹" .. data.cost
	end
	local extra = #methods - 1
	local big = Kit.button(actions, mainText, UDim2.new(1, 0, 0, extra > 0 and 50 or 78), mainColor, function()
		fire(main.id)
	end)
	big.TextSize = extra > 0 and 30 or 40
	Kit.pulse(big)
	if data.currency == "tickets" and main.id == "tickets" then
		Kit.art(big, "item:bazaar_ticket", "🎟️", { Size = UDim2.fromOffset(46, 46), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, 52, 0.5, -3), Rotation = 12, ZIndex = 3 })
		Kit.text(big, { Size = UDim2.fromOffset(40, 30), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, 96, 0.5, -3), Text = "x" .. data.cost, TextSize = 24, ZIndex = 3 })
	end
	if extra > 0 then
		local row = make("Frame", { Size = UDim2.new(1, 0, 0, 32), Position = UDim2.fromOffset(0, 55), BackgroundTransparency = 1 }, actions)
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), HorizontalFlex = Enum.UIFlexAlignment.Fill }, row)
		for i = 2, #methods do
			local m = methods[i]
			local text, color = Kit.clean(m.label), "blue"
			if METHOD[m.id] then
				text, color = METHOD[m.id](m)
			end
			local b = Kit.button(row, text, UDim2.fromOffset(120, 32), color, function()
				fire(m.id)
			end)
			b.TextSize = 14
		end
	end
	if not win.Visible then
		win.Visible = true
	end
end
SpinUI.show = show

function SpinUI.register(register)
	register(win)
end

R.SpinResult.OnClientEvent:Connect(function(kind, labelText, emoji, symbols, data, strip, _, meta)
	task.spawn(function()
		busy = true
		token += 1
		local my = token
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
		win.Visible = false
		if data then
			current = data
		end
		local info = {
			tier = meta.tier or 1, focus = meta.focus, name = meta.name, kind = kind,
			icon = meta.icon, emoji = emoji, cards = cards, demo = meta.demo, model = meta.model, id = meta.id,
			winner = { emoji = emoji, icon = meta.icon, tier = meta.tier or 1 },
			again = (not meta.demo) and data ~= nil,
		}
		local choice = "done"
		if meta.focus then
			choice = SpinShow.play(info, Kit.clean(labelText))
		else
			UI.notify("You got: " .. Kit.clean(labelText), C(255, 230, 120))
		end
		busy = false
		if choice == "again" and current then
			fire(lastMethod)
			-- if the server turns the spin down, the show closes itself; bring the window back then
			task.delay(3.3, function()
				if token == my + 1 and not win.Visible and not SpinShow.busy() and current then
					busy = false
					show(current)
				end
			end)
		elseif data and not meta.demo then
			show(data)
		end
	end)
end)

return SpinUI
