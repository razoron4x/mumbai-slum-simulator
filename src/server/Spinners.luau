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
local function pool(kind, sky)
	if sky and kind == "fashion" then
		return Config.SkyFashionPool
	end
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
local function weightOf(e, player, method, sky)
	local w = e.weight
	if isRare(e) then
		if sky then
			w *= Config.SKY_RARE_BOOST -- Cloud Island dealers: better odds, only up there
		end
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

local function oddsFor(kind, player, method, sky)
	local total, list = 0, {}
	for _, e in pool(kind, sky) do
		total += weightOf(e, player, method, sky)
	end
	for _, e in pool(kind, sky) do
		local label = prizeInfo(e)
		table.insert(list, { label = (isRare(e) and "✨ " or "") .. label, pct = math.floor(weightOf(e, player, method, sky) / total * 1000 + 0.5) / 10, tier = tierOf(e), icon = iconKey(e), emoji = select(2, prizeInfo(e)) })
	end
	return list
end

local function buildStrip(kind, player, method, winner, winLabel, sky)
	local list, total = pool(kind, sky), 0
	for _, e in list do
		total += weightOf(e, player, method, sky)
	end
	local function card(e)
		local label, emoji = prizeInfo(e)
		return { emoji = emoji, label = label, pct = math.floor(weightOf(e, player, method) / total * 1000 + 0.5) / 10, rare = isRare(e), tier = tierOf(e), icon = iconKey(e) }
	end
	local strip = {}
	for i = 1, 36 do
		strip[i] = card(weighted(list, function(x)
			return weightOf(x, player, method, sky)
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
			odds = oddsFor(d.kind, player, nil, d.sky), have = State.count(player, "bazaar_ticket"),
			methods = { { id = "tickets", label = "1 🎟️ Ticket" }, { id = "rupees", label = "₹" .. rup } },
			note = "Bazaar Tickets are earned in game, never sold for Robux." .. extra .. (d.sky and (" Cloud Island boost: rare odds x" .. Config.SKY_RARE_BOOST .. ".") or "") .. (blessed and " 🪔 Blessing: rare odds x" .. Config.TEMPLE_RARE_BOOST .. "." or ""),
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
		methods = armsMethods, id = id, kind = d.kind, title = title, cost = Config.SPIN_COST, currency = "tickets", odds = oddsFor(d.kind, player, nil, d.sky), have = State.count(player, "bazaar_ticket"), note = "Bazaar Tickets are found in loot bags and never sold for Robux." .. (d.sky and (" Cloud Island boost: rare odds x" .. Config.SKY_RARE_BOOST .. ".") or "") .. (blessed and " 🪔 Temple blessing: rare odds x" .. Config.TEMPLE_RARE_BOOST .. "." or "") }
end

-- The dealer's signboard. The server only places the board and describes the prizes; each client
-- builds the artwork on it (src/client/Signs.luau) so it uses the same UI kit and item art as the windows.
local SIGN_GLOW = {
	guru = Color3.fromRGB(255, 140, 30), arms = Color3.fromRGB(50, 150, 255), weapons = Color3.fromRGB(255, 60, 70),
	fashion = Color3.fromRGB(255, 90, 170), ability = Color3.fromRGB(160, 90, 255),
}

function Spinners.banner(pos, kind, id, sky)
	local list = pool(kind, sky)
	local total = 0
	for _, e in list do
		total += e.weight
	end
	local sorted = table.clone(list)
	table.sort(sorted, function(a, b)
		return a.weight < b.weight
	end)
	local prizes = {}
	for i = 1, math.min(8, #sorted) do
		local e = sorted[i]
		local label, em = prizeInfo(e)
		table.insert(prizes, { label = label, emoji = em, icon = iconKey(e), tier = tierOf(e), pct = math.floor(e.weight / total * 1000 + 0.5) / 10 })
	end
	local post = Instance.new("Part")
	post.Name = "Banner_" .. id
	post.Anchored = true
	post.CanCollide = false
	post.Size = Vector3.new(15, 8.4, 0.5)
	post.CFrame = CFrame.new(pos + Vector3.new(0, 10.6, -4.4)) * CFrame.Angles(math.rad(8), 0, 0)
	post.Material = Enum.Material.SmoothPlastic
	post.Color = Color3.fromRGB(16, 12, 30)
	post:SetAttribute("Kind", kind)
	post:SetAttribute("Prizes", game:GetService("HttpService"):JSONEncode(prizes))
	post.Parent = workspace
	game:GetService("CollectionService"):AddTag(post, "DealerSign")
	-- glowing trim in the dealer's colour, a wash of light on the stall, and two sturdy posts
	local glow = SIGN_GLOW[kind] or Color3.fromRGB(255, 200, 30)
	local function bar(size, offset, color, material)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CastShadow = false
		p.Size = size
		p.CFrame = post.CFrame * offset
		p.Material = material or Enum.Material.Neon
		p.Color = color or glow
		p.Parent = post
		return p
	end
	bar(Vector3.new(15.9, 0.42, 0.7), CFrame.new(0, 4.4, 0))
	bar(Vector3.new(15.9, 0.42, 0.7), CFrame.new(0, -4.4, 0))
	bar(Vector3.new(0.42, 9.2, 0.7), CFrame.new(-7.74, 0, 0))
	bar(Vector3.new(0.42, 9.2, 0.7), CFrame.new(7.74, 0, 0))
	bar(Vector3.new(16.6, 9.9, 0.3), CFrame.new(0, 0, -0.3), Color3.fromRGB(14, 10, 26), Enum.Material.SmoothPlastic)
	local light = Instance.new("SurfaceLight")
	light.Face = Enum.NormalId.Back
	light.Color = glow
	light.Brightness = 1.6
	light.Range = 18
	light.Angle = 120
	light.Shadows = false
	light.Parent = post
	for _, dx in { -6.9, 6.9 } do
		local leg = Instance.new("Part")
		leg.Anchored = true
		leg.CastShadow = false
		leg.Size = Vector3.new(0.7, 7.4, 0.7)
		leg.Position = pos + Vector3.new(dx, 3.7, -5)
		leg.Material = Enum.Material.Metal
		leg.Color = Color3.fromRGB(40, 36, 60)
		leg.Parent = post
	end
	return post
end

local function addDealer(id, kind, pos, name, look, sky, face)
	local npc = Util.person(CFrame.lookAt(pos, pos + (face or Vector3.new(0, 0, 1))), { name = name, role = look or "vendor" })
	Util.billboard(npc.Head, name, { y = 2.6, w = 220, h = 28, color = Color3.fromRGB(255, 230, 140), maxDist = 70 })
	if kind ~= "curry" then
		Spinners.banner(pos, kind, id, sky)
	end
	if not sky then
		Pois.add(kind == "curry" and "Curry Walla" or name, POI_EMOJI[kind] or "🎰", pos, kind)
	end
	dealers[id] = { kind = kind, model = npc, sky = sky, stock = kind == "curry" and Config.CURRY_STOCK or nil }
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
		local e = weighted(pool(d.kind, d.sky), function(x)
			return weightOf(x, player, method, d.sky)
		end)
		Story.event(player, "spin")
		if d.kind == "guru" then
			Story.event(player, "stylespin")
		end
		label, emoji = prizeInfo(e)
		tier, icon = tierOf(e), iconKey(e)
		local auraTier = e.rare and tier or 1 -- every style/fashion/ability prize gives at least a Common aura; rare prizes give Epic or Legendary
		if e.kind ~= "item" and e.kind ~= "xp" and State.grantAura(player, auraTier) then
			State.notify(player, "Your aura grew! You now have " .. Config.AURA_NAMES[auraTier] .. ".", Color3.fromRGB(255, 220, 120))
		end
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
		strip, stripAt = buildStrip(d.kind, player, method, e, label, d.sky)
		for _, x in pool(d.kind, d.sky) do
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

-- Showcase: stand the player in front of a dealer and hand back the dealer model (for pose / window demos)
function Spinners.demoVisit(player, kind, dist)
	local id, d
	for did, dd in dealers do
		if dd.kind == (kind or "guru") and not dd.owner then
			id, d = did, dd
			break
		end
	end
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not d or not hrp then
		return nil
	end
	local pos = d.model:GetPivot().Position
	pcall(function()
		player:RequestStreamAroundAsync(pos, 4)
	end)
	hrp.CFrame = CFrame.lookAt(pos + Vector3.new(0, 0, dist or 12), pos)
	return d.model, id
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

-- Cloud Island dealers (built by Sky.luau): same machines, boosted rare odds, exclusive sky outfits.
function Spinners.addSky(id, kind, pos, name, look, face)
	addDealer(id, kind, pos, name, look, true, face)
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
