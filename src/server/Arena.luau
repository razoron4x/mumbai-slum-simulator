-- Akhada arena: step on an entry spot to queue for a 1v1 duel. Winner loots some of the loser's carried
-- items and earns arena rewards and arena XP. Nobody dies in the ring (a duel ends at low health).
--
-- Hooks for the visuals thread (CollectionService tags on any BasePart):
--   ArenaEntry : the spot players use to join the queue (a prompt is attached)
--   ArenaRing  : centre of the fighting ring (two fighters are placed on either side of it)
--   ArenaExit  : where finished fighters are sent back to (optional; defaults to the entry)
-- With no tags, a simple ring and entry are built near the grand temple.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Pois = require(script.Parent.Pois)

local Arena = {}
local C = Color3.fromRGB
local queue = {} -- players waiting
local duel -- { a, b } while a duel is running
local ring, exitPos, entryPos

local RANKS = { { 0, "Newcomer" }, { 100, "Pehlwan" }, { 300, "Akhada Star" }, { 700, "Arena Champion" }, { 1500, "Legend of the Akhada" } }
local function rankOf(xp)
	local name = RANKS[1][2]
	for _, r in RANKS do
		if xp >= r[1] then
			name = r[2]
		end
	end
	return name
end

local function root(pl)
	return pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
end

local function hum(pl)
	return pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
end

local function say(pl, text, color)
	State.notify(pl, text, color or C(255, 220, 130))
end

local function removeFromQueue(pl)
	local i = table.find(queue, pl)
	if i then
		table.remove(queue, i)
	end
end

