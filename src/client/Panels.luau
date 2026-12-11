-- Progression UI: XP bar and level-ups, Vault + Skills panel, dealer spin panel with reel,
-- character creator, clothes shop, melee and butter-launcher buttons. All built in code.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local UI = require(script.Parent.UI)

local lp = Players.LocalPlayer
local camera = workspace.CurrentCamera
local mouse = lp:GetMouse()
local Panels = {}
local C = Color3.fromRGB
local state = { items = {}, vault = {}, styles = {}, level = 1, xp = 0, xpNeeded = 100 }

local gui = Instance.new("ScreenGui")
gui.Name = "ProgressUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5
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

local function corner(p, r)
	make("UICorner", { CornerRadius = UDim.new(0, r or 10) }, p)
end
local function label(parent, props)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or Enum.Font.FredokaOne
	props.TextScaled = props.TextScaled == nil and true or props.TextScaled
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	return make("TextLabel", props, parent)
end
local function button(parent, txt, size, pos, color, onClick)
	local b = make("TextButton", { Size = size, Position = pos, BackgroundColor3 = color or C(230, 130, 40), Text = txt, Font = Enum.Font.FredokaOne, TextSize = 18, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = true }, parent)
	corner(b, 10)
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b
end
local allPanels = {}
local function panel(w, h)
	local f = make("Frame", { Size = UDim2.fromOffset(w, h), Position = UDim2.new(0.5, -w / 2, 0.5, -h / 2), BackgroundColor3 = C(34, 28, 24), BackgroundTransparency = 0.05, Visible = false }, gui)
	corner(f, 16)
	make("UIStroke", { Color = C(255, 190, 90), Thickness = 2 }, f)
	-- only one big panel open at a time (stops overlapping windows)
	table.insert(allPanels, f)
	f:GetPropertyChangedSignal("Visible"):Connect(function()
		if f.Visible then
			for _, other in allPanels do
				if other ~= f and other.Visible then
					other.Visible = false
				end
			end
		end
	end)
	return f
end
local function clear(f)
	for _, c in f:GetChildren() do
		if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then
			c:Destroy()
		end
	end
end
local function scroller(parent, size, pos)
	local s = make("ScrollingFrame", { Size = size, Position = pos, BackgroundTransparency = 1, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0 }, parent)
	make("UIListLayout", { Padding = UDim.new(0, 4) }, s)
	return s
end

-- ===== XP bar =====
local xpBar = make("Frame", { Size = UDim2.fromOffset(210, 16), Position = UDim2.fromOffset(10, 66), BackgroundColor3 = C(30, 25, 20), BackgroundTransparency = 0.15 }, gui)
corner(xpBar, 8)
local xpFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C(90, 200, 255) }, xpBar)
corner(xpFill, 8)
local xpText = label(xpBar, { Size = UDim2.fromScale(1, 1), Text = "Lv 1", TextScaled = false, TextSize = 12 })

R.StateUpdate.OnClientEvent:Connect(function(s)
	state = s
	state.items, state.vault, state.styles = s.items or {}, s.vault or {}, s.styles or {}
	xpFill.Size = UDim2.fromScale(math.clamp((s.xp or 0) / math.max(1, s.xpNeeded or 100), 0, 1), 1)
	xpText.Text = ("Lv %d   %d / %d XP"):format(s.level or 1, s.xp or 0, s.xpNeeded or 100)
	Panels.refresh()
end)

R.LevelUp.OnClientEvent:Connect(function(level, reward)
	UI.confetti(120)
	UI.playSound(Config.Sounds.reveal, 1)
	local b = label(gui, { Size = UDim2.fromOffset(520, 90), Position = UDim2.new(0.5, -260, 0.2, 0), BackgroundColor3 = C(255, 200, 60), BackgroundTransparency = 0.05, Text = ("LEVEL %d   +₹%d   +3 skill points"):format(level, reward), TextColor3 = C(60, 30, 0) })
	corner(b, 18)
	TweenService:Create(b, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, -260, 0.14, 0) }):Play()
	task.delay(3, function()
		TweenService:Create(b, TweenInfo.new(0.5), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
		task.delay(0.6, function()
			b:Destroy()
		end)
	end)
end)

