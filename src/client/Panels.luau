-- Progression UI: XP bar and level-ups, Vault + Skills panel, dealer spin panel with reel,
-- character creator, clothes shop, melee and butter-launcher buttons. All built in code.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local UI = require(script.Parent.UI)
local Kit = require(script.Parent.Kit)
local Assets = require(ReplicatedStorage.Shared.Assets)

local lp = Players.LocalPlayer
local Panels = {}
local C = Color3.fromRGB
local state = { items = {}, vault = {}, styles = {}, level = 1, xp = 0, xpNeeded = 100 }

local gui = Instance.new("ScreenGui")
gui.Name = "ProgressUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = lp:WaitForChild("PlayerGui")
local function make(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end
local scaleObj = make("UIScale", { Scale = 1 }, gui)
local function fitScale()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scaleObj.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.62, 1)
end
fitScale()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitScale)
end

local function button(parent, txt, size, pos, color, onClick)
	local b = Kit.button(parent, txt, size, color or "orange", onClick)
	b.Position = pos
	return b
end
local registerPanel = UI.register
local function window(w, h, title, color, icon, noClose)
	local f, content, titleLabel = Kit.window(gui, { size = Vector2.new(w, h), title = title, color = color, icon = icon, noClose = noClose })
	UI.register(f)
	return f, content, titleLabel
end
local clear = Kit.clear
local GOLD = C(255, 224, 110)
local SOFT = C(200, 206, 240)

-- ===== XP bar (under the wallet) =====
local xpBar, xpFill = Kit.bar(gui, UDim2.fromOffset(190, 20), "blue")
xpBar.Position = UDim2.fromOffset(50, 90)
local xpText = Kit.text(xpBar, { Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(20, 0), Text = "", TextSize = 12, Outline = 2, ZIndex = 3 })
local lvBadge = make("Frame", { Size = UDim2.fromOffset(38, 38), Position = UDim2.fromOffset(-24, -9), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 4 }, xpBar)
Kit.corner(lvBadge, UDim.new(0.5, 0))
Kit.fill(lvBadge, "blue")
Kit.stroke(lvBadge, 3)
local lvText = Kit.fit(Kit.text(lvBadge, { Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 3), Text = "1", Outline = 2.5, ZIndex = 5 }), 20, 9)

R.StateUpdate.OnClientEvent:Connect(function(s)
	state = s
	state.items, state.vault, state.styles = s.items or {}, s.vault or {}, s.styles or {}
	Kit.tween(xpFill, 0.35, { Size = UDim2.fromScale(math.clamp((s.xp or 0) / math.max(1, s.xpNeeded or 100), 0, 1), 1) })
	xpText.Text = ("%d / %d XP"):format(s.xp or 0, s.xpNeeded or 100)
	lvText.Text = tostring(s.level or 1)
	Panels.refresh()
end)

