-- Trade Bazaar: players list items for rupees and buy from each other (5% tax, items held in escrow).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Pois = require(script.Parent.Pois)
local Story = require(script.Parent.Story)

local Market = {}
local C = Color3.fromRGB
local listings = {} -- [id] = { id, seller, item, price }
local nextId = 1
local TAX = 0.05
local MAX_PER_PLAYER = 5
local MAX_PRICE = 1000000

local function dataFor(player)
	local list = {}
	for _, l in listings do
		local def = Config.Items[l.item]
		table.insert(list, { id = l.id, seller = l.seller.DisplayName, item = l.item, name = def.name, emoji = def.emoji, rarity = def.rarity, price = l.price, mine = l.seller == player })
	end
	table.sort(list, function(a, b)
		return a.id > b.id
	end)
	local p = State.get(player)
	local mine = {}
	for id, n in p and p.items or {} do
		local def = Config.Items[id]
		if n > 0 and def and not def.passive then
			table.insert(mine, { id = id, name = def.name, emoji = def.emoji, n = n, value = def.value })
		end
	end
	table.sort(mine, function(a, b)
		return a.value > b.value
	end)
	return { listings = list, items = mine, rupees = p and p.rupees or 0, tax = TAX }
end

local function refresh(player)
	R.MarketData:FireClient(player, dataFor(player))
end

local function refreshAll()
	for _, pl in Players:GetPlayers() do
		refresh(pl)
	end
end

local function countMine(player)
	local n = 0
	for _, l in listings do
		if l.seller == player then
			n += 1
		end
	end
	return n
end

local function release(l)
	listings[l.id] = nil
	if l.seller.Parent and State.get(l.seller) then
		State.addItem(l.seller, l.item, 1)
	end
end

function Market.init()
	local pos
	for _, part in game:GetService("CollectionService"):GetTagged("SpinSpot") do
		if part:GetAttribute("SpinKind") == "market" then
			pos = Vector3.new(part.Position.X, part.Position.Y - part.Size.Y / 2, part.Position.Z)
		end
	end
	pos = pos or require(script.Parent.Landmarks).place(6, 70, 125, Vector3.new(-24, 0, -46))
	Story.targets.market = pos
	local npc = Util.person(CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)), { name = "Trade Bazaar", role = "vendor" })
	Util.billboard(npc.Head, "🤝 Trade Bazaar (player market)", { y = 2.6, w = 260, h = 28, color = C(255, 230, 140), maxDist = 70 })
	Pois.add("Trade Bazaar", "🤝", pos, "market")
	Util.prompt(npc.HumanoidRootPart, "Open market", "Trade Bazaar", { hold = 0.3, dist = 10 }).Triggered:Connect(function(player)
		refresh(player)
		R.OpenPanel:FireClient(player, "market", dataFor(player))
	end)
	R.MarketOpen.OnServerEvent:Connect(refresh)
	R.MarketList.OnServerEvent:Connect(function(player, item, price)
		local p = State.get(player)
		if not p or type(item) ~= "string" or type(price) ~= "number" or price ~= price then
			return
		end
		price = math.floor(price)
		local def = Config.Items[item]
		if not def or def.passive or price < 1 or price > MAX_PRICE then
			State.notify(player, "Pick an item and a price from ₹1 to ₹" .. MAX_PRICE, C(255, 200, 120))
			return
		end
		if countMine(player) >= MAX_PER_PLAYER then
			State.notify(player, "You can have " .. MAX_PER_PLAYER .. " listings at a time.", C(255, 200, 120))
			return
		end
		if not State.removeItem(player, item, 1) then
			return
		end
		listings[nextId] = { id = nextId, seller = player, item = item, price = price }
		nextId += 1
		State.notify(player, "📦 Listed " .. def.emoji .. " " .. def.name .. " for ₹" .. price, C(150, 255, 160))
		refreshAll()
	end)
	R.MarketBuy.OnServerEvent:Connect(function(player, id)
		local l = type(id) == "number" and listings[id]
		if not l or l.seller == player or not State.get(l.seller) then
			return
		end
		if not State.spend(player, l.price) then
			State.notify(player, "Not enough rupees.", C(255, 200, 120))
			return
		end
		listings[id] = nil
		State.addItem(player, l.item, 1)
		State.addRupees(l.seller, math.floor(l.price * (1 - TAX)))
		local def = Config.Items[l.item]
		State.notify(player, "🛍️ Bought " .. def.emoji .. " " .. def.name .. " for ₹" .. l.price, C(150, 255, 160))
		State.notify(l.seller, "💰 Sold " .. def.emoji .. " " .. def.name .. " to " .. player.DisplayName .. "! (5% tax)", C(150, 255, 160))
		refreshAll()
	end)
	R.MarketCancel.OnServerEvent:Connect(function(player, id)
		local l = type(id) == "number" and listings[id]
		if l and l.seller == player then
			release(l)
			refreshAll()
		end
	end)
	Players.PlayerRemoving:Connect(function(pl)
		for _, l in listings do
			if l.seller == pl then
				release(l)
			end
		end
	end)
end

return Market
