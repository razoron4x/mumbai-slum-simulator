-- Street life: foot traffic, food vendors, neighbors asking for rupees (luck buff), and pickpockets.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Loot = require(script.Parent.Loot)

local Crowds = {}

local SHIRTS = {
	Color3.fromRGB(70, 130, 220), Color3.fromRGB(220, 70, 110), Color3.fromRGB(90, 190, 120),
	Color3.fromRGB(240, 190, 60), Color3.fromRGB(150, 90, 210), Color3.fromRGB(235, 235, 235), Color3.fromRGB(240, 130, 50),
}
local function skin()
	return Color3.fromRGB(math.random(140, 215), math.random(95, 160), math.random(65, 120))
end

local WALK_LINES = {
	"Excuse me, coming through!", "Mind your pockets out here, friend.", "Is the chai still hot?",
	"Big match tonight!", "Busy day, busy street.", "The market is loud today!", "Watch the rickshaws!",
}

-- ===== Foot traffic =====
local ZONES = {
	{ x1 = -34, x2 = 34, z1 = -34, z2 = 34 }, -- Chai Chowk
	{ x1 = -14, x2 = 14, z1 = -195, z2 = -75 }, -- Bazaar Lane
	{ x1 = -9, x2 = 9, z1 = -325, z2 = -195 }, -- Bazaar Lane North
	{ x1 = -78, x2 = -72, z1 = -325, z2 = -65 }, -- Spice Lane
	{ x1 = -245, x2 = 55, z1 = -239, z2 = -231 }, -- Chor Bazaar Lane
	{ x1 = -245, x2 = -66, z1 = -33, z2 = -27 }, -- Dabba Lane
}
local function walker()
	local zone = ZONES[math.random(#ZONES)]
	local pos = Vector3.new(math.random(zone.x1, zone.x2), 0, math.random(zone.z1, zone.z2))
	local npc = Util.person(CFrame.new(pos), { name = "Walker", shirt = SHIRTS[math.random(#SHIRTS)], skin = skin(), pants = Color3.fromRGB(math.random(40, 120), math.random(40, 100), math.random(60, 130)), mustache = math.random() < 0.3 })
	task.spawn(function()
		task.wait(math.random() * 6)
		local lastSay = 0
		while npc.Parent do
			local cur = npc:GetPivot().Position
			local nxt = Vector3.new(math.random(zone.x1, zone.x2), 0, math.random(zone.z1, zone.z2))
			local d = (nxt - cur).Magnitude
			if d > 3 then
				Util.tweenModel(npc, CFrame.lookAt(nxt, nxt + (nxt - cur)), d / 6).Completed:Wait()
			end
			if os.clock() - lastSay > 15 and math.random() < 0.4 then
				lastSay = os.clock()
				Util.say(npc, WALK_LINES[math.random(#WALK_LINES)], 3)
			end
			task.wait(math.random(1, 4))
		end
	end)
end

-- ===== Street food vendors =====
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
	Util.part({ Size = Vector3.new(7, 3, 3.5), Color = Color3.fromRGB(190, 110, 60), Material = Enum.Material.Wood, CFrame = cf * CFrame.new(0, 2.5, 3) }, m)
	local awning = Util.part({ Size = Vector3.new(8.5, 0.4, 5), Color = Color3.fromRGB(235, 70, 60), CFrame = cf * CFrame.new(0, 7.2, 3) }, m)
	Util.smoke(awning, 2.5, 0.25, Color3.fromRGB(150, 145, 140)) -- cooking smoke
	for _, dx in { -3.8, 3.8 } do
		Util.part({ Size = Vector3.new(0.4, 5.5, 0.4), Color = Color3.fromRGB(90, 60, 40), CFrame = cf * CFrame.new(dx, 4.5, 5) }, m)
	end
	m.Parent = workspace
	local npc = Util.person(cf, { name = "VendorNpc", shirt = Color3.fromRGB(250, 250, 245), skin = skin(), hat = Color3.fromRGB(240, 240, 240), mustache = math.random() < 0.5 })
	npc.Parent = m
	local itemDef = Config.Items[def.item]
	Util.billboard(npc.Head, def.name:upper(), { y = 3.3, w = 280, h = 34, color = Color3.fromRGB(255, 230, 120), maxDist = 80 })
	local stockLabel
	local stock = def.stock
	local function priceText()
		return ("%s ₹%d%s"):format(itemDef.emoji, def.price, stock and (" (" .. stock .. " left)") or "")
	end
	local _, tl = Util.billboard(npc.Head, priceText(), { y = 1.6, w = 280, h = 26, color = Color3.new(1, 1, 1), maxDist = 60 })
	stockLabel = tl
	Util.say(npc, def.line, 6)
	local pp = Util.prompt(npc.HumanoidRootPart, "Buy " .. itemDef.name .. " (₹" .. def.price .. ")", def.name, { hold = 0.2, dist = 12 })
	pp.Triggered:Connect(function(player)
		if stock and stock <= 0 then
			Util.say(npc, "Sold out! Come back soon.", 3)
			return
		end
		if not State.spend(player, def.price) then
			State.notify(player, "Not enough rupees for " .. itemDef.name .. "!", Color3.fromRGB(255, 120, 120))
			return
		end
		State.addItem(player, def.item, 1)
		State.notify(player, "Bought " .. itemDef.emoji .. " " .. itemDef.name .. "! Open 🎒 Stash to eat it.", Color3.fromRGB(180, 255, 190))
		Util.say(npc, "Thank you! Enjoy!", 2)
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

-- ===== Neighbors who ask for a little help (give rupees, get a luck buff) =====
local ASKERS = {
	Vector3.new(-18, 0, -78), Vector3.new(20, 0, 34), Vector3.new(-30, 0, -35), Vector3.new(15, 0, -160),
}
local function asker(pos)
	local npc = Util.person(CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)), { name = "Neighbor", shirt = Color3.fromRGB(150, 130, 110), pants = Color3.fromRGB(90, 80, 70), skin = skin() })
	Util.billboard(npc.Head, "Could you spare ₹10?", { y = 2.6, w = 300, h = 34, color = Color3.fromRGB(255, 255, 255), maxDist = 50 })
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
		Util.say(npc, "Thank you, friend! Good luck follows you today!", 4)
		State.notify(player, "🍀 Good luck! Your loot odds are boosted for 90 seconds.", Color3.fromRGB(150, 255, 160))
	end)
end

-- ===== Pickpockets =====
local function spawnPickpocket(target)
	local char = target.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local profile = State.get(target)
	if not hrp or not profile or profile.rupees < 30 then
		return
	end
	local dir = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit
	local start = hrp.Position * Vector3.new(1, 0, 1) + dir * 38
	local npc = Util.person(CFrame.new(start), { name = "Pickpocket", shirt = Color3.fromRGB(45, 45, 60), pants = Color3.fromRGB(30, 30, 40), skin = skin(), hat = Color3.fromRGB(60, 60, 70) })
	npc:SetAttribute("Hittable", true)
	Util.say(npc, "Just passing by...", 3)
	-- sneak up on the target
	for _ = 1, 6 do
		if not npc.Parent or not hrp.Parent then
			break
		end
		local cur = npc:GetPivot().Position
		local goal = hrp.Position * Vector3.new(1, 0, 1)
		if (goal - cur).Magnitude < 6 then
			break
		end
		Util.tweenModel(npc, CFrame.lookAt(cur:Lerp(goal, 0.4), goal), 2).Completed:Wait()
	end
	if not npc.Parent or not hrp.Parent or (hrp.Position * Vector3.new(1, 0, 1) - npc:GetPivot().Position).Magnitude > 14 then
		npc:Destroy()
		return
	end
	local amount = math.min(profile.rupees, math.random(25, 70))
	if not State.spend(target, amount) then
		npc:Destroy()
		return
	end
	npc:SetAttribute("StolenFrom", target.UserId)
	npc:SetAttribute("Amount", amount)
	R.Alarm:FireClient(target, ("PICKPOCKET! Someone lifted ₹%d! Catch them with a chappal (F)!"):format(amount))
	local _, tl = Util.billboard(npc.Head, "PICKPOCKET! 🏃 ₹" .. amount, { y = 2.6, w = 260, h = 40, color = Color3.fromRGB(255, 80, 80), onTop = true })
	Util.say(npc, "Hehe, thanks for the donation!", 3)
	-- flee away, ~14s
	local away = (npc:GetPivot().Position - hrp.Position * Vector3.new(1, 0, 1))
	away = (away.Magnitude > 1 and away.Unit or dir) 
	local cur = npc:GetPivot().Position
	for _ = 1, 7 do
		if not npc.Parent then
			return
		end
		local nxt = cur + away * 14 + Vector3.new(math.random(-6, 6), 0, math.random(-6, 6))
		Util.tweenModel(npc, CFrame.lookAt(nxt, nxt + away), 2).Completed:Wait()
		cur = nxt
	end
	if npc.Parent then
		npc:Destroy()
		State.notify(target, "The pickpocket got away with your ₹" .. amount .. ". Keep your eyes open!", Color3.fromRGB(255, 160, 120))
	end
end

function Crowds.init(map, Combat)
	task.spawn(function()
		for _ = 1, 44 do
			walker()
			task.wait(0.05)
		end
	end)
	for _, def in VENDORS do
		task.spawn(vendor, def)
	end
	for _, pos in ASKERS do
		asker(pos)
	end

	Combat.onNpcHit = function(player, model, kind)
		if model.Name ~= "Pickpocket" or not model.Parent then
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
			State.pay(owner, amount, "Pickpocket caught!")
		end
		if player ~= owner then
			State.pay(player, 10, "Bounty!")
		end
		R.Announce:FireAllClients("🩴 " .. player.DisplayName .. " nailed a PICKPOCKET! The money flew back to its owner!", "funny")
		Util.say(model, "OWWW! Take it back!", 2)
		model:PivotTo(model:GetPivot() * CFrame.new(0, 12, 0) * CFrame.Angles(0.8, 0, 0.4))
		Debris:AddItem(model, 1.2)
	end

	-- a pickpocket stalks a random player every ~45s (once the player has some cash)
	task.spawn(function()
		task.wait(60)
		while true do
			local list = Players:GetPlayers()
			if #list > 0 then
				local target = list[math.random(#list)]
				task.spawn(spawnPickpocket, target)
			end
			task.wait(45)
		end
	end)
end

return Crowds
