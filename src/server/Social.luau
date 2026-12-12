-- Social: throw rupees (and the audience boost), player bounties, global leaderboards, phone notes, stat tracking.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local R = require(ReplicatedStorage.Shared.Remotes)
local LC = require(ReplicatedStorage.Shared.LiveConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local State = require(script.Parent.State)
local LD = require(script.Parent.LiveData)

local Social = {}
local GREEN, AMBER = Color3.fromRGB(180, 255, 190), Color3.fromRGB(255, 200, 120)
local rng = Random.new()
local bounties = {} -- [userId] = { total, by = { name = n } }

local WIN_LINES = { "The crowd goes WILD! Double back!", "Lucky note! Doubled!", "Someone filmed it. Doubled!", "Aunty approves. Double rupees!" }
local LOSE_LINES = { "The note flew into a puddle. Gone!", "A crow stole it. Gone!", "The wind took it. Gone!", "Fumbled it. Gone!" }

-- nearest Humanoid model in front of the thrower
local function findTarget(player, dir)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	local seen, best, bestScore = {}, nil, -1
	for _, part in workspace:GetPartBoundsInRadius(root.Position, 34) do
		local m = part:FindFirstAncestorOfClass("Model")
		if m and not seen[m] and m ~= player.Character then
			seen[m] = true
			local hum = m:FindFirstChildOfClass("Humanoid")
			local hrp = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
			if hum and hum.Health > 0 and hrp then
				local off = hrp.Position - root.Position
				local dist = off.Magnitude
				local dot = dist > 0.1 and off.Unit:Dot(dir) or 1
				if dot > 0.35 then
					local score = dot * 2 - dist / 34
					if score > bestScore then
						best, bestScore = m, score
					end
				end
			end
		end
	end
	return best
end

local lastThrow = {}
local function throw(player, idx, dir)
	local amount = LC.THROW_AMOUNTS[math.floor(tonumber(idx) or 0)]
	if not amount or typeof(dir) ~= "Vector3" or dir.Magnitude < 0.1 or dir ~= dir then
		return
	end
	if os.clock() - (lastThrow[player] or 0) < 0.3 then
		return
	end
	lastThrow[player] = os.clock()
	local p = State.get(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not p or not root then
		return
	end
	local target = findTarget(player, dir.Unit)
	if not target then
		State.notify(player, "Nobody close enough to throw at.", AMBER)
		return
	end
	if p.rupees < amount then
		State.notify(player, "Not enough rupees to throw.", AMBER)
		return
	end
	local tp = Players:GetPlayerFromCharacter(target)
	local tpos = (target:FindFirstChild("HumanoidRootPart") or target.PrimaryPart).Position
	State.spend(player, amount)
	LD.event(player, "throw", 1)
	local win = false
	if tp then
		-- cheering a fighter: they keep 40% as tips and gain Audience stacks (more damage for a while)
		State.addRupees(tp, math.floor(amount * 0.4))
		local stacks = math.min(10, (tp:GetAttribute("Audience") or 0) + math.max(1, math.floor(amount / 100)))
		tp:SetAttribute("Audience", stacks)
		tp:SetAttribute("AudienceUntil", os.clock() + 25)
		State.notify(tp, player.DisplayName .. " cheers you on! Audience boost x" .. stacks, GREEN)
		State.notify(player, "You cheered " .. tp.DisplayName .. "!", GREEN)
	else
		win = rng:NextNumber() < 0.5
		if win then
			State.addRupees(player, amount * 2)
			State.notify(player, WIN_LINES[rng:NextInteger(1, #WIN_LINES)] .. " +" .. amount * 2, GREEN)
		else
			State.notify(player, LOSE_LINES[rng:NextInteger(1, #LOSE_LINES)], AMBER)
		end
	end
	Net.pushAll("throwfx", { from = root.Position + Vector3.new(0, 2, 0), to = tpos + Vector3.new(0, 2, 0), win = win, amount = amount, who = player.UserId })
end

-- ===== bounties
local function setBountyAttr(userId)
	local pl = Players:GetPlayerByUserId(userId)
	if pl then
		local b = bounties[userId]
		pl:SetAttribute("Bounty", b and b.total or nil)
	end
end

local function watchDeath(player, char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then
		return
	end
	hum.Died:Connect(function()
		local ok, Combat = pcall(require, script.Parent.Combat)
		local hit = ok and Combat.lastHitBy and Combat.lastHitBy[player]
		local b = bounties[player.UserId]
		if b and hit and os.clock() - hit.t < 10 and hit.by.Parent and hit.by ~= player then
			bounties[player.UserId] = nil
			setBountyAttr(player.UserId)
			State.addRupees(hit.by, b.total)
			R.Announce:FireAllClients(("%s collected the %d rupee bounty on %s!"):format(hit.by.DisplayName, b.total, player.DisplayName), "funny")
		end
	end)
end

-- ===== leaderboards
local boards = {
	rich = { store = "LB_Richest", label = "Richest", stat = function(p) return p.rupees end },
	stolen = { store = "LB_Stolen", label = "Most stolen", stat = function(p) return p.live.stats.stolen or 0 end },
	cows = { store = "LB_Cows", label = "Cows petted", stat = function(p) return p.live.stats.cows or 0 end },
}
local boardCache = {}
local nameCache = {}
local function nameOf(uid)
	if nameCache[uid] then
		return nameCache[uid]
	end
	local ok, n = pcall(Players.GetNameFromUserIdAsync, Players, uid)
	nameCache[uid] = ok and n or ("Player" .. uid)
	return nameCache[uid]
end

local function fetchBoard(kind)
	local c = boardCache[kind]
	if c and os.clock() - c.t < 60 then
		return c.rows
	end
	local rows = {}
	local ok = pcall(function()
		local store = DataStoreService:GetOrderedDataStore(boards[kind].store)
		for i, e in store:GetSortedAsync(false, 10):GetCurrentPage() do
			table.insert(rows, { rank = i, name = nameOf(tonumber(e.key)), value = e.value })
		end
	end)
	if not ok then
		-- offline/Studio fallback: just the players in this server
		for _, pl in Players:GetPlayers() do
			local p = State.get(pl)
			if p and p.live then
				table.insert(rows, { name = pl.DisplayName, value = boards[kind].stat(p) })
			end
		end
		table.sort(rows, function(a, b)
			return a.value > b.value
		end)
		for i, r in rows do
			r.rank = i
		end
	end
	boardCache[kind] = { t = os.clock(), rows = rows }
	return rows
end

function Social.init()
	State.afterPay = function(player, amount, label)
		LD.event(player, "earn", amount)
		LD.seasonXp(player, math.min(25, amount / 80))
		local l = LD.get(player)
		if l and type(label) == "string" and string.find(string.lower(label), "cow") then
			l.stats.cows = (l.stats.cows or 0) + 1
			LD.event(player, "cow", 1)
		end
	end
	State.afterXp = function(player, amount)
		LD.event(player, "xp", amount)
		LD.seasonXp(player, amount * 0.5)
	end
	local okC, Combat = pcall(require, script.Parent.Combat)
	if okC then
		Combat.onSteal = function(thief)
			local l = LD.get(thief)
			if l then
				l.stats.stolen = (l.stats.stolen or 0) + 1
				LD.event(thief, "steal", 1)
			end
		end
	end

	Net.on("throw", throw)

	Net.on("bounty", function(player, targetId, amount)
		amount = math.floor(tonumber(amount) or 0)
		local target = Players:GetPlayerByUserId(tonumber(targetId) or 0)
		if not target or target == player or amount < LC.BOUNTY_MIN or amount > LC.BOUNTY_MAX then
			State.notify(player, "Bounty needs another player and " .. LC.BOUNTY_MIN .. "+ rupees.", AMBER)
			return
		end
		if not State.spend(player, amount) then
			State.notify(player, "Not enough rupees.", AMBER)
			return
		end
		local b = bounties[target.UserId] or { total = 0 }
		b.total += amount
		bounties[target.UserId] = b
		setBountyAttr(target.UserId)
		local reasons = { "stealing the last samosa", "bad chai opinions", "walking too slowly", "wearing socks with chappals" }
		R.Announce:FireAllClients(("WANTED: %s for %s! Bounty %d rupees. Defeat them to collect."):format(target.DisplayName, reasons[rng:NextInteger(1, #reasons)], b.total), "funny")
	end)

	Net.on("board", function(player, kind)
		if not boards[kind] then
			return
		end
		task.spawn(function()
			Net.push(player, "board", { kind = kind, label = boards[kind].label, rows = fetchBoard(kind) })
		end)
	end)

	Net.on("note", function(player, idx, text)
		local l = LD.get(player)
		idx = math.floor(tonumber(idx) or 0)
		if not l or idx < 1 or idx > 8 then
			return
		end
		if text == nil or text == "" then
			l.notes[idx] = nil
		elseif type(text) == "string" then
			l.notes[idx] = string.sub(text, 1, 120)
		end
		-- keep it a dense array
		local out = {}
		for i = 1, 8 do
			if l.notes[i] then
				table.insert(out, l.notes[i])
			end
		end
		l.notes = out
		LD.dirty(player)
	end)

	Social.onJoin = function(player)
		player.CharacterAdded:Connect(function(char)
			watchDeath(player, char)
		end)
		if player.Character then
			task.spawn(watchDeath, player, player.Character)
		end
		local b = bounties[player.UserId]
		if b then
			setBountyAttr(player.UserId)
		end
	end

	-- audience decay, leaderboard upload
	task.spawn(function()
		local tick = 0
		while true do
			task.wait(1)
			tick += 1
			for _, pl in Players:GetPlayers() do
				local a = pl:GetAttribute("Audience")
				if a and a > 0 and os.clock() > (pl:GetAttribute("AudienceUntil") or 0) then
					pl:SetAttribute("Audience", a > 1 and a - 1 or nil)
					pl:SetAttribute("AudienceUntil", os.clock() + 5)
				end
			end
			if tick % 120 == 0 then
				for _, pl in Players:GetPlayers() do
					local p = State.get(pl)
					if p and p.live then
						if p.rupees > (p.live.stats.richest or 0) then
							p.live.stats.richest = p.rupees
						end
						for kind, b in boards do
							local v = kind == "rich" and (p.live.stats.richest or 0) or b.stat(p)
							if v > 0 then
								pcall(function()
									DataStoreService:GetOrderedDataStore(b.store):SetAsync(tostring(pl.UserId), math.floor(v))
								end)
							end
						end
					end
				end
			end
		end
	end)
end

return Social
