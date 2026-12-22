-- Retention layer: daily quests + login streak, stat points, rebirth (permanent income multiplier),
-- and the 60-second stall shutter. Ideas adapted from the research doc.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Story = require(script.Parent.Story)
local LD = require(script.Parent.LiveData)
local HustleCfg = require(game:GetService("ReplicatedStorage").Shared.HustleCfg)

local Meta = {}
local PlotsRef
local C = Color3.fromRGB

local function today()
	return os.time() // 86400
end

-- pick 3 quests for today, deterministic per player+day
local function ensureDaily(player)
	local p = State.get(player)
	if not p then
		return
	end
	local d = today()
	if p.daily.day ~= d then
		local rng = Random.new(d * 7919 + player.UserId % 10007)
		local pool = table.clone(Config.DailyQuests)
		local ids = {}
		for _ = 1, 3 do
			local i = rng:NextInteger(1, #pool)
			table.insert(ids, pool[i].id)
			table.remove(pool, i)
		end
		p.daily = { day = d, ids = ids, prog = {}, claimed = {} }
	end
end

local function questById(id)
	for _, q in Config.DailyQuests do
		if q.id == id then
			return q
		end
	end
end

function State.dailyView(p)
	local out = {}
	for _, id in p.daily.ids or {} do
		local q = questById(id)
		if q then
			table.insert(out, { text = q.text, prog = p.daily.prog[id] or 0, need = q.need, done = p.daily.claimed[id] == true, rupees = q.rupees })
		end
	end
	return out
end

local function onEvent(player, name, n)
	local p = State.get(player)
	if not p then
		return
	end
	ensureDaily(player)
	for _, id in p.daily.ids or {} do
		local q = questById(id)
		if q and q.ev == name and not p.daily.claimed[id] then
			p.daily.prog[id] = math.min(q.need, (p.daily.prog[id] or 0) + n)
			if p.daily.prog[id] >= q.need then
				p.daily.claimed[id] = true
				State.pay(player, q.rupees, "Daily quest!")
				State.addXp(player, q.xp)
				State.notify(player, "📅 Daily quest done: " .. q.text, C(150, 255, 160))
				-- all three done: streak bonus
				local all = true
				for _, i2 in p.daily.ids do
					all = all and p.daily.claimed[i2] == true
				end
				if all then
					local bonus = 100 + 50 * math.min(p.streak or 1, 7)
					State.pay(player, bonus, "All dailies!")
					R.Announce:FireClient(player, "📅 All daily quests done! Streak bonus ₹" .. bonus, "funny")
				end
			end
			State.push(player)
		end
	end
end

local function loginStreak(player)
	local p = State.get(player)
	if not p then
		return
	end
	local d = today()
	if p.lastDay ~= d then
		p.streak = (p.lastDay == d - 1) and (p.streak or 0) + 1 or 1
		p.lastDay = d
		local reward = 40 * math.min(p.streak, 10)
		State.pay(player, reward, "Day " .. p.streak .. " streak!")
		local bonus = HustleCfg.streak(p.streak)
		if LD.get(player) then
			for _, r in bonus.rewards do
				LD.grant(player, r)
			end
		end
		R.Announce:FireClient(player, ("🔥 Day %d streak! +₹%d and %s."):format(p.streak, reward, bonus.label), "funny")
	end
end

function Meta.init(Plots)
	PlotsRef = Plots
	Story.onEvent = onEvent
	R.Shutter.OnServerEvent:Connect(function(player)
		local p = State.get(player)
		if not p then
			return
		end
		local now = os.time()
		if (p.shutterUntil or 0) > now then
			State.notify(player, "Shutter already down.", C(255, 200, 120))
			return
		end
		if (p.shutterCool or 0) > now then
			State.notify(player, "Shutter recharging: " .. (p.shutterCool - now) .. "s", C(255, 200, 120))
			return
		end
		p.shutterUntil = now + 60
		p.shutterCool = now + 200
		State.notify(player, "🔒 Shutter down for 60s. Nobody can snatch your stash!", C(150, 255, 160))
	end)
	R.SpendPoint.OnServerEvent:Connect(function(player, stat)
		local p = State.get(player)
		if not p or type(stat) ~= "string" or not Config.STAT_NAMES[stat] or (p.points or 0) <= 0 or (p.stats[stat] or 0) >= (Config.STAT_MAX[stat] or 30) then
			return
		end
		p.points -= 1
		p.stats[stat] = (p.stats[stat] or 0) + 1
		if stat == "hp" then
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.MaxHealth = 100 + 5 * p.stats.hp
			end
		end
		State.push(player)
	end)
	R.Rebirth.OnServerEvent:Connect(function(player)
		local p = State.get(player)
		if not p then
			return
		end
		local cost = Config.REBIRTH_COST * ((p.rebirths or 0) + 1)
		if p.tier < #Config.Tiers then
			State.notify(player, "Reach the top tier (" .. Config.Tiers[#Config.Tiers].name .. ") to rebirth.", C(255, 200, 120))
			return
		end
		if p.rupees < cost then
			State.notify(player, "Rebirth costs ₹" .. cost .. ".", C(255, 200, 120))
			return
		end
		p.rupees = 0
		p.tier = 1
		p.items = {}
		p.rebirths = (p.rebirths or 0) + 1
		p.points = (p.points or 0) + 3
		if PlotsRef then
			PlotsRef.rebuild(player)
		end
		State.push(player)
		R.Glowup:FireClient(player, "Rebirth " .. p.rebirths)
		R.Announce:FireAllClients("⭐ " .. player.DisplayName .. " REBORN into the next billionaire era! (Rebirth " .. p.rebirths .. ", income x" .. string.format("%.2f", State.multiplier(p)) .. ")", "legendary")
	end)
	Players.PlayerAdded:Connect(function(pl)
		task.delay(6, function()
			if pl.Parent then
				ensureDaily(pl)
				loginStreak(pl)
				State.push(pl)
			end
		end)
	end)
	for _, pl in Players:GetPlayers() do
		task.delay(6, function()
			if pl.Parent then
				ensureDaily(pl)
				loginStreak(pl)
				State.push(pl)
			end
		end)
	end
end

return Meta
