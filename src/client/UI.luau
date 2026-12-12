-- The always-on HUD (rupees, objective, toasts, action buttons), the stash and trade windows and the
-- loot reveal. Everything is built from Kit so it matches the dealer and dialogue windows.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local Assets = require(ReplicatedStorage.Shared.Assets)
local Kit = require(script.Parent.Kit)
local Prefs = require(script.Parent.Prefs)
local Toasts = require(script.Parent.Toasts)

local lp = Players.LocalPlayer
local UI = {}
UI.state = { rupees = 0, items = {}, tier = 1 }
local C = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local make = Kit.make

local gui = Instance.new("ScreenGui")
gui.Name = "HustleUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = lp:WaitForChild("PlayerGui")

-- master SFX volume (0..1). Default is quiet; the Sound button cycles it.
UI.sfxVolume = 0.45
local function playSound(id, volume)
	if not id or id == "" or UI.sfxVolume <= 0 then
		return
	end
	local s = make("Sound", { SoundId = id, Volume = (volume or 0.8) * UI.sfxVolume }, gui)
	s:Play()
	Debris:AddItem(s, 6)
end
UI.playSound = playSound

local function commas(n)
	local s = tostring(math.floor(n))
	local out = s
	repeat
		local k
		out, k = string.gsub(out, "^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return out
end
UI.commas = commas

function UI.itemTier(def)
	local rar = def and Config.Rarities[def.rarity]
	return rar and rar.order or 1
end

-- only one big window open at a time, shared by every module
local windows = {}
function UI.register(frame)
	table.insert(windows, frame)
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if frame.Visible then
			for _, other in windows do
				if other ~= frame and other.Visible then
					other.Visible = false
				end
			end
		end
	end)
end

-- ===== scale for small screens =====
local scaleObj = make("UIScale", { Scale = 1 }, gui)
local function fitScale()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scaleObj.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.62, 1)
end
fitScale()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitScale)
end
UI.fitScale = fitScale

-- ===== rupee counter and rank ribbon (top left) =====
local wallet = make("Frame", { Name = "Wallet", Size = UDim2.fromOffset(206, 44), Position = UDim2.fromOffset(232, 8), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, gui)
Kit.corner(wallet, UDim.new(0.5, 0))
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(44, 48, 112), C(18, 16, 48)) }, wallet)
Kit.stroke(wallet, 3.5)
local walletIcon = Kit.art(wallet, "item:rupees", "₹", { Size = UDim2.fromOffset(66, 66), Position = UDim2.fromOffset(-28, -12), ZIndex = 4 })
local walletScale = make("UIScale", { Scale = 1 }, walletIcon)
local rupeeLabel = Kit.text(wallet, { Size = UDim2.new(1, -52, 1, -6), Position = UDim2.fromOffset(42, 2), Text = "₹0", TextColor3 = C(140, 255, 130), TextXAlignment = Enum.TextXAlignment.Left, Outline = 3, ZIndex = 3 })
Kit.fit(rupeeLabel, 30, 14)
local rank = make("Frame", { Name = "Rank", Size = UDim2.fromOffset(176, 22), Position = UDim2.fromOffset(50, 62), BackgroundColor3 = WHITE, BorderSizePixel = 0, Rotation = -1.5 }, gui)
Kit.corner(rank, 6)
Kit.fill(rank, "yellow", true)
Kit.stroke(rank, 3)
local titleLabel = Kit.text(rank, { Size = UDim2.new(1, -10, 1, -3), Position = UDim2.fromOffset(5, 0), Text = "", Outline = 2, ZIndex = 2 })
Kit.fit(titleLabel, 15, 9)

local shown, target = 0, 0
RunService.Heartbeat:Connect(function(dt)
	if shown ~= target then
		local step = math.max(1, math.abs(target - shown) * math.min(1, dt * 9))
		shown = target > shown and math.min(target, shown + step) or math.max(target, shown - step)
		rupeeLabel.Text = "₹" .. commas(shown)
	end
end)

-- ===== objective banner (top centre) =====
local objFrame = make("Frame", { Name = "Objective", Size = UDim2.fromOffset(460, 42), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 44), BackgroundColor3 = WHITE, BorderSizePixel = 0, Visible = false }, gui)
Kit.corner(objFrame, 12)
Kit.fill(objFrame, "orange", true)
Kit.stroke(objFrame, 3.5)
Kit.dots(objFrame, 0.9, 12)
Kit.gloss(objFrame, 9)
Kit.art(objFrame, "ui:quest", "!", { Size = UDim2.fromOffset(62, 62), Position = UDim2.fromOffset(-22, -14), Rotation = -10, ZIndex = 5 })
local objLabel = Kit.text(objFrame, { Size = UDim2.new(1, -96, 1, -10), Position = UDim2.fromOffset(46, 2), Text = "", Outline = 2.5, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, ZIndex = 4 })
Kit.fit(objLabel, 19, 10)
local objScale = make("UIScale", { Scale = 1 }, objFrame)

-- the banner can be tucked away to a small tab on the left edge; it stays tucked until a NEW mission starts
-- (progress updates like "(1/3)" do not count as new). Tap the tab to bring the banner back.
local objHidden, objKey = false, nil
local objTab = make("TextButton", { Name = "ObjectiveTab", Size = UDim2.fromOffset(34, 48), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -4, 0.3, 0), BackgroundColor3 = WHITE, Text = "", AutoButtonColor = false, Visible = false }, gui)
Kit.corner(objTab, 10)
Kit.fill(objTab, "orange", true)
Kit.stroke(objTab, 3)
Kit.text(objTab, { Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(6, 2), Text = "!", Outline = 2, TextSize = 28, ZIndex = 3 })
local objClose = Kit.button(objFrame, "X", UDim2.fromOffset(26, 26), "dark")
objClose.AnchorPoint = Vector2.new(1, 0.5)
objClose.Position = UDim2.new(1, -8, 0.5, 0)
objClose.TextSize = 14
objClose.ZIndex = 6
UI.objectiveShown = false