-- ===== Vault / Skills panel =====
local vault = panel(440, 380)
label(vault, { Size = UDim2.new(1, -120, 0, 40), Position = UDim2.fromOffset(14, 8), Text = "🏠 Vault & Skills", TextXAlignment = Enum.TextXAlignment.Left })
button(vault, "X", UDim2.fromOffset(40, 36), UDim2.new(1, -52, 0, 10), C(170, 60, 60), function()
	vault.Visible = false
end)
local tab = "carried"
local tabButtons = {}
for i, t in { { "carried", "🎒 Carried" }, { "vault", "🏠 Vault" }, { "skills", "🥋 Skills" } } do
	tabButtons[t[1]] = button(vault, t[2], UDim2.fromOffset(150, 34), UDim2.fromOffset(14 + (i - 1) * 160, 54), C(80, 70, 60), function()
		tab = t[1]
		Panels.refresh()
	end)
end
local vaultNote = label(vault, { Size = UDim2.new(1, -28, 0, 22), Position = UDim2.fromOffset(14, 94), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(255, 220, 140), TextScaled = false, TextSize = 14, Text = "Dying drops carried items. Vault stuff is 100% safe. Rupees are always safe." })
local vaultList = scroller(vault, UDim2.new(1, -28, 1, -130), UDim2.fromOffset(14, 120))

