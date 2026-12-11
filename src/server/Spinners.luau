-- Dealers: Arms Dealer (Bazaar Ticket spin), Martial-Arts Guru (Bazaar Ticket spin) and Curry Dealers
-- (rupee roll, limited stock). Odds and costs are always shown in the panel before you pay.
-- Tickets are earned in game only. Nothing here is sold for Robux.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Story = require(script.Parent.Story)
local Pois = require(script.Parent.Pois)
local Loot = require(script.Parent.Loot)
local POI_EMOJI = { arms = "🎯", guru = "🥋", weapons = "🗡️", fashion = "💎", ability = "⚡", curry = "🍛" }

local Spinners = {}
local dealers = {} -- [id] = { kind, model, stock }

local POOLS = { arms = "ArmsPool", guru = "GuruPool", weapons = "WeaponPool", fashion = "FashionPool", ability = "AbilityPool" }
local function pool(kind)
	return Config[POOLS[kind]]
end
local TITLES = {
	arms = "🎯 Arms Dealer", guru = "🥋 Martial-Arts Master", weapons = "🗡️ Weapon Walla", fashion = "💎 Bazaar Boutique (Ultra-Rare Fashion)", ability = "⚡ Special Ability Swami",
}

local function prizeInfo(e)
	if e.kind == "item" then
		local d = Config.Items[e.key]
		return d.emoji .. " " .. d.name, d.emoji
	elseif e.kind == "style" then
		local d = Config.Styles[e.key]
		return d.emoji .. " " .. d.name, d.emoji
	elseif e.kind == "fashion" then
		for _, w in Config.Wardrobe do
			if w.id == e.key then
				return "👑 " .. w.label, "👑"
			end
		end
	elseif e.kind == "ability" then
		local d = Config.Abilities[e.key]
		return d.emoji .. " " .. d.name, d.emoji
	end
	if e.amount then
		return "⭐ " .. e.amount .. " XP", "⭐"
	end
	return "🎁 Mystery prize", "🎁"
end

local function isRare(e)
	if e.rare then
		return true
	end
	if e.kind == "item" then
		local r = Config.Items[e.key].rarity
		return r == "Epic" or r == "Legendary"
	end
	return false
end

-- Rarity tier 1..5 (Common..Legendary) drives how big the client-side spin show is.
local function tierOf(e)
	if e.kind == "item" then
		local def = Config.Items[e.key]
		return Config.Rarities[def.rarity] and Config.Rarities[def.rarity].order or 1
	end
	if e.rare then
		return e.weight <= 1.5 and 5 or 4
	end
	if e.kind == "xp" then
		return 1
	end
	return 2
end
local function iconKey(e)
	return e.kind .. ":" .. tostring(e.key)
end

-- weight after blessing / glove boosts
local function weightOf(e, player, method)
	local w = e.weight
	if isRare(e) then
		local p = State.get(player)
		w *= Loot.karmaMult(player)
		if method == "glove" then
			w *= Config.GLOVE_RARE_BOOST
		end
	end
	return w
end

