-- Chai-stall rush hour + combo tips (pick 1), the lottery stall (15) and fishing in Goods River (12).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local WR = require(ReplicatedStorage.Shared.WorldRemotes)
local WorldCfg = require(ReplicatedStorage.Shared.WorldCfg)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local WLib = require(script.Parent.WLib)

local WStalls = {}
local C = WLib.C
local rush = { on = false, until_ = 0 }
local combo = {}
local seenAt = {} -- [customer model] = os.clock() when first seen
local queueFolks = {}
local lastBuy = {}

-- ===== rush hour + combo =====
local function clearQueues()
	for _, m in queueFolks do
		if m.Parent then
			m:Destroy()
		end
	end
	table.clear(queueFolks)
end

local function addQueues(Plots)
	for _, slot in Plots.slots do
		if slot.owner and slot.cf then
			for i = 1, 3 do
				local pos = (slot.cf * CFrame.new(math.random(-1, 1), 0, -7 - 3.4 * i)).Position
				local look = (slot.cf * CFrame.new(0, 0, -7)).Position
				local m = Util.person(CFrame.lookAt(pos, Vector3.new(look.X, pos.Y, look.Z)), { name = "QueueFolk", role = "citizen", shirt = C(math.random(80, 230), math.random(80, 230), math.random(80, 230)) })
				table.insert(queueFolks, m)
				Util.say(m, ({ "Jaldi karo!", "Main late ho raha hoon!", "Ek chai, bas ek!", "I was here first!" })[math.random(4)], 4, false)
			end
		end
	end
end

local function pollCustomers(Plots)
	for _, slot in Plots.slots do
		local c = slot.customer
		if c and not seenAt[c] then
			seenAt[c] = os.clock()
		end
	end
	for c in seenAt do
		if not c.Parent then
			seenAt[c] = nil
		end
	end
end

local function onServed(Plots, player)
	local slot = Plots.byPlayer[player]
	local age = slot and slot.customer and seenAt[slot.customer] and os.clock() - seenAt[slot.customer] or 6
	local cb = combo[player]
	if not cb or os.clock() - cb.t > 10 or age > 12 then
		cb = { n = 0, t = os.clock() }
		if age > 12 then
			WLib.note(player, "That customer rage-tapped the counter! Combo lost.", C(255, 140, 120))
		end
	end
	cb.n += 1
	cb.t = os.clock()
	combo[player] = cb
	if cb.n >= 2 then
		local p = State.get(player)
		local base = p and Config.Tiers[p.tier].serve or 10
		local mult = math.min(2.5, 0.25 * (cb.n - 1)) * (rush.on and 2 or 1) * (age < 5 and 1.4 or 1)
		State.pay(player, math.max(1, math.floor(base * mult)), (rush.on and "RUSH " or "") .. "Combo x" .. cb.n)
		WR.Combo:FireClient(player, cb.n, rush.on and "RUSH HOUR" or "CHAI COMBO")
	end
end

-- ===== lottery =====
local PRIZES = { { amount = 20000, w = 5 }, { amount = 2000, w = 80 }, { amount = 300, w = 200 }, { amount = 80, w = 700 }, { amount = 0, w = 9015 } }

