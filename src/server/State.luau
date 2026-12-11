-- Central place that changes a player's rupees / items and tells their client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local Data = require(script.Parent.Data)

local State = {}

function State.get(player)
	return Data.profiles[player]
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
	})
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		ls.Rupees.Value = p.rupees
		ls.Title.Value = Config.Tiers[p.tier].name
	end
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
	p.rupees += amount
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
