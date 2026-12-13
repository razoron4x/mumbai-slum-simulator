-- The one menu: a YBA-style window with a side rail (Settings, Collection, Help) plus the two always-visible
-- dock buttons (Bag and Menu). Keeps the HUD clean: anything that used to be a screen button can live in a tab.
--   Settings.addToggle{ key, label, default, section }      a saved on/off row
--   Settings.addChoice{ key, label, options = {{"Low",0.25},...}, default, section }
--   Settings.addTab(id, label, icon, build(page))           a whole new tab; build runs each time it opens
--   Settings.open("collection")                              opens the menu on a tab
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local Kit = require(script.Parent.Kit)
local UI = require(script.Parent.UI)
local Fx = require(script.Parent.Fx)
local Prefs = require(script.Parent.Prefs)
local Quality = require(script.Parent.Quality)
local Net = require(ReplicatedStorage.Shared.Net)

local lp = Players.LocalPlayer
local C = Color3.fromRGB
local make = Kit.make
local Settings = {}

local gui = make("ScreenGui", { Name = "SettingsUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 8, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, lp:WaitForChild("PlayerGui"))
local dockGui = make("ScreenGui", { Name = "MenuDock", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 9, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, lp.PlayerGui)
local scaleObj = make("UIScale", { Scale = 1 }, gui)
local dockScale = make("UIScale", { Scale = 1 }, dockGui)
local function fit()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scaleObj.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.62, 1)
	dockScale.Scale = scaleObj.Scale
end
fit()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end

-- ===== window with a side rail =====
local win, content = Kit.window(gui, { size = Vector2.new(760, 500), title = "MENU", color = "blue", icon = "ui:stash" })
UI.register(win)
local rail = make("Frame", { Name = "Rail", Size = UDim2.new(0, 150, 1, 0), BackgroundTransparency = 1 }, content)
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, rail)
local pages = make("Frame", { Name = "Pages", Size = UDim2.new(1, -162, 1, 0), Position = UDim2.fromOffset(162, 0), BackgroundTransparency = 1 }, content)

local tabs = {} -- id -> { button, page, build }
local order = {}
local current

local function showTab(id)
	local t = tabs[id]
	if not t then
		return
	end
	current = id
	for tid, other in tabs do
		other.page.Visible = tid == id
		Kit.recolor(other.button, tid == id and "orange" or "dark")
	end
	Kit.clear(t.page)
	t.build(t.page)
end

function Settings.addTab(id, label, icon, build)
	local page = make("Frame", { Name = id, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, pages)
	local b = Kit.button(rail, label, UDim2.new(1, 0, 0, 52), "dark", function()
		showTab(id)
	end)
	b.LayoutOrder = #order + 1
	table.insert(order, id)
	tabs[id] = { button = b, page = page, build = build }
end

function Settings.open(id)
	win.Visible = true
	showTab(id or current or order[1])
end

function Settings.toggle()
	if win.Visible then
		win.Visible = false
	else
		Settings.open()
	end
end

win:GetPropertyChangedSignal("Visible"):Connect(function()
	Kit.blur(win.Visible)
	if win.Visible then
		Prefs.markTip("settings") -- the walkthrough's settings step counts as seen
	end
end)

-- ===== settings rows =====
local rows = {} -- { section, kind, ... }
local SECTION_ORDER = { "Sound", "Display", "Controls", "Help" }

function Settings.addToggle(def)
	def.kind = "toggle"
	Prefs.define(def.key, def.default)
	table.insert(rows, def)
end

function Settings.addChoice(def)
	def.kind = "choice"
	Prefs.define(def.key, def.default)
	table.insert(rows, def)
end

local function buildSettings(page)
	local list = Kit.scroller(page, UDim2.fromScale(1, 1), nil, nil, 8)
	local n = 0
	for _, section in SECTION_ORDER do
		local any = false
		for _, def in rows do
			if (def.section or "Display") == section then
				if not any then
					any = true
					n += 1
					local h = Kit.text(list, { Size = UDim2.new(1, -8, 0, 24), Text = string.upper(section), TextSize = 17, TextColor3 = C(255, 224, 110), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = n })
					h.TextTransparency = 0
				end
				n += 1
				local row = Kit.row(list, UDim2.new(1, -8, 0, 46))
				row.LayoutOrder = n
				local label = Kit.text(row, { Size = UDim2.new(0.42, 0, 1, -4), Position = UDim2.fromOffset(12, 0), Text = def.label, TextXAlignment = Enum.TextXAlignment.Left, Outline = 2 })
				Kit.fit(label, 19, 11)
				if def.kind == "toggle" then
					local b
					local function paint()
						local on = Prefs.get(def.key)
						b.Text = on and "ON" or "OFF"
						Kit.recolor(b, on and "green" or "red")
					end
					b = Kit.button(row, "", UDim2.fromOffset(96, 34), "green", function()
						Prefs.set(def.key, not Prefs.get(def.key))
						paint()
					end)
					b.AnchorPoint = Vector2.new(1, 0.5)
					b.Position = UDim2.new(1, -10, 0.5, 0)
					paint()
				else
					local opts = def.options
					local holder = make("Frame", { Size = UDim2.new(0.56, -10, 0, 34), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), BackgroundTransparency = 1 }, row)
					make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }, holder)
					local buttons = {}
					local function paint()
						for i, bt in buttons do
							Kit.recolor(bt, opts[i][2] == Prefs.get(def.key) and "orange" or "dark")
						end
					end
					for i, o in opts do
						local bt = Kit.button(holder, o[1], UDim2.new(1 / #opts, -5, 1, 0), "dark", function()
							Prefs.set(def.key, o[2])
							paint()
						end)
						bt.TextSize = 15
						bt.LayoutOrder = i
						buttons[i] = bt
					end
					paint()
				end
			end
		end
	end
end

-- ===== built-in settings =====
local VOL = { { "OFF", 0 }, { "LOW", 0.25 }, { "MED", 0.45 }, { "HIGH", 0.9 } }
local MUS = { { "OFF", 0 }, { "LOW", 0.25 }, { "MED", 0.5 }, { "HIGH", 1 } }
Settings.addChoice({ key = "sfx", label = "Sound effects", options = VOL, default = 0.45, section = "Sound" })
Settings.addChoice({ key = "music", label = "Music", options = MUS, default = 0.5, section = "Sound" })
Settings.addChoice({ key = "gfx", label = "Graphics", options = { { "AUTO", 0 }, { "LOW", 1 }, { "MED", 2 }, { "HIGH", 3 }, { "ULTRA", 4 } }, default = 0, section = "Display" })
Settings.addChoice({ key = "particles", label = "Particles & smoke", options = { { "OFF", 0 }, { "LOW", 0.3 }, { "MED", 0.6 }, { "HIGH", 1 } }, default = 1, section = "Display" })
Settings.addToggle({ key = "shake", label = "Camera shake", default = true, section = "Display" })
Settings.addToggle({ key = "hud", label = "Show HUD", default = true, section = "Display" })
Settings.addToggle({ key = "tips", label = "Show tips", default = true, section = "Help" })
Settings.addToggle({ key = "aim", label = "Aim assist", default = true, section = "Controls" })
Settings.addChoice({ key = "btn", label = "Touch button size", options = { { "S", 0.85 }, { "M", 1 }, { "L", 1.2 } }, default = 1, section = "Controls" })

Prefs.onChange("sfx", function(v)
	UI.sfxVolume = v
	Fx.volume = math.clamp(v * 2.2, 0, 1.2)
end)
Prefs.onChange("music", function(v)
	-- music players (loading screen, zones, events) read this attribute; any Sound named Music* in SoundService follows it
	SoundService:SetAttribute("MusicVolume", v)
	for _, snd in SoundService:GetChildren() do
		if snd:IsA("Sound") and string.find(snd.Name, "Music") then
			snd:SetAttribute("BaseVolume", snd:GetAttribute("BaseVolume") or snd.Volume)
			snd.Volume = snd:GetAttribute("BaseVolume") * v * 2
		end
	end
end)
Prefs.onChange("gfx", function(v)
	-- 0 = Auto (measured FPS/device), 1 Low, 2 Medium, 3 High, 4 Ultra (High tier + extra shadow/particle detail)
	Quality.ultra = v == 4
	local tier = math.min(v, 3)
	Quality.override = tier > 0 and tier or nil
	if tier > 0 then
		Quality.tier = tier
		R.Quality:FireServer(tier)
	end
	Quality.apply()
end)
Prefs.onChange("particles", function(v)
	-- chimney smoke, exhaust, pet sparkles and weather all scale with this (and with the device tier)
	Quality.particleMul = v
	Quality.apply()
end)
local origShake = Fx.shake
local shakeOn = true
Fx.shake = function(amount, ...)
	if shakeOn then
		origShake(amount, ...)
	end
end
Prefs.onChange("shake", function(v)
	shakeOn = v
end)

-- Hide HUD: turns off every other ScreenGui except the menu itself and the story/cinematic overlays
local KEEP = { SettingsUI = true, MenuDock = true, Intro = true, TipsUI = true, Loading = true }
local hiddenByHud = {}
Prefs.onChange("hud", function(show)
	if show then
		for g in hiddenByHud do
			if g.Parent then
				g.Enabled = true
			end
		end
		table.clear(hiddenByHud)
	else
		for _, g in lp.PlayerGui:GetChildren() do
			if g:IsA("ScreenGui") and g.Enabled and not KEEP[g.Name] then
				g.Enabled = false
				hiddenByHud[g] = true
			end
		end
		UI.notify("HUD hidden. Tap the menu button to bring it back.")
	end
end)

-- ===== Help tab =====
local function buildHelp(page)
	local list = Kit.scroller(page, UDim2.fromScale(1, 1), nil, nil, 8)
	local function line(order, a, b)
		local row = Kit.row(list, UDim2.new(1, -8, 0, 36))
		row.LayoutOrder = order
		Kit.fit(Kit.text(row, { Size = UDim2.new(0.34, 0, 1, -4), Position = UDim2.fromOffset(10, 0), Text = a, TextColor3 = C(255, 224, 110), TextXAlignment = Enum.TextXAlignment.Left, Outline = 2 }), 18, 10)
		Kit.fit(Kit.text(row, { Size = UDim2.new(0.62, 0, 1, -4), Position = UDim2.new(0.36, 0, 0, 0), Text = b, TextXAlignment = Enum.TextXAlignment.Left, Outline = 2 }), 17, 9)
	end
	local pad = UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local helps = touch and {
		{ "Move", "Left thumb stick. Jump on the right." },
		{ "Buttons", "Bottom right. Hold a button to use it." },
		{ "Bag", "The Bag button, top left." },
		{ "Strike", "Tap Strike. It aims at the nearest enemy." },
	} or pad and {
		{ "Move / look", "Left stick / right stick" },
		{ "X / Y", "Chappal / Ability" },
		{ "R1 / L1", "Strike / Block" },
		{ "D-pad", "Up Bag, Down Menu, Left Phone, Right Map" },
	} or {
		{ "Move / jump", "WASD and Space" },
		{ "Sprint", "Hold Shift" },
		{ "Chappal / puri", "F / G, aim with the mouse" },
		{ "Strike / block", "Q / hold R" },
		{ "Ability / meditate", "1 / P" },
		{ "Bag / vault / phone", "B / V / H" },
		{ "Menu", "M" },
	}
	for i, h in helps do
		line(i, h[1], h[2])
	end
	local replay = Kit.button(list, "SHOW THE GUIDE AGAIN", UDim2.new(1, -8, 0, 48), "green", function()
		win.Visible = false
		local ok, Guide = pcall(function()
			return require(script.Parent.Guide)
		end)
		if ok then
			Guide.start(true)
		end
	end)
	replay.LayoutOrder = 100
	local reset = Kit.button(list, "RESET ALL TIPS", UDim2.new(1, -8, 0, 40), "dark", function()
		Prefs.resetTips()
		R.TipSeen:FireServer("*reset")
		UI.notify("Tips will show again.")
	end)
	reset.LayoutOrder = 101
end

-- ===== Collection tab =====
local TIER_NAMES = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }
local function buildCollection(page)
	local ids = {}
	for id in Config.Items do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		local ra, rb = Config.Rarities[Config.Items[a].rarity].order, Config.Rarities[Config.Items[b].rarity].order
		if ra ~= rb then
			return ra < rb
		end
		return Config.Items[a].name < Config.Items[b].name
	end)
	local have = 0
	for _, id in ids do
		if Prefs.collected[id] then
			have += 1
		end
	end
	local head = make("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1 }, page)
	Kit.text(head, { Size = UDim2.fromOffset(250, 22), Text = ("COLLECTED  %d / %d"):format(have, #ids), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left })
	local bar, fill = Kit.bar(head, UDim2.new(1, -4, 0, 16), "green")
	bar.Position = UDim2.fromOffset(2, 26)
	fill.Size = UDim2.fromScale(math.clamp(have / math.max(#ids, 1), 0, 1), 1)

	-- sets: claim a reward when every item of a rarity is found
	local setRow = make("Frame", { Size = UDim2.new(1, 0, 0, 42), Position = UDim2.fromOffset(0, 52), BackgroundTransparency = 1 }, page)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, setRow)
	for i, set in Prefs.sets do
		local got = 0
		for _, id in set.items do
			if Prefs.collected[id] then
				got += 1
			end
		end
		local done = got >= #set.items
		local claimed = Prefs.claimed[set.id]
		local b = Kit.button(setRow, ("%s %d/%d"):format(TIER_NAMES[set.tier] or set.name, got, #set.items), UDim2.new(1 / math.max(#Prefs.sets, 1), -6, 1, 0), claimed and "dark" or (done and "green" or "dark"), function()
			if done and not claimed then
				R.ClaimSet:FireServer(set.id)
			end
		end)
		b.TextSize = 13
		b.LayoutOrder = i
		if done and not claimed then
			Kit.pulse(b)
		end
	end
	local grid = Kit.scroller(page, UDim2.new(1, 0, 1, -102), UDim2.fromOffset(0, 100), Vector2.new(74, 92), 8)
	for i, id in ipairs(ids) do
		local def = Config.Items[id]
		local order = Config.Rarities[def.rarity].order
		local cell = make("Frame", { LayoutOrder = i, BackgroundTransparency = 1 }, grid)
		local tile = Kit.tile(cell, "item:" .. id, def.emoji, order, UDim2.new(1, 0, 1, -22))
		local known = Prefs.collected[id]
		if not known then
			local veil = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(14, 12, 30), BackgroundTransparency = 0.12, BorderSizePixel = 0, ZIndex = 20 }, tile)
			Kit.corner(veil, UDim.new(0.16, 0))
			Kit.text(veil, { Size = UDim2.fromScale(1, 1), Text = "?", TextSize = 34, ZIndex = 21, TextColor3 = C(150, 154, 190) })
		end
		local nm = Kit.text(cell, { Size = UDim2.new(1, 4, 0, 20), Position = UDim2.new(0, -2, 1, -20), Text = known and def.name or "???", Outline = 2, TextTruncate = Enum.TextTruncate.AtEnd })
		Kit.fit(nm, 12, 8)
	end
end

local function buildAuras(page)
	local have = lp:GetAttribute("AuraTier") or 0
	local list = Kit.scroller(page, UDim2.fromScale(1, 1), nil, nil, 8)
	local top = Kit.row(list, UDim2.new(1, -8, 0, 52))
	top.LayoutOrder = 0
	local curName = have >= 1 and (TIER_NAMES[math.min(have, 5)] .. " Aura") or "No aura yet"
	Kit.fit(Kit.text(top, { Size = UDim2.new(0.55, 0, 1, -4), Position = UDim2.fromOffset(12, 0), Text = "YOURS: " .. curName, TextXAlignment = Enum.TextXAlignment.Left, Outline = 2 }), 20, 10)
	local tog = Kit.button(top, lp:GetAttribute("AuraOn") == true and "SWITCH OFF" or "SWITCH ON", UDim2.fromOffset(140, 38), "purple", function()
		Net.Req:FireServer("auratoggle")
		task.delay(0.4, function()
			if win.Visible then
				showTab("collection")
			end
		end)
	end)
	tog.AnchorPoint = Vector2.new(1, 0.5)
	tog.Position = UDim2.new(1, -10, 0.5, 0)
	for t = 1, 5 do
		local card = Kit.card(list, t, UDim2.new(1, -8, 0, 62))
		card.LayoutOrder = t
		local unlocked = have >= t
		Kit.fit(Kit.text(card, { Size = UDim2.new(0.6, 0, 0, 30), Position = UDim2.fromOffset(16, 6), Text = TIER_NAMES[t] .. " Aura", TextXAlignment = Enum.TextXAlignment.Left, Outline = 3 }), 24, 12)
		Kit.text(card, { Size = UDim2.new(0.6, 0, 0, 20), Position = UDim2.fromOffset(16, 36), Text = unlocked and "Unlocked" or "Locked. Jump in the river (SPINS) to win one.", TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = unlocked and C(170, 255, 160) or C(200, 206, 240), Outline = 2 })
	end
end

-- collection tab has a second switch for auras (other threads can add more with Settings.addCollectionPage)
local collectionPages = { { "ITEMS", buildCollection }, { "AURAS", buildAuras } }
local collectionIdx = 1
function Settings.openAuras()
	collectionIdx = 2 -- the AURAS page of the collection tab
	Settings.open("collection")
end
function Settings.addCollectionPage(label, build)
	table.insert(collectionPages, { label, build })
end

Settings.addTab("settings", "SETTINGS", "ui:settings", buildSettings)
Settings.addTab("collection", "COLLECTION", "ui:stash", function(page)
	local bar = make("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 }, page)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }, bar)
	local body = make("Frame", { Size = UDim2.new(1, 0, 1, -40), Position = UDim2.fromOffset(0, 40), BackgroundTransparency = 1 }, page)
	local function show(i)
		collectionIdx = i
		Kit.clear(body)
		collectionPages[i][2](body)
	end
	for i, cp in collectionPages do
		local b = Kit.button(bar, cp[1], UDim2.fromOffset(110, 34), i == collectionIdx and "orange" or "dark", function()
			collectionIdx = i -- rebuild the tab so the highlighted switch is right
			showTab("collection")
		end)
		b.TextSize = 15
	end
	show(math.min(collectionIdx, #collectionPages))
end)
Settings.addTab("help", "HELP", "ui:quest", buildHelp)

-- new item found: ping the Menu button
local menuPing
R.CollectionNew.OnClientEvent:Connect(function(id)
	local def = Config.Items[id]
	if def and menuPing then
		menuPing.Visible = true
	end
	if def and Config.Rarities[def.rarity].order >= 2 then
		UI.notify("New in your Collection: " .. def.name, C(190, 240, 255))
	end
end)
Prefs.onMeta(function()
	if win.Visible and current then
		showTab(current)
	end
end)

-- ===== dock: the Bag and Menu buttons, always on screen =====
local dock = make("Frame", { Name = "Dock", Size = UDim2.fromOffset(216, 56), Position = UDim2.fromOffset(10, 96), BackgroundTransparency = 1 }, dockGui)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, dock)
local function dockButton(label, icon, color, order, onClick)
	local b = Kit.button(dock, "", UDim2.fromOffset(60, 56), color, onClick)
	b.LayoutOrder = order
	Kit.art(b, icon, nil, { Size = UDim2.fromOffset(40, 40), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 1), ZIndex = 6 })
	Kit.text(b, { Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 1, -18), Text = label, TextSize = 12, ZIndex = 7, Outline = 2 })
	return b
end
dockButton("BAG", "ui:stash", "orange", 1, function()
	UI.toggleBag()
end)
local menuBtn = dockButton("MENU", "ui:settings", "blue", 2, function()
	if menuPing then
		menuPing.Visible = false
	end
	Settings.toggle()
end)
dockButton("AURAS", "ui:lotus", "purple", 3, function()
	Settings.openAuras()
end)
menuPing = make("Frame", { Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, -10, 0, -6), BackgroundColor3 = C(255, 70, 70), BorderSizePixel = 0, Visible = false, ZIndex = 9 }, menuBtn)
Kit.corner(menuPing, UDim.new(0.5, 0))
Kit.stroke(menuPing, 2.5)

-- keys: B bag, M menu. Gamepad: D-pad up / down
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.B or input.KeyCode == Enum.KeyCode.DPadUp then
		UI.toggleBag()
	elseif input.KeyCode == Enum.KeyCode.M or input.KeyCode == Enum.KeyCode.DPadDown then
		Settings.toggle()
	end
end)

-- the controller can reach every button in an open window
GuiService.AutoSelectGuiEnabled = true
GuiService.GuiNavigationEnabled = true

R.Demo.OnClientEvent:Connect(function(what)
	if what == "menu" then
		Settings.open("settings")
	elseif what == "collection" then
		Settings.open("collection")
	end
end)

Settings.win = win
Settings.dock = dock
return Settings