local function setObjHidden(hide)
	objHidden = hide
	if hide then
		Kit.tween(objScale, 0.2, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.delay(0.22, function()
			if objHidden then
				objFrame.Visible = false
			end
		end)
		objTab.Visible = true
		objTab.Position = UDim2.new(0, -40, 0.3, 0)
		Kit.tween(objTab, 0.25, { Position = UDim2.new(0, -4, 0.3, 0) }, Enum.EasingStyle.Back)
	else
		objFrame.Visible = true
		objScale.Scale = 0.8
		Kit.tween(objScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
		objTab.Visible = false
	end
	UI.objectiveShown = not hide
end
objClose.Activated:Connect(function()
	setObjHidden(true)
end)
objTab.Activated:Connect(function()
	setObjHidden(false)
end)
function UI.dismissObjective(hide)
	setObjHidden(hide ~= false)
end

function UI.setObjective(msg)
	local text = Kit.clean(msg)
	local key = string.gsub(text, "%s*%(%d+/%d+%)%s*$", "")
	objLabel.Text = text
	if objHidden and key == objKey then
		return -- same mission, just a progress update: stay tucked away
	end
	objKey = key
	objHidden = false
	objTab.Visible = false
	objFrame.Visible = true
	UI.objectiveShown = true
	objScale.Scale = 0.8
	Kit.tween(objScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- ===== toasts =====
local toastHolder = make("Frame", { Size = UDim2.fromOffset(560, 190), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -176), BackgroundTransparency = 1 }, gui)
make("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 7), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, toastHolder)
local toastOrder = 0

function UI.notify(msg, color)
	toastOrder += 1
	local pill = make("Frame", { LayoutOrder = toastOrder, Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = WHITE, BorderSizePixel = 0 }, toastHolder)
	Kit.corner(pill, UDim.new(0.5, 0))
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(50, 54, 124), C(20, 18, 54)) }, pill)
	Kit.stroke(pill, 3)
	make("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, pill)
	Kit.text(pill, { Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, Text = Kit.clean(msg), TextSize = 19, TextColor3 = color or WHITE, Outline = 2.5 })
	local s = make("UIScale", { Scale = 0.5 }, pill)
	Kit.tween(s, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(3.6, function()
		Kit.tween(s, 0.18, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		Debris:AddItem(pill, 0.2)
	end)
end

-- ===== actions. Menu buttons (stash, trade, vault, sound, shutter) sit bottom right. Things you use in
-- play live on a numbered hotbar: 1 ability, 2 phone, then your throwables and the food you carry.
-- Moves that only need a key (strike, block, sprint, meditate) get on-screen buttons on touch devices only.
local ICONS = {
	{ "sound", "ui:sound" }, { "stash", "ui:stash" }, { "trade", "ui:trade" }, { "chappal", "ui:chappal" }, { "puri", "ui:puri" },
	{ "strike", "ui:fist" }, { "meditate", "ui:lotus" }, { "ability", "ui:energy" }, { "butter", "item:butter_launcher" },
	{ "block", "style:guardian" }, { "sprint", "ui:sprint" }, { "vault", "item:gold_bar" }, { "shutter", "ui:lock" },
	{ "phone", "item:nokia_3310" }, { "map", "ui:map" }, { "quest", "ui:quest" }, { "shop", "ui:shop" },
}
local MENU = { sound = true, stash = true, trade = true, vault = true, shutter = true, map = true, shop = true }
local HOT_ORDER = { "ability", "phone", "chappal", "puri", "butter" }
local HOT_NEEDS = { puri = "pani_puri_blaster", butter = "butter_launcher" }
local HOT_COLOR = { ability = "purple", phone = "dark", chappal = "orange", puri = "green", butter = "red" }
local touchOnly = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local function parseAction(raw)
	local s = Kit.clean(raw)
	local key = string.match(s, "^(%w) ")
	if key then
		s = string.sub(s, 3)
	end
	local inBrackets = string.match(s, "%((%w+)%)")
	if inBrackets then
		key = inBrackets
		s = string.gsub(s, "%s*%(%w+%)", "")
	end
	local icon, word
	local low = string.lower(s)
	for _, pair in ICONS do
		if string.find(low, pair[1], 1, true) then
			word, icon = pair[1], pair[2]
			break
		end
	end
	return s, key, icon, word
end

local toggle = Kit.button(gui, "MENU", UDim2.fromOffset(64, 30), "dark")
toggle.AnchorPoint = Vector2.new(1, 1)
toggle.Position = UDim2.new(1, -10, 1, -8)
toggle.TextSize = 14
local actionBar = make("Frame", { Name = "Actions", Size = UDim2.fromOffset(270, 100), AutomaticSize = Enum.AutomaticSize.Y, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -46), BackgroundTransparency = 1 }, gui)
make("UIGridLayout", { CellSize = UDim2.fromOffset(62, 62), CellPadding = UDim2.fromOffset(7, 7), FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder }, actionBar)
toggle.Activated:Connect(function()
	actionBar.Visible = not actionBar.Visible
end)
local hotbar = make("Frame", { Name = "Hotbar", Size = UDim2.fromOffset(0, 64), AutomaticSize = Enum.AutomaticSize.X, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -98), BackgroundTransparency = 1 }, gui)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, hotbar)
-- thumb-sized buttons on phones; the Touch button size setting scales them further
Prefs.define("btn", 1)
local barScale = make("UIScale", { Scale = 1 }, actionBar)
local hotScale = make("UIScale", { Scale = 1 }, hotbar)
Prefs.onChange("btn", function(v)
	local k = v * (touchOnly and 1.15 or 1)
	barScale.Scale = k
	hotScale.Scale = k
end)
local keyOnly = make("Frame", { Name = "KeyOnly", Visible = false, Size = UDim2.fromOffset(62, 62) }, gui)