R.LevelUp.OnClientEvent:Connect(function(level, reward)
	UI.confetti(120)
	UI.playSound(Config.Sounds.reveal, 1)
	local holder = make("Frame", { Size = UDim2.fromOffset(560, 150), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.24), BackgroundTransparency = 1, ZIndex = 12 }, gui)
	local burst = make("ImageLabel", { Size = UDim2.fromOffset(420, 420), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), BackgroundTransparency = 1, Image = Assets.get("sunburst"), ImageColor3 = C(255, 214, 60), ImageTransparency = 0.3 }, holder)
	TweenService:Create(burst, TweenInfo.new(8, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 }):Play()
	Kit.fit(Kit.text(holder, { Size = UDim2.new(1, 0, 0, 90), Text = "LEVEL " .. level .. "!", TextColor3 = C(255, 226, 70), Outline = 6, Rotation = -3, ZIndex = 3 }), 84, 20)
	local pill = make("Frame", { Size = UDim2.fromOffset(400, 42), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 96), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 3 }, holder)
	Kit.corner(pill, UDim.new(0.5, 0))
	Kit.fill(pill, "green", true)
	Kit.stroke(pill, 3.5)
	Kit.fit(Kit.text(pill, { Size = UDim2.new(1, -24, 1, -10), Position = UDim2.fromOffset(12, 2), Text = ("+₹%s   +3 SKILL POINTS"):format(UI.commas(reward)), Outline = 2.5, ZIndex = 4 }), 22, 10)
	local sc = make("UIScale", { Scale = 0.2 }, holder)
	Kit.tween(sc, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(3, function()
		Kit.tween(sc, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.delay(0.3, function()
			holder:Destroy()
		end)
	end)
end)

-- ===== Vault / Skills window =====
local vault, vaultBody = window(660, 530, "VAULT & SKILLS", "purple", "item:gold_bar")
local tab = "carried"
local tabButtons = {}
for i, t in { { "carried", "CARRIED" }, { "vault", "VAULT" }, { "skills", "SKILLS" } } do
	local b = button(vaultBody, t[2], UDim2.fromOffset(200, 40), UDim2.fromOffset((i - 1) * 212, 0), "dark", function()
		tab = t[1]
		Panels.refresh()
	end)
	b.TextSize = 19
	tabButtons[t[1]] = b
end
local vaultNote = Kit.text(vaultBody, { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(2, 46), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD, TextSize = 14, Text = "Getting knocked out drops what you carry. The vault is 100% safe. Rupees are always safe." })
local vaultGrid = Kit.scroller(vaultBody, UDim2.new(1, 0, 1, -176), UDim2.fromOffset(0, 70), Vector2.new(92, 112), 9)
local vaultDetail = make("Frame", { Size = UDim2.new(1, 0, 0, 100), Position = UDim2.new(0, 0, 1, -100), BackgroundTransparency = 1 }, vaultBody)
local vaultList = Kit.scroller(vaultBody, UDim2.new(1, 0, 1, -70), UDim2.fromOffset(0, 70))
local vaultEmpty = Kit.text(vaultBody, { Size = UDim2.new(1, -40, 0, 60), Position = UDim2.fromOffset(20, 150), Text = "", TextSize = 22, TextWrapped = true, TextColor3 = SOFT, Visible = false })
local vaultPicked

local function header(text, order)
	local l = Kit.text(vaultList, { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 28), Text = text, TextSize = 19, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left })
	return l
end
local function equipRow(order, iconKey, emoji, name, blurb, owned, on, onEquip, lockedText)
	local row = Kit.row(vaultList, UDim2.new(1, 0, 0, 62))
	row.LayoutOrder = order
	Kit.tile(row, iconKey, emoji, owned and (on and 4 or 3) or 1, UDim2.fromOffset(52, 52)).Position = UDim2.fromOffset(6, 5)
	Kit.fit(Kit.text(row, { Size = UDim2.new(1, -250, 0, 28), Position = UDim2.fromOffset(68, 5), Text = name, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2 }), 20, 10)
	Kit.fit(Kit.text(row, { Size = UDim2.new(1, -250, 0, 20), Position = UDim2.fromOffset(68, 34), Text = blurb, TextColor3 = SOFT, TextXAlignment = Enum.TextXAlignment.Left, Outline = 2, ZIndex = 2 }), 14, 8)
	if owned then
		local b = button(row, on and "EQUIPPED" or "EQUIP", UDim2.fromOffset(150, 44), UDim2.new(1, -160, 0.5, -22), on and "green" or "orange", onEquip)
		b.TextSize = 18
	else
		Kit.art(row, "ui:lock", "", { Size = UDim2.fromOffset(38, 38), Position = UDim2.new(1, -168, 0.5, -19), ZIndex = 2 })
		Kit.fit(Kit.text(row, { Size = UDim2.fromOffset(116, 40), Position = UDim2.new(1, -126, 0.5, -20), Text = lockedText, TextColor3 = SOFT, TextWrapped = true, ZIndex = 2 }), 15, 9)
	end
end

