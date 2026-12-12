-- Player-to-player trading with pets, items and rupees. Both sides add offers, press Ready, and a 10 second
-- countdown runs before anything moves. Any change cancels the countdown. Everything is validated again at the swap.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local PetDefs = require(ReplicatedStorage.Shared.PetDefs)
local Net = require(ReplicatedStorage.Shared.Net)
local State = require(script.Parent.State)
local LD = require(script.Parent.LiveData)

local Trading = {}
local AMBER, GREEN = Color3.fromRGB(255, 200, 120), Color3.fromRGB(180, 255, 190)
local COUNTDOWN = 10
local TAX = 0.05
local sessions = {} -- [Player] = session (both players point to the same table)
local requests = {} -- [target Player] = { from = Player, t }

local function empty()
	return { pets = {}, items = {}, rupees = 0, ready = false }
end

local function view(s, player)
	local other = s.a == player and s.b or s.a
	local mine, theirs = s.o[player], s.o[other]
	local function pack(o, owner)
		local pets = {}
		local l = LD.get(owner)
		for _, uid in o.pets do
			local pet = l and l.pets[uid]
			if pet then
				table.insert(pets, { uid = tonumber(uid), id = pet.id })
			end
		end
		local items = {}
		for id, n in o.items do
			table.insert(items, { id = id, n = n })
		end
		return { pets = pets, items = items, rupees = o.rupees, ready = o.ready }
	end
	return { open = true, partner = { id = other.UserId, name = other.DisplayName }, mine = pack(mine, player), theirs = pack(theirs, other), lockAt = s.lockAt and (s.lockAt - os.clock()) or nil, total = COUNTDOWN }
end

local function push(s)
	for _, pl in { s.a, s.b } do
		if pl.Parent then
			Net.push(pl, "trade", view(s, pl))
		end
	end
end

local function close(s, why)
	s.closed = true
	for _, pl in { s.a, s.b } do
		sessions[pl] = nil
		LD.lockedUids[pl] = nil
		if pl.Parent then
			Net.push(pl, "trade", { open = false, why = why })
		end
	end
end

local function relock(s)
	for _, pl in { s.a, s.b } do
		local t = {}
		for _, uid in s.o[pl].pets do
			t[uid] = true
		end
		LD.lockedUids[pl] = t
	end
end

local function unready(s)
	s.o[s.a].ready, s.o[s.b].ready = false, false
	s.lockAt = nil
	s.token = (s.token or 0) + 1
end

local function validate(s)
	for _, pl in { s.a, s.b } do
		local o, l, p = s.o[pl], LD.get(pl), State.get(pl)
		if not l or not p or not pl.Parent then
			return false, "A player left."
		end
		for _, uid in o.pets do
			if not l.pets[uid] then
				return false, pl.DisplayName .. " no longer has an offered pet."
			end
		end
		for id, n in o.items do
			if State.count(pl, id) < n then
				return false, pl.DisplayName .. " no longer has an offered item."
			end
		end
		if p.rupees < o.rupees then
			return false, pl.DisplayName .. " doesn't have the rupees."
		end
	end
	-- bag space
	for _, pair in { { s.a, s.b }, { s.b, s.a } } do
		local giver, taker = pair[1], pair[2]
		local count = 0
		for _ in LD.get(taker).pets do
			count += 1
		end
		if count - #s.o[taker].pets + #s.o[giver].pets > PetDefs.MAX_PETS then
			return false, taker.DisplayName .. "'s pet bag would overflow."
		end
	end
	return true
end

