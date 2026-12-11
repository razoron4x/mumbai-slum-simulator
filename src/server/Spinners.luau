-- Dealers: Arms Dealer (Bazaar Ticket spin), Martial-Arts Guru (Bazaar Ticket spin) and Curry Dealers
-- (rupee roll, limited stock). Odds and costs are always shown in the panel before you pay.
-- Tickets are earned in game only. Nothing here is sold for Robux.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)

local Spinners = {}
local dealers = {} -- [id] = { kind, model, stock }

local function pool(kind)
	return kind == "arms" and Config.ArmsPool or Config.GuruPool
end

local function prizeInfo(e)
	if e.kind == "item" then
		local d = Config.Items[e.key]
		return d.emoji .. " " .. d.name, d.emoji
	elseif e.kind == "style" then
		local d = Config.Styles[e.key]
		return d.emoji .. " " .. d.name, d.emoji
	end
	return "⭐ " .. e.amount .. " XP", "⭐"
end

local function oddsFor(kind)
	local total, list = 0, {}
	for _, e in pool(kind) do
		total += e.weight
	end
	for _, e in pool(kind) do
		local label = prizeInfo(e)
		table.insert(list, { label = label, pct = math.floor(e.weight / total * 1000 + 0.5) / 10 })
	end
	return list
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
	local title = d.kind == "arms" and "🎯 Arms Dealer" or "🥋 Martial-Arts Guru"
	return { id = id, kind = d.kind, title = title, cost = Config.SPIN_COST, currency = "tickets", odds = oddsFor(d.kind), have = State.count(player, "bazaar_ticket"), note = "Bazaar Tickets are found in loot bags and never sold for Robux." }
end

local function addDealer(id, kind, pos, name, look)
	local npc = Util.person(CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)), { name = name, role = look or "vendor" })
	Util.billboard(npc.Head, name, { y = 2.6, w = 220, h = 28, color = Color3.fromRGB(255, 230, 140), maxDist = 70 })
	dealers[id] = { kind = kind, model = npc, stock = kind == "curry" and Config.CURRY_STOCK or nil }
	Util.prompt(npc.HumanoidRootPart, "Browse", name, { hold = 0.3, dist = 10 }).Triggered:Connect(function(player)
		R.OpenPanel:FireClient(player, "spin", panelData(id, player))
	end)
end

local function weighted(list)
	local total = 0
	for _, e in list do
		total += e.weight
	end
	local r = math.random() * total
	for _, e in list do
		r -= e.weight
		if r <= 0 then
			return e
		end
	end
	return list[#list]
end

local function doSpin(player, id)
	local d = type(id) == "string" and dealers[id]
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local p = State.get(player)
	if not d or not hrp or not p or (hrp.Position - d.model:GetPivot().Position).Magnitude > 16 then
		return
	end
	local label, emoji, symbols = nil, nil, {}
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
	else
		if not State.removeItem(player, "bazaar_ticket", Config.SPIN_COST) then
			State.notify(player, "You need a Bazaar Ticket! Find them in garbage bags.", Color3.fromRGB(255, 200, 120))
			return
		end
		local e = weighted(pool(d.kind))
		label, emoji = prizeInfo(e)
		if e.kind == "item" then
			State.addItem(player, e.key, 1)
			if Config.Rarities[Config.Items[e.key].rarity].order >= 4 then
				R.Announce:FireAllClients("🎰 " .. player.DisplayName .. " spun " .. label .. "!!", "funny")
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
		else
			State.addXp(player, e.amount)
		end
		for _, x in pool(d.kind) do
			local _, em = prizeInfo(x)
			table.insert(symbols, em)
		end
	end
	R.SpinResult:FireClient(player, d.kind, label, emoji, symbols, panelData(id, player))
end

function Spinners.init()
	addDealer("arms", "arms", Vector3.new(36, 0, 36), "Arms Dealer 'Bhai'", "thug")
	addDealer("guru", "guru", Vector3.new(-36, 0, 36), "Guru Ji (Martial Arts)", "sadhu")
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