local function refreshSkills()
	local order = 0
	local function nxt()
		order += 1
		return order
	end
	local pts = state.points or 0
	local top = Kit.row(vaultList, UDim2.new(1, 0, 0, 50))
	top.LayoutOrder = nxt()
	Kit.fit(Kit.text(top, { Size = UDim2.new(0.5, -10, 1, -12), Position = UDim2.fromOffset(12, 5), Text = "SKILL POINTS: " .. pts, TextColor3 = pts > 0 and C(150, 255, 140) or GOLD, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2 }), 24, 10)
	Kit.fit(Kit.text(top, { Size = UDim2.new(0.5, -10, 1, -18), Position = UDim2.new(0.5, 0, 0, 8), Text = ("Income x%.2f   Rebirths %d   3 points per level"):format(state.mult or 1, state.rebirths or 0), TextColor3 = SOFT, TextXAlignment = Enum.TextXAlignment.Right, Outline = 2, ZIndex = 2 }), 14, 8)
	for _, key in Config.STAT_ORDER do
		local row = Kit.row(vaultList, UDim2.new(1, 0, 0, 58))
		row.LayoutOrder = nxt()
		local have = (state.stats or {})[key] or 0
		Kit.text(row, { Size = UDim2.fromOffset(170, 26), Position = UDim2.fromOffset(12, 5), Text = string.upper(Config.STAT_NAMES[key]), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2 })
		Kit.fit(Kit.text(row, { Size = UDim2.new(1, -300, 0, 18), Position = UDim2.fromOffset(12, 33), Text = Config.STAT_BLURB[key], TextColor3 = SOFT, TextXAlignment = Enum.TextXAlignment.Left, Outline = 2, ZIndex = 2 }), 14, 8)
		local cap = (Config.STAT_MAX and Config.STAT_MAX[key]) or 30
		local back, fill = Kit.bar(row, UDim2.fromOffset(170, 18), have >= cap and "yellow" or "green")
		back.Position = UDim2.new(1, -262, 0, 9)
		fill.Size = UDim2.fromScale(math.clamp(have / cap, 0, 1), 1)
		Kit.text(row, { Size = UDim2.fromOffset(170, 18), Position = UDim2.new(1, -262, 0, 31), Text = have .. " / " .. cap, TextSize = 14, Outline = 2, ZIndex = 2 })
		local plus = button(row, "+", UDim2.fromOffset(64, 44), UDim2.new(1, -74, 0.5, -22), pts > 0 and have < cap and "green" or "grey", function()
			R.SpendPoint:FireServer(key)
		end)
		plus.TextSize = 30
		plus.Active = pts > 0 and have < cap
	end
	local rebirth = button(vaultList, "REBIRTH  (reset for a permanent income bonus)", UDim2.new(1, 0, 0, 46), UDim2.new(), "purple", function()
		R.Rebirth:FireServer()
	end)
	rebirth.LayoutOrder = nxt()
	rebirth.TextSize = 18
	header("DAILY QUESTS", nxt())
	for _, q in state.daily or {} do
		local row = Kit.row(vaultList, UDim2.new(1, 0, 0, 44))
		row.LayoutOrder = nxt()
		Kit.fit(Kit.text(row, { Size = UDim2.new(1, -260, 1, -14), Position = UDim2.fromOffset(12, 6), Text = Kit.clean(q.text), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2 }), 17, 9)
		local back, fill = Kit.bar(row, UDim2.fromOffset(120, 16), q.done and "yellow" or "blue")
		back.Position = UDim2.new(1, -240, 0.5, -8)
		fill.Size = UDim2.fromScale(math.clamp(q.prog / math.max(1, q.need), 0, 1), 1)
		Kit.text(row, { Size = UDim2.fromOffset(108, 30), Position = UDim2.new(1, -114, 0.5, -15), Text = q.done and "DONE!" or ("₹" .. UI.commas(q.rupees)), TextSize = 18, TextColor3 = q.done and C(150, 255, 140) or GOLD, ZIndex = 2 })
	end
	header("SPECIAL ABILITY  (key 1)", nxt())
	local anyAb = false
	for key, def in Config.Abilities do
		if (state.abilities or {})[key] then
			anyAb = true
			equipRow(nxt(), "ability:" .. key, def.emoji, def.name, def.blurb .. "  (" .. def.cooldown .. "s)", true, state.ability == key, function()
				R.EquipAbility:FireServer(key)
			end)
		end
	end
	if not anyAb then
		Kit.text(vaultList, { LayoutOrder = nxt(), Size = UDim2.new(1, 0, 0, 26), Text = "None yet. Spin at the Swami of Powers.", TextSize = 16, TextColor3 = SOFT, TextXAlignment = Enum.TextXAlignment.Left })
	end
	header("FIGHTING STYLES", nxt())
	local keys = {}
	for key in Config.Styles do
		table.insert(keys, key)
	end
	table.sort(keys, function(a, b)
		local ha, hb = state.styles[a] and 1 or 0, state.styles[b] and 1 or 0
		if ha ~= hb then
			return ha > hb
		end
		return a < b
	end)
	for _, key in keys do
		local def = Config.Styles[key]
		equipRow(nxt(), "style:" .. key, def.emoji, def.name, def.blurb, state.styles[key], state.style == key, function()
			R.EquipStyle:FireServer(key)
		end, "Guru Ji spin")
	end