local function lotteryStall(folder, spot)
	local m = Instance.new("Model")
	m.Name = "LotteryStall"
	m.Parent = folder
	WLib.box(m, Vector3.new(6, 3, 3), CFrame.new(spot + Vector3.new(0, 1.5, 0)), C(210, 60, 60), Enum.Material.WoodPlanks)
	local boardPart = WLib.box(m, Vector3.new(7, 2.6, 0.4), CFrame.new(spot + Vector3.new(0, 6.5, 1.6)), C(250, 200, 40), Enum.Material.SmoothPlastic)
	WLib.sign(boardPart, "LUCKY LALAJI\nLOTTERY\nWIN Rs 20,000!*", Enum.NormalId.Back, C(120, 20, 20), C(250, 200, 40), 24)
	WLib.sign(boardPart, "LUCKY LALAJI\nLOTTERY\nWIN Rs 20,000!*", Enum.NormalId.Front, C(120, 20, 20), C(250, 200, 40), 24)
	for _, dx in { -3.2, 3.2 } do
		WLib.box(m, Vector3.new(0.4, 6, 0.4), CFrame.new(spot + Vector3.new(dx, 3, 1.5)), C(80, 56, 40), Enum.Material.Wood)
	end
	WLib.box(m, Vector3.new(7, 0.3, 4), CFrame.new(spot + Vector3.new(0, 5.4, 0.4)), C(250, 120, 50), Enum.Material.Fabric, { CanCollide = false })
	local npc = WLib.npc(m, CFrame.lookAt(spot + Vector3.new(0, 0, -2.6), spot + Vector3.new(0, 0, -10)), "Lucky Lalaji", "vendor", {
		tag = "Lucky Lalaji (*tiny odds, huge dreams)",
		action = ("Buy Ticket (Rs %d)"):format(WorldCfg.Lottery.price),
		onTalk = function(player)
			if not WLib.cooldown(lastBuy, player, 1.5) then
				return
			end
			if not State.spend(player, WorldCfg.Lottery.price) then
				WR.Lottery:FireClient(player, "broke")
				WLib.note(player, "A ticket costs Rs " .. WorldCfg.Lottery.price .. ".", C(255, 150, 120))
				return
			end
			local prize = WLib.pickW(PRIZES).amount
			if prize > 0 then
				State.addRupees(player, prize)
				if prize >= 2000 then
					WR.Toast:FireAllClients(player.DisplayName .. " WON Rs " .. prize .. " at Lucky Lalaji's lottery!", "yellow")
				end
				WR.Lottery:FireClient(player, "win", prize)
			else
				WR.Lottery:FireClient(player, "lose", 0, WorldCfg.Lottery.lose[math.random(#WorldCfg.Lottery.lose)])
			end
		end,
	})
	WLib.voice(npc, "vendor")
end

-- ===== fishing =====
local fishing = {} -- [Player] = { spot, biteAt, window, state }
local lastCast = {}

-- a spot counts as free when only the ground (thin slabs, or very large parts) overlaps it
local function freeish(pos, size)
	for _, p in workspace:GetPartBoundsInBox(CFrame.new(pos), size, OverlapParams.new()) do
		if not p:IsA("Terrain") and p.Position.Y + p.Size.Y / 2 > 1.6 and p.Size.Magnitude < 150 then
			return false
		end
	end
	return true
end

local function bankSpots()
	local Extras = require(script.Parent.Extras)
	local path = Extras.riverPath()
	local out = {}
	local step = math.max(1, math.floor(#path / 7))
	for i = step, #path - 2, step do
		local a, b = path[i], path[i + 1]
		local dir = (b - a) * Vector3.new(1, 0, 1)
		if dir.Magnitude > 0.1 then
			dir = dir.Unit
			local normal = Vector3.new(-dir.Z, 0, dir.X)
			for _, side in { 1, -1 } do
				local pos = a + normal * side * (Extras.RIVER_HALF + 3.5)
				if freeish(Vector3.new(pos.X, 3, pos.Z), Vector3.new(6, 6, 6)) then
					table.insert(out, { pos = Vector3.new(pos.X, 0, pos.Z), face = a })
					break
				end
			end
		end
	end
	return out
end

local function finishCast(player, caught, quality)
	local f = fishing[player]
	fishing[player] = nil
	if not f then
		return
	end
	if not caught then
		WR.Fishing:FireClient(player, "result", nil)
		WLib.note(player, "It got away! (Sunglasses and all.)", C(255, 190, 120))
		return
	end
	local e = WLib.pickW(WorldCfg.Fish)
	if quality == "perfect" and math.random() < 0.35 then
		e = WLib.pickW({ { id = "river_pomfret", w = 3 }, { id = "bombil_fish", w = 3 }, { id = "gold_coin", w = 1.5 }, { id = "rubber_duck", w = 1 }, { id = "shades_fish", w = 0.8 } })
	end
	local id = e.id
	local w = WLib.data(player)
	if w then
		w.fish[id] = (w.fish[id] or 0) + 1
	end
	State.addItem(player, id, 1)
	WR.Fishing:FireClient(player, "result", id)
	local def = Config.Items[id]
	if id == "shades_fish" then
		WR.Toast:FireAllClients(player.DisplayName .. " caught the legendary SUNGLASSES FISH! Cool? Absolutely.", "yellow")
	end
	WLib.note(player, ("Caught: %s (Rs %d)"):format(def.name, def.value), Config.Rarities[def.rarity].color)
	State.addXp(player, 4)
	WLib.pushBook(player)
end

local function castLine(player, spot)
	if fishing[player] or not WLib.cooldown(lastCast, player, 3) then
		return
	end
	local root = WLib.rootOf(player)
	if not root then
		return
	end
	local f = { spot = spot, state = "wait", at = os.clock() }
	fishing[player] = f
	WR.Fishing:FireClient(player, "cast", spot.pos)
	task.spawn(function()
		task.wait(2 + math.random() * 4)
		if fishing[player] ~= f then
			return
		end
		f.state = "bite"
		f.biteAt = os.clock()
		f.window = 2.6
		WR.Fishing:FireClient(player, "bite", f.window)
		task.wait(f.window + 0.6)
		if fishing[player] == f and f.state == "bite" then
			finishCast(player, false)
		end
	end)
	-- walking away cancels
	task.spawn(function()
		while fishing[player] == f do
			task.wait(0.6)
			local r = WLib.rootOf(player)
			if not r or (r.Position - spot.pos).Magnitude > 16 then
				if fishing[player] == f then
					fishing[player] = nil
					WR.Fishing:FireClient(player, "result", nil)
				end
			end
		end
	end)
end

local function buildFishing(folder)
	local count = 0
	for _, spot in bankSpots() do
		count += 1
		local m = Instance.new("Model")
		m.Name = "FishingSpot"
		m.Parent = folder
		local dock = WLib.box(m, Vector3.new(5, 0.5, 5), CFrame.lookAt(spot.pos + Vector3.new(0, 0.4, 0), Vector3.new(spot.face.X, 0.4, spot.face.Z)), C(130, 94, 60), Enum.Material.WoodPlanks)
		WLib.box(m, Vector3.new(0.4, 5, 0.4), CFrame.new(spot.pos + Vector3.new(2, 3, 2)), C(90, 66, 44), Enum.Material.Wood)
		local flag = WLib.box(m, Vector3.new(2.6, 1.4, 0.2), CFrame.new(spot.pos + Vector3.new(2, 5.2, 2)), C(60, 150, 220), Enum.Material.Fabric, { CanCollide = false })
		WLib.sign(flag, "FISH", Enum.NormalId.Front, C(255, 255, 255), C(60, 150, 220), 30)
		WLib.sign(flag, "FISH", Enum.NormalId.Back, C(255, 255, 255), C(60, 150, 220), 30)
		local pp = Util.prompt(dock, "Cast Line", "Goods River", { hold = 0.2, dist = 9 })
		pp.Triggered:Connect(function(player)
			castLine(player, spot)
		end)
		if count >= 7 then
			break
		end
	end
end

function WStalls.init(Plots)
	WR.FishReel.OnServerEvent:Connect(function(player, success, perfect)
		local f = fishing[player]
		if not f or f.state ~= "bite" then
			return
		end
		local dt = os.clock() - (f.biteAt or 0)
		if dt < 0.2 or dt > f.window + 0.8 then
			finishCast(player, false)
			return
		end
		finishCast(player, success == true, perfect == true and "perfect" or "ok")
	end)
	WR.FishCast.OnServerEvent:Connect(function(player)
		-- the client asks to cancel
		fishing[player] = nil
	end)
	Players.PlayerRemoving:Connect(function(pl)
		fishing[pl], combo[pl] = nil, nil
	end)
	local folder = WLib.folder("Stalls")
	pcall(buildFishing, folder)
	for _, spot in { Vector3.new(-46, 0, -52), Vector3.new(48, 0, -52), Vector3.new(-62, 0, 30), Vector3.new(62, 0, 28), Vector3.new(-30, 0, 90), Vector3.new(30, 0, 90), Vector3.new(-80, 0, -30), Vector3.new(80, 0, -30) } do
		if freeish(spot + Vector3.new(0, 4, 0), Vector3.new(9, 8, 8)) then
			lotteryStall(folder, spot)
			break
		end
	end
	if Plots then
		WLib.onServed(function(player)
			pcall(onServed, Plots, player)
		end)
		task.spawn(function()
			local nextRush = os.clock() + 300
			while true do
				task.wait(0.5)
				pcall(pollCustomers, Plots)
				local now = os.clock()
				if not rush.on and now >= nextRush then
					rush.on = true
					rush.until_ = now + 75
					WR.Toast:FireAllClients("RUSH HOUR at the chai stalls! Serve fast: combo tips are DOUBLED for 75 seconds.", "orange")
					pcall(addQueues, Plots)
				elseif rush.on and now >= rush.until_ then
					rush.on = false
					clearQueues()
					nextRush = now + 420 + math.random() * 180
					WR.Toast:FireAllClients("Rush hour is over. Chai stalls breathe again.", "yellow")
				end
			end
		end)
	end
end

function WStalls.demoRush(Plots)
	rush.on = true
	rush.until_ = os.clock() + 60
	pcall(addQueues, Plots)
end

function WStalls.nearestFishSpot(player)
	local root = WLib.rootOf(player)
	local best, bd = nil, math.huge
	for _, m in WLib.folder("Stalls"):GetChildren() do
		if m.Name == "FishingSpot" then
			local d = root and (m:GetPivot().Position - root.Position).Magnitude or math.huge
			if d < bd then
				best, bd = m, d
			end
		end
	end
	return best
end

return WStalls
