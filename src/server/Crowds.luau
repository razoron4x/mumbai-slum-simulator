-- Street life: lots of varied NPCs. Foot traffic, vendors, haggling shoppers, neighbors asking for
-- coins (luck buff), pickpockets, shakedown thugs and quiet sadhus. Humor is hustle and chaos, never mockery.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Loot = require(script.Parent.Loot)
local Neighborhood = require(script.Parent.Neighborhood)
local Districts = require(script.Parent.Districts)
local Story = require(script.Parent.Story)

local Crowds = {}
local PlotsRef
local CombatRef

local CULTURE_LINES = {
	"Chai first, then work. Always.", "Sharma ji's son got 99% again.", "Cricket match tonight. Nobody is working.",
	"Traffic honking is the city's music.", "Never pay the first price!", "Eat first, talk later.",
	"My auntie knows a guy who knows a guy.", "Monsoon is coming. Keep an umbrella.", "Everyone here is a cricket expert.",
	"Jugaad: fix it with tape and hope!", "Who needs GPS? Just ask five uncles.", "Did you see the golden cow?",
	"They say the river hides treasure.", "Mind your pockets, friend. Lots of hustlers today!", "Our place is not looking so good lately.", "Somebody should clean the river... again.", "Kids these days only look at phones.", "Dhoom Dada says the real money is in Call Center Row.", "Did you try the bins? Food is food.", "My cousin sells everything in this market.",
}
local HAGGLE_BUYER = { "Last price?", "Too expensive, bhaiya!", "Okay, ₹10 less and I'm gone.", "I'll come back later... maybe.", "My cousin sells it cheaper!" }
local HAGGLE_SELLER = { "Cousin? Then buy from cousin!", "Rate is rate. Final price!", "For you, special price. Still expensive.", "Arre, I'm losing money here!", "Okay okay, ₹5 off. Done?" }

-- player positions are cached for 1s: hundreds of walkers poll this and each poll used to walk the whole player list
local plCache, plAt = {}, 0
local function nearPlayer(pos, radius)
	local now = os.clock()
	if now - plAt > 1 then
		plAt = now
		table.clear(plCache)
		for _, p in Players:GetPlayers() do
			local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if hrp then
				table.insert(plCache, { p = p, pos = hrp.Position })
			end
		end
	end
	for _, e in plCache do
		if (e.pos - pos).Magnitude < radius then
			return e.p
		end
	end
	return nil
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

-- ===== zones where people walk (open streets) =====
local ZONES = {
	{ x1 = -34, x2 = 34, z1 = -34, z2 = 34 }, -- Chai Chowk
	{ x1 = -14, x2 = 14, z1 = -190, z2 = -70 }, -- Bazaar Lane
	{ x1 = -9, x2 = 9, z1 = -325, z2 = -190 }, -- Bazaar Lane North
	{ x1 = -78, x2 = -72, z1 = -325, z2 = -65 }, -- Spice Lane
	{ x1 = -245, x2 = 55, z1 = -239, z2 = -231 }, -- Chor Bazaar Lane
	{ x1 = -245, x2 = -66, z1 = -33, z2 = -27 }, -- Dabba Lane
}
local function zoneWidth(z)
	return math.min(z.x2 - z.x1, z.z2 - z.z1)