local function execute(s)
	local ok, why = validate(s)
	if not ok then
		close(s, why)
		return
	end
	local moved = {}
	for _, pair in { { s.a, s.b }, { s.b, s.a } } do
		local giver, taker = pair[1], pair[2]
		local o, gl = s.o[giver], LD.get(giver)
		for _, uid in o.pets do
			local pet = gl.pets[uid]
			gl.pets[uid] = nil
			local at = table.find(gl.equipped, uid)
			if at then
				table.remove(gl.equipped, at)
			end
			table.insert(moved, { to = taker, id = pet.id })
		end
		for id, n in o.items do
			State.removeItem(giver, id, n)
			State.addItem(taker, id, n)
		end
		if o.rupees > 0 then
			State.spend(giver, o.rupees)
			State.addRupees(taker, o.rupees - math.floor(o.rupees * TAX))
		end
	end
	for _, m in moved do
		LD.addPet(m.to, m.id, "trade")
	end
	for _, pl in { s.a, s.b } do
		LD.recalc(pl)
		LD.dirty(pl)
		LD.event(pl, "trade", 1)
		LD.seasonXp(pl, 30)
		State.notify(pl, "Trade complete!", GREEN)
	end
	close(s, "done")
end

local function start(a, b)
	local s = { a = a, b = b, o = { [a] = empty(), [b] = empty() } }
	sessions[a], sessions[b] = s, s
	LD.lockedUids[a], LD.lockedUids[b] = {}, {}
	push(s)
end

function Trading.init()
	Net.on("tradereq", function(player, targetId)
		local target = Players:GetPlayerByUserId(tonumber(targetId) or 0)
		if not target or target == player or sessions[player] or sessions[target] or not LD.get(target) then
			State.notify(player, "That player can't trade right now.", AMBER)
			return
		end
		requests[target] = { from = player, t = os.clock() }
		Net.push(target, "tradeinv", { id = player.UserId, name = player.DisplayName })
		State.notify(player, "Trade request sent to " .. target.DisplayName, GREEN)
	end)
	Net.on("tradeaccept", function(player, accept)
		local r = requests[player]
		requests[player] = nil
		if not r or os.clock() - r.t > 40 or not r.from.Parent or sessions[player] or sessions[r.from] then
			return
		end
		if accept then
			start(r.from, player)
		else
			State.notify(r.from, player.DisplayName .. " declined the trade.", AMBER)
		end
	end)

	local function withSession(fn)
		return function(player, ...)
			local s = sessions[player]
			if s and not s.closed then
				fn(s, player, ...)
			end
		end
	end

	Net.on("tradeadd", withSession(function(s, player, kind, key, n)
		local o = s.o[player]
		if kind == "pet" then
			local uid = tostring(key)
			local l = LD.get(player)
			if l.pets[uid] and not table.find(o.pets, uid) and #o.pets < 12 then
				table.insert(o.pets, uid)
			else
				return
			end
		elseif kind == "item" and type(key) == "string" and Config.Items[key] then
			n = math.floor(tonumber(n) or 1)
			local cur = o.items[key] or 0
			if n < 1 or cur + n > State.count(player, key) then
				return
			end
			o.items[key] = cur + n
		elseif kind == "rupees" then
			n = math.floor(tonumber(n) or 0)
			local p = State.get(player)
			o.rupees = math.clamp(n, 0, p.rupees)
		else
			return
		end
		unready(s)
		relock(s)
		push(s)
	end))
	Net.on("traderemove", withSession(function(s, player, kind, key)
		local o = s.o[player]
		if kind == "pet" then
			local at = table.find(o.pets, tostring(key))
			if at then
				table.remove(o.pets, at)
			end
		elseif kind == "item" then
			o.items[key] = nil
		end
		unready(s)
		relock(s)
		push(s)
	end))
	Net.on("tradeready", withSession(function(s, player, on)
		s.o[player].ready = on == true
		s.lockAt = nil
		s.token = (s.token or 0) + 1
		if s.o[s.a].ready and s.o[s.b].ready then
			s.lockAt = os.clock() + COUNTDOWN
			local token = s.token
			task.delay(COUNTDOWN + 0.2, function()
				if not s.closed and s.token == token and s.o[s.a].ready and s.o[s.b].ready then
					execute(s)
				end
			end)
		end
		push(s)
	end))
	Net.on("tradecancel", withSession(function(s, player)
		close(s, player.DisplayName .. " cancelled the trade.")
	end))
	Players.PlayerRemoving:Connect(function(pl)
		requests[pl] = nil
		local s = sessions[pl]
		if s then
			close(s, pl.DisplayName .. " left.")
		end
	end)
end

return Trading
