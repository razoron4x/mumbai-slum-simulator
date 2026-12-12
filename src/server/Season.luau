-- Retention: Mumbai Season 1 pass (30 tiers, free + paid), daily wheel with a 7-day jackpot, weekly challenges
-- with a weekly leaderboard + champion title, and promo codes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local LC = require(ReplicatedStorage.Shared.LiveConfig)
local PetDefs = require(ReplicatedStorage.Shared.PetDefs)
local Net = require(ReplicatedStorage.Shared.Net)
local State = require(script.Parent.State)
local LD = require(script.Parent.LiveData)

local Season = {}
local GREEN, AMBER = Color3.fromRGB(180, 255, 190), Color3.fromRGB(255, 200, 120)
local rng = Random.new()

-- promo codes (case-insensitive). Add new drops here.
local CODES = {
	TIKTOK1M = { rupees = 25000, spins = 5, label = "TikTok drop" },
	MUMBAIBLOCKS = { rupees = 10000, spins = 3, luck = 1, label = "Mumbai Blocks fans" },
	CHAIWALA = { rupees = 5000, label = "Free chai money" },
	DHOOMDADA = { spins = 5, label = "Dhoom Dada says hi" },
	SEASON1 = { rupees = 8000, season = 120, label = "Season 1 kickoff" },
}

function Season.tier(l)
	return math.min(LC.SEASON_TIERS, math.floor(l.season.xp / LC.SEASON_XP))
end

function LD.seasonXp(player, n)
	local l = LD.get(player)
	if not l or n <= 0 then
		return
	end
	local before = Season.tier(l)
	l.season.xp = math.min(l.season.xp + math.floor(n), LC.SEASON_TIERS * LC.SEASON_XP)
	if Season.tier(l) > before then
		State.notify(player, ("Season tier %d reached! Open the phone to claim."):format(Season.tier(l)), Color3.fromRGB(255, 220, 90))
	end
	LD.dirty(player)
end
function LD.seasonSkip(player)
	LD.seasonXp(player, LC.SEASON_XP)
end

-- ===== weekly
local function weekId()
	return os.time() // (7 * 86400)
end

