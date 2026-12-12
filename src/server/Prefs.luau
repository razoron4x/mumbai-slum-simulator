-- Per-player settings, seen tips, starred (locked) items and the collection book. The client keeps the live
-- copy (client/Prefs.luau) and this module saves it in the profile. Everything the client sends is validated.
--   Prefs.addSet(id, name, itemIds, reward, tier)  -- other systems can add collection sets
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local Data = require(script.Parent.Data)
local State = require(script.Parent.State)
local Loot = require(script.Parent.Loot)

local Prefs = {}
Prefs.sets = {} -- { id, name, items, reward, tier }
local REWARD = { 500, 1500, 5000, 15000, 50000 } -- per rarity set, by tier
local MAX_PREFS, MAX_TIPS = 40, 80
local lastCall = {}

local function limited(player, key, gap)
	local k = player.UserId .. key
	local now = os.clock()
	if lastCall[k] and now - lastCall[k] < gap then
		return true
	end
	lastCall[k] = now
	return false
end

function Prefs.addSet(id, name, items, reward, tier)
	table.insert(Prefs.sets, { id = id, name = name, items = items, reward = reward, tier = tier or 1 })
end

-- one set per rarity, built from the item catalogue
local function buildSets()
	local by = {}
	for id, def in Config.Items do
		local o = Config.Rarities[def.rarity].order
		by[o] = by[o] or {}
		table.insert(by[o], id)
	end
	local names = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }
	for o = 1, 5 do
		if by[o] then
			table.sort(by[o])
			Prefs.addSet("rarity" .. o, names[o] .. " Collector", by[o], REWARD[o], o)
		end
	end
end

local function ensure(p)
	for _, k in { "prefs", "tips", "collected", "claimed", "favs" } do
		if type(p[k]) ~= "table" then
			p[k] = {}
		end
	end
	for id in p.items do
		p.collected[id] = true
	end
end

local function payload(player, withSets)
	local p = State.get(player)
	if not p then
		return
	end
	local out = { prefs = p.prefs, tips = p.tips, collected = p.collected, claimed = p.claimed, favs = p.favs }
	if withSets then
		out.sets = Prefs.sets
	end
	return out
end

local function sync(player, withSets)
	local data = payload(player, withSets)
	if data then
		R.MetaSync:FireClient(player, data)
	end
end

function Prefs.init()
	buildSets()

	-- first time an item is owned: it enters the book
	State.onItem = function(player, id)
		local p = State.get(player)
		if p and p.collected and not p.collected[id] then
			p.collected[id] = true
			R.CollectionNew:FireClient(player, id)
			sync(player)
		end
	end

	local function hook(player)
		local p
		for _ = 1, 60 do
			p = State.get(player)
			if p or not player.Parent then
				break
			end
			task.wait(0.5)
		end
		if not p then
			return
		end
		ensure(p)
		sync(player, true)
	end
	Players.PlayerAdded:Connect(function(pl)
		task.spawn(hook, pl)
	end)
	for _, pl in Players:GetPlayers() do
		task.spawn(hook, pl)
	end

	R.SetPref.OnServerEvent:Connect(function(player, key, value)
		local p = State.get(player)
		if not p or type(key) ~= "string" or #key > 24 or limited(player, "pref", 0.1) then
			return
		end
		ensure(p)
		local t = type(value)
		if t == "number" then
			value = math.clamp(value, 0, 100)
		elseif t ~= "boolean" then
			return
		end
		local count = 0
		for _ in p.prefs do
			count += 1
		end
		if p.prefs[key] == nil and count >= MAX_PREFS then
			return
		end
		p.prefs[key] = value
	end)

	R.TipSeen.OnServerEvent:Connect(function(player, id)
		local p = State.get(player)
		if not p or type(id) ~= "string" or #id > 32 or limited(player, "tip", 0.1) then
			return
		end
		ensure(p)
		if id == "*reset" then
			p.tips = {}
			return
		end
		local count = 0
		for _ in p.tips do
			count += 1
		end
		if count < MAX_TIPS then
			p.tips[id] = true
		end
	end)

	R.ToggleFav.OnServerEvent:Connect(function(player, id)
		local p = State.get(player)
		if not p or type(id) ~= "string" or not Config.Items[id] or limited(player, "fav", 0.1) then
			return
		end
		ensure(p)
		p.favs[id] = (not p.favs[id]) or nil
		sync(player)
	end)

	R.SellCommons.OnServerEvent:Connect(function(player)
		if limited(player, "sellc", 1) then
			return
		end
		Loot.sellUpTo(player, 1)
	end)

	R.ClaimSet.OnServerEvent:Connect(function(player, setId)
		local p = State.get(player)
		if not p or type(setId) ~= "string" or limited(player, "claim", 0.5) then
			return
		end
		ensure(p)
		if p.claimed[setId] then
			return
		end
		for _, set in Prefs.sets do
			if set.id == setId then
				for _, id in set.items do
					if not p.collected[id] then
						State.notify(player, "Collect every item in the set first!", Color3.fromRGB(255, 200, 120))
						return
					end
				end
				p.claimed[setId] = true
				State.pay(player, set.reward, set.name .. " set!")
				R.Announce:FireClient(player, set.name .. " complete! +₹" .. set.reward, "tier")
				sync(player)
				return
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(pl)
		for k in lastCall do
			if string.sub(k, 1, #tostring(pl.UserId)) == tostring(pl.UserId) then
				lastCall[k] = nil
			end
		end
	end)
end

return Prefs