end

function Panels.refresh()
	if not vault.Visible then
		return
	end
	for k, b in tabButtons do
		Kit.recolor(b, k == tab and "orange" or "dark")
	end
	clear(vaultGrid)
	clear(vaultDetail)
	clear(vaultList)
	local skills = tab == "skills"
	vaultList.Visible = skills
	vaultGrid.Visible = not skills
	vaultDetail.Visible = not skills
	vaultNote.Visible = not skills
	vaultEmpty.Visible = false
	if skills then
		vaultList.Position = UDim2.fromOffset(0, 48)
		vaultList.Size = UDim2.new(1, 0, 1, -48)
		refreshSkills()
		return
	end
	local src = tab == "vault" and state.vault or state.items
	local ids = {}
	for id in src do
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
	if #ids == 0 then
		vaultEmpty.Visible = true
		vaultEmpty.Text = tab == "vault" and "The vault is empty. Store your loot while you are at home!" or "You are carrying nothing."
		return
	end
	if not (vaultPicked and src[vaultPicked]) then
		vaultPicked = ids[1]
	end
	for i, id in ids do
		UI.itemCell(vaultGrid, id, src[id], id == vaultPicked, function()
			vaultPicked = id
			Panels.refresh()
		end).LayoutOrder = i
	end
	local def, n = Config.Items[vaultPicked], src[vaultPicked]
	local tier = UI.itemTier(def)
	local card = Kit.card(vaultDetail, tier, UDim2.new(1, -4, 1, -6))
	card.Position = UDim2.fromOffset(2, 4)
	Kit.tile(card, "item:" .. vaultPicked, def.emoji, tier, UDim2.fromOffset(78, 78), n > 1 and ("x" .. n) or nil).Position = UDim2.fromOffset(8, 8)
	Kit.fit(Kit.text(card, { Size = UDim2.new(1, -420, 0, 34), Position = UDim2.fromOffset(98, 14), Text = def.name, TextXAlignment = Enum.TextXAlignment.Left, Outline = 3, ZIndex = 3 }), 26, 12)
	Kit.text(card, { Size = UDim2.new(1, -420, 0, 20), Position = UDim2.fromOffset(98, 50), Text = string.upper(def.rarity) .. "   ₹" .. UI.commas(def.value), TextSize = 16, TextColor3 = Kit.tierHot[tier], TextXAlignment = Enum.TextXAlignment.Left, Outline = 2, ZIndex = 3 })
	local toVault = tab ~= "vault"
	local picked = vaultPicked
	local one = button(card, toVault and "STORE 1" or "TAKE 1", UDim2.fromOffset(140, 54), UDim2.new(1, -300, 0.5, -27), "blue", function()
		R.VaultMove:FireServer(picked, 1, toVault)
	end)
	one.ZIndex = 3
	one.TextSize = 20
	local all = button(card, toVault and "STORE ALL" or "TAKE ALL", UDim2.fromOffset(140, 54), UDim2.new(1, -152, 0.5, -27), "green", function()
		R.VaultMove:FireServer(picked, n, toVault)
	end)
	all.ZIndex = 3
	all.TextSize = 20
end

-- ===== Side buttons =====
local function sideButton(txt, _, onClick)
	return UI.addAction(txt, onClick)
end
sideButton("Vault (V)", -330, function()
	vault.Visible = not vault.Visible
	Panels.refresh()
end)
sideButton("Shutter", -388, function()
	R.Shutter:FireServer()
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.V then
		vault.Visible = not vault.Visible
		Panels.refresh()
	end
end)

-- ===== Dealer spin window lives in SpinUI (the spin itself plays in SpinShow) =====
local SpinUI = require(script.Parent.SpinUI)
SpinUI.register(registerPanel)