local actionOrder = 0
local actionColor = {}
local presses = {} -- [button] = { callbacks }
local hot = {} -- [word] = { cell, button, badge }
local refreshHotbar

local function squash(b)
	local s = make("UIScale", { Scale = 1 }, b)
	b.MouseEnter:Connect(function()
		Kit.tween(s, 0.12, { Scale = 1.07 }, Enum.EasingStyle.Back)
	end)
	b.MouseLeave:Connect(function()
		Kit.tween(s, 0.12, { Scale = 1 })
	end)
	b.MouseButton1Down:Connect(function()
		Kit.tween(s, 0.05, { Scale = 0.9 })
	end)
	b.MouseButton1Up:Connect(function()
		Kit.tween(s, 0.25, { Scale = 1 }, Enum.EasingStyle.Elastic)
	end)
end

local function keyBadge(b, text)
	local badge = make("Frame", { Name = "Key", Size = UDim2.fromOffset(#text > 1 and 34 or 20, 18), Position = UDim2.fromOffset(-5, -6), BackgroundColor3 = C(255, 214, 60), BorderSizePixel = 0, ZIndex = 5 }, b)
	Kit.corner(badge, 5)
	Kit.stroke(badge, 2.5)
	return make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = string.upper(text), Font = Kit.FONT, TextSize = 13, TextColor3 = Kit.INK, ZIndex = 6 }, badge)
end

-- extra handler for a button, also run when its hotbar number key is pressed
function UI.onPress(button, fn)
	presses[button] = presses[button] or {}
	table.insert(presses[button], fn)
	button.Activated:Connect(fn)
end

function UI.addAction(label, onClick, color)
	actionOrder += 1
	local name, key, icon, word = parseAction(label)
	local isHot = word and table.find(HOT_ORDER, word) ~= nil
	local parent = isHot and hotbar or ((word and MENU[word] or touchOnly) and actionBar or keyOnly)
	local base = color or (isHot and HOT_COLOR[word]) or "dark"
	-- the layout owns a fixed cell; the button inside it can squash on press without being moved
	local cell = make("Frame", { LayoutOrder = actionOrder, Size = UDim2.fromOffset(62, 62), BackgroundTransparency = 1 }, parent)
	local b = make("TextButton", { Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = WHITE, Text = label, TextTransparency = 1, AutoButtonColor = false }, cell)
	actionColor[b] = base
	Kit.corner(b, 12)
	Kit.fill(b, base, true)
	Kit.stroke(b, 3)
	local art
	if Assets.icon(icon) then
		art = Kit.art(b, icon, nil, { Name = "Art", Size = UDim2.fromOffset(50, 50), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -7), ZIndex = 3 })
	end
	local caption = Kit.text(b, {
		Name = "Caption", Size = art and UDim2.new(1, -4, 0, 20) or UDim2.new(1, -6, 1, -10), Position = art and UDim2.new(0, 2, 1, -27) or UDim2.fromOffset(3, 2),
		Text = name, TextWrapped = true, Outline = 2, ZIndex = 4,
	})
	Kit.fit(caption, art and 12 or 14, 7)
	local badge
	if isHot or key then
		badge = keyBadge(b, key or "1")
	end
	b:GetPropertyChangedSignal("Text"):Connect(function()
		caption.Text = (parseAction(b.Text))
	end)
	squash(b)
	UI.onPress(b, onClick)
	if isHot then
		hot[word] = { cell = cell, button = b, badge = badge }
		if refreshHotbar then
			refreshHotbar(true)
		end
	end
	return b
end

-- lights a toggle button (sprint, block) while it is on
function UI.setActive(button, on)
	Kit.fill(button, on and "blue" or actionColor[button] or "dark", true)
end

-- ===== item cell shared by the stash, trade, vault and market grids =====
function UI.itemCell(parent, id, count, selected, onClick)
	local def = Config.Items[id]
	local cell = make("TextButton", { BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, parent)
	local tile = Kit.tile(cell, "item:" .. id, def and def.emoji, UI.itemTier(def), UDim2.new(1, 0, 1, -22), count and count > 1 and ("x" .. count) or nil)
	if selected then
		local st = tile:FindFirstChildOfClass("UIStroke")
		st.Color = WHITE
		st.Thickness = 4
	end
	local name = Kit.text(cell, { Size = UDim2.new(1, 4, 0, 20), Position = UDim2.new(0, -2, 1, -20), Text = def and def.name or id, Outline = 2, TextTruncate = Enum.TextTruncate.AtEnd })
	Kit.fit(name, 13, 9)
	local s = make("UIScale", { Scale = 1 }, cell)
	cell.MouseEnter:Connect(function()
		Kit.tween(s, 0.1, { Scale = 1.06 }, Enum.EasingStyle.Back)
	end)
	cell.MouseLeave:Connect(function()
		Kit.tween(s, 0.1, { Scale = 1 })
	end)
	if onClick then
		cell.Activated:Connect(onClick)
	end
	return cell
end

local function sortedIds(items)
	local ids = {}
	for id in items do
		if Config.Items[id] then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b)
		local va, vb = Config.Items[a].value, Config.Items[b].value
		if va == vb then
			return a < b
		end
		return va > vb
	end)
	return ids
end

