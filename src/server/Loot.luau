-- Garbage bags (loot) and Pappu the Trader (selling + haggling).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Tutorial = require(script.Parent.Tutorial)
local Story = require(script.Parent.Story)
local Pollution = require(script.Parent.Pollution)

local Loot = {}
local lastBag = {} -- [Player] = os.clock()
local traderModel, traderPos

local itemsByRarity = {}
for id, def in Config.Items do
	if def.eventOnly then
		continue
	end
	itemsByRarity[def.rarity] = itemsByRarity[def.rarity] or {}
	table.insert(itemsByRarity[def.rarity], id)
end

local function rollRarity(minOrder)
	local total = 0
	for _, r in Config.Rarities do
		if r.order >= minOrder then
			total += r.weight
		end
	end
	local roll = math.random() * total
	for name, r in Config.Rarities do
		if r.order >= minOrder then
			roll -= r.weight
			if roll <= 0 then
				return name
			end
		end
	end
	return "Common"
end

-- Karma: stat points + temple blessing. Used by every roll and the spin machines.
function Loot.karmaMult(player)
	local p = player and State.get(player)
	if not p then
		return 1
	end
	local m = 1 + 0.03 * ((p.stats and p.stats.luck) or 0)
	if (p.luckUntil or 0) > os.time() then
		m *= Config.TEMPLE_RARE_BOOST
	end
	if State.liveLuck then
		m *= State.liveLuck(player)
	end
	return m
end

Loot.lucky = {} -- [Player] = os.clock() expiry of the luck buff

-- Cloud Island (Sky.luau): standing on the island doubles up loot luck.
function Loot.onIsland(player)
	local c, r = workspace:GetAttribute("SkyIsland"), workspace:GetAttribute("SkyIslandR")
	local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not c or not root then
		return false
	end
	local d = root.Position - c
	return Vector3.new(d.X, 0, d.Z).Magnitude < r and d.Y > -6 and d.Y < 40
end

