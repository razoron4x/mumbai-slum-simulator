-- Central place that changes a player's rupees / items and tells their client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local Data = require(script.Parent.Data)

local State = {}

function State.get(player)
	return Data.profiles[player]
end

-- fraction of incoming damage that still lands (Defense stat)
function State.damageTaken(player)
	local p = Data.profiles[player]
	return math.max(0.4, 1 - 0.03 * ((p and p.stats and p.stats.def) or 0))
end

function State.multiplier(p)
	return (1 + Config.REBIRTH_BONUS * (p.rebirths or 0)) * (State.liveCash and State.liveCash(p) or 1)
end

function State.push(player)
	local p = Data.profiles[player]
	if not p then
		return
	end
	R.StateUpdate:FireClient(player, {
		rupees = p.rupees,
		items = p.items,
		tier = p.tier,
		lock = p.lock,
		guard = p.guard,
		xp = p.xp,
		level = p.level,
		xpNeeded = Config.xpForLevel(p.level),
		vault = p.vault,
		styles = p.styles,
		style = p.style,
		wardrobe = p.wardrobe,
		outfit = p.outfit,
		points = p.points,
		stats = p.stats,
		rebirths = p.rebirths,
		mult = State.multiplier(p),
		daily = State.dailyView and State.dailyView(p),
		freeSpinAt = p.freeSpinAt,
		abilities = p.abilities,
		ability = p.ability,
		crew = p.crew,
		luckUntil = p.luckUntil,
	})
	if State.onPush then
		State.onPush(player)
	end
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		ls.Rupees.Value = p.rupees
		ls.Title.Value = Config.Tiers[p.tier].name
		if ls:FindFirstChild("Level") then
			ls.Level.Value = p.level
		end
	end
end

-- XP and levels. Level-ups are loud: banner, confetti and a rupee reward.
function State.addXp(player, amount)
	local p = Data.profiles[player]
	if not p or amount <= 0 then
		return
	end
	amount = math.floor(amount * (State.liveXp and State.liveXp(p) or 1) + 0.5)
	p.xp += amount
	if State.afterXp then
		State.afterXp(player, amount)
	end
	local leveled = false
	while p.level < Config.MAX_LEVEL and p.xp >= Config.xpForLevel(p.level) do
		p.xp -= Config.xpForLevel(p.level)
		p.level += 1
		p.points = (p.points or 0) + 3
		leveled = true
		local reward = Config.LEVEL_REWARD * p.level
		p.rupees += reward
		R.LevelUp:FireClient(player, p.level, reward)
		if p.level % 5 == 0 then
			R.Announce:FireAllClients("⬆️ " .. player.DisplayName .. " reached LEVEL " .. p.level .. "!", "tier")
		end
	end
	State.push(player)
	return leveled
end

-- Aura tier only ever goes up. It protects you from polluted air (see Pollution) and shows as a body aura.
function State.grantAura(player, tier)
	local p = State.get(player)
	tier = math.clamp(math.floor(tier or 0), 0, 5)
	if not p or tier <= (p.auraTier or 0) then
		return false
	end
	p.auraTier = tier
	player:SetAttribute("AuraTier", tier)
	State.push(player)
	return true
end

function State.notify(player, text, color)
	R.Notify:FireClient(player, text, color)
end

-- amount: rupees to give. label: shown in the loud payout pop
function State.pay(player, amount, label)
	local p = Data.profiles[player]
	if not p or amount <= 0 then
		return
	end
	amount = math.floor(amount * State.multiplier(p) + 0.5)
	p.rupees += amount
	if State.afterPay then
		State.afterPay(player, amount, label)
	end
	R.Payout:FireClient(player, amount, label)
	State.push(player)
end

function State.addRupees(player, amount)
	local p = Data.profiles[player]
	if p then
		p.rupees += amount
		State.push(player)
	end
end

function State.spend(player, amount)
	local p = Data.profiles[player]
	if not p or p.rupees < amount then
		return false
	end
	p.rupees -= amount
	State.push(player)
	return true
end

function State.count(player, id)
	local p = Data.profiles[player]
	return p and p.items[id] or 0
end

function State.addItem(player, id, n)
	local p = Data.profiles[player]
	if not p or not Config.Items[id] then
		return
	end
	p.items[id] = (p.items[id] or 0) + (n or 1)
	if State.onItem then
		State.onItem(player, id) -- Prefs.luau: collection book
	end
	State.push(player)
end

function State.removeItem(player, id, n)
	local p = Data.profiles[player]
	n = n or 1
	if not p or (p.items[id] or 0) < n then
		return false
	end
	p.items[id] -= n
	if p.items[id] <= 0 then
		p.items[id] = nil
	end
	State.push(player)
	return true
end

function State.vaultAdd(player, id, n)
	local p = Data.profiles[player]
	if p then
		p.vault[id] = (p.vault[id] or 0) + n
	end
end

function State.totalItems(player)
	local p = Data.profiles[player]
	local total = 0
	if p then
		for _, c in p.items do
			total += c
		end
	end
	return total
end

-- Random owned item id (each unit equally likely). Optional filter(id) -> bool.
function State.randomItem(player, filter)
	local p = Data.profiles[player]
	if not p then
		return nil
	end
	local pool, total = {}, 0
	for id, c in p.items do
		if not filter or filter(id) then
			table.insert(pool, { id, c })
			total += c
		end
	end
	if total == 0 then
		return nil
	end
	local roll = math.random(1, total)
	for _, e in pool do
		roll -= e[2]
		if roll <= 0 then
			return e[1]
		end
	end
	return pool[1][1]
end

return State