-- ===== stash window =====
local invPanel, invContent = Kit.window(gui, { size = Vector2.new(620, 500), title = "YOUR BAG", color = "orange", icon = "ui:stash" })
UI.register(invPanel)
local invGrid = Kit.scroller(invContent, UDim2.new(1, 0, 1, -152), UDim2.fromOffset(0, 40), Vector2.new(92, 112), 9)
local invSort, invFilter = "value", "all"
local invBar = make("Frame", { Name = "Toolbar", Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 }, invContent)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, invBar)
local invBtns = {}
local refreshInventory
local function invChoice(group, key, label, order)
	local b = Kit.button(invBar, label, UDim2.fromOffset(group == "sort" and 74 or 72, 34), "dark", function()
		if group == "sort" then
			invSort = key
		else
			invFilter = key
		end
		refreshInventory()
	end)
	b.TextSize = 14
	b.LayoutOrder = order
	invBtns[group .. key] = b
end
invChoice("sort", "value", "VALUE", 1)
invChoice("sort", "rarity", "RARITY", 2)
invChoice("sort", "name", "A-Z", 3)
invChoice("filter", "all", "ALL", 5)
invChoice("filter", "rare", "RARE+", 6)
local sellCommons = Kit.button(invBar, "SELL COMMONS", UDim2.fromOffset(132, 34), "green", function() end)
sellCommons.LayoutOrder = 8
sellCommons.TextSize = 14
local confirmingSell = false
sellCommons.Activated:Connect(function()
	if not confirmingSell then
		confirmingSell = true
		sellCommons.Text = "SURE? TAP AGAIN"
		Kit.recolor(sellCommons, "red")
		task.delay(3, function()
			confirmingSell = false
			sellCommons.Text = "SELL COMMONS"
			Kit.recolor(sellCommons, "green")
		end)
	else
		confirmingSell = false
		sellCommons.Text = "SELL COMMONS"
		Kit.recolor(sellCommons, "green")
		R.SellCommons:FireServer()
	end
end)
local invEmpty = Kit.text(invContent, { Size = UDim2.new(1, -40, 0, 60), Position = UDim2.fromOffset(20, 110), Text = "Nothing here yet. Go rip open some garbage bags!", TextSize = 22, TextWrapped = true, TextColor3 = C(200, 206, 240), Visible = false })
local invDetail = make("Frame", { Size = UDim2.new(1, 0, 0, 100), Position = UDim2.new(0, 0, 1, -100), BackgroundTransparency = 1 }, invContent)
local invPicked

function refreshInventory()
	Kit.clear(invGrid)
	Kit.clear(invDetail)
	local ids = sortedIds(UI.state.items)
	local function orderOf(id)
		return Config.Rarities[Config.Items[id].rarity].order
	end
	if invFilter == "rare" then
		local keep = {}
		for _, id in ids do
			if orderOf(id) >= 3 then
				table.insert(keep, id)
			end
		end
		ids = keep
	end
	if invSort == "rarity" then
		table.sort(ids, function(a, b)
			if orderOf(a) ~= orderOf(b) then
				return orderOf(a) > orderOf(b)
			end
			return a < b
		end)
	elseif invSort == "name" then
		table.sort(ids, function(a, b)
			return Config.Items[a].name < Config.Items[b].name
		end)
	end
	for key, b in invBtns do
		local on = key == "sort" .. invSort or key == "filter" .. invFilter
		Kit.recolor(b, on and "orange" or "dark")
	end
	local favs = Prefs.favs
	invEmpty.Visible = #ids == 0
	if invPicked and not UI.state.items[invPicked] then
		invPicked = nil
	end
	invPicked = invPicked or ids[1]
	for i, id in ids do
		local cell = UI.itemCell(invGrid, id, UI.state.items[id], id == invPicked, function()
			invPicked = id
			refreshInventory()
		end)
		cell.LayoutOrder = i
		if favs[id] then
			Kit.art(cell, "ui:lock", "L", { Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(-4, -4), ZIndex = 8 })
		end
	end
	if not invPicked then
		return
	end
	local def = Config.Items[invPicked]
	local tier = UI.itemTier(def)
	local card = Kit.card(invDetail, tier, UDim2.new(1, -4, 1, -6))
	card.Position = UDim2.fromOffset(2, 4)
	Kit.tile(card, "item:" .. invPicked, def.emoji, tier, UDim2.fromOffset(78, 78)).Position = UDim2.fromOffset(8, 8)
	Kit.fit(Kit.text(card, { Size = UDim2.new(1, -330, 0, 34), Position = UDim2.fromOffset(98, 8), Text = def.name, TextXAlignment = Enum.TextXAlignment.Left, Outline = 3, ZIndex = 3 }), 26, 12)
	Kit.text(card, { Size = UDim2.new(1, -330, 0, 20), Position = UDim2.fromOffset(98, 42), Text = string.upper(def.rarity), TextSize = 16, TextColor3 = Kit.tierHot[tier], TextXAlignment = Enum.TextXAlignment.Left, Outline = 2, ZIndex = 3 })
	local worth = def.passive and ("Earns ₹%d a minute"):format(def.passive) or ("Worth ₹%s"):format(commas(def.value))
	Kit.text(card, { Size = UDim2.new(1, -330, 0, 20), Position = UDim2.fromOffset(98, 64), Text = worth, TextSize = 15, TextColor3 = C(170, 255, 160), TextXAlignment = Enum.TextXAlignment.Left, Outline = 2, ZIndex = 3 })
	local star = Kit.button(card, favs[invPicked] and "UNLOCK" or "LOCK", UDim2.fromOffset(96, 56), favs[invPicked] and "yellow" or "dark", function()
		R.ToggleFav:FireServer(invPicked)
	end)
	star.AnchorPoint = Vector2.new(1, 0.5)
	star.Position = UDim2.new(1, -234, 0.5, 0)
	star.ZIndex = 3
	star.TextSize = 18
	local sell = Kit.button(card, "SELL", UDim2.fromOffset(104, 56), "green", function()
		R.SellItem:FireServer(invPicked)
	end)
	sell.AnchorPoint = Vector2.new(1, 0.5)
	sell.Position = UDim2.new(1, -10, 0.5, 0)
	sell.ZIndex = 3
	if def.use then
		local use = Kit.button(card, string.upper(def.use), UDim2.fromOffset(104, 56), "orange", function()
			R.Eat:FireServer(invPicked)
		end)
		use.AnchorPoint = Vector2.new(1, 0.5)
		use.Position = UDim2.new(1, -122, 0.5, 0)
		use.ZIndex = 3
	end