end
-- Narrow-ish lanes: people hug the walls (outer 30% each side) so the middle stays a clear walking path.
local function zonePoint(zone)
	zone = zone or ZONES[math.random(#ZONES)]
	local x, z = math.random(zone.x1, zone.x2), math.random(zone.z1, zone.z2)
	local dx, dz = zone.x2 - zone.x1, zone.z2 - zone.z1
	if math.min(dx, dz) < 24 and math.min(dx, dz) >= 7 then
		local side = math.random() < 0.5 and -1 or 1
		if dx < dz then
			local c = (zone.x1 + zone.x2) / 2
			x = c + side * (dx * (0.2 + math.random() * 0.3))
		else
			local c = (zone.z1 + zone.z2) / 2
			z = c + side * (dz * (0.2 + math.random() * 0.3))
		end
	end
	return Vector3.new(x, 0, z)
end

-- elders walk slowly with a cane; some are children who run about
local function flavor(npc)
	local r = math.random()
	if r < 0.09 then
		Util.addCane(npc)
		npc:SetAttribute("Speed", 0.55)
	elseif r < 0.2 then
		local c0, s0 = npc:GetBoundingBox()
		local foot0 = c0.Position.Y - s0.Y / 2
		npc:ScaleTo(0.62)
		local c1, s1 = npc:GetBoundingBox()
		npc:PivotTo(npc:GetPivot() + Vector3.new(0, foot0 - (c1.Position.Y - s1.Y / 2), 0))
		npc:SetAttribute("Speed", 1.5)
		npc:SetAttribute("Kid", true)
	end
end

-- ===== crowd density caps (keep alleys and lanes walkable) =====
local walkerSet = {}
-- walker positions are cached for 1.5s (the old version called GetPivot on every walker per check = O(n^2) per second)
local wpos, wposAt = {}, 0
local function crowded(pos, limit, radius, skip)
	local n = 0
	local now = os.clock()
	if now - wposAt > 1.5 then
		wposAt = now
		table.clear(wpos)
		for m in walkerSet do
			if m.Parent then
				wpos[m] = m:GetPivot().Position
			end
		end
	end
	for m, p in wpos do
		if m ~= skip then
			if (p.X - pos.X) ^ 2 + (p.Z - pos.Z) ^ 2 < radius * radius then
				n += 1
				if n >= limit then
					return true
				end
			end
		end
	end
	return false
end
local function laneLimit(width)
	return width < 14 and 1 or width < 24 and 2 or 4 -- walkers allowed within 10 studs
end
-- true when there are buildings close on opposite sides: a tight alley
local function narrowAt(x, z)
	return (Neighborhood.inRect(x - 5, z) and Neighborhood.inRect(x + 5, z)) or (Neighborhood.inRect(x, z - 5) and Neighborhood.inRect(x, z + 5))
end

-- ===== walkers =====
-- Pick a zone weighted by its length (so long lanes get proportionally more people) and give each walker a
-- personal 45-stud stretch of it, so the crowd is spread evenly instead of clumped in a few spots.
local function spreadZone()
	local total = 0
	for _, z in ZONES do
		if zoneWidth(z) >= 7 then -- no walkers in lanes under ~7 studs wide
			total += math.max(z.x2 - z.x1, z.z2 - z.z1, 8)
		end
	end
	local r = math.random() * total
	local chosen = ZONES[1]
	for _, z in ZONES do
		if zoneWidth(z) >= 7 then
			r -= math.max(z.x2 - z.x1, z.z2 - z.z1, 8)
		end
		if r <= 0 then
			chosen = z
			break
		end
	end
	local win = 45
	local zz = { x1 = chosen.x1, x2 = chosen.x2, z1 = chosen.z1, z2 = chosen.z2 }
	if zz.x2 - zz.x1 > win then
		local c = math.random(zz.x1, zz.x2 - win)
		zz.x1, zz.x2 = c, c + win
	end
	if zz.z2 - zz.z1 > win then
		local c = math.random(zz.z1, zz.z2 - win)
		zz.z1, zz.z2 = c, c + win
	end
	return zz
end

-- open ground anywhere on the map (alleys between buildings, yards): not inside a building rect, not in the river
local function openPoint(cx, cz, r)
	for _ = 1, 40 do
		local x, z
		if cx then
			x, z = cx + (math.random() * 2 - 1) * r, cz + (math.random() * 2 - 1) * r
		else
			x, z = math.random(-330, 330), math.random(-330, 280)
		end
		if not Neighborhood.inRect(x, z) and not Neighborhood.nearRiver(x, z, 14) and (x * x + z * z) > 12 * 12 and not narrowAt(x, z) then
			return Vector3.new(x, 0, z)
		end
	end
	return nil
end

-- tile walkers: each owns a small patch of open ground wherever it spawned, so people are spread over the whole map
local function tileWalker()
	local home
	for _ = 1, 8 do
		local c = openPoint()
		if c and not crowded(c, 2, 14) then
			home = c
			break
		end
	end
	if not home then
		return false
	end
	local npc = Util.person(CFrame.new(home), { name = "Walker", role = "citizen" })
	walkerSet[npc] = true
	flavor(npc)
	task.spawn(function()
		task.wait(math.random() * 8)
		while npc.Parent do
			local cur = npc:GetPivot().Position
			if not nearPlayer(cur, require(script.Parent.Perf).activeRadius(110)) then
				task.wait(3)
			else
				local nxt = openPoint(home.X, home.Z, 22)
				if nxt and crowded(nxt, 3, 10, npc) then
					nxt = nil
				end
				if nxt then
					local d = (flat(nxt) - flat(cur)).Magnitude
					if d > 3 then
						Util.tweenModel(npc, CFrame.lookAt(nxt, nxt + (nxt - flat(cur))), d / (5 * (npc:GetAttribute("Speed") or 1))).Completed:Wait()
					end
				end
				if math.random() < 0.05 then
					Util.say(npc, npc:GetAttribute("Kid") and ({ "Catch me if you can!", "Race you to the corner!", "Mummy said no running. I'm running." })[math.random(3)] or CULTURE_LINES[math.random(#CULTURE_LINES)], 3)
				end
				task.wait(math.random(2, 7))
			end
		end
	end)
	return true
end

local function walker()
	local zone = spreadZone()
	local lim = laneLimit(zoneWidth(zone))
	local pos
	for _ = 1, 8 do
		local c = zonePoint(zone)
		if not crowded(c, lim, 10) then
			pos = c
			break
		end
	end
	if not pos then
		return false
	end
	local npc = Util.person(CFrame.new(pos), { name = "Walker", role = "citizen" })
	walkerSet[npc] = true
	flavor(npc)
	task.spawn(function()
		task.wait(math.random() * 8)
		while npc.Parent do
			local cur = npc:GetPivot().Position
			if not nearPlayer(cur, require(script.Parent.Perf).activeRadius(110)) then
				task.wait(3) -- far from everyone: stay put (saves performance)
			else
				local nxt = zonePoint(zone)
				for _ = 1, 4 do
					if not crowded(nxt, lim, 10, npc) then
						break
					end
					nxt = zonePoint(zone)
				end
				local d = crowded(nxt, lim, 10, npc) and 0 or (flat(nxt) - flat(cur)).Magnitude
				if d > 3 then
					Util.tweenModel(npc, CFrame.lookAt(nxt, nxt + (nxt - flat(cur))), d / (5 * (npc:GetAttribute("Speed") or 1))).Completed:Wait()
				end
				if math.random() < 0.06 then
					Util.say(npc, CULTURE_LINES[math.random(#CULTURE_LINES)], 3)
				end
				task.wait(math.random(2, 7))
			end
		end
	end)
	return true
end

-- ===== street food vendors =====
local VENDORS = {
	{ pos = Vector3.new(-26, 0, 20), item = "samosa", price = 15, name = "Samosa Wala", line = "Hot samosas! Crispy and proud!" },
	{ pos = Vector3.new(26, 0, 22), item = "vada_pav", price = 40, name = "Vada Pav Stall", line = "Vada pav! Mumbai's favorite!" },
	{ pos = Vector3.new(-12, 0, -100), item = "masala_soda", price = 45, name = "Soda Stand", line = "Masala soda! Fizz with attitude!" },
	{ pos = Vector3.new(-84, 0, -150), item = "samosa", price = 15, name = "Spice Lane Samosas", line = "Fresh samosas! Spice Lane's best!" },
	{ pos = Vector3.new(-84, 0, -290), item = "vada_pav", price = 40, name = "Corner Vada Pav", line = "Vada pav, hot and ready!" },
	{ pos = Vector3.new(-150, 0, -225), item = "masala_soda", price = 45, name = "Lemon Soda Cart", line = "Cold masala soda for the heat!" },
	{ pos = Vector3.new(-150, 0, -20), item = "samosa", price = 15, name = "Dabba Lane Snacks", line = "Snacks for the road!" },
	{ pos = Vector3.new(12, 0, -92), item = "butter_chicken", price = 250, name = "Butter Chicken Truck", line = "Butter chicken! Eat it and ZOOM!", stock = 3, restock = 90 },
}
local function vendor(def)
	local cf = CFrame.lookAt(def.pos, def.pos + Vector3.new(0, 0, 1))
	local m = Instance.new("Model")
	m.Name = "Vendor"
	Util.part({ Size = Vector3.new(7, 3, 3.5), Color = Color3.fromRGB(190, 110, 60), Material = Enum.Material.WoodPlanks, CFrame = cf * CFrame.new(0, 2.5, 3) }, m)
	local awning = Util.part({ Size = Vector3.new(8.5, 0.4, 5), Color = Color3.fromRGB(235, 70, 60), Material = Enum.Material.Fabric, CFrame = cf * CFrame.new(0, 7.2, 3) }, m)
	Util.smoke(awning, 2.5, 0.25, Color3.fromRGB(150, 145, 140))
	for _, dx in { -3.8, 3.8 } do
		Util.part({ Size = Vector3.new(0.4, 5.5, 0.4), Color = Color3.fromRGB(90, 60, 40), CFrame = cf * CFrame.new(dx, 4.5, 5) }, m)
	end
	m.Parent = workspace
	local npc = Util.person(cf, { name = "VendorNpc", role = "vendor" })
	npc.Parent = m
	local itemDef = Config.Items[def.item]
	Util.billboard(npc.Head, def.name:upper(), { y = 3.3, w = 220, h = 26, color = Color3.fromRGB(255, 230, 120), maxDist = 70 })
	local stock = def.stock
	local function priceText()
		return ("%s ₹%d%s"):format(itemDef.emoji, def.price, stock and (" (" .. stock .. " left)") or "")
	end
	local _, stockLabel = Util.billboard(npc.Head, priceText(), { y = 1.8, w = 220, h = 22, color = Color3.new(1, 1, 1), maxDist = 50 })
	local pp = Util.prompt(npc.HumanoidRootPart, "Buy " .. itemDef.name .. " (₹" .. def.price .. ")", def.name, { hold = 0.2, dist = 12 })
	pp.Triggered:Connect(function(player)
		if stock and stock <= 0 then
			Util.say(npc, "Sold out! Come back soon.", 3, true)
			return
		end
		if not State.spend(player, def.price) then
			State.notify(player, "Not enough rupees for " .. itemDef.name .. "!", Color3.fromRGB(255, 120, 120))
			return
		end
		State.addItem(player, def.item, 1)
		State.notify(player, "Bought " .. itemDef.emoji .. " " .. itemDef.name .. "! Open 🎒 Stash to eat it.", Color3.fromRGB(180, 255, 190))
		Util.say(npc, "Thank you! Enjoy!", 2, true)
		if stock then
			stock -= 1
			stockLabel.Text = priceText()
		end
	end)
	if def.restock then
		task.spawn(function()
			while m.Parent do
				task.wait(def.restock)
				stock = def.stock
				stockLabel.Text = priceText()
			end
		end)
	end
end

-- ===== stall vendors with haggling shoppers (decorative, funny) =====
local function stallPair(stall)
	local toLane = stall.toLane
	local vendorPos = stall.pos - toLane * 3.2
	local buyerPos = stall.pos + toLane * 4.5
	local seller = Util.person(CFrame.lookAt(vendorPos, vendorPos + toLane), { name = "StallVendor", role = "vendor" })
	local buyer = Util.person(CFrame.lookAt(buyerPos, buyerPos - toLane), { name = "Shopper", role = "citizen" })
	task.spawn(function()
		task.wait(math.random(5, 25))
		while seller.Parent do
			task.wait(math.random(18, 40))
			if nearPlayer(buyerPos, 45) then
				Util.say(buyer, HAGGLE_BUYER[math.random(#HAGGLE_BUYER)], 3)
				task.wait(3.2)
				Util.say(seller, HAGGLE_SELLER[math.random(#HAGGLE_SELLER)], 3)
			end
		end
	end)
end

-- ===== neighbors asking for coins (give ₹10 = 90s luck buff) =====
local function beggar(pos)
	local npc = Util.person(CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)), { name = "Neighbor", role = "beggar" })
	task.spawn(function()
		local lines = { "Please sir, spare some rupees?", "Please sir, anything helps.", "God bless you, sir.", "Please sir, a little for chai?", "Our place is not looking so good, sir..." }
		task.wait(math.random() * 10)
		while npc.Parent do
			task.wait(math.random(10, 22))
			if nearPlayer(npc:GetPivot().Position, 40) then
				-- (ambient begging line removed)
			end
		end
	end)
	local cd = {}
	Util.prompt(npc.HumanoidRootPart, "Give ₹10", "A little kindness brings luck", { hold = 0.3, dist = 9 }).Triggered:Connect(function(player)
		if cd[player] and os.clock() - cd[player] < 20 then
			Util.say(npc, "You've been so kind already, thank you!", 3)
			return
		end
		if not State.spend(player, 10) then
			State.notify(player, "You don't have ₹10 to spare right now.", Color3.fromRGB(255, 200, 120))
			return
		end
		cd[player] = os.clock()
		Loot.lucky[player] = os.clock() + 90
		Util.say(npc, "Thank you, friend! Good luck follows you today!", 4, true)
		State.notify(player, "🍀 Good luck! Your loot odds are boosted for 90 seconds.", Color3.fromRGB(150, 255, 160))
	end)
end

-- ===== rag-pickers: buy scrap at a bonus =====
local function ragpicker(pos)
	local npc = Util.person(CFrame.lookAt(pos, pos + Vector3.new(0, 0, -1)), { name = "Rag-picker", role = "vendor" })
	Util.billboard(npc.Head, "♻️ SCRAP BUYER", { y = 2.4, w = 200, h = 26, color = Color3.fromRGB(150, 230, 140), maxDist = 60 })
	Util.prompt(npc.HumanoidRootPart, "Sell scrap", "Metal, bottles, cardboard, paper: x" .. Config.RAGPICKER_BONUS, { hold = 0.3, dist = 10 }).Triggered:Connect(function(player)
		local p = State.get(player)
		if not p then
			return
		end
		local total, count = 0, 0
		for id, n in p.items do
			local def = Config.Items[id]
			if def and def.scrap then
				total += math.floor(def.value * Config.RAGPICKER_BONUS) * n
				count += n
				State.removeItem(player, id, n)
			end
		end
		if count == 0 then
			Util.say(npc, "Bring me scrap, friend! Metal, bottles, cardboard, paper!", 3, true)
			return
		end
		State.pay(player, total, "Scrap x" .. count)
		State.addXp(player, 4 * count)
		Util.say(npc, "Good scrap! Fair price, better than the bazaar!", 3, true)
	end)
end

-- ===== sadhus: calm, respectful background figures =====
local function sadhu(pos)
	Util.person(CFrame.lookAt(pos, pos + Vector3.new(math.random(-1, 1), 0, 1)), { name = "Sadhu", role = "sadhu" })
end

-- ===== pickpockets / thugs: watch your pockets =====
local function fleeWithLoot(npc, owner, amount, away, steps)
	npc:SetAttribute("StolenFrom", owner.UserId)
	npc:SetAttribute("Amount", amount)
	npc:SetAttribute("Hittable", true)
	Util.billboard(npc.Head, "THIEF! 🏃 ₹" .. amount, { y = 2.6, w = 200, h = 30, color = Color3.fromRGB(255, 80, 80), onTop = true })
	local cur = npc:GetPivot().Position
	for _ = 1, steps or 7 do
		if not npc.Parent or not npc:GetAttribute("Hittable") then
			return
		end
		local nxt = cur + away * 14 + Vector3.new(math.random(-5, 5), 0, math.random(-5, 5))
		Util.tweenModel(npc, CFrame.lookAt(nxt, nxt + away), 2.2).Completed:Wait()
		cur = nxt
	end
	if npc.Parent then
		npc:Destroy()
		State.notify(owner, "The thief got away with your ₹" .. amount .. ". Keep your eyes open!", Color3.fromRGB(255, 160, 120))
	end
end

local function spawnPickpocket(target)
	local char = target.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local profile = State.get(target)
	if not hrp or not profile or profile.rupees < 30 then
		return
	end
	local dir = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit
	local start = flat(hrp.Position) + dir * 38
	local npc = Util.person(CFrame.new(start), { name = "Pickpocket", role = "pickpocket" })
	Util.say(npc, "Just passing by...", 3)
	for _ = 1, 6 do
		if not npc.Parent or not hrp.Parent then
			break
		end
		local cur = flat(npc:GetPivot().Position)
		local goal = flat(hrp.Position)
		if (goal - cur).Magnitude < 6 then
			break
		end
		Util.tweenModel(npc, CFrame.lookAt(cur:Lerp(goal, 0.4), goal), 2).Completed:Wait()
	end
	if not npc.Parent or not hrp.Parent or (flat(hrp.Position) - flat(npc:GetPivot().Position)).Magnitude > 14 then
		npc:Destroy()
		return
	end
	local amount = math.min(profile.rupees, math.random(25, 70))
	if not State.spend(target, amount) then
		npc:Destroy()
		return
	end
	R.Alarm:FireClient(target, ("PICKPOCKET! Someone lifted ₹%d! Catch them with a chappal (F)!"):format(amount))
	Util.say(npc, "Hehe, thanks for the donation!", 3)
	local away = flat(npc:GetPivot().Position) - flat(hrp.Position)
	away = away.Magnitude > 1 and away.Unit or dir
	fleeWithLoot(npc, target, amount, away)
end

-- A thug walks up and demands a toll: pay (E), scare him with a chappal (F), or get robbed.
local function extort(thug, home, player, demand)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local from = flat(thug:GetPivot().Position)
	local dir = (flat(hrp.Position) - from)
	dir = dir.Magnitude > 1 and dir.Unit or Vector3.new(0, 0, 1)
	local stand = flat(hrp.Position) - dir * 4
	Util.tweenModel(thug, CFrame.lookAt(stand, flat(hrp.Position)), math.max(2, (stand - from).Magnitude / 9)).Completed:Wait()
	if not thug.Parent then
		return
	end
	thug:SetAttribute("Demand", demand)
	thug:SetAttribute("Hittable", true)
	Util.say(thug, "Nice pockets. Toll for walking here: ₹" .. demand .. ".", 4, true)
	R.Alarm:FireClient(player, ("SHAKEDOWN! The gang wants ₹%d. Pay him (E) or chappal him (F)!"):format(demand))
	local resolved = nil
	local pp = Util.prompt(thug.HumanoidRootPart, "Pay ₹" .. demand, "Toll", { hold = 0.4, dist = 10, role = "Owner", ownerId = player.UserId })
	pp.Triggered:Connect(function(who)
		if resolved or who ~= player then
			return
		end
		if State.spend(player, demand) then
			resolved = "paid"
		else
			State.notify(player, "You can't afford the toll!", Color3.fromRGB(255, 120, 120))
		end
	end)
	thug:GetAttributeChangedSignal("Scared"):Connect(function()
		resolved = resolved or "scared"
	end)
	local t0 = os.clock()
	while not resolved and os.clock() - t0 < 10 and thug.Parent do
		task.wait(0.2)
	end
	pp:Destroy()
	thug:SetAttribute("Demand", nil)
	if not thug.Parent then
		return
	end
	if resolved == "paid" then
		thug:SetAttribute("Hittable", nil)
		Util.say(thug, "Pleasure doing business. Walk safe.", 3, true)
	elseif resolved == "scared" then
		thug:SetAttribute("Hittable", nil)
		Util.say(thug, "Chappal?! Not the face! RUN!", 3, true)
		R.Announce:FireAllClients("🩴 " .. player.DisplayName .. " scared off a street thug with a chappal!", "funny")
	else
		-- ignored: he takes it by force and runs
		local amount = math.min(demand, State.get(player) and State.get(player).rupees or 0)
		if amount > 0 and State.spend(player, amount) then
			R.Alarm:FireClient(player, ("The thug took ₹%d! Chase him (F)!"):format(amount))
			if CombatRef then
				CombatRef.stun(player, 1.5)
				hrp.AssemblyLinearVelocity = (flat(hrp.Position) - flat(thug:GetPivot().Position)).Unit * 45 + Vector3.new(0, 35, 0)
			end
			local away = flat(thug:GetPivot().Position) - flat(hrp.Position)
			away = away.Magnitude > 1 and away.Unit or Vector3.new(0, 0, 1)
			fleeWithLoot(thug, player, amount, away, 5)
			if not thug.Parent then
				return
			end
		end
	end
	thug:SetAttribute("Hittable", nil)
	Util.tweenModel(thug, CFrame.new(home), 4).Completed:Wait()
end

local function thugGang(center)
	local members = {}
	for i = 1, 3 do
		local pos = center + Vector3.new((i - 2) * 3, 0, math.random(-1, 1))
		local role = i == 2 and "gangleader" or "thug"
		local m = Util.person(CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)), { name = "Thug", role = role })
		m:SetAttribute("Fightable", true)
		m:SetAttribute("MaxHP", role == "gangleader" and Config.GANGLEADER_HP or Config.THUG_HP)
		m:SetAttribute("HP", m:GetAttribute("MaxHP"))
		m:SetAttribute("Role", role)
		members[i] = { model = m, home = pos }
	end
	task.spawn(function()
		task.wait(math.random(15, 40))
		while members[1].model.Parent do
			task.wait(math.random(14, 28))
			local victim = nearPlayer(center, 32)
			if victim and require(script.Parent.Safe).player(victim) then
				victim = nil
			end
			if victim then
				local profile = State.get(victim)
				local slot = PlotsRef and PlotsRef.byPlayer[victim]
				local hrp = victim.Character and victim.Character:FindFirstChild("HumanoidRootPart")
				local safe = slot and hrp and (hrp.Position - slot.cf.Position).Magnitude < 40
				if profile and profile.rupees >= 60 and not safe then
					local m = members[math.random(#members)]
					if m.model.Parent then
						extort(m.model, m.home, victim, math.clamp(math.floor(profile.rupees * 0.15), 20, 80))
					end
				end
			end
		end
	end)
end

function Crowds.init(map, Combat, Plots)
	PlotsRef = Plots
	CombatRef = Combat
	-- footfall: lots of varied walkers, staggered so startup stays smooth
	task.spawn(function()
		-- add the Gully alleys and Call Center streets to the walking zones, then ~3x the crowd
		for _, z in Districts.zones do
			table.insert(ZONES, z)
		end
		pcall(function()
			local g = require(script.Parent.Gully).zone
			if g then
				table.insert(ZONES, g)
			end
		end)
		local total = Config.WALKERS or 210
		for i = 1, total do
			if i == math.floor(total * 0.6) then
				-- the last 40% only appear on capable devices: wait for the first quality reports
				task.wait(20)
				local t = require(script.Parent.Perf).minTier()
				total = t == 1 and i or t == 2 and math.floor(total * 0.8) or total
			end
			if i > total then
				break
			end
			if i % 10 < 5 then
				if not tileWalker() then
					walker()
				end
			elseif not walker() then
				tileWalker()
			end
			task.wait(0.05)
		end
		-- debug: head-count per 60-stud cell so clumping shows up in Output
		task.wait(40)
		local cells, n = {}, 0
		for npc in Util.npcs do
			if npc.Parent then
				local p = npc:GetPivot().Position
				local k = math.floor(p.X / 60) .. "," .. math.floor(p.Z / 60)
				cells[k] = (cells[k] or 0) + 1
				n += 1
			end
		end
		local list = {}
		for k, c in cells do
			table.insert(list, { k = k, c = c })
		end
		table.sort(list, function(a, b) return a.c > b.c end)
		local out = {}
		for i = 1, math.min(8, #list) do
			table.insert(out, list[i].k .. "=" .. list[i].c)
		end
		print(("[Crowds] %d NPCs in %d cells; densest: %s"):format(n, #list, table.concat(out, "  ")))
	end)
	for _, def in VENDORS do
		task.spawn(vendor, def)
	end
	-- haggling pairs at lane stalls
	task.spawn(function()
		local stalls = Neighborhood.stalls
		for i = 1, math.min(14, #stalls) do
			stallPair(stalls[math.random(#stalls)])
			task.wait(0.1)
		end
	end)
	task.spawn(function()
		for _ = 1, Config.BEGGARS or 10 do
			beggar(zonePoint(spreadZone()))
			task.wait(0.1)
		end
		for _ = 1, 6 do
			sadhu(zonePoint(ZONES[math.random(2, #ZONES)]) + Vector3.new(math.random(-12, 12), 0, 0))
			task.wait(0.1)
		end
		for _, p in { Vector3.new(30, 0, 124), Vector3.new(-70, 0, 124), Vector3.new(110, 0, 122), Vector3.new(-120, 0, 126) } do
			ragpicker(p)
			task.wait(0.1)
		end
		-- district gangs: the Gully and Call Center Row are thug country
		for _, c in { Vector3.new(-200, 0, 171), Vector3.new(-250, 0, 209), Vector3.new(-150, 0, 247), Vector3.new(210, 0, -130), Vector3.new(260, 0, -200), Vector3.new(220, 0, -270), Vector3.new(300, 0, -150), Vector3.new(180, 0, -190) } do
			thugGang(c)
			task.wait(0.2)
		end
		for _, c in { Vector3.new(-30, 0, -140), Vector3.new(-75, 0, -210), Vector3.new(-120, 0, -235), Vector3.new(-150, 0, -30) } do
			thugGang(c)
			task.wait(0.2)
		end
	end)

	Combat.onNpcHit = function(player, model, kind, dmg)
		if not model.Parent then
			return
		end
		if model:GetAttribute("Fightable") then
			local hp = model:GetAttribute("HP") or 0
			if hp <= 0 then
				return
			end
			dmg = dmg or (kind == "puri" and 16 or kind == "butter" and 30 or 10)
			hp -= dmg
			model:SetAttribute("HP", hp)
			local head = model:FindFirstChild("Head")
			if head then
				local bg = Util.billboard(head, "-" .. math.floor(dmg), { y = 3, w = 90, h = 30, color = Color3.fromRGB(255, 90, 90), onTop = true })
				Debris:AddItem(bg, 0.8)
			end
			if hp > 0 then
				Util.say(model, ({ "Oof!", "My ribs!", "Okay okay!", "Ow, bhai!" })[math.random(4)], 2, true)
				if not model:GetAttribute("Demand") then
					return
				end
			else
				-- defeated: flop, better loot, XP, back up after a minute
				local leader = model:GetAttribute("Role") == "gangleader"
				model:SetAttribute("Fightable", nil)
				model:SetAttribute("Hittable", nil)
				model:SetAttribute("Scared", true)
				local id = Loot.roll(leader and 3 or 2, player)
				State.addItem(player, id, 1)
				State.pay(player, leader and 120 or 50, leader and "Gang leader down!" or "Thug down!")
				State.addXp(player, leader and 60 or 25)
				if math.random() < (leader and 0.4 or 0.15) then
					State.addItem(player, "knife", 1)
					State.notify(player, "🔪 He dropped a Rusty Knife! Equipped automatically: stronger melee hits.", Color3.fromRGB(255, 200, 120))
				end
				Story.event(player, leader and "ko_leader" or "ko")
				State.notify(player, "💥 They dropped a " .. Config.Items[id].emoji .. " " .. Config.Items[id].name .. "!", Color3.fromRGB(255, 220, 120))
				R.Announce:FireAllClients("💥 " .. player.DisplayName .. " knocked out a " .. (leader and "GANG LEADER" or "street thug") .. "!", "funny")
				Util.say(model, "I give up... I give up...", 3, true)
				local at = model:GetPivot()
				model:PivotTo(at * CFrame.new(0, 1.4, 0) * CFrame.Angles(math.rad(-90), 0, 0))
				task.delay(60, function()
					if model.Parent then
						model:PivotTo(at)
						model:SetAttribute("HP", model:GetAttribute("MaxHP"))
						model:SetAttribute("Scared", nil)
						model:SetAttribute("Fightable", true)
					end
				end)
				return
			end
		end
		if not model:GetAttribute("Hittable") then
			return
		end
		if model:GetAttribute("Demand") then
			-- a thug mid-shakedown: scare him off (only matters for his target)
			model:SetAttribute("Scared", true)
			State.pay(player, 15, "Gang scared!")
			model:PivotTo(model:GetPivot() * CFrame.new(0, 0, 4))
			return
		end
		local ownerId = model:GetAttribute("StolenFrom")
		local amount = model:GetAttribute("Amount")
		if not ownerId then
			return
		end
		model:SetAttribute("Hittable", nil)
		local owner = Players:GetPlayerByUserId(ownerId)
		if owner and owner.Parent then
			State.pay(owner, amount, "Thief caught!")
		end
		if player ~= owner then
			State.pay(player, 10, "Bounty!")
		end
		R.Announce:FireAllClients("🩴 " .. player.DisplayName .. " nailed a thief! The money flew back to its owner!", "funny")
		Util.say(model, "OWWW! Take it back!", 2, true)
		model:PivotTo(model:GetPivot() * CFrame.new(0, 12, 0) * CFrame.Angles(0.8, 0, 0.4))
		Debris:AddItem(model, 1.2)
	end

	-- a pickpocket stalks a random player every ~45s
	task.spawn(function()
		task.wait(60)
		while true do
			local list = Players:GetPlayers()
			if #list > 0 then
				task.spawn(spawnPickpocket, list[math.random(#list)])
			end
			task.wait(45)
		end
	end)
end

return Crowds