function Panels.refresh()
	if not vault.Visible then
		return
	end
	for k, b in tabButtons do
		b.BackgroundColor3 = k == tab and C(230, 130, 40) or C(80, 70, 60)
	end
	clear(vaultList)
	if tab == "skills" then
		-- stat points
		local pts = state.points or 0
		label(vaultList, { Size = UDim2.new(1, -6, 0, 26), Text = ("Skill points to spend: %d"):format(pts), TextScaled = false, TextSize = 18, TextColor3 = pts > 0 and C(150, 255, 160) or C(255, 220, 140), TextXAlignment = Enum.TextXAlignment.Left })
		label(vaultList, { Size = UDim2.new(1, -6, 0, 18), Text = ("Income x%.2f  ·  Rebirths %d  ·  You get 3 points every level"):format(state.mult or 1, state.rebirths or 0), TextScaled = false, TextSize = 12, TextColor3 = C(190, 190, 190), TextXAlignment = Enum.TextXAlignment.Left })
		for _, key in Config.STAT_ORDER do
			local row = make("Frame", { Size = UDim2.new(1, -6, 0, 46), BackgroundColor3 = C(55, 50, 45) }, vaultList)
			corner(row, 8)
			local have = (state.stats or {})[key] or 0
			label(row, { Size = UDim2.new(0.7, 0, 0.55, 0), Position = UDim2.fromOffset(8, 2), Text = ("%s  %d/30"):format(Config.STAT_NAMES[key], have), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = false, TextSize = 17 })
			label(row, { Size = UDim2.new(0.72, 0, 0.4, 0), Position = UDim2.new(0, 8, 0.58, 0), Text = Config.STAT_BLURB[key], TextXAlignment = Enum.TextXAlignment.Left, TextScaled = false, TextSize = 12, TextColor3 = C(190, 190, 190) })
			local plus = button(row, "+", UDim2.new(0.2, 0, 0.7, 0), UDim2.new(0.76, 0, 0.15, 0), pts > 0 and C(60, 170, 90) or C(80, 80, 80), function()
				R.SpendPoint:FireServer(key)
			end)
			plus.Active = pts > 0
		end
		button(vaultList, "⭐ REBIRTH (reset for permanent income bonus)", UDim2.new(1, -6, 0, 34), UDim2.new(), C(160, 90, 200), function()
			R.Rebirth:FireServer()
		end).TextSize = 14
		-- daily quests
		label(vaultList, { Size = UDim2.new(1, -6, 0, 24), Text = "📅 Daily quests", TextScaled = false, TextSize = 17, TextColor3 = C(255, 220, 140) })
		for _, q in state.daily or {} do
			label(vaultList, { Size = UDim2.new(1, -6, 0, 22), Text = ("%s %s (%d/%d) ₹%d"):format(q.done and "✅" or "⬜", q.text, q.prog, q.need, q.rupees), TextScaled = false, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left })
		end
		label(vaultList, { Size = UDim2.new(1, -6, 0, 24), Text = "⚡ Special Ability (1 equipped, key 1)", TextScaled = false, TextSize = 17, TextColor3 = C(255, 220, 140) })
		local anyAb = false
		for key, def in Config.Abilities do
			if (state.abilities or {})[key] then
				anyAb = true
				local row = make("Frame", { Size = UDim2.new(1, -6, 0, 46), BackgroundColor3 = C(55, 50, 45) }, vaultList)
				corner(row, 8)
				label(row, { Size = UDim2.new(0.65, 0, 1, 0), Position = UDim2.fromOffset(8, 0), Text = def.emoji .. " " .. def.name .. " (" .. def.cooldown .. "s)", TextXAlignment = Enum.TextXAlignment.Left, TextScaled = false, TextSize = 15 })
				local on = state.ability == key
				button(row, on and "Equipped" or "Equip", UDim2.new(0.28, 0, 0.7, 0), UDim2.new(0.7, 0, 0.15, 0), on and C(60, 170, 90) or C(230, 130, 40), function()
					R.EquipAbility:FireServer(key)
				end)
			end
		end
		if not anyAb then
			label(vaultList, { Size = UDim2.new(1, -6, 0, 22), Text = "None yet. Spin at the Swami of Special Powers.", TextScaled = false, TextSize = 14, TextColor3 = C(200, 200, 200) })
		end
		for key, def in Config.Styles do
			local have = state.styles[key]
			local row = make("Frame", { Size = UDim2.new(1, -6, 0, 54), BackgroundColor3 = C(55, 50, 45) }, vaultList)
			corner(row, 8)
			label(row, { Size = UDim2.new(0.65, 0, 0.6, 0), Position = UDim2.fromOffset(8, 2), Text = def.emoji .. " " .. def.name, TextXAlignment = Enum.TextXAlignment.Left })
			label(row, { Size = UDim2.new(0.65, 0, 0.35, 0), Position = UDim2.new(0, 8, 0.62, 0), Text = def.blurb, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(200, 200, 200) })
			if have then
				local on = state.style == key
				button(row, on and "Equipped" or "Equip", UDim2.new(0.28, 0, 0.7, 0), UDim2.new(0.7, 0, 0.15, 0), on and C(60, 170, 90) or C(230, 130, 40), function()
					R.EquipStyle:FireServer(key)
				end)
			else
				label(row, { Size = UDim2.new(0.28, 0, 0.6, 0), Position = UDim2.new(0.7, 0, 0.2, 0), Text = "🔒 Guru spin", TextColor3 = C(180, 180, 180) })
			end
		end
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
		return Config.Items[a].value > Config.Items[b].value
	end)
	if #ids == 0 then
		label(vaultList, { Size = UDim2.new(1, -6, 0, 40), Text = tab == "vault" and "Vault is empty. Store stuff while at home!" or "You're carrying nothing.", TextColor3 = C(200, 200, 200) })
	end
	for _, id in ids do
		local def, n = Config.Items[id], src[id]
		local row = make("Frame", { Size = UDim2.new(1, -6, 0, 40), BackgroundColor3 = C(55, 50, 45) }, vaultList)
		corner(row, 8)
		label(row, { Size = UDim2.new(0.6, 0, 1, 0), Position = UDim2.fromOffset(6, 0), Text = ("%s %s x%d"):format(def.emoji, def.name, n), TextColor3 = Config.Rarities[def.rarity].color, TextXAlignment = Enum.TextXAlignment.Left })
		button(row, tab == "vault" and "Take 1" or "Store 1", UDim2.new(0.17, 0, 0.8, 0), UDim2.new(0.62, 0, 0.1, 0), C(60, 130, 200), function()
			R.VaultMove:FireServer(id, 1, tab ~= "vault")
		end)
		button(row, "All", UDim2.new(0.17, 0, 0.8, 0), UDim2.new(0.81, 0, 0.1, 0), C(60, 170, 90), function()
			R.VaultMove:FireServer(id, n, tab ~= "vault")
		end)
	end
end

-- ===== Side buttons =====
local function sideButton(txt, _, onClick)
	return UI.addAction(txt, onClick)