end

Prefs.onMeta(function()
	if invPanel.Visible then
		refreshInventory()
	end
end)

-- ===== trade window =====
local tradePanel, tradeContent = Kit.window(gui, { size = Vector2.new(660, 510), title = "TRADE", color = "blue", icon = "ui:trade" })
UI.register(tradePanel)
Kit.text(tradeContent, { Size = UDim2.fromOffset(190, 22), Text = "1. PICK A PLAYER", TextSize = 16, TextColor3 = C(255, 224, 110), TextXAlignment = Enum.TextXAlignment.Left })
Kit.text(tradeContent, { Size = UDim2.fromOffset(300, 22), Position = UDim2.fromOffset(206, 0), Text = "2. PICK AN ITEM", TextSize = 16, TextColor3 = C(255, 224, 110), TextXAlignment = Enum.TextXAlignment.Left })
Kit.text(tradeContent, { Size = UDim2.fromOffset(160, 22), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Text = "5% bazaar tax", TextSize = 14, TextColor3 = C(190, 196, 230), TextXAlignment = Enum.TextXAlignment.Right })
local playerList = Kit.scroller(tradeContent, UDim2.new(0, 196, 1, -92), UDim2.fromOffset(0, 26))
local tradeItems = Kit.scroller(tradeContent, UDim2.new(1, -206, 1, -92), UDim2.fromOffset(206, 26), Vector2.new(86, 106), 8)
local tradeEmpty = Kit.text(tradeContent, { Size = UDim2.new(1, -240, 0, 50), Position = UDim2.fromOffset(222, 90), Text = "Your stash is empty.", TextSize = 20, TextColor3 = C(200, 206, 240), Visible = false })
Kit.text(tradeContent, { Size = UDim2.fromOffset(120, 22), Position = UDim2.new(0, 0, 1, -62), Text = "3. YOUR PRICE", TextSize = 16, TextColor3 = C(255, 224, 110), TextXAlignment = Enum.TextXAlignment.Left })
local priceBox = Kit.input(tradeContent, "₹ price", UDim2.fromOffset(196, 42))
priceBox.Position = UDim2.new(0, 2, 1, -42)
local selectedUserId, tradePicked
local sendBtn

local function refreshTrade()
	Kit.clear(playerList)
	local anyone = false
	for _, other in Players:GetPlayers() do
		if other ~= lp then
			anyone = true
			local b = Kit.button(playerList, other.DisplayName, UDim2.new(1, 0, 0, 40), selectedUserId == other.UserId and "green" or "dark", function()
				selectedUserId = other.UserId
				refreshTrade()
			end)
			b.TextSize = 17
		end
	end
	if not anyone then
		Kit.text(playerList, { Size = UDim2.new(1, 0, 0, 60), Text = "Nobody else is in the server yet.", TextSize = 15, TextWrapped = true, TextColor3 = C(200, 206, 240) })
	end
	Kit.clear(tradeItems)
	local ids = sortedIds(UI.state.items)
	tradeEmpty.Visible = #ids == 0
	if tradePicked and not UI.state.items[tradePicked] then
		tradePicked = nil
	end
	for i, id in ids do
		UI.itemCell(tradeItems, id, UI.state.items[id], id == tradePicked, function()
			tradePicked = id
			refreshTrade()
		end).LayoutOrder = i
	end
	if sendBtn then
		local def = tradePicked and Config.Items[tradePicked]
		sendBtn.Text = def and ("OFFER " .. string.upper(def.name)) or "SEND OFFER"
	end
end

sendBtn = Kit.button(tradeContent, "SEND OFFER", UDim2.fromOffset(330, 50), "green", function()
	local price = tonumber(priceBox.Text)
	if not selectedUserId or not tradePicked or not price then
		UI.notify("Pick a player, an item and a price first!", C(255, 200, 120))
		return
	end
	R.TradeSend:FireServer(selectedUserId, tradePicked, price)
end)
sendBtn.AnchorPoint = Vector2.new(1, 1)
sendBtn.Position = UDim2.new(1, -2, 1, 2)
sendBtn.TextSize = 20