function Loot.roll(minOrder, player)
	if (minOrder or 1) <= 2 and math.random() < 0.05 then
		return "bazaar_ticket" -- earned in game only
	end
	local rarity = rollRarity(minOrder or 1)
	local pf = player and State.get(player)
	local zone = player and Pollution.tierOf(player) or "normal"
	if zone == "hazardous" then
		minOrder = math.max(minOrder or 1, 2)
	end
	local statLuck = pf and pf.stats and (pf.stats.luck or 0) > 0 and math.random() < 0.03 * pf.stats.luck
	if zone == "hazardous" or (zone == "dangerous" and math.random() < 0.35) or statLuck or (player and Loot.lucky[player] and Loot.lucky[player] > os.clock()) or Loot.onIsland(player) then
		-- luck buff: roll twice, keep the better rarity
		local second = rollRarity(minOrder or 1)
		if Config.Rarities[second].order > Config.Rarities[rarity].order then
			rarity = second
		end
	end
	local pool = itemsByRarity[rarity]
	return pool[math.random(#pool)]
end

local function openBag(player, bag)
	local p = State.get(player)
	if not p or not Util.canGrab(player, bag.Sack) then
		return
	end
	local now = os.clock()
	if lastBag[player] and now - lastBag[player] < Config.BAG_COOLDOWN then
		State.notify(player, ("Slow down, bhaiya! Next bag in %ds."):format(math.ceil(Config.BAG_COOLDOWN - (now - lastBag[player]))), Color3.fromRGB(255, 200, 120))
		return
	end
	lastBag[player] = now
	p.bags = (p.bags or 0) + 1
	-- first ever bag is guaranteed Uncommon or better (the tutorial hook)
	local id = Loot.roll(p.bags == 1 and 2 or 1, player)
	local def = Config.Items[id]
	State.addItem(player, id, 1)
	R.LootReveal:FireClient(player, id)
	-- bag squishes
	local sack = bag:FindFirstChild("Sack")
	if sack then
		local old = sack.Size
		sack.Size = old * Vector3.new(1.2, 0.6, 1.2)
		task.delay(0.25, function()
			if sack.Parent then
				sack.Size = old
			end
		end)
	end
	if def.rarity == "Legendary" then
		R.Announce:FireAllClients("🌟 " .. player.DisplayName .. " found the LEGENDARY " .. string.upper(def.name) .. "! " .. def.emoji, "legendary")
	elseif def.rarity == "Epic" then
		R.Announce:FireAllClients(player.DisplayName .. " pulled an EPIC " .. def.name .. " " .. def.emoji, "epic")
	end
	State.addXp(player, 6 + Config.Rarities[def.rarity].order * 4)
	Tutorial.event(player, "bag")
	Story.event(player, "bag")
end

local function nearTrader(player)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return hrp and (hrp.Position - traderPos).Magnitude < 30
end

local function haggle(player, total)
	local roll = math.random()
	local mult, kind
	if roll < 0.2 then
		mult, kind = 1.4 + math.random() * 0.5, "good"
	elseif roll < 0.9 then
		mult, kind = 0.9 + math.random() * 0.4, "normal"
	else
		mult, kind = 0.6 + math.random() * 0.2, "bad"
	end
	local pay = math.max(1, math.floor(total * mult))
	local lines = Config.TraderLines[kind]
	Util.say(traderModel, lines[math.random(#lines)], 3.5, true)
	local label = kind == "good" and "HAGGLE WIN! x" .. ("%.1f"):format(mult) or "Sold!"
	State.pay(player, pay, label)
	State.addXp(player, math.clamp(math.floor(pay / 12), 3, 80))
	if kind == "good" and pay >= 500 then
		R.Announce:FireAllClients(player.DisplayName .. " haggled ₹" .. pay .. " out of Pappu! 😂", "funny")
	end
	Tutorial.event(player, "sold")
	Story.event(player, "sold")
end

function Loot.sellAll(player)
	local p = State.get(player)
	if not p or not nearTrader(player) then
		return
	end
	local total, sold = 0, {}
	for id, c in p.items do
		local def = Config.Items[id]
		if not def.passive and not (p.favs and p.favs[id]) then -- keep your Nokia & rickshaw (they earn) and anything you starred
			total += def.value * c
			sold[id] = c
		end
	end
	if total == 0 then
		Util.say(traderModel, "Nothing to sell, bhaiya! (I keep Nokias out of this.)", 3, true)
		State.notify(player, "Nothing sellable. Open some garbage bags!", Color3.fromRGB(255, 200, 120))
		return
	end
	for id, c in sold do
		State.removeItem(player, id, c)
	end
	haggle(player, total)
end

-- sells every unstarred item up to rarity order maxOrder (1 = Common). Used by the Sell Commons button.
function Loot.sellUpTo(player, maxOrder)
	local p = State.get(player)
	if not p then
		return
	end
	if not nearTrader(player) then
		State.notify(player, "Walk to Pappu the Trader at the end of Bazaar Lane!", Color3.fromRGB(255, 200, 120))
		return
	end
	local total, sold = 0, {}
	for id, c in p.items do
		local def = Config.Items[id]
		if def and not def.passive and Config.Rarities[def.rarity].order <= maxOrder and not (p.favs and p.favs[id]) then
			total += def.value * c
			sold[id] = c
		end
	end
	if total == 0 then
		State.notify(player, "No unstarred commons to sell.", Color3.fromRGB(255, 200, 120))
		return
	end
	for id, c in sold do
		State.removeItem(player, id, c)
	end
	haggle(player, total)
end

function Loot.sellOne(player, id)
	local def = Config.Items[id]
	if type(id) ~= "string" or not def then
		return
	end
	local prof = State.get(player)
	if prof and prof.favs and prof.favs[id] then
		State.notify(player, "That one is starred. Un-star it to sell.", Color3.fromRGB(255, 200, 120))
		return
	end
	if not nearTrader(player) then
		State.notify(player, "Walk to Pappu the Trader at the end of Bazaar Lane!", Color3.fromRGB(255, 200, 120))
		return
	end
	if State.removeItem(player, id, 1) then
		haggle(player, def.value)
	end
end

function Loot.init(map)
	traderModel = map.trader
	traderPos = map.trader:GetPivot().Position
	for _, bag in map.bags do
		local pp = bag.Sack:FindFirstChildOfClass("ProximityPrompt")
		pp.Triggered:Connect(function(player)
			openBag(player, bag)
		end)
	end
	map.sellPrompt.Triggered:Connect(function(player)
		Loot.sellAll(player)
	end)
	R.SellItem.OnServerEvent:Connect(function(player, id)
		Loot.sellOne(player, id)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastBag[player] = nil
	end)
end

return Loot