local function ensureWeekly(l)
	local w = weekId()
	if l.weekly.week ~= w then
		local r = Random.new(w)
		local pool = table.clone(LC.WeeklyPool)
		local ids = {}
		for _ = 1, 4 do
			local i = r:NextInteger(1, #pool)
			table.insert(ids, pool[i].id)
			table.remove(pool, i)
		end
		l.weekly = { week = w, ids = ids, prog = {}, done = {}, earned = 0 }
	end
end

local function weeklyDef(id)
	for _, d in LC.WeeklyPool do
		if d.id == id then
			return d
		end
	end
end

local function onEvent(player, ev, n)
	local l = LD.get(player)
	if not l then
		return
	end
	ensureWeekly(l)
	if ev == "earn" then
		l.weekly.earned += n
	end
	for _, id in l.weekly.ids do
		local d = weeklyDef(id)
		if d and d.ev == ev and not l.weekly.done[id] then
			l.weekly.prog[id] = math.min(d.need, (l.weekly.prog[id] or 0) + n)
			if l.weekly.prog[id] >= d.need then
				l.weekly.done[id] = true
				local r = d.reward
				if r.rupees then
					State.addRupees(player, r.rupees)
				end
				if r.spins then
					LD.addSpins(player, r.spins)
				end
				if r.luck then
					LD.addLuckPotion(player, r.luck)
				end
				if r.sxp then
					LD.seasonXp(player, r.sxp)
				end
				State.notify(player, "Weekly challenge done: " .. string.format(d.text, d.need) .. "!", Color3.fromRGB(255, 220, 90))
			end
		end
	end
	LD.dirty(player)
end
LD.eventSink = onEvent

-- ===== daily wheel
local function dailyRoll(player, l)
	local streak = l.wheel.streak
	if streak >= 7 then
		-- jackpot: an Epic-or-better pet
		local r = rng:NextNumber()
		local rar = r < 0.7 and "Epic" or (r < 0.95 and "Legendary" or "Mythic")
		local pool = {}
		for _, d in PetDefs.List do
			if d.rarity == rar then
				table.insert(pool, d)
			end
		end
		local def = pool[rng:NextInteger(1, #pool)]
		LD.addPet(player, def.id, "jackpot")
		return { kind = "pet", id = def.id, label = def.name }, 0
	end
	local slot = rng:NextInteger(1, #LC.DailyWheel)
	local reward = LC.DailyWheel[slot]
	LD.grant(player, reward)
	return reward, slot
end

-- ===== codes
local function redeem(player, text)
	local l = LD.get(player)
	if not l or type(text) ~= "string" then
		return
	end
	local code = string.upper(string.gsub(text, "%s", ""))
	local d = CODES[code]
	if not d then
		State.notify(player, "That code doesn't exist. Nice try!", AMBER)
		return
	end
	if l.codes[code] then
		State.notify(player, "You already used " .. code .. ".", AMBER)
		return
	end
	l.codes[code] = true
	if d.rupees then
		State.addRupees(player, d.rupees)
	end
	if d.spins then
		LD.addSpins(player, d.spins)
	end
	if d.luck then
		LD.addLuckPotion(player, d.luck)
	end
	if d.season then
		LD.seasonXp(player, d.season)
	end
	State.notify(player, "Code accepted: " .. d.label .. "!", GREEN)
	LD.dirty(player)
end

function Season.init()
	LD.extraSnap.season_info = function(player, p, l)
		ensureWeekly(l)
		local week = {}
		for _, id in l.weekly.ids do
			local d = weeklyDef(id)
			if d then
				table.insert(week, { id = id, text = string.format(d.text, d.need), prog = l.weekly.prog[id] or 0, need = d.need, done = l.weekly.done[id] == true, reward = d.reward })
			end
		end
		local day = os.time() // 86400
		return {
			tier = Season.tier(l), week = week, weekEnd = (weekId() + 1) * 7 * 86400, weekEarned = l.weekly.earned,
			dailyReady = l.wheel.day ~= day, streak = (l.wheel.day == day or l.wheel.day == day - 1) and l.wheel.streak or 0,
			dailyDay = day, title = player:GetAttribute("Title"),
		}
	end

	Net.on("seasonclaim", function(player, track, tier)
		local l = LD.get(player)
		tier = math.floor(tonumber(tier) or 0)
		if not l or (track ~= "free" and track ~= "paid") or tier < 1 or tier > LC.SEASON_TIERS or tier > Season.tier(l) then
			return
		end
		if track == "paid" and not LD.hasPass(player, "season_pass") then
			State.notify(player, "The paid track needs the Season pass.", AMBER)
			return
		end
		if l.season[track][tostring(tier)] then
			return
		end
		l.season[track][tostring(tier)] = true
		LD.grant(player, LC.seasonReward(track, tier))
		State.notify(player, "Claimed " .. LC.seasonReward(track, tier).label .. "!", GREEN)
		LD.dirty(player)
	end)
	Net.on("seasonclaimall", function(player)
		local l = LD.get(player)
		if not l then
			return
		end
		for t = 1, Season.tier(l) do
			for _, track in { "free", "paid" } do
				if (track == "free" or LD.hasPass(player, "season_pass")) and not l.season[track][tostring(t)] then
					l.season[track][tostring(t)] = true
					LD.grant(player, LC.seasonReward(track, t))
				end
			end
		end
		LD.dirty(player)
	end)

	Net.on("dailyspin", function(player)
		local l = LD.get(player)
		if not l then
			return
		end
		local day = os.time() // 86400
		if l.wheel.day == day then
			return
		end
		l.wheel.streak = (l.wheel.day == day - 1) and (l.wheel.streak % 7) + 1 or 1
		l.wheel.day = day
		local reward, slot = dailyRoll(player, l)
		LD.seasonXp(player, 20)
		Net.push(player, "dailyres", { slot = slot, reward = reward, streak = l.wheel.streak })
		if l.wheel.streak >= 7 then
			l.wheel.streak = 7 -- next claim after 7 restarts at 1 (see modulo above)
		end
		LD.dirty(player)
	end)

	Net.on("code", function(player, text)
		redeem(player, text)
	end)

	-- weekly leaderboard upload + last week's champions
	local okS, store = pcall(function()
		return DataStoreService:GetOrderedDataStore("WeeklyEarn_" .. weekId())
	end)
	local champs = {}
	task.spawn(function()
		local ok, prev = pcall(function()
			return DataStoreService:GetOrderedDataStore("WeeklyEarn_" .. (weekId() - 1)):GetSortedAsync(false, 3):GetCurrentPage()
		end)
		if ok then
			for _, e in prev do
				champs[tonumber(e.key)] = true
			end
		end
		for _, pl in Players:GetPlayers() do
			if champs[pl.UserId] then
				pl:SetAttribute("Title", "Weekly Champion")
			end
		end
	end)
	Season.onJoin = function(player)
		local l = LD.ensure(player)
		if l then
			ensureWeekly(l)
		end
		if champs[player.UserId] then
			player:SetAttribute("Title", "Weekly Champion")
		end
	end
	task.spawn(function()
		local last = {}
		while okS do
			task.wait(90)
			for _, pl in Players:GetPlayers() do
				local l = LD.get(pl)
				if l and l.weekly.earned > 0 and last[pl] ~= l.weekly.earned then
					last[pl] = l.weekly.earned
					pcall(function()
						store:SetAsync(tostring(pl.UserId), l.weekly.earned)
					end)
				end
			end
		end
	end)
	Season.weeklyStore = okS and store or nil
end

return Season