-- ===== hotbar contents: fixed slots first, then every usable thing you carry, numbered left to right =====
local slotPress = {}
local itemCells = {}
local hotKey = ""
function refreshHotbar(force)
	local ids = {}
	for _, id in sortedIds(UI.state.items) do
		if Config.Items[id].knife then
			table.insert(ids, id)
		end
	end
	for _, id in sortedIds(UI.state.items) do
		if Config.Items[id].use then
			table.insert(ids, id)
		end
	end
	local sig = {}
	for _, word in HOT_ORDER do
		local need = HOT_NEEDS[word]
		table.insert(sig, (hot[word] and (not need or (UI.state.items[need] or 0) > 0)) and "1" or "0")
	end
	for _, id in ids do
		table.insert(sig, id .. UI.state.items[id])
	end
	local key = table.concat(sig, ",")
	if key == hotKey and not force then
		return
	end
	hotKey = key
	table.clear(slotPress)
	local n = 0
	for _, word in HOT_ORDER do
		local slot = hot[word]
		if slot then
			local need = HOT_NEEDS[word]
			local show = not need or (UI.state.items[need] or 0) > 0
			slot.cell.Visible = show
			if show then
				n += 1
				slot.cell.LayoutOrder = n
				slot.badge.Text = tostring(n)
				local button = slot.button
				slotPress[n] = function()
					for _, fn in presses[button] or {} do
						fn()
					end
				end
			end
		end
	end
	for _, c in itemCells do
		c:Destroy()
	end
	table.clear(itemCells)
	for _, id in ids do
		if n >= 9 then
			break
		end
		n += 1
		local def = Config.Items[id]
		local cell = make("Frame", { LayoutOrder = n, Size = UDim2.fromOffset(62, 62), BackgroundTransparency = 1 }, hotbar)
		local b = make("TextButton", { Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, cell)
		local count = UI.state.items[id]
		Kit.tile(b, "item:" .. id, def.emoji, UI.itemTier(def), UDim2.fromScale(1, 1), count > 1 and ("x" .. count) or nil)
		keyBadge(b, tostring(n))
		squash(b)
		local function use()
			if def.knife then
				-- a weapon slot swings it
				R.Melee:FireServer(Players.LocalPlayer:GetMouse().Hit.Position)
			else
				R.Eat:FireServer(id)
			end
		end
		b.Activated:Connect(use)
		slotPress[n] = use
		table.insert(itemCells, cell)
	end
end

local NUMBER_KEYS = { Two = 2, Three = 3, Four = 4, Five = 5, Six = 6, Seven = 7, Eight = 8, Nine = 9 }
UserInputService.InputBegan:Connect(function(input, processed)
	-- key 1 (the ability) is handled where the ability is fired
	local n = not processed and NUMBER_KEYS[input.KeyCode.Name]
	if n and slotPress[n] and gui.Enabled then
		slotPress[n]()
	end
end)

function UI.setState(state)
	local first = UI.state.rupees == 0 and shown == 0
	if state.rupees > target and not first then
		walletScale.Scale = 1.35
		Kit.tween(walletScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	UI.state = state
	if UI.onState then
		UI.onState(state)
	end
	target = state.rupees
	if first then
		shown = target
		rupeeLabel.Text = "₹" .. commas(shown)
	end
	titleLabel.Text = string.upper(Config.Tiers[state.tier].name)
	if invPanel.Visible then
		refreshInventory()
	end
	if tradePanel.Visible then
		refreshTrade()
	end
	refreshHotbar()
end

function UI.toggleBag()
	invPanel.Visible = not invPanel.Visible
	if invPanel.Visible then
		refreshInventory()
	end
end
UI.invPanel = invPanel
UI.addAction("Trade", function()
	tradePanel.Visible = not tradePanel.Visible
	if tradePanel.Visible then
		refreshTrade()
	end
end)
UI.chappalButton = UI.addAction("F Chappal", function() end, "orange")
UI.puriButton = UI.addAction("G Puri", function() end, "green")

-- ===== banners =====
local KIND_COLORS = {
	legendary = "yellow",
	epic = "purple",
	funny = "orange",
	tier = "green",
}

function UI.confetti(amount)
	local colors = { C(255, 80, 80), C(255, 205, 40), C(80, 220, 120), C(80, 160, 255), C(230, 100, 220) }
	for _ = 1, amount or 70 do
		local c = make("Frame", { Size = UDim2.fromOffset(math.random(8, 16), math.random(8, 16)), Position = UDim2.new(math.random(), 0, -0.1, 0), BackgroundColor3 = colors[math.random(#colors)], Rotation = math.random(0, 360), BorderSizePixel = 0, ZIndex = 20 }, gui)
		local t = 1.5 + math.random() * 1.5
		TweenService:Create(c, TweenInfo.new(t, Enum.EasingStyle.Quad), { Position = UDim2.new(c.Position.X.Scale + (math.random() - 0.5) * 0.2, 0, 1.1, 0), Rotation = c.Rotation + math.random(-360, 360) }):Play()
		Debris:AddItem(c, t + 0.1)
	end
end

function UI.announce(msg, kind)
	if kind ~= "legendary" and kind ~= "epic" then
		Toasts.push(msg, kind == "tier" and "green" or kind == "blue" and "blue" or "orange")
		return
	end
	local b = make("Frame", { Size = UDim2.fromOffset(520, 44), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -90), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 10 }, gui)
	Kit.corner(b, 14)
	Kit.fill(b, KIND_COLORS[kind] or "blue", true)
	Kit.stroke(b, 4)
	Kit.dots(b, 0.88, 14).ZIndex = 10
	Kit.gloss(b, 10).ZIndex = 11
	Kit.fit(Kit.text(b, { Size = UDim2.new(1, -28, 1, -16), Position = UDim2.fromOffset(14, 4), Text = Kit.clean(msg), Outline = 3, ZIndex = 12 }), 22, 11)
	Kit.tween(b, 0.5, { Position = UDim2.new(0.5, 0, 0, 96) }, Enum.EasingStyle.Back)
	task.delay(5, function()
		Kit.tween(b, 0.35, { Position = UDim2.new(0.5, 0, 0, -90) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		Debris:AddItem(b, 0.4)
	end)
	if kind == "legendary" then
		UI.confetti(120)
		playSound(Config.Sounds.reveal, 1)
	elseif kind == "epic" then
		playSound(Config.Sounds.epic, 0.6)
	end
end

function UI.payout(amount, label)
	playSound(Config.Sounds.coin, 0.7)
	local l = Kit.text(gui, { Size = UDim2.fromOffset(460, 64), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.58), Text = "+₹" .. commas(amount) .. "  " .. Kit.clean(label or ""), TextColor3 = C(140, 255, 130), Outline = 4, Rotation = math.random(-6, 6), ZIndex = 9 })
	Kit.fit(l, 46, 16)
	local s = make("UIScale", { Scale = 0.4 }, l)
	Kit.tween(s, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	Kit.tween(l, 1.3, { Position = UDim2.fromScale(0.5, 0.4) })
	task.delay(1.0, function()
		Kit.tween(s, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	end)
	Debris:AddItem(l, 1.35)
	-- coin shower that flies to the wallet
	local coinArt = Assets.icon("item:gold_coin")
	for _ = 1, math.clamp(math.floor(amount / 8) + 4, 4, 22) do
		local coin
		if coinArt then
			coin = make("ImageLabel", { Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1, Image = coinArt, ZIndex = 9 }, gui)
		else
			coin = make("Frame", { Size = UDim2.fromOffset(20, 20), BackgroundColor3 = C(255, 205, 40), ZIndex = 9 }, gui)
			Kit.corner(coin, UDim.new(0.5, 0))
			Kit.stroke(coin, 2.5)
		end
		coin.Position = UDim2.new(0.42 + math.random() * 0.16, 0, 0.5, 0)
		local mid = UDim2.new(0.3 + math.random() * 0.4, 0, 0.62 + math.random() * 0.12, 0)
		local t1 = 0.25 + math.random() * 0.2
		Kit.tween(coin, t1, { Position = mid, Rotation = math.random(-90, 90) })
		task.delay(t1 + 0.1 + math.random() * 0.2, function()
			Kit.tween(coin, 0.45, { Position = UDim2.fromOffset(226, 16), Size = UDim2.fromOffset(18, 18) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		Debris:AddItem(coin, 1.3)
	end
end

local cam = workspace.CurrentCamera

local function shakeCamera(seconds, strength)
	local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < seconds do
			local fade = 1 - (os.clock() - t0) / seconds
			hum.CameraOffset = Vector3.new((math.random() - 0.5) * strength * fade, (math.random() - 0.5) * strength * fade, 0)
			task.wait()
		end
		hum.CameraOffset = Vector3.zero
	end)
end

-- loot reveal: the item slams in on a spinning burst in its rarity colour
function UI.reveal(itemId)
	local def = Config.Items[itemId]
	local rar = Config.Rarities[def.rarity]
	local order = rar.order
	local main, hot = Kit.tierColor[order], Kit.tierHot[order]
	local group = make("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 15 }, gui)
	local dim = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Kit.tierDeep[order], BackgroundTransparency = 1, BorderSizePixel = 0 }, group)
	Kit.tween(dim, 0.2, { BackgroundTransparency = order >= 3 and 0.35 or 0.7 })
	make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = Assets.get("vignette"), ImageColor3 = main, ImageTransparency = 0.3 }, group)
	local side = 220 + order * 50
	local burst = make("ImageLabel", { Size = UDim2.fromOffset(side * 2.2, side * 2.2), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), BackgroundTransparency = 1, Image = Assets.get("sunburst"), ImageColor3 = main, ImageTransparency = 0.25 }, group)
	TweenService:Create(burst, TweenInfo.new(9, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 }):Play()
	make("ImageLabel", { Size = UDim2.fromOffset(side * 1.5, side * 1.5), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), BackgroundTransparency = 1, Image = Assets.get("glow_soft"), ImageColor3 = hot, ImageTransparency = 0.2 }, group)
	local hero = Kit.art(group, "item:" .. itemId, def.emoji, { Size = UDim2.fromOffset(side, side), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), ZIndex = 3 })
	local heroScale = make("UIScale", { Scale = 0.1 }, hero)
	hero.Rotation = -25
	Kit.tween(heroScale, 0.4 + order * 0.04, { Scale = 1 }, Enum.EasingStyle.Back)
	Kit.tween(hero, 0.5, { Rotation = 0 }, Enum.EasingStyle.Back)
	local ribbon = make("Frame", { Size = UDim2.fromOffset(250 + order * 26, 44), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.42, side * 0.5 + 34), BackgroundColor3 = WHITE, BorderSizePixel = 0, Rotation = -3, ZIndex = 4 }, group)
	Kit.corner(ribbon, 8)
	Kit.fill(ribbon, { hot, main, Kit.tierDark[order] }, true)
	Kit.stroke(ribbon, 3.5)
	Kit.fit(Kit.text(ribbon, { Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 1), Text = string.upper(def.rarity), Outline = 3, ZIndex = 5 }), 28, 12)
	local ribbonScale = make("UIScale", { Scale = 2.4 }, ribbon)
	ribbon.Visible = false
	task.delay(0.28, function()
		ribbon.Visible = true
		Kit.tween(ribbonScale, 0.18, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)
	Kit.fit(Kit.text(group, { Size = UDim2.fromOffset(700, 52), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.42, side * 0.5 + 88), Text = def.name, Outline = 4, ZIndex = 4 }), 40, 14)
	Kit.fit(Kit.text(group, { Size = UDim2.fromOffset(600, 28), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.42, side * 0.5 + 126), Text = Kit.clean(rar.reveal), TextColor3 = hot, Outline = 3, ZIndex = 4 }), 22, 10)
	if order >= 4 and Prefs.get("shake") then
		-- Epic and Legendary: white flash, a hard shake, then a slow-mo style hold on the zoomed camera
		local flashF = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = order >= 5 and C(255, 244, 190) or C(240, 215, 255), BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 30 }, gui)
		Kit.tween(flashF, 0.6, { BackgroundTransparency = 1 })
		Debris:AddItem(flashF, 0.7)
		shakeCamera(0.45, order >= 5 and 1.6 or 0.9)
	end
	if order >= 3 then
		TweenService:Create(cam, TweenInfo.new(0.25), { FieldOfView = 55 }):Play()
		task.delay(1.2, function()
			TweenService:Create(cam, TweenInfo.new(0.5), { FieldOfView = 70 }):Play()
		end)
	end
	if order >= 4 then
		shakeCamera(0.8, 0.8)
		playSound(Config.Sounds.epic, 1)
	end
	if order >= 5 then
		UI.confetti(150)
	end
	if order >= 2 then
		playSound(Config.Sounds.reveal, 0.4 + order * 0.1)
	else
		playSound(Config.Sounds.coin, 0.4)
	end
	task.delay(1.2 + order * 0.35, function()
		Kit.tween(group, 0.35, { GroupTransparency = 1 })
		Kit.tween(heroScale, 0.35, { Scale = 1.3 })
		Debris:AddItem(group, 0.4)
	end)