-- ===== Clothes shop =====
local shop, shopBody = window(580, 520, "FASHION TAILOR", "pink", "fashion:neon_kurta")
local _, shopMoney = Kit.chip(shopBody, "item:rupees", "₹", "0", UDim2.fromOffset(170, 34))
local shopList = Kit.scroller(shopBody, UDim2.new(1, 0, 1, -44), UDim2.fromOffset(0, 44))
local function showShop(data)
	shopMoney.Text = "₹" .. UI.commas(data.rupees)
	clear(shopList)
	local worn = {}
	for _, id in data.outfit do
		worn[id] = true
	end
	for i, w in data.list do
		if w.spinOnly and not data.owned[w.id] then
			continue
		end
		local row = Kit.row(shopList, UDim2.new(1, 0, 0, 58))
		row.LayoutOrder = i
		local x = 12
		if Assets.icon("fashion:" .. w.id) then
			Kit.tile(row, "fashion:" .. w.id, nil, w.spinOnly and 4 or 2, UDim2.fromOffset(48, 48)).Position = UDim2.fromOffset(6, 5)
			x = 64
		end
		Kit.fit(Kit.text(row, { Size = UDim2.new(1, -x - 190, 0, 28), Position = UDim2.fromOffset(x, 5), Text = Kit.clean(w.label), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2 }), 20, 10)
		Kit.text(row, { Size = UDim2.new(1, -x - 190, 0, 18), Position = UDim2.fromOffset(x, 34), Text = string.upper(tostring(w.slot)), TextSize = 13, TextColor3 = SOFT, TextXAlignment = Enum.TextXAlignment.Left, Outline = 2, ZIndex = 2 })
		if data.owned[w.id] then
			local on = worn[w.id]
			button(row, on and "TAKE OFF" or "WEAR", UDim2.fromOffset(160, 44), UDim2.new(1, -170, 0.5, -22), on and "red" or "green", function()
				if on then
					R.EquipClothes:FireServer(nil, w.slot)
				else
					R.EquipClothes:FireServer(w.id)
				end
			end).TextSize = 18
		else
			button(row, "BUY ₹" .. UI.commas(w.price), UDim2.fromOffset(160, 44), UDim2.new(1, -170, 0.5, -22), data.rupees >= w.price and "blue" or "grey", function()
				R.BuyClothes:FireServer(w.id)
			end).TextSize = 18
		end
	end
	shop.Visible = true
end
R.Wardrobe.OnClientEvent:Connect(function(data)
	if shop.Visible then
		showShop(data)
	end
end)

local showMarket -- defined further down; declared here so the handler below can see it
R.OpenPanel.OnClientEvent:Connect(function(kind, data)
	if kind == "spin" then
		SpinUI.show(data)
	elseif kind == "clothes" then
		showShop(data)
	elseif kind == "market" then
		showMarket(data)
	end
end)

