-- Pet system: wheels that roll pets, equip slots (3, or 6 with the pass), perks, release. Models are built on the client.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local R = require(ReplicatedStorage.Shared.Remotes)
local PetDefs = require(ReplicatedStorage.Shared.PetDefs)
local Net = require(ReplicatedStorage.Shared.Net)
local State = require(script.Parent.State)
local LD = require(script.Parent.LiveData)

local Pets = {}
local rng = Random.new()
local byRarity = {}
for _, d in PetDefs.List do
	byRarity[d.rarity] = byRarity[d.rarity] or {}
	table.insert(byRarity[d.rarity], d)
end

local function karma(player)
	local ok, Loot = pcall(require, script.Parent.Loot)
	if ok and Loot.karmaMult then
		return Loot.karmaMult(player) -- already includes the pet / potion luck hook
	end
	return LD.mult(player, "luck")
end

-- pick a rarity index; minIdx forces pity
local function pickRarity(boost, minIdx)
	local total, weights = 0, {}
	for i, r in PetDefs.Rarities do
		local w = r.weight
		if i >= 3 then
			w *= boost
		end
		if i < (minIdx or 1) then
			w = 0
		end
		weights[i] = w
		total += w
	end
	local roll = rng:NextNumber() * total
	for i, w in weights do
		roll -= w
		if roll <= 0 and w > 0 then
			return i
		end
	end
	return minIdx or 1
end

function Pets.rollOne(player, wheelId)
	local l = LD.get(player)
	local wheel = PetDefs.Wheels[wheelId] or PetDefs.Wheels[1]
	l.spinCount += 1
	l.pity.e += 1
	l.pity.l += 1
	local minIdx = 1
	if l.pity.l >= PetDefs.PITY_LEGENDARY then
		minIdx = 5
	elseif l.pity.e >= PetDefs.PITY_EPIC then
		minIdx = 4
	end
	local idx = pickRarity(wheel.boost * karma(player), minIdx)
	if idx >= 4 then
		l.pity.e = 0
	end
	if idx >= 5 then
		l.pity.l = 0
	end
	local pool = byRarity[PetDefs.Rarities[idx].id]
	return pool[rng:NextInteger(1, #pool)]
end

local function announce(player, def)
	local r = PetDefs.rarity(def.rarity)
	if r.announce then
		local msg = ("%s just rolled the %s pet %s!"):format(player.DisplayName, string.upper(r.word), def.name)
		R.Announce:FireAllClients(msg, "tier")
	end
end

-- results: array of pet defs. Returns false if the bag is full.
local function doSpin(player, wheelId, count, method)
	local l = LD.get(player)
	local p = State.get(player)
	if not l or not p then
		return
	end
	wheelId = math.clamp(math.floor(tonumber(wheelId) or 1), 1, #PetDefs.Wheels)
	count = (count == 10) and 10 or 1
	local wheel = PetDefs.Wheels[wheelId]
	local owned = 0
	for _ in l.pets do
		owned += 1
	end
	if owned + count > PetDefs.MAX_PETS then
		State.notify(player, "Pet bag nearly full. Release some pets first.", Color3.fromRGB(255, 160, 120))
		return
	end
	if method == "free" then
		count = 1
		wheelId, wheel = 1, PetDefs.Wheels[1]
		if os.time() < l.wheelFreeAt then
			State.notify(player, "Free pet spin in " .. math.ceil((l.wheelFreeAt - os.time()) / 60) .. " min.", Color3.fromRGB(255, 200, 120))
			return
		end
		l.wheelFreeAt = os.time() + (LD.hasPass(player, "lucky_spin") and 600 or 1800)
	elseif method == "tickets" then
		if l.spins < count then
			State.notify(player, "Not enough pet spins.", Color3.fromRGB(255, 200, 120))
			return
		end
		l.spins -= count
	else
		if not State.spend(player, wheel.cost * count) then
			State.notify(player, "Needs " .. wheel.cost * count .. " rupees.", Color3.fromRGB(255, 200, 120))
			return
		end
	end
	local results = {}
	for _ = 1, count do
		local def = Pets.rollOne(player, wheelId)
		local uid = LD.addPet(player, def.id, "wheel")
		table.insert(results, { id = def.id, uid = uid })
		announce(player, def)
	end
	LD.event(player, "spin", count)
	LD.dirty(player)
	Net.push(player, "spinres", { wheel = wheelId, results = results })
end
Pets.spin = doSpin

function Pets.init()
	Net.on("petspin", doSpin)

	Net.on("petequip", function(player, uid)
		local l = LD.get(player)
		uid = tostring(uid)
		if not l or not l.pets[uid] then
			return
		end
		local at = table.find(l.equipped, uid)
		if at then
			table.remove(l.equipped, at)
		elseif #l.equipped < LD.slots(player) then
			table.insert(l.equipped, uid)
		else
			State.notify(player, "Slots full. Unequip a pet first" .. (LD.hasPass(player, "pet_slots") and "." or " (the 6-slot pass adds three more)."), Color3.fromRGB(255, 200, 120))
			return
		end
		LD.recalc(player)
		LD.dirty(player)
	end)

	Net.on("petfav", function(player, uid)
		local l = LD.get(player)
		uid = tostring(uid)
		if l and l.pets[uid] then
			l.pets[uid].fav = (not l.pets[uid].fav) or nil
			LD.dirty(player)
		end
	end)

	Net.on("petbest", function(player)
		-- equip the strongest pets
		local l = LD.get(player)
		if not l then
			return
		end
		local list = {}
		for uid, pet in l.pets do
			local def = PetDefs.ById[pet.id]
			table.insert(list, { uid = uid, score = PetDefs.RarityIndex[def.rarity] * 10 + (def.perk2 and 3 or 0) })
		end
		table.sort(list, function(a, b)
			return a.score > b.score
		end)
		l.equipped = {}
		for i = 1, math.min(#list, LD.slots(player)) do
			table.insert(l.equipped, list[i].uid)
		end
		LD.recalc(player)
		LD.dirty(player)
	end)

	Net.on("petrelease", function(player, uids)
		local l = LD.get(player)
		if not l or type(uids) ~= "table" then
			return
		end
		local total, n = 0, 0
		for i, uid in uids do
			if i > 60 then
				break
			end
			uid = tostring(uid)
			local pet = l.pets[uid]
			if pet and not pet.fav and not LD.locked(player, uid) then
				local at = table.find(l.equipped, uid)
				if at then
					table.remove(l.equipped, at)
				end
				total += math.floor(PetDefs.worth(PetDefs.ById[pet.id]) * 0.5)
				l.pets[uid] = nil
				n += 1
			end
		end
		if n > 0 then
			State.addRupees(player, total)
			LD.recalc(player)
			LD.dirty(player)
			State.notify(player, ("Released %d pets for %d rupees."):format(n, total), Color3.fromRGB(180, 255, 190))
		end
	end)
end

return Pets
