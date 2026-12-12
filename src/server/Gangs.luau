-- Gangs: create/join/leave, shared stash (rupee bank + items), tag over head. Stash moves go through UpdateAsync so
-- two servers can never withdraw the same item twice.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local Config = require(ReplicatedStorage.Shared.Config)
local LC = require(ReplicatedStorage.Shared.LiveConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local State = require(script.Parent.State)
local LD = require(script.Parent.LiveData)

local Gangs = {}
local AMBER, GREEN = Color3.fromRGB(255, 200, 120), Color3.fromRGB(180, 255, 190)
local okStore, store = pcall(function()
	return DataStoreService:GetDataStore("Gangs_v1")
end)
if not okStore then
	store = nil
end
local mem = {} -- [id] = record
local invites = {} -- [Player] = { id, from, t }

local function idOf(name)
	return string.lower(string.gsub(name, "[^%w]", ""))
end

local function load(id)
	if mem[id] then
		return mem[id]
	end
	if store then
		local ok, rec = pcall(store.GetAsync, store, "g_" .. id)
		if ok and type(rec) == "table" then
			mem[id] = rec
		end
	end
	return mem[id]
end

-- run fn(rec) -> bool on the freshest copy; commits only when fn returns true
local function tx(id, fn)
	local success = false
	local latest
	local ok = false
	if store then
		ok = pcall(function()
			store:UpdateAsync("g_" .. id, function(old)
				local rec = old or mem[id]
				if not rec then
					return nil
				end
				success = fn(rec) == true
				latest = rec
				return success and rec or nil
			end)
		end)
	end
	if not ok then
		local rec = mem[id]
		if not rec then
			return false
		end
		success = fn(rec) == true
		latest = rec
	end
	if latest and success then
		mem[id] = latest
	end
	return success
end

local function applyTag(player)
	local l = LD.get(player)
	local rec = l and l.gang ~= "" and mem[l.gang]
	player:SetAttribute("GangTag", rec and rec.tag or nil)
end

local function members(rec)
	local out = {}
	for uid, name in rec.members do
		table.insert(out, { id = tonumber(uid), name = name, leader = tonumber(uid) == rec.leader })
	end
	table.sort(out, function(a, b)
		return a.name < b.name
	end)
	return out
end

local function refreshMembers(rec)
	for uid in rec.members do
		local pl = Players:GetPlayerByUserId(tonumber(uid))
		if pl then
			applyTag(pl)
			LD.dirty(pl)
		end
	end
end

local function mine(player)
	local l = LD.get(player)
	if not l or l.gang == "" then
		return nil
	end
	return load(l.gang), l
end

local function leave(player, silent)
	local rec, l = mine(player)
	if not rec then
		return
	end
	local id = l.gang
	l.gang = ""
	tx(id, function(r)
		r.members[tostring(player.UserId)] = nil
		if r.leader == player.UserId then
			local nextId = next(r.members)
			r.leader = nextId and tonumber(nextId) or 0
		end
		return true
	end)
	applyTag(player)
	LD.dirty(player)
	if mem[id] then
		refreshMembers(mem[id])
	end
	if not silent then
		State.notify(player, "You left the gang.", AMBER)
	end
end

function Gangs.init()
	LD.extraSnap.gang = function(player, p, l)
		local rec = l.gang ~= "" and mem[l.gang]
		local inv = invites[player]
		local out = { invite = inv and os.clock() - inv.t < 60 and { name = inv.name, from = inv.from } or nil }
		if rec then
			out.id, out.name, out.tag, out.leader = l.gang, rec.name, rec.tag, rec.leader
			out.members, out.bank, out.stash = members(rec), rec.bank, rec.stash
			out.mine = rec.leader == player.UserId
		end
		return out
	end

	Net.on("gangcreate", function(player, name, tag)
		local l = LD.get(player)
		if not l or l.gang ~= "" or type(name) ~= "string" or type(tag) ~= "string" then
			return
		end
		name = string.sub(string.gsub(name, "[^%w ]", ""), 1, 18)
		tag = string.upper(string.sub(string.gsub(tag, "[^%w]", ""), 1, 4))
		local id = idOf(name)
		if #id < 3 or #tag < 2 then
			State.notify(player, "Gang needs a name (3+ letters) and a tag (2-4 letters).", AMBER)
			return
		end
		local filtered = game:GetService("TextService")
		local okF, res = pcall(function()
			return filtered:FilterStringAsync(name .. " " .. tag, player.UserId):GetNonChatStringForBroadcastAsync()
		end)
		if okF and res ~= name .. " " .. tag then
			State.notify(player, "That name isn't allowed.", AMBER)
			return
		end
		if load(id) then
			State.notify(player, "That gang name is taken.", AMBER)
			return
		end
		if not State.spend(player, LC.GANG_COST) then
			State.notify(player, "Starting a gang costs " .. LC.GANG_COST .. " rupees.", AMBER)
			return
		end
		local rec = { name = name, tag = tag, leader = player.UserId, members = { [tostring(player.UserId)] = player.DisplayName }, bank = 0, stash = {}, created = os.time() }
		mem[id] = rec
		if store then
			pcall(store.SetAsync, store, "g_" .. id, rec)
		end
		l.gang = id
		applyTag(player)
		LD.dirty(player)
		game:GetService("ReplicatedStorage").Remotes.Announce:FireAllClients(("%s founded the gang [%s] %s!"):format(player.DisplayName, tag, name), "funny")
	end)

	Net.on("ganginvite", function(player, targetId)
		local rec, l = mine(player)
		local target = Players:GetPlayerByUserId(tonumber(targetId) or 0)
		if not rec or not target or target == player or not LD.get(target) or LD.get(target).gang ~= "" then
			State.notify(player, "That player can't be invited right now.", AMBER)
			return
		end
		local n = 0
		for _ in rec.members do
			n += 1
		end
		if n >= LC.GANG_MAX then
			State.notify(player, "Gang is full.", AMBER)
			return
		end
		invites[target] = { id = l.gang, name = rec.name, from = player.DisplayName, t = os.clock() }
		State.notify(player, "Invite sent to " .. target.DisplayName, GREEN)
		LD.dirty(target)
	end)

	Net.on("gangaccept", function(player)
		local inv = invites[player]
		local l = LD.get(player)
		invites[player] = nil
		if not inv or not l or l.gang ~= "" or os.clock() - inv.t > 60 or not load(inv.id) then
			return
		end
		local joined = tx(inv.id, function(r)
			local n = 0
			for _ in r.members do
				n += 1
			end
			if n >= LC.GANG_MAX then
				return false
			end
			r.members[tostring(player.UserId)] = player.DisplayName
			return true
		end)
		if joined then
			l.gang = inv.id
			applyTag(player)
			refreshMembers(mem[inv.id])
			LD.dirty(player)
		end
	end)

	Net.on("gangleave", function(player)
		leave(player)
	end)

	Net.on("gangkick", function(player, targetId)
		local rec, l = mine(player)
		targetId = tonumber(targetId)
		if not rec or rec.leader ~= player.UserId or not targetId or targetId == player.UserId then
			return
		end
		tx(l.gang, function(r)
			r.members[tostring(targetId)] = nil
			return true
		end)
		local t = Players:GetPlayerByUserId(targetId)
		local tl = t and LD.get(t)
		if tl and tl.gang == l.gang then
			tl.gang = ""
			applyTag(t)
			LD.dirty(t)
		end
		refreshMembers(mem[l.gang])
		LD.dirty(player)
	end)

	Net.on("gangdeposit", function(player, kind, key, n)
		local rec, l = mine(player)
		n = math.floor(tonumber(n) or 0)
		if not rec or n < 1 or n > 10000000 then
			return
		end
		if kind == "rupees" then
			if not State.spend(player, n) then
				return
			end
			if not tx(l.gang, function(r)
				r.bank += n
				return true
			end) then
				State.addRupees(player, n)
			end
		elseif kind == "item" and type(key) == "string" and Config.Items[key] then
			if not State.removeItem(player, key, n) then
				return
			end
			if not tx(l.gang, function(r)
				r.stash[key] = (r.stash[key] or 0) + n
				return true
			end) then
				State.addItem(player, key, n)
			end
		end
		LD.dirty(player)
		for uid in mem[l.gang].members do
			local pl = Players:GetPlayerByUserId(tonumber(uid))
			if pl then
				LD.dirty(pl)
			end
		end
	end)

	Net.on("gangwithdraw", function(player, kind, key, n)
		local rec, l = mine(player)
		n = math.floor(tonumber(n) or 0)
		if not rec or rec.leader ~= player.UserId or n < 1 then
			return
		end
		if kind == "rupees" then
			if tx(l.gang, function(r)
				if r.bank < n then
					return false
				end
				r.bank -= n
				return true
			end) then
				State.addRupees(player, n)
			end
		elseif kind == "item" and type(key) == "string" and Config.Items[key] then
			if tx(l.gang, function(r)
				if (r.stash[key] or 0) < n then
					return false
				end
				r.stash[key] -= n
				if r.stash[key] <= 0 then
					r.stash[key] = nil
				end
				return true
			end) then
				State.addItem(player, key, n)
			end
		end
		LD.dirty(player)
	end)

	Gangs.onJoin = function(player)
		local l = LD.get(player)
		if l and l.gang ~= "" then
			local rec = load(l.gang)
			if rec and rec.members[tostring(player.UserId)] then
				applyTag(player)
			else
				l.gang = ""
			end
		end
	end
	Players.PlayerRemoving:Connect(function(pl)
		invites[pl] = nil
	end)
end

return Gangs
