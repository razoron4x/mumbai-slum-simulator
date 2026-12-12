-- Shared state for the "Live" systems: pets, shop, season, social. Owns the profile.live table, the bonus
-- multipliers other systems read, and the debounced snapshot pushed to the client.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local PetDefs = require(ReplicatedStorage.Shared.PetDefs)
local LC = require(ReplicatedStorage.Shared.LiveConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local State = require(script.Parent.State)

local LD = {}
LD.passes = {} -- [Player] = { key = true }
LD.friends = {} -- [Player] = friends in server
LD.hooks = {} -- other modules add snapshot parts: hooks[name] = function(player, p, live) -> table
LD.extraSnap = {}
LD.eventSink = nil -- Season sets this

local function defaults()
	return {
		pets = {}, seq = 0, equipped = {}, spins = 0, pity = { e = 0, l = 0 }, spinCount = 0, wheelFreeAt = 0,
		cosm = { owned = {}, trail = "", hat = "", color = "", emotes = "" },
		starter = 0, wheel = { day = 0, streak = 0 }, codes = {},
		season = { id = LC.SEASON_ID, xp = 0, free = {}, paid = {} },
		weekly = { week = 0, ids = {}, prog = {}, done = {}, earned = 0 },
		luckUntil = 0, auraUntil = 0, offline = 0, notes = {}, gang = "", stats = {}, diwali = 0, testPasses = {},
		bounties = 0, titleWeek = 0,
	}
end

function LD.get(player)
	local p = State.get(player)
	return p and p.live
end

function LD.ensure(player)
	local p = State.get(player)
	if not p then
		return nil
	end
	local d = defaults()
	if type(p.live) ~= "table" then
		p.live = {}
	end
	local l = p.live
	for k, v in d do
		if l[k] == nil or type(l[k]) ~= type(v) then
			l[k] = v
		end
	end
	for k, v in d.cosm do
		if l.cosm[k] == nil then
			l.cosm[k] = v
		end
	end
	for _, id in { "pity" } do
		l[id].e, l[id].l = tonumber(l[id].e) or 0, tonumber(l[id].l) or 0
	end
	if l.season.id ~= LC.SEASON_ID then
		l.season = d.season
	end
	-- drop pets whose definition vanished
	for uid, pet in l.pets do
		if type(pet) ~= "table" or not PetDefs.ById[pet.id] then
			l.pets[uid] = nil
		end
	end
	local eq = {}
	for _, uid in l.equipped do
		if l.pets[uid] then
			table.insert(eq, uid)
		end
	end
	l.equipped = eq
	return l
end

-- pets locked inside an open trade cannot be released or re-offered
LD.lockedUids = {} -- [Player] = { [uid]=true }
function LD.locked(player, uid)
	local t = LD.lockedUids[player]
	return t ~= nil and t[uid] == true
end

function LD.hasPass(player, key)
	local ps = LD.passes[player]
	if ps and ps[key] then
		return true
	end
	local l = LD.get(player)
	return l ~= nil and l.testPasses[key] == true
end

function LD.slots(player)
	return LD.hasPass(player, "pet_slots") and PetDefs.PASS_SLOTS or PetDefs.FREE_SLOTS
end

-- ===== bonuses
local cache = setmetatable({}, { __mode = "k" }) -- [profile] = { cash, xp, luck, speed, power }

local function petSums(l)
	local s = { cash = 0, luck = 0, speed = 0, xp = 0, power = 0 }
	for _, uid in l.equipped do
		local pet = l.pets[uid]
		local def = pet and PetDefs.ById[pet.id]
		if def then
			for w = 1, 2 do
				local kind, v = PetDefs.perkValue(def, w)
				if kind then
					s[kind] += v
				end
			end
		end
	end
	for k, v in s do
		s[k] = math.min(v, PetDefs.Perks[k].cap) / 100
	end
	return s
end

function LD.recalc(player)
	local p = State.get(player)
	local l = p and p.live
	if not l then
		return
	end
	local s = petSums(l)
	local friends = math.min(LD.friends[player] or 0, 5)
	local c = {}
	c.cash = (1 + s.cash + 0.1 * friends + (LD.hasPass(player, "vip_cart") and 0.15 or 0)) * (LD.hasPass(player, "double_cash") and 2 or 1)
	c.passive = LD.hasPass(player, "auto_collect") and 1.25 or 1
	c.xp = 1 + s.xp
	c.luck = (1 + s.luck + (LD.hasPass(player, "lucky_spin") and 0.1 or 0)) * (l.luckUntil > os.time() and 2 or 1)
	c.speed = 1 + math.min(s.speed, 0.6)
	c.power = 1 + s.power
	c.friends = friends
	cache[p] = c
	player:SetAttribute("PetSpeed", c.speed)
	player:SetAttribute("PetPower", c.power)
	local pets = {}
	for _, uid in l.equipped do
		local pet = l.pets[uid]
		if pet then
			table.insert(pets, pet.id)
		end
	end
	player:SetAttribute("Pets", table.concat(pets, ","))
	local ok, Combat = pcall(require, script.Parent.Combat)
	if ok and Combat.refreshSpeed then
		pcall(Combat.refreshSpeed, player)
	end
end

local function bonus(p)
	return cache[p]
end
function LD.mult(player, which)
	local p = State.get(player)
	local c = p and cache[p]
	return c and c[which] or 1
end

-- hooks other files call (set once here)
State.liveCash = function(p)
	local c = bonus(p)
	return c and c.cash or 1
end
State.livePassive = function(p)
	local c = bonus(p)
	return c and c.passive or 1
end
State.liveXp = function(p)
	local c = bonus(p)
	return c and c.xp or 1
end
State.liveLuck = function(player)
	return LD.mult(player, "luck")
end

-- ===== grants
function LD.addSpins(player, n)
	local l = LD.get(player)
	if l then
		l.spins += n
		LD.dirty(player)
	end
end

function LD.addLuckPotion(player, n)
	local l = LD.get(player)
	if not l then
		return
	end
	local base = math.max(l.luckUntil, os.time())
	l.luckUntil = base + LC.LUCK_POTION_SECS * (n or 1)
	LD.recalc(player)
	LD.dirty(player)
	State.notify(player, "Luck Potion! Rare luck is doubled for " .. math.floor((l.luckUntil - os.time()) / 60) .. " min.", Color3.fromRGB(180, 255, 190))
end

function LD.addPet(player, id, source)
	local l = LD.get(player)
	local def = PetDefs.ById[id]
	if not l or not def then
		return nil
	end
	local count = 0
	for _ in l.pets do
		count += 1
	end
	if count >= PetDefs.MAX_PETS then
		State.notify(player, "Pet bag full! Release some pets.", Color3.fromRGB(255, 160, 120))
		return nil
	end
	l.seq += 1
	local uid = tostring(l.seq)
	l.pets[uid] = { id = id, t = os.time(), src = source }
	-- auto-equip into a free slot
	if #l.equipped < LD.slots(player) then
		table.insert(l.equipped, uid)
		LD.recalc(player)
	end
	LD.dirty(player)
	return uid
end

function LD.grant(player, reward)
	local k = reward.kind
	if k == "rupees" then
		State.addRupees(player, reward.amount)
	elseif k == "spins" then
		LD.addSpins(player, reward.amount)
	elseif k == "luck" then
		LD.addLuckPotion(player, reward.amount)
	elseif k == "pet" then
		LD.addPet(player, reward.id, "reward")
	elseif k == "cosmetic" then
		local l = LD.get(player)
		if l then
			l.cosm.owned[reward.id] = true
			LD.dirty(player)
		end
	elseif k == "season" and LD.seasonXp then
		LD.seasonXp(player, reward.amount)
	end
end

function LD.event(player, ev, n)
	if LD.eventSink then
		LD.eventSink(player, ev, n or 1)
	end
end

-- ===== snapshot to client
local pending = {}
function LD.snapshot(player)
	local p = State.get(player)
	local l = p and p.live
	if not l then
		return nil
	end
	local pets = {}
	for uid, pet in l.pets do
		table.insert(pets, { uid = tonumber(uid), id = pet.id, fav = pet.fav or nil })
	end
	table.sort(pets, function(a, b)
		return a.uid < b.uid
	end)
	local snap = {
		pets = pets, equipped = l.equipped, slots = LD.slots(player), spins = l.spins, pity = l.pity, spinCount = l.spinCount,
		freeAt = l.wheelFreeAt, passes = {}, cosm = l.cosm, starter = l.starter, wheel = l.wheel, season = l.season,
		luckUntil = l.luckUntil, auraUntil = l.auraUntil, offline = l.offline, notes = l.notes, gang = l.gang,
		friends = LD.friends[player] or 0, stats = l.stats, codes = nil, testMode = game:GetService("RunService"):IsStudio(),
	}
	for k in LC.Passes do
		snap.passes[k] = LD.hasPass(player, k)
	end
	for name, fn in LD.extraSnap do
		local ok, v = pcall(fn, player, p, l)
		if ok then
			snap[name] = v
		end
	end
	return snap
end

function LD.dirty(player)
	if pending[player] then
		return
	end
	pending[player] = true
	task.delay(0.12, function()
		pending[player] = nil
		if player.Parent then
			local snap = LD.snapshot(player)
			if snap then
				Net.push(player, "snap", snap)
			end
		end
	end)
end

function LD.init()
	Players.PlayerRemoving:Connect(function(pl)
		LD.passes[pl] = nil
		LD.friends[pl] = nil
		pending[pl] = nil
	end)
	Net.on("sync", function(player)
		LD.dirty(player)
	end)
end

return LD