-- ===== Trade Bazaar (player market) =====
local market, marketBody = window(720, 540, "TRADE BAZAAR", "teal", "ui:shop")
local _, marketMoney = Kit.chip(marketBody, "item:rupees", "₹", "0", UDim2.fromOffset(170, 34))
local marketTax = Kit.text(marketBody, { Size = UDim2.fromOffset(200, 30), Position = UDim2.fromOffset(182, 2), Text = "", TextSize = 14, TextColor3 = SOFT, TextXAlignment = Enum.TextXAlignment.Left })
Kit.text(marketBody, { Size = UDim2.fromOffset(300, 22), Position = UDim2.fromOffset(2, 42), Text = "YOUR ITEMS  (tap one to sell)", TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD })
Kit.text(marketBody, { Size = UDim2.fromOffset(300, 22), Position = UDim2.new(0, 318, 0, 42), Text = "FOR SALE", TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD })
local myList = Kit.scroller(marketBody, UDim2.new(0, 306, 1, -126), UDim2.fromOffset(0, 66), Vector2.new(88, 108), 8)
local saleList = Kit.scroller(marketBody, UDim2.new(1, -316, 1, -66), UDim2.fromOffset(316, 66))
local saleEmpty = Kit.text(marketBody, { Size = UDim2.new(1, -340, 0, 60), Position = UDim2.fromOffset(328, 130), Text = "Nothing for sale right now. Be the first!", TextSize = 18, TextWrapped = true, TextColor3 = SOFT, Visible = false })
local picked = nil
local priceBox = Kit.input(marketBody, "₹ price", UDim2.fromOffset(120, 46))
priceBox.Position = UDim2.new(0, 2, 1, -50)
local listBtn = button(marketBody, "LIST IT", UDim2.fromOffset(176, 50), UDim2.new(0, 130, 1, -52), "green", function()
	local price = tonumber(priceBox.Text)
	if picked and price then
		R.MarketList:FireServer(picked, math.floor(price))
	else
		UI.notify("Pick one of your items and type a price first!", C(255, 200, 120))
	end
end)
listBtn.TextSize = 20
function showMarket(data)
	marketMoney.Text = "₹" .. UI.commas(data.rupees)
	marketTax.Text = ("%d%% tax on sales"):format(data.tax * 100)
	clear(myList)
	clear(saleList)
	local stillHave = false
	for i, it in data.items do
		stillHave = stillHave or it.id == picked
		UI.itemCell(myList, it.id, it.n, picked == it.id, function()
			picked = it.id
			showMarket(data)
		end).LayoutOrder = i
	end
	if not stillHave then
		picked = nil
	end
	saleEmpty.Visible = #data.listings == 0
	for i, l in data.listings do
		local tier = UI.itemTier(Config.Items[l.item])
		local row = Kit.card(saleList, tier, UDim2.new(1, 0, 0, 62))
		row.LayoutOrder = i
		Kit.tile(row, "item:" .. tostring(l.item), l.emoji, tier, UDim2.fromOffset(52, 52)).Position = UDim2.fromOffset(5, 5)
		Kit.fit(Kit.text(row, { Size = UDim2.new(1, -190, 0, 26), Position = UDim2.fromOffset(64, 5), Text = l.name, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }), 18, 9)
		Kit.fit(Kit.text(row, { Size = UDim2.new(1, -190, 0, 20), Position = UDim2.fromOffset(64, 34), Text = ("₹%s  from %s"):format(UI.commas(l.price), l.seller), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(170, 255, 160), Outline = 2, ZIndex = 3 }), 15, 8)
		local b = button(row, l.mine and "CANCEL" or "BUY", UDim2.fromOffset(110, 44), UDim2.new(1, -118, 0.5, -22), l.mine and "red" or "green", function()
			if l.mine then
				R.MarketCancel:FireServer(l.id)
			else
				R.MarketBuy:FireServer(l.id)
			end
		end)
		b.TextSize = 18
		b.ZIndex = 3
	end
	market.Visible = true
end
R.MarketData.OnClientEvent:Connect(function(data)
	if market.Visible then
		showMarket(data)
	end
end)

