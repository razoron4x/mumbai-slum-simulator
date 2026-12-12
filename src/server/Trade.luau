-- Basic player-to-player trade: one item for rupees, 5% bazaar tax taken from the seller.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)

local Trade = {}
local offers = {} -- [id] = { from, to, itemId, price, expires }
local nextId = 0
local lastSend = {}

function Trade.init()
	Players.PlayerRemoving:Connect(function(pl)
		lastSend[pl] = nil
		for id, o in offers do
			if o.from == pl or o.to == pl or os.clock() > o.expires then
				offers[id] = nil
			end
		end
	end)
	R.TradeSend.OnServerEvent:Connect(function(from, toUserId, itemId, price)
		if type(toUserId) ~= "number" or type(itemId) ~= "string" or type(price) ~= "number" then
			return
		end
		price = math.floor(price)
		if price < 0 or price > 10000000 or price ~= price then
			return
		end
		local to = Players:GetPlayerByUserId(toUserId)
		local def = Config.Items[itemId]
		if not to or to == from or not def or State.count(from, itemId) < 1 then
			return
		end
		if lastSend[from] and os.clock() - lastSend[from] < 2 then
			return
		end
		lastSend[from] = os.clock()
		nextId += 1
		offers[nextId] = { from = from, to = to, itemId = itemId, price = price, expires = os.clock() + 30 }
		R.TradeOffer:FireClient(to, nextId, from.DisplayName, itemId, price)
		State.notify(from, ("🤝 Offer sent to %s: %s for ₹%d"):format(to.DisplayName, def.name, price), Color3.fromRGB(180, 220, 255))
	end)

	R.TradeReply.OnServerEvent:Connect(function(player, id, accept)
		local o = offers[id]
		if not o or o.to ~= player then
			return
		end
		offers[id] = nil
		if not accept then
			State.notify(o.from, player.DisplayName .. " declined your offer.", Color3.fromRGB(255, 200, 120))
			return
		end
		if os.clock() > o.expires or not o.from.Parent then
			State.notify(player, "That offer expired.", Color3.fromRGB(255, 200, 120))
			return
		end
		if State.count(o.from, o.itemId) < 1 then
			State.notify(player, "The seller no longer has that item!", Color3.fromRGB(255, 120, 120))
			return
		end
		if not State.spend(player, o.price) then
			State.notify(player, "Not enough rupees!", Color3.fromRGB(255, 120, 120))
			return
		end
		if not State.removeItem(o.from, o.itemId, 1) then
			State.addRupees(player, o.price) -- refund: the item vanished mid-trade
			return
		end
		State.addItem(player, o.itemId, 1)
		local tax = math.floor(o.price * Config.BAZAAR_TAX)
		State.addRupees(o.from, o.price - tax)
		local def = Config.Items[o.itemId]
		State.notify(player, ("Bought %s %s for ₹%d"):format(def.emoji, def.name, o.price), Color3.fromRGB(180, 255, 190))
		State.notify(o.from, ("Sold %s to %s! +₹%d (₹%d bazaar tax)"):format(def.name, player.DisplayName, o.price - tax, tax), Color3.fromRGB(180, 255, 190))
	end)
end

return Trade