end

-- what to press to throw a chappal right now (the hotbar slot it sits in, or the touch / pad control)
function UI.chappalHint()
	if touchOnly then
		return "tap the Chappal button"
	end
	local slot = hot.chappal
	local n = slot and slot.cell.Visible and slot.badge and slot.badge.Text or "3"
	if UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then
		return "press X"
	end
	return "press " .. n
end
-- run a hotbar action by name, exactly like pressing its button (used by demos)
function UI.pressHot(word)
	local slot = hot[word]
	if slot then
		for _, fn in presses[slot.button] or {} do
			fn()
		end
	end
end

function UI.alarm(msg)
	-- the server texts still say "(F)"; swap in whatever the chappal really is right now
	local hint = UI.chappalHint()
	msg = string.gsub(msg, "%(F = chappal%)", "(" .. hint .. ")")
	msg = string.gsub(msg, "%(F%)", "(" .. hint .. ")")
	msg = string.gsub(msg, "chappal him %(" .. hint .. "%)", "chappal him (" .. hint .. ")")
	local flash = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(255, 0, 0), BackgroundTransparency = 0.88, ZIndex = 4 }, gui)
	TweenService:Create(flash, TweenInfo.new(0.7), { BackgroundTransparency = 1 }):Play()
	Debris:AddItem(flash, 0.8)
	Toasts.push(msg, "red", { secs = 4.2 })