local function weighted(list, wf)
	wf = wf or function(e)
		return e.weight
	end
	local total = 0
	for _, e in list do
		total += wf(e)
	end
	local r = math.random() * total
	for _, e in list do
		r -= wf(e)
		if r <= 0 then
			return e
		end
	end
	return list[#list]
end

local function oddsFor(kind, player, method)
	local total, list = 0, {}
	for _, e in pool(kind) do
		total += weightOf(e, player, method)
	end
	for _, e in pool(kind) do
		local label = prizeInfo(e)
		table.insert(list, { label = (isRare(e) and "✨ " or "") .. label, pct = math.floor(weightOf(e, player, method) / total * 1000 + 0.5) / 10, tier = tierOf(e), icon = iconKey(e), emoji = select(2, prizeInfo(e)) })
	end
	return list
end

local function buildStrip(kind, player, method, winner, winLabel)
	local list, total = pool(kind), 0
	for _, e in list do
		total += weightOf(e, player, method)
	end
	local function card(e)
		local label, emoji = prizeInfo(e)
		return { emoji = emoji, label = label, pct = math.floor(weightOf(e, player, method) / total * 1000 + 0.5) / 10, rare = isRare(e), tier = tierOf(e), icon = iconKey(e) }
	end
	local strip = {}
	for i = 1, 36 do
		strip[i] = card(weighted(list, function(x)
			return weightOf(x, player, method)
		end))
	end
	local w = card(winner)
	w.label = winLabel or w.label
	strip[29] = w
	return strip, 29
end

local function curryOdds()
	local list = {}
	local total = 0
	for _, g in Config.CurryOdds do
		total += g.weight
	end
	for _, g in Config.CurryOdds do
		table.insert(list, { label = g.group .. ": " .. g.text, pct = math.floor(g.weight / total * 1000 + 0.5) / 10 })
	end
	return list
end

local function panelData(id, player)
	local d = dealers[id]
	local p = State.get(player)
	if d.kind == "curry" then
		return { id = id, kind = "curry", title = "🍛 Curry Dealer", cost = Config.CURRY_COST, currency = "rupees", odds = curryOdds(), stock = d.stock, note = Config.MysteryOdds, have = p and p.rupees or 0 }
	end
	local blessed = p and (p.luckUntil or 0) > os.time()
	if d.kind == "guru" then
		local gloves = State.count(player, "golden_glove")
		return {
			id = id, kind = "guru", title = "🥋 Martial-Arts Master", cost = Config.SPIN_COST, currency = "tickets",
			odds = oddsFor("guru", player, nil), have = State.count(player, "bazaar_ticket"),
			methods = {
				{ id = "tickets", label = "1 🎟️ Ticket" },
				{ id = "rupees", label = "₹" .. Config.GURU_RUPEES },
				{ id = "goods", label = "Give 1 Rare+ item" },
				{ id = "glove", label = "🥊 Glove roll (" .. (p and p.gloveRolls or 0) .. " left, " .. gloves .. " gloves) boosted rare odds" },
			},
			note = "Pay with a ticket, rupees, or a trade good. A Golden Boxing Glove gives " .. Config.GLOVE_ROLLS .. " free rolls with " .. Config.GLOVE_RARE_BOOST .. "x rare odds." .. (blessed and " 🪔 Temple blessing active: rare odds x" .. Config.TEMPLE_RARE_BOOST .. "." or ""),
		}
	end
	if d.kind == "weapons" or d.kind == "fashion" or d.kind == "ability" then
		local rup = Config.RUPEE_SPIN[d.kind]
		local extra = ""
		if d.kind == "ability" then
			extra = " Only 1 ability can be equipped at a time; new ones go in your Skills tab."
		elseif d.kind == "fashion" then
			extra = " These outfits are NOT sold in any shop."
		end
		return {
			id = id, kind = d.kind, title = TITLES[d.kind], cost = Config.SPIN_COST, currency = "tickets",
			odds = oddsFor(d.kind, player, nil), have = State.count(player, "bazaar_ticket"),
			methods = { { id = "tickets", label = "1 🎟️ Ticket" }, { id = "rupees", label = "₹" .. rup } },
			note = "Bazaar Tickets are earned in game, never sold for Robux." .. extra .. (blessed and " 🪔 Blessing: rare odds x" .. Config.TEMPLE_RARE_BOOST .. "." or ""),
		}
	end
	local title = "🎯 Arms Dealer"
	local wait = math.max(0, (p and p.freeSpinAt or 0) - os.time())
	local armsMethods = {
		{ id = "tickets", label = "1 🎟️ Ticket" },
		{ id = "free", label = wait == 0 and "🎁 FREE spin ready!" or ("Free spin in " .. math.ceil(wait / 60) .. " min") },
	}
	if d.owner then
		armsMethods = { { id = "tickets", label = "1 🎟️ Ticket" } } -- delivery vendors give no free spin
	end
	return {
		methods = armsMethods, id = id, kind = d.kind, title = title, cost = Config.SPIN_COST, currency = "tickets", odds = oddsFor(d.kind, player, nil), have = State.count(player, "bazaar_ticket"), note = "Bazaar Tickets are found in loot bags and never sold for Robux." .. (blessed and " 🪔 Temple blessing: rare odds x" .. Config.TEMPLE_RARE_BOOST .. "." or "") }
end

local TIER_COL = { Color3.fromRGB(235, 235, 245), Color3.fromRGB(90, 225, 110), Color3.fromRGB(70, 165, 255), Color3.fromRGB(190, 90, 255), Color3.fromRGB(255, 196, 40) }
local TIER_DK = { Color3.fromRGB(120, 122, 150), Color3.fromRGB(28, 140, 60), Color3.fromRGB(24, 80, 190), Color3.fromRGB(100, 36, 170), Color3.fromRGB(200, 120, 10) }
local INK = Color3.fromRGB(14, 10, 28)
local function sg(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end
local function inkStroke(parent, t, mode)
	return sg("UIStroke", { Color = INK, Thickness = t, ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, parent)
end

function Spinners.banner(pos, kind, id)
	local list = pool(kind)
	local total = 0
	for _, e in list do
		total += e.weight
	end
	local post = Instance.new("Part")
	post.Name = "Banner_" .. id
	post.Anchored = true
	post.Size = Vector3.new(12, 9, 0.6)
	post.Position = pos + Vector3.new(0, 7.5, 5)
	post.Material = Enum.Material.SmoothPlastic
	post.Color = Color3.fromRGB(30, 28, 80)
	post.Parent = workspace
	local sorted = table.clone(list)
	table.sort(sorted, function(a, b)
		return a.weight < b.weight
	end)
	for _, face in { Enum.NormalId.Back, Enum.NormalId.Front } do
		local g = sg("SurfaceGui", { Face = face, CanvasSize = Vector2.new(600, 450), LightInfluence = 0, Brightness = 1.2 }, post)
		local body = sg("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, g)
		sg("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(56, 70, 170), Color3.fromRGB(26, 24, 78)) }, body)
		inkStroke(body, 12)
		local head = sg("Frame", { Size = UDim2.new(1, 0, 0, 92), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, body)
		sg("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 200, 80), Color3.fromRGB(235, 110, 30), Color3.fromRGB(190, 70, 20)) }, head)
		inkStroke(head, 8)
		local t = sg("TextLabel", { Size = UDim2.new(1, -30, 1, -14), Position = UDim2.fromOffset(15, 7), BackgroundTransparency = 1, Text = string.gsub(TITLES[kind], "^[^%w]+", ""), TextScaled = true, Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1, 1, 1) }, head)
		sg("UIStroke", { Color = INK, Thickness = 5, LineJoinMode = Enum.LineJoinMode.Round }, t)
		local grid = sg("Frame", { Size = UDim2.new(1, -40, 1, -130), Position = UDim2.fromOffset(20, 108), BackgroundTransparency = 1 }, body)
		sg("UIGridLayout", { CellSize = UDim2.fromOffset(128, 150), CellPadding = UDim2.fromOffset(14, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, grid)
		for i = 1, math.min(8, #sorted) do
			local e = sorted[i]
			local tier = tierOf(e)
			local _, em = prizeInfo(e)
			local cell = sg("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = i }, grid)
			sg("UICorner", { CornerRadius = UDim.new(0, 14) }, cell)
			sg("UIGradient", { Rotation = 90, Color = ColorSequence.new(TIER_COL[tier]:Lerp(TIER_DK[tier], 0.3), TIER_DK[tier]) }, cell)
			inkStroke(cell, 6)
			sg("TextLabel", { Size = UDim2.new(1, 0, 0, 90), Position = UDim2.fromOffset(0, 8), BackgroundTransparency = 1, Text = em, TextScaled = true, Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1, 1, 1) }, cell)
			local pct = sg("TextLabel", { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 102), BackgroundTransparency = 1, Text = ("%.1f%%"):format(e.weight / total * 100), TextScaled = true, Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1, 1, 1) }, cell)
			sg("UIStroke", { Color = INK, Thickness = 4, LineJoinMode = Enum.LineJoinMode.Round }, pct)
		end
	end
	for _, dx in { -5.5, 5.5 } do
		local leg = Instance.new("Part")
		leg.Anchored = true
		leg.Size = Vector3.new(0.6, 8, 0.6)
		leg.Position = pos + Vector3.new(dx, 4, 5)
		leg.Material = Enum.Material.Wood
		leg.Color = Color3.fromRGB(100, 70, 40)
		leg.Parent = workspace
	end
	return post
end

local function addDealer(id, kind, pos, name, look)
	local npc = Util.person(CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)), { name = name, role = look or "vendor" })
	Util.billboard(npc.Head, name, { y = 2.6, w = 220, h = 28, color = Color3.fromRGB(255, 230, 140), maxDist = 70 })
	if kind ~= "curry" then
		Spinners.banner(pos, kind, id)
	end
	Pois.add(kind == "curry" and "Curry Walla" or name, POI_EMOJI[kind] or "🎰", pos, kind)
	dealers[id] = { kind = kind, model = npc, stock = kind == "curry" and Config.CURRY_STOCK or nil }
	Util.prompt(npc.HumanoidRootPart, "Browse", name, { hold = 0.3, dist = 10 }).Triggered:Connect(function(player)
		R.OpenPanel:FireClient(player, "spin", panelData(id, player))
	end)
end

local function doSpin(player, id, method)
	local d = type(id) == "string" and dealers[id]
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local p = State.get(player)
	if not d or not hrp or not p or (hrp.Position - d.model:GetPivot().Position).Magnitude > 16 then
		return
	end
	if d.owner and d.owner ~= player then
		return -- delivered vendors only serve whoever ordered them
	end
	if d.owner and method == "free" then
		method = "tickets"
	end
	local label, emoji, symbols = nil, nil, {}
	local strip, stripAt
	local tier, icon = 1, nil
	if d.kind == "curry" then
		if d.stock <= 0 then
			State.notify(player, "Sold out! Come back soon.", Color3.fromRGB(255, 200, 120))
			return
		end
		if not State.spend(player, Config.CURRY_COST) then
			State.notify(player, "A curry costs ₹" .. Config.CURRY_COST, Color3.fromRGB(255, 200, 120))
			return
		end
		d.stock -= 1
		local g = weighted(Config.CurryOdds)
		local item
		if g.group == "Bad" then
			item = "day_old_curry"
		elseif g.group == "Mystery" then
			item = "mystery_curry"
		else
			local list = {}
			for k, w in Config.CurryGood do
				table.insert(list, { key = k, weight = w })
			end
			item = weighted(list).key
		end
		State.addItem(player, item, 1)
		local def = Config.Items[item]
		label, emoji = def.emoji .. " " .. def.name, def.emoji
		for _, k in { "paneer_curry", "day_old_curry", "mystery_curry", "chicken_curry", "vindaloo", "dal_curry" } do
			table.insert(symbols, Config.Items[k].emoji)
		end
		State.addXp(player, 8)
		tier = Config.Rarities[def.rarity] and Config.Rarities[def.rarity].order or 1
		icon = "item:" .. item
	else
		if d.kind ~= "guru" and method ~= "free" then
			method = "tickets"
		end
		if method == "free" and d.kind == "arms" then
			if os.time() < (p.freeSpinAt or 0) then
				State.notify(player, "Free spin in " .. math.ceil((p.freeSpinAt - os.time()) / 60) .. " min.", Color3.fromRGB(255, 200, 120))
				return
			end
			p.freeSpinAt = os.time() + 600
		elseif method == "rupees" then
			local cost = Config.RUPEE_SPIN[d.kind] or Config.GURU_RUPEES
			if d.kind ~= "guru" and not Config.RUPEE_SPIN[d.kind] then
				return
			end
			if not State.spend(player, cost) then
				State.notify(player, "That spin costs ₹" .. cost, Color3.fromRGB(255, 200, 120))
				return
			end
		elseif method == "goods" and d.kind == "guru" then
			local best, bv
			for id2, n in p.items do
				local def = Config.Items[id2]
				if n > 0 and def and not def.passive and not def.glove and (def.rarity == "Rare" or def.rarity == "Epic" or def.rarity == "Legendary") then
					if not bv or def.value < bv then
						best, bv = id2, def.value
					end
				end
			end
			if not best or not State.removeItem(player, best, 1) then
				State.notify(player, "Bring the master a Rare or better trade good.", Color3.fromRGB(255, 200, 120))
				return
			end
			State.notify(player, "You gave " .. Config.Items[best].emoji .. " " .. Config.Items[best].name .. " to the master.", Color3.fromRGB(255, 220, 140))
		elseif method == "glove" then
			if (p.gloveRolls or 0) <= 0 then
				if State.removeItem(player, "golden_glove", 1) then
					p.gloveRolls = Config.GLOVE_ROLLS
				else
					State.notify(player, "You need a Golden Boxing Glove (story reward or rare loot).", Color3.fromRGB(255, 200, 120))
					return
				end
			end
			p.gloveRolls -= 1
		else
			method = "tickets"
			if not State.removeItem(player, "bazaar_ticket", Config.SPIN_COST) then
				State.notify(player, "You need a Bazaar Ticket! Find them in garbage bags.", Color3.fromRGB(255, 200, 120))
				return
			end
		end
		local e = weighted(pool(d.kind), function(x)
			return weightOf(x, player, method)
		end)
		Story.event(player, "spin")
		if d.kind == "guru" then
			Story.event(player, "stylespin")
		end
		label, emoji = prizeInfo(e)
		tier, icon = tierOf(e), iconKey(e)
		if e.kind == "item" then
			State.addItem(player, e.key, 1)
			if Config.Rarities[Config.Items[e.key].rarity].order >= 4 then
				R.Announce:FireAllClients("🎰 " .. player.DisplayName .. " spun " .. label .. "!", "funny")
			end
		elseif e.kind == "style" then
			if p.styles[e.key] then
				State.addXp(player, 150)
				label = label .. " (duplicate → 150 XP)"
			else
				p.styles[e.key] = true
				p.style = e.key
				State.push(player)
				R.Announce:FireAllClients("🥋 " .. player.DisplayName .. " learned " .. Config.Styles[e.key].name .. "!", "funny")
			end
		elseif e.kind == "fashion" then
			if p.wardrobe[e.key] then
				State.addRupees(player, 250)
				label = label .. " (duplicate → ₹250)"
			else
				p.wardrobe[e.key] = true
				R.Announce:FireAllClients("💎 " .. player.DisplayName .. " spun " .. label .. "!", "funny")
			end
		elseif e.kind == "ability" then
			p.abilities = p.abilities or {}
			if p.abilities[e.key] then
				State.addXp(player, 200)
				label = label .. " (duplicate → 200 XP)"
			else
				p.abilities[e.key] = true
				if (p.ability or "") == "" then
					p.ability = e.key
				end
				State.push(player)
				R.Announce:FireAllClients("⚡ " .. player.DisplayName .. " unlocked " .. label .. "!", "funny")
			end
		else
			State.addXp(player, e.amount)
		end
		strip, stripAt = buildStrip(d.kind, player, method, e, label)
		for _, x in pool(d.kind) do
			local _, em = prizeInfo(x)
			table.insert(symbols, em)
		end
	end
	local focus = d.model:GetPivot().Position
	R.SpinResult:FireClient(player, d.kind, label, emoji, symbols, panelData(id, player), strip, stripAt, { tier = tier, icon = icon, focus = focus, name = d.model.Name, model = d.model, id = id })
end

-- Flip-phone delivery: registers an already-built NPC as a private dealer for `owner`.
-- Returns the dealer id, and a function that returns the spin panel data.
function Spinners.addDelivered(owner, kind, npc)
	if kind == "curry" or not POOLS[kind] then
		return nil
	end
	local id = "dlv_" .. owner.UserId .. "_" .. kind
	dealers[id] = { kind = kind, model = npc, owner = owner }
	return id
end

-- Showcase: play a spin of roughly the requested rarity tier (1..5) at a dealer, free, nothing is granted.
function Spinners.demo(player, kind, wantTier)
	kind = kind or "guru"
	local id, d
	for did, dd in dealers do
		if dd.kind == kind and not dd.owner then
			id, d = did, dd
			break
		end
	end
	if not d or not POOLS[kind] then
		return false
	end
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return false
	end
	local pos = d.model:GetPivot().Position
	pcall(function()
		player:RequestStreamAroundAsync(pos, 4)
	end)
	hrp.CFrame = CFrame.lookAt(pos + Vector3.new(0, 3, 15), pos + Vector3.new(0, 3, 0))
	task.wait(1.2)
	local best, bd = {}, 99
	for _, e in pool(kind) do
		local dist = math.abs(tierOf(e) - wantTier)
		if dist < bd then
			best, bd = { e }, dist
		elseif dist == bd then
			table.insert(best, e)
		end
	end
	local e = best[math.random(#best)]
	local label, emoji = prizeInfo(e)
	local strip, at = buildStrip(kind, player, "tickets", e, label)
	R.SpinResult:FireClient(player, kind, label, emoji, {}, nil, strip, at, { tier = tierOf(e), icon = iconKey(e), focus = pos, name = d.model.Name, model = d.model, id = id, demo = true })
	return true
end

function Spinners.demoDialogue(player)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local d = dealers.guru
	if not hrp or not d then
		return
	end
	local pos = d.model:GetPivot().Position
	hrp.CFrame = CFrame.lookAt(pos + Vector3.new(0, 3, 7), pos + Vector3.new(0, 3, 0))
	task.wait(1.2)
	R.Dialog:FireClient(player, d.model.Name, {
		"So you want to learn real fighting, beta. Good. Most people only want to shout.",
		"Bring me a Bazaar Ticket and the spin decides your style. Kalari, Gatka, Pehlwani, even the rare ones nobody has seen.",
		"Be lucky, be humble, and keep your guard up. Now go!",
	})
end

function Spinners.removeDelivered(id)
	dealers[id] = nil
end

function Spinners.panel(id, player)
	if dealers[id] then
		return panelData(id, player)
	end
	return nil
end

-- The visuals thread can tag any part "SpinSpot" with a string attribute SpinKind
-- (arms / guru / weapons / fashion / ability) to place that machine; otherwise defaults are used.
local function spot(kind, default)
	for _, part in game:GetService("CollectionService"):GetTagged("SpinSpot") do
		if part:GetAttribute("SpinKind") == kind then
			return Vector3.new(part.Position.X, part.Position.Y - part.Size.Y / 2, part.Position.Z)
		end
	end
	return default
end

function Spinners.init()
	local armsPos, guruPos = spot("arms", Vector3.new(36, 0, 36)), spot("guru", Vector3.new(-36, 0, 36))
	Story.targets.arms, Story.targets.guru = armsPos, guruPos
	addDealer("arms", "arms", armsPos, "Arms Dealer 'Bhai'", "thug")
	addDealer("guru", "guru", guruPos, "Guru Ji (Martial Arts)", "sadhu")
	addDealer("weapons", "weapons", spot("weapons", Vector3.new(58, 0, 26)), "Weapon Walla", "thug")
	addDealer("fashion", "fashion", spot("fashion", Vector3.new(-58, 0, 26)), "Boutique Begum", "vendor")
	addDealer("ability", "ability", spot("ability", Vector3.new(24, 0, -46)), "Swami of Special Powers", "sadhu")
	local curry = { Vector3.new(-62, 0, -150), Vector3.new(-20, 0, -235), Vector3.new(10, 0, -250) }
	for i, pos in curry do
		addDealer("curry" .. i, "curry", pos, "Curry Walla", "vendor")
	end
	R.Spin.OnServerEvent:Connect(doSpin)
	task.spawn(function()
		while true do
			task.wait(Config.CURRY_RESTOCK)
			for _, d in dealers do
				if d.kind == "curry" and d.stock < Config.CURRY_STOCK then
					d.stock += 1
				end
			end
		end
	end)
end

return Spinners