end
sideButton("🏠\nVault (V)", -330, function()
	vault.Visible = not vault.Visible
	Panels.refresh()
end)
sideButton("🔒\nShutter", -388, function()
	R.Shutter:FireServer()
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.V then
		vault.Visible = not vault.Visible
		Panels.refresh()
	end
end)

-- ===== Dealer spin panel =====
local spin = panel(440, 520)
local spinTitle = label(spin, { Size = UDim2.new(1, -80, 0, 44), Position = UDim2.fromOffset(14, 8), TextXAlignment = Enum.TextXAlignment.Left })
button(spin, "X", UDim2.fromOffset(40, 36), UDim2.new(1, -52, 0, 10), C(170, 60, 60), function()
	spin.Visible = false
end)
local spinCost = label(spin, { Size = UDim2.new(1, -28, 0, 26), Position = UDim2.fromOffset(14, 56), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(255, 220, 140), TextScaled = false, TextSize = 18 })
local reel = label(spin, { Size = UDim2.new(1, -28, 0, 80), Position = UDim2.fromOffset(14, 88), BackgroundColor3 = C(20, 16, 14), BackgroundTransparency = 0, Text = "🎰", TextSize = 56, TextScaled = false })
corner(reel, 12)
local oddsList = scroller(spin, UDim2.new(1, -28, 1, -300), UDim2.fromOffset(14, 176))
local spinNote = label(spin, { Size = UDim2.new(1, -28, 0, 36), Position = UDim2.new(0, 14, 1, -112), TextScaled = false, TextSize = 13, TextColor3 = C(200, 200, 200), Text = "", TextWrapped = true })
local spinGo = button(spin, "SPIN", UDim2.new(1, -28, 0, 56), UDim2.new(0, 14, 1, -66), C(60, 170, 90))
local methodHolder = make("Frame", { Size = UDim2.new(1, -28, 0, 150), Position = UDim2.new(0, 14, 1, -160), BackgroundTransparency = 1, Visible = false }, spin)
make("UIListLayout", { Padding = UDim.new(0, 4) }, methodHolder)
local current, spinning = nil, false

local function showSpin(data)
	current = data
	spinTitle.Text = data.title
	local unit = data.currency == "tickets" and (" 🎟️ Bazaar Ticket" .. (data.cost > 1 and "s" or "")) or " rupees"
	spinCost.Text = ("Cost: %s%s   |   You have: %d%s"):format(data.cost, unit, data.have, data.stock and ("   |   Stock: " .. data.stock) or "")
	clear(oddsList)
	label(oddsList, { Size = UDim2.new(1, -6, 0, 24), Text = "ODDS", TextColor3 = C(255, 220, 140), TextScaled = false, TextSize = 16 })
	for _, o in data.odds do
		local row = make("Frame", { Size = UDim2.new(1, -6, 0, 28), BackgroundColor3 = C(55, 50, 45) }, oddsList)
		corner(row, 6)
		label(row, { Size = UDim2.new(0.78, 0, 1, 0), Position = UDim2.fromOffset(6, 0), Text = o.label, TextXAlignment = Enum.TextXAlignment.Left, TextScaled = false, TextSize = 15 })
		label(row, { Size = UDim2.new(0.2, 0, 1, 0), Position = UDim2.new(0.78, 0, 0, 0), Text = o.pct .. "%", TextScaled = false, TextSize = 15, TextColor3 = C(150, 255, 160) })
	end
	spinNote.Text = data.note or ""
	for _, c in methodHolder:GetChildren() do
		if c:IsA("TextButton") then
			c:Destroy()
		end
	end
	methodHolder.Visible = data.methods ~= nil
	spinGo.Visible = data.methods == nil
	oddsList.Size = data.methods and UDim2.new(1, -28, 1, -360) or UDim2.new(1, -28, 1, -300)
	spinNote.Position = data.methods and UDim2.new(0, 14, 1, -200) or UDim2.new(0, 14, 1, -112)
	if data.methods then
		for _, m in data.methods do
			local b = button(methodHolder, m.label, UDim2.new(1, 0, 0, 34), UDim2.new(), C(60, 130, 200), function()
				if current and not spinning then
					spinning = true
					R.Spin:FireServer(current.id, m.id)
					task.delay(3, function()
						spinning = false
					end)
				end
			end)
			b.TextSize = 15
		end
	end
	spin.Visible = true