end

function UI.stunned(seconds)
	playSound(Config.Sounds.oof, 1)
	local l = Kit.text(gui, { Size = UDim2.fromOffset(560, 96), Position = UDim2.fromScale(0.5, 0.3), AnchorPoint = Vector2.new(0.5, 0.5), Text = "CHAPPAL'D!", TextColor3 = C(255, 232, 70), Outline = 5, Rotation = -6, ZIndex = 9 })
	Kit.fit(l, 80, 20)
	local s = make("UIScale", { Scale = 2.2 }, l)
	Kit.tween(s, 0.16, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(l, TweenInfo.new(0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 6 }):Play()
	shakeCamera(seconds, 0.5)
	Debris:AddItem(l, seconds)
end

-- incoming trade offer card
function UI.tradeOffer(id, fromName, itemId, price)
	local def = Config.Items[itemId]
	local tier = UI.itemTier(def)
	local f = Kit.card(gui, tier, UDim2.fromOffset(460, 132))
	f.AnchorPoint = Vector2.new(0.5, 1)
	f.Position = UDim2.new(0.5, 0, 1, -300)
	f.ZIndex = 8
	Kit.tile(f, "item:" .. itemId, def.emoji, tier, UDim2.fromOffset(96, 96)).Position = UDim2.fromOffset(-22, -20)
	Kit.fit(Kit.text(f, { Size = UDim2.new(1, -100, 0, 30), Position = UDim2.fromOffset(86, 8), Text = fromName .. " offers you", TextXAlignment = Enum.TextXAlignment.Left, Outline = 2.5, ZIndex = 9 }), 20, 10)
	Kit.fit(Kit.text(f, { Size = UDim2.new(1, -100, 0, 32), Position = UDim2.fromOffset(86, 36), Text = ("%s for ₹%s"):format(def.name, commas(price)), TextColor3 = C(255, 232, 110), TextXAlignment = Enum.TextXAlignment.Left, Outline = 3, ZIndex = 9 }), 26, 10)
	local function btn(label, x, color, accept)
		local b = Kit.button(f, label, UDim2.fromOffset(170, 44), color, function()
			R.TradeReply:FireServer(id, accept)
			f:Destroy()
		end)
		b.Position = UDim2.new(0, x, 1, -52)
		b.ZIndex = 9
	end
	btn("ACCEPT", 86, "green", true)
	btn("DECLINE", 270, "red", false)
	local s = make("UIScale", { Scale = 0.6 }, f)
	Kit.tween(s, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	Debris:AddItem(f, 30)
end

-- title splash
do
	local splash = Kit.text(gui, { Size = UDim2.fromOffset(900, 110), Position = UDim2.fromScale(0.5, 0.4), AnchorPoint = Vector2.new(0.5, 0.5), Text = string.upper(Config.GAME_TITLE), TextColor3 = C(255, 205, 40), Outline = 6, Rotation = -3, ZIndex = 12 })
	Kit.fit(splash, 84, 20)
	local s = make("UIScale", { Scale = 0.3 }, splash)
	Kit.tween(s, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(3, function()
		Kit.tween(s, 0.3, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		Debris:AddItem(splash, 0.35)
	end)
end

return UI