-- ===== Character creator =====
local creator, creatorBody = window(580, 560, "CREATE YOUR HUSTLER", "green", "ui:crown", true)
R.ShowCreator.OnClientEvent:Connect(function(opts)
	clear(creatorBody)
	creator.Visible = true
	local pick = { first = math.random(#opts.first), last = math.random(#opts.last), skin = 4, build = 2, hair = 1, beard = 1, face = 1 }
	local rows = {
		{ "first", "FIRST NAME", opts.first }, { "last", "LAST NAME", opts.last }, { "skin", "SKIN TONE", opts.skins },
		{ "build", "BUILD", opts.builds }, { "hair", "HAIR", opts.hairs }, { "beard", "BEARD", opts.beards }, { "face", "FACE", opts.faces },
	}
	local y = 4
	for _, r in rows do
		local key, name, list = r[1], r[2], r[3]
		Kit.text(creatorBody, { Size = UDim2.fromOffset(150, 44), Position = UDim2.fromOffset(4, y), Text = name, TextSize = 19, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left })
		local box = Kit.row(creatorBody, UDim2.fromOffset(260, 44))
		box.Position = UDim2.fromOffset(214, y)
		local val = Kit.fit(Kit.text(box, { Size = UDim2.new(1, -16, 1, -10), Position = UDim2.fromOffset(8, 4), Text = "", ZIndex = 2 }), 22, 10)
		local swatch = make("Frame", { Size = UDim2.new(1, -24, 1, -18), Position = UDim2.fromOffset(12, 9), BorderSizePixel = 0, Visible = false, ZIndex = 2 }, box)
		Kit.corner(swatch, 6)
		Kit.stroke(swatch, 2.5)
		local function show()
			local v = list[pick[key]]
			if typeof(v) == "Color3" then
				swatch.Visible = true
				swatch.BackgroundColor3 = v
			else
				val.Text = tostring(v)
			end
		end
		show()
		button(creatorBody, "<", UDim2.fromOffset(48, 44), UDim2.fromOffset(158, y), "blue", function()
			pick[key] = (pick[key] - 2) % #list + 1
			show()
		end).TextSize = 26
		button(creatorBody, ">", UDim2.fromOffset(48, 44), UDim2.fromOffset(482, y), "blue", function()
			pick[key] = pick[key] % #list + 1
			show()
		end).TextSize = 26
		y += 54
	end
	local go = button(creatorBody, "START HUSTLING", UDim2.new(1, -8, 0, 64), UDim2.new(0, 4, 1, -68), "green", function()
		R.CreateCharacter:FireServer(pick.first, pick.last, pick.skin, pick.build, pick.hair, pick.beard, pick.face)
		creator.Visible = false
	end)
	Kit.pulse(go)
end)

-- ===== AQI meter (information only) =====
local aqiChip = make("Frame", { Size = UDim2.fromOffset(190, 22), Position = UDim2.fromOffset(50, 118), BackgroundColor3 = C(18, 16, 40), BackgroundTransparency = 0.1, BorderSizePixel = 0 }, gui)
Kit.corner(aqiChip, UDim.new(0.5, 0))
Kit.stroke(aqiChip, 3)
local aqiLabel = Kit.fit(Kit.text(aqiChip, { Size = UDim2.new(1, -16, 1, -4), Position = UDim2.fromOffset(8, 1), Text = "AIR ...", Outline = 2 }), 13, 8)
local lastAqi, lastAqiName = 150, ""
local function showAqi()
	if lp:GetAttribute("Indoors") then
		aqiLabel.Text = ("INDOORS  ·  SAFE AIR  ·  %d OUTSIDE"):format(lastAqi)
		aqiLabel.TextColor3 = C(130, 255, 160)
		return
	end
	local v = lastAqi
	if lp:GetAttribute("AuraSafe") then
		aqiLabel.Text = ("AURA SHIELD  ·  AIR %d  ·  SAFE FOR YOU"):format(v)
		aqiLabel.TextColor3 = C(130, 255, 160)
		return
	end
	aqiLabel.Text = string.upper(("AIR %d  ·  %s"):format(v, Kit.clean(lastAqiName)))
	aqiLabel.TextColor3 = v < 150 and C(255, 235, 120) or v < 250 and C(255, 170, 70) or v < 350 and C(255, 100, 90) or C(200, 90, 200)
end
R.AQI.OnClientEvent:Connect(function(v, name)
	lastAqi, lastAqiName = v, name
	showAqi()
end)
lp:GetAttributeChangedSignal("Indoors"):Connect(showAqi)
lp:GetAttributeChangedSignal("AuraSafe"):Connect(showAqi)

-- ===== Story pointer: a floating marker above the target with the distance =====
local pointerPart, pointerGui, pointerText
local pointerBase
R.Pointer.OnClientEvent:Connect(function(pos, text)
	if pointerPart then
		pointerPart:Destroy()
		pointerPart = nil
	end
	if typeof(pos) ~= "Vector3" then
		return
	end
	pointerBase = pos + Vector3.new(0, 18, 0)
	pointerPart = make("Part", { Anchored = true, CanCollide = false, CanQuery = false, Transparency = 1, Size = Vector3.new(1, 1, 1), Position = pointerBase }, workspace)
	pointerGui = make("BillboardGui", { Size = UDim2.fromOffset(240, 80), AlwaysOnTop = true, MaxDistance = 5000, Adornee = pointerPart }, pointerPart)
	pointerText = Kit.fit(Kit.text(pointerGui, { Size = UDim2.fromScale(1, 1), Text = "", TextColor3 = C(255, 235, 90), Outline = 3 }), 30, 12)
	pointerText:SetAttribute("Label", Kit.clean(text or "Objective"))
end)
task.spawn(function()
	while true do
		task.wait(0.15)
		if pointerPart and pointerPart.Parent and pointerText then
			local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
			if hrp then
				local d = (hrp.Position - pointerBase).Magnitude
				pointerPart.Position = pointerBase + Vector3.new(0, math.sin(os.clock() * 3) * 1.5, 0)
				pointerText.Text = ("%s\n%dm ▼"):format(pointerText:GetAttribute("Label") or "", math.floor(d))
				pointerGui.Enabled = d > 12 and not lp:GetAttribute("Cinematic")
			end
		end
	end
end)

-- ===== Story dialogue lives in DialogUI =====
require(script.Parent.DialogUI)

return Panels