end

spinGo.Activated:Connect(function()
	if current and not spinning then
		spinning = true
		R.Spin:FireServer(current.id)
		task.delay(3, function()
			spinning = false
		end)
	end
end)

R.SpinResult.OnClientEvent:Connect(function(kind, labelText, emoji, symbols, data, strip, stripAt)
	task.spawn(function()
		spinning = true
		if strip and stripAt then
			local CARD = 96
			reel.Text = ""
			reel.ClipsDescendants = true
			local holder = make("Frame", { Size = UDim2.fromOffset(#strip * CARD, 80), BackgroundTransparency = 1, Position = UDim2.new(0.5, -CARD / 2 - 12, 0, 0) }, reel)
			for i, c in strip do
				local card = make("Frame", { Size = UDim2.fromOffset(CARD - 6, 74), Position = UDim2.fromOffset((i - 1) * CARD + 3, 3), BackgroundColor3 = c.rare and C(90, 60, 130) or C(50, 46, 42) }, holder)
				corner(card, 8)
				if c.rare then
					make("UIStroke", { Color = C(255, 210, 90), Thickness = 2 }, card)
				end
				label(card, { Size = UDim2.new(1, 0, 0.6, 0), Text = c.emoji, TextScaled = false, TextSize = 32 })
				label(card, { Size = UDim2.new(1, 0, 0.4, 0), Position = UDim2.new(0, 0, 0.6, 0), Text = c.pct .. "%", TextScaled = false, TextSize = 14, TextColor3 = C(150, 255, 160) })
			end
			-- centre marker
			local mark = make("Frame", { Size = UDim2.fromOffset(4, 80), Position = UDim2.new(0.5, -2, 0, 0), BackgroundColor3 = C(255, 90, 90), ZIndex = 5 }, reel)
			local half = reel.AbsoluteSize.X / 2
			holder.Position = UDim2.fromOffset(half, 0)
			local target = half - ((stripAt - 1) * CARD + CARD / 2) + math.random(-30, 30)
			local tw = TweenService:Create(holder, TweenInfo.new(4.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(target, 0) })
			tw:Play()
			task.spawn(function()
				for _ = 1, 26 do
					UI.playSound("rbxasset://sounds/electronicpingshort.wav", 0.2)
					task.wait(0.05 + _ * 0.006)
				end
			end)
			tw.Completed:Wait()
			local win = strip[stripAt]
			if win.rare then
				UI.confetti(70)
			end
			task.wait(0.4)
			mark:Destroy()
			holder:Destroy()
			reel.Text = emoji
			reel.TextSize = 56
		else
			for i = 1, 22 do
				reel.Text = symbols[math.random(#symbols)] or "🎰"
				UI.playSound("rbxasset://sounds/electronicpingshort.wav", 0.25)
				task.wait(0.04 + i * 0.012)
			end
			reel.Text = emoji
		end
		UI.playSound(Config.Sounds.reveal, 0.8)
		UI.notify("🎰 You got: " .. labelText, C(255, 230, 120))
		UI.confetti(40)
		spinning = false
		if data and spin.Visible then
			showSpin(data)
		end
	end)
end)

-- ===== Clothes shop =====
local shop = panel(440, 400)
label(shop, { Size = UDim2.new(1, -120, 0, 40), Position = UDim2.fromOffset(14, 8), Text = "🧵 Fashion Tailor", TextXAlignment = Enum.TextXAlignment.Left })
button(shop, "X", UDim2.fromOffset(40, 36), UDim2.new(1, -52, 0, 10), C(170, 60, 60), function()
	shop.Visible = false
end)
local shopMoney = label(shop, { Size = UDim2.new(1, -28, 0, 22), Position = UDim2.fromOffset(14, 52), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(120, 255, 140), TextScaled = false, TextSize = 16 })
local shopList = scroller(shop, UDim2.new(1, -28, 1, -90), UDim2.fromOffset(14, 78))
local function showShop(data)
	shopMoney.Text = "You have ₹" .. data.rupees
	clear(shopList)
	local worn = {}
	for _, id in data.outfit do
		worn[id] = true
	end
	for _, w in data.list do
		if w.spinOnly and not data.owned[w.id] then
			continue
		end
		local row = make("Frame", { Size = UDim2.new(1, -6, 0, 40), BackgroundColor3 = C(55, 50, 45) }, shopList)
		corner(row, 8)
		label(row, { Size = UDim2.new(0.55, 0, 1, 0), Position = UDim2.fromOffset(6, 0), Text = ("%s (%s)"):format(w.label, w.slot), TextXAlignment = Enum.TextXAlignment.Left })
		if data.owned[w.id] then
			local on = worn[w.id]
			button(row, on and "Take off" or "Wear", UDim2.new(0.3, 0, 0.8, 0), UDim2.new(0.68, 0, 0.1, 0), on and C(170, 90, 60) or C(60, 170, 90), function()
				if on then
					R.EquipClothes:FireServer(nil, w.slot)
				else
					R.EquipClothes:FireServer(w.id)
				end
			end)
		else
			button(row, "Buy ₹" .. w.price, UDim2.new(0.3, 0, 0.8, 0), UDim2.new(0.68, 0, 0.1, 0), C(60, 130, 200), function()
				R.BuyClothes:FireServer(w.id)
			end)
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
		showSpin(data)
	elseif kind == "clothes" then
		showShop(data)
	elseif kind == "market" then
		showMarket(data)
	end
end)

-- ===== Trade Bazaar (player market) =====
local market = panel(560, 480)
label(market, { Size = UDim2.new(1, -120, 0, 40), Position = UDim2.fromOffset(14, 8), Text = "🤝 Trade Bazaar", TextXAlignment = Enum.TextXAlignment.Left })
button(market, "X", UDim2.fromOffset(40, 36), UDim2.new(1, -52, 0, 10), C(170, 60, 60), function()
	market.Visible = false
end)
local marketInfo = label(market, { Size = UDim2.new(1, -28, 0, 22), Position = UDim2.fromOffset(14, 50), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(120, 255, 140), TextScaled = false, TextSize = 15 })
label(market, { Size = UDim2.new(0.5, -20, 0, 22), Position = UDim2.fromOffset(14, 76), Text = "Your items (tap to pick)", TextScaled = false, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(255, 220, 140) })
label(market, { Size = UDim2.new(0.5, -20, 0, 22), Position = UDim2.new(0.5, 6, 0, 76), Text = "For sale", TextScaled = false, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(255, 220, 140) })
local myList = scroller(market, UDim2.new(0.5, -20, 1, -190), UDim2.fromOffset(14, 100))
local saleList = scroller(market, UDim2.new(0.5, -20, 1, -112), UDim2.new(0.5, 6, 0, 100))
local picked = nil
local priceBox = make("TextBox", { Size = UDim2.new(0.5, -20, 0, 34), Position = UDim2.new(0, 14, 1, -84), BackgroundColor3 = C(55, 50, 45), TextColor3 = C(255, 255, 255), PlaceholderText = "Price in ₹", Text = "", TextSize = 18, Font = Enum.Font.GothamBold, ClearTextOnFocus = false }, market)
corner(priceBox, 8)
local listBtn = button(market, "List picked item", UDim2.new(0.5, -20, 0, 34), UDim2.new(0, 14, 1, -44), C(60, 170, 90), function()
	local price = tonumber(priceBox.Text)
	if picked and price then
		R.MarketList:FireServer(picked, math.floor(price))
	end
end)
listBtn.TextSize = 16
function showMarket(data)
	marketInfo.Text = ("You have ₹%d  |  %d%% tax on sales"):format(data.rupees, data.tax * 100)
	clear(myList)
	clear(saleList)
	for _, it in data.items do
		local b = button(myList, ("%s %s x%d"):format(it.emoji, it.name, it.n), UDim2.new(1, -6, 0, 34), UDim2.new(), picked == it.id and C(230, 130, 40) or C(70, 64, 58), function()
			picked = it.id
			showMarket(data)
		end)
		b.TextSize = 14
	end
	for _, l in data.listings do
		local row = make("Frame", { Size = UDim2.new(1, -6, 0, 50), BackgroundColor3 = C(55, 50, 45) }, saleList)
		corner(row, 8)
		label(row, { Size = UDim2.new(1, -8, 0.5, 0), Position = UDim2.fromOffset(6, 0), Text = ("%s %s"):format(l.emoji, l.name), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = false, TextSize = 14 })
		label(row, { Size = UDim2.new(0.5, 0, 0.45, 0), Position = UDim2.new(0, 6, 0.5, 0), Text = ("₹%d · %s"):format(l.price, l.seller), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = false, TextSize = 12, TextColor3 = C(180, 220, 180) })
		button(row, l.mine and "Cancel" or "Buy", UDim2.new(0.38, 0, 0.45, 0), UDim2.new(0.6, 0, 0.5, 0), l.mine and C(170, 90, 60) or C(60, 130, 200), function()
			if l.mine then
				R.MarketCancel:FireServer(l.id)
			else
				R.MarketBuy:FireServer(l.id)
			end
		end).TextSize = 13
	end
	market.Visible = true
end
R.MarketData.OnClientEvent:Connect(function(data)
	if market.Visible then
		showMarket(data)
	end
end)

-- ===== Character creator =====
local creator = panel(520, 480)
R.ShowCreator.OnClientEvent:Connect(function(opts)
	clear(creator)
	creator.Visible = true
	label(creator, { Size = UDim2.new(1, -28, 0, 44), Position = UDim2.fromOffset(14, 8), Text = "Create your hustler!" })
	local pick = { first = math.random(#opts.first), last = math.random(#opts.last), skin = 4, build = 2, hair = 1, beard = 1, face = 1 }
	local rows = {
		{ "first", "First name", opts.first }, { "last", "Last name", opts.last }, { "skin", "Skin tone", opts.skins },
		{ "build", "Build", opts.builds }, { "hair", "Hair", opts.hairs }, { "beard", "Beard", opts.beards }, { "face", "Face", opts.faces },
	}
	local y = 62
	for _, r in rows do
		local key, name, list = r[1], r[2], r[3]
		label(creator, { Size = UDim2.fromOffset(130, 40), Position = UDim2.fromOffset(14, y), Text = name, TextXAlignment = Enum.TextXAlignment.Left })
		local val = label(creator, { Size = UDim2.fromOffset(230, 40), Position = UDim2.fromOffset(190, y), BackgroundColor3 = C(55, 50, 45), BackgroundTransparency = 0, TextScaled = false, TextSize = 22 })
		corner(val, 8)
		local function show()
			local v = list[pick[key]]
			if typeof(v) == "Color3" then
				val.Text = "████████"
				val.TextColor3 = v
			else
				val.Text = tostring(v)
			end
		end
		show()
		button(creator, "<", UDim2.fromOffset(44, 40), UDim2.fromOffset(140, y), C(80, 70, 60), function()
			pick[key] = (pick[key] - 2) % #list + 1
			show()
		end)
		button(creator, ">", UDim2.fromOffset(44, 40), UDim2.fromOffset(426, y), C(80, 70, 60), function()
			pick[key] = pick[key] % #list + 1
			show()
		end)
		y += 52
	end
	button(creator, "START HUSTLING", UDim2.new(1, -28, 0, 56), UDim2.new(0, 14, 1, -70), C(60, 170, 90), function()
		R.CreateCharacter:FireServer(pick.first, pick.last, pick.skin, pick.build, pick.hair, pick.beard, pick.face)
		creator.Visible = false
	end)
end)

-- ===== AQI meter (information only) =====
local aqiLabel = label(gui, { Size = UDim2.fromOffset(210, 18), Position = UDim2.fromOffset(10, 86), BackgroundColor3 = C(30, 25, 20), BackgroundTransparency = 0.25, Text = "💨 AQI ...", TextScaled = false, TextSize = 12 })
corner(aqiLabel, 8)
local lastAqi, lastAqiName = 150, ""
local function showAqi()
	if lp:GetAttribute("Indoors") then
		aqiLabel.Text = ("🏠 Indoors · AQI %d outside · safe"):format(lastAqi)
		aqiLabel.TextColor3 = C(130, 255, 160)
		return
	end
	local v = lastAqi
	aqiLabel.Text = ("💨 AQI %d · %s"):format(v, lastAqiName)
	aqiLabel.TextColor3 = v < 150 and C(255, 235, 120) or v < 250 and C(255, 170, 70) or v < 350 and C(255, 100, 90) or C(200, 90, 200)
end
R.AQI.OnClientEvent:Connect(function(v, name)
	lastAqi, lastAqiName = v, name
	showAqi()
end)
lp:GetAttributeChangedSignal("Indoors"):Connect(showAqi)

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
	pointerText = label(pointerGui, { Size = UDim2.fromScale(1, 1), Text = "", TextColor3 = C(255, 235, 90), TextStrokeTransparency = 0 })
	pointerText:SetAttribute("Label", text or "Objective")
end)
task.spawn(function()
	while true do
		task.wait(0.15)
		if pointerPart and pointerPart.Parent and pointerText then
			local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
			if hrp then
				local d = (hrp.Position - pointerBase).Magnitude
				pointerPart.Position = pointerBase + Vector3.new(0, math.sin(os.clock() * 3) * 1.5, 0)
				pointerText.Text = ("📍 %s\n%dm ▼"):format(pointerText:GetAttribute("Label") or "", math.floor(d))
				pointerGui.Enabled = d > 12
			end
		end
	end
end)

-- ===== Dialog box: speaker plate, typewriter text, tap to skip, line counter =====
local dialogFrame = make("Frame", { Size = UDim2.new(0.62, 0, 0, 160), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -66), BackgroundColor3 = C(24, 20, 18), BackgroundTransparency = 0.04, Visible = false }, gui)
make("UISizeConstraint", { MaxSize = Vector2.new(720, 200), MinSize = Vector2.new(320, 140) }, dialogFrame)
corner(dialogFrame, 14)
make("UIStroke", { Color = C(255, 210, 80), Thickness = 2 }, dialogFrame)
local plate = make("Frame", { Size = UDim2.fromOffset(240, 32), Position = UDim2.fromOffset(18, -16), BackgroundColor3 = C(230, 130, 40) }, dialogFrame)
corner(plate, 10)
local dName = label(plate, { Size = UDim2.fromScale(1, 1), TextColor3 = C(255, 255, 255), TextScaled = false, TextSize = 18 })
local dText = label(dialogFrame, { Size = UDim2.new(1, -36, 1, -80), Position = UDim2.fromOffset(18, 24), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextScaled = false, TextSize = 20, TextWrapped = true })
local dCount = label(dialogFrame, { Size = UDim2.fromOffset(80, 20), Position = UDim2.new(0, 18, 1, -34), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = false, TextSize = 13, TextColor3 = C(170, 170, 170) })
local dLines, dIndex, dTyping = {}, 0, false
local dNext = button(dialogFrame, "Next", UDim2.fromOffset(110, 32), UDim2.new(1, -126, 1, -42), C(230, 130, 40))
local dToken = 0
local function showLine()
	if dTyping then
		dToken += 1 -- finish the current line instantly
		dText.MaxVisibleGraphemes = -1
		dTyping = false
		return
	end
	dIndex += 1
	if dIndex > #dLines then
		dialogFrame.Visible = false
		return
	end
	dText.Text = dLines[dIndex]
	dCount.Text = dIndex .. " / " .. #dLines
	dNext.Text = dIndex == #dLines and "Got it" or "Next"
	dToken += 1
	local my = dToken
	dTyping = true
	task.spawn(function()
		local n = utf8.len(dLines[dIndex]) or #dLines[dIndex]
		for i = 1, n do
			if dToken ~= my then
				return
			end
			dText.MaxVisibleGraphemes = i
			task.wait(0.018)
		end
		if dToken == my then
			dText.MaxVisibleGraphemes = -1
			dTyping = false
		end
	end)
end
dNext.Activated:Connect(showLine)
R.Dialog.OnClientEvent:Connect(function(speaker, lines)
	dName.Text = speaker
	dLines, dIndex, dTyping = lines, 0, false
	dToken += 1
	dialogFrame.Visible = true
	showLine()
end)

return Panels