local tryMatch
local function finish(winner, loser)
	local d = duel
	duel = nil
	for _, pl in { winner, loser } do
		local h, r = hum(pl), root(pl)
		if h then
			h.Health = h.MaxHealth
		end
		if r then
			r.CFrame = CFrame.new(exitPos + Vector3.new(math.random(-3, 3), 3, math.random(-3, 3)))
		end
	end
	if not d then
		task.defer(tryMatch)
		return
	end
	task.defer(tryMatch)
	local pw, pl2 = State.get(winner), State.get(loser)
	if pw then
		pw.arenaWins = (pw.arenaWins or 0) + 1
		pw.arenaXp = (pw.arenaXp or 0) + 40
		local rank = rankOf(pw.arenaXp)
		local rupees = Config.ARENA_REWARD + 25 * pw.arenaWins
		State.pay(winner, rupees, "Arena win")
		State.addXp(winner, 90)
		-- loot up to 2 stacks of 1 item each from the loser (never the vault, never passives)
		local taken = {}
		if pl2 then
			local list = {}
			for id, n in pl2.items do
				local def = Config.Items[id]
				if n > 0 and def and not def.passive then
					table.insert(list, id)
				end
			end
			table.sort(list, function(a, b)
				return Config.Items[a].value > Config.Items[b].value
			end)
			for i = 1, math.min(2, #list) do
				if State.removeItem(loser, list[i], 1) then
					State.addItem(winner, list[i], 1)
					table.insert(taken, Config.Items[list[i]].emoji .. " " .. Config.Items[list[i]].name)
				end
			end
		end
		say(winner, ("🏆 You won! +₹%d, +40 arena XP (%s)%s"):format(rupees, rank, #taken > 0 and ("\nLooted: " .. table.concat(taken, ", ")) or ""), C(150, 255, 160))
		R.Announce:FireAllClients("🥋 " .. winner.DisplayName .. " beat " .. loser.DisplayName .. " in the akhada!", "funny")
	end
	if pl2 then
		pl2.arenaXp = (pl2.arenaXp or 0) + 10
		State.addXp(loser, 20)
		say(loser, "You lost the bout. +10 arena XP for showing up. Train and come back!", C(255, 200, 120))
	end
end

local function startDuel(a, b)
	duel = { a = a, b = b }
	local ha, hb = hum(a), hum(b)
	local ra, rb = root(a), root(b)
	if not (ha and hb and ra and rb) then
		duel = nil
		return
	end
	local mid = ring
	ra.CFrame = CFrame.lookAt(mid + Vector3.new(-8, 3, 0), mid)
	rb.CFrame = CFrame.lookAt(mid + Vector3.new(8, 3, 0), mid)
	ha.Health, hb.Health = ha.MaxHealth, hb.MaxHealth
	say(a, "🥋 Duel vs " .. b.DisplayName .. "! Fight with Q.")
	say(b, "🥋 Duel vs " .. a.DisplayName .. "! Fight with Q.")
	local d = duel
	task.spawn(function()
		local t0 = os.clock()
		while duel == d do
			task.wait(0.2)
			local la, lb = hum(a), hum(b)
			if not a.Parent or not la or la.Health <= 25 then
				return finish(b, a)
			end
			if not b.Parent or not lb or lb.Health <= 25 then
				return finish(a, b)
			end
			if os.clock() - t0 > 120 then
				say(a, "Time! Draw.")
				say(b, "Time! Draw.")
				duel = nil
				task.defer(tryMatch)
				for _, pl in { a, b } do
					local r = root(pl)
					if r then
						r.CFrame = CFrame.new(exitPos + Vector3.new(0, 3, 0))
					end
				end
				return
			end
		end
	end)
end

function tryMatch()
	if duel then
		return
	end
	for i = #queue, 1, -1 do
		if not queue[i].Parent or not hum(queue[i]) then
			table.remove(queue, i)
		end
	end
	if #queue >= 2 then
		local a, b = table.remove(queue, 1), table.remove(queue, 1)
		startDuel(a, b)
	end
end

local function attach(part)
	entryPos = entryPos or part.Position
	local pp = Util.prompt(part, "Enter the akhada", "1v1 duel · win loot, rupees and arena XP", { hold = 0.5, dist = 12 })
	pp.Triggered:Connect(function(player)
		if duel and (duel.a == player or duel.b == player) then
			return
		end
		if table.find(queue, player) then
			removeFromQueue(player)
			say(player, "You left the queue.")
			return
		end
		table.insert(queue, player)
		local p = State.get(player)
		say(player, ("Queued for a duel (%s, %d wins). Waiting for an opponent..."):format(rankOf(p and p.arenaXp or 0), p and p.arenaWins or 0))
		tryMatch()
	end)
end

local function buildFallback()
	local base = Vector3.new(120, 0, 120)
	local ok, Landmarks = pcall(require, script.Parent.Landmarks)
	if ok then
		for _, t in Landmarks.temples do
			if t.size == "large" and t.pos then
				base = t.pos + Vector3.new(0, 0, 60)
				break
			end
		end
	end
	local floor = Util.part({ Name = "ArenaRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 36, 36), Color = C(190, 150, 100), Material = Enum.Material.Sand, CFrame = CFrame.new(base + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, workspace)
	CollectionService:AddTag(floor, "ArenaRing")
	local gate = Util.part({ Name = "ArenaEntry", Size = Vector3.new(6, 1, 6), Color = C(230, 130, 40), Material = Enum.Material.Neon, CFrame = CFrame.new(base + Vector3.new(26, 0.6, 0)) }, workspace)
	CollectionService:AddTag(gate, "ArenaEntry")
	Util.billboard(gate, "🥋 AKHADA ARENA", { y = 3, w = 240, h = 34, color = C(255, 220, 140), maxDist = 120 })
end

function Arena.init(combat)
	if combat then
		-- duelling in the ring is not a crime
		combat.inDuel = function(a, b)
			return duel ~= nil and ((duel.a == a and duel.b == b) or (duel.a == b and duel.b == a))
		end
	end
	task.delay(4, function()
		if #CollectionService:GetTagged("ArenaEntry") == 0 then
			buildFallback()
		end
		local rings = CollectionService:GetTagged("ArenaRing")
		ring = rings[1] and rings[1].Position or Vector3.new(120, 1, 180)
		local exits = CollectionService:GetTagged("ArenaExit")
		for _, part in CollectionService:GetTagged("ArenaEntry") do
			attach(part)
			Pois.add("Akhada Arena", "🥋", part.Position, "arena")
		end
		exitPos = exits[1] and exits[1].Position or entryPos or ring + Vector3.new(26, 0, 0)
		CollectionService:GetInstanceAddedSignal("ArenaEntry"):Connect(attach)
	end)
	Players.PlayerRemoving:Connect(removeFromQueue)
end

return Arena
