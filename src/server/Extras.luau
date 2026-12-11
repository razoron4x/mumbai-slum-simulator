-- Fun extras: wandering cows, golden cow, scrapyard + Goods River scavenging, River Raja boss event, market clutter.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Loot = require(script.Parent.Loot)

local Extras = {}

local function giveLoot(player, minOrder)
	local id = Loot.roll(minOrder, player)
	local def = Config.Items[id]
	State.addItem(player, id, 1)
	R.LootReveal:FireClient(player, id)
	if def.rarity == "Legendary" then
		R.Announce:FireAllClients("🌟 " .. player.DisplayName .. " found the LEGENDARY " .. string.upper(def.name) .. "! " .. def.emoji, "legendary")
	elseif def.rarity == "Epic" then
		R.Announce:FireAllClients(player.DisplayName .. " pulled an EPIC " .. def.name .. " " .. def.emoji, "epic")
	end
	return id
end

Extras.giveLoot = giveLoot

local function perPlayerCooldown(seconds)
	local last = {}
	return function(player)
		local now = os.clock()
		if last[player] and now - last[player] < seconds then
			return false
		end
		last[player] = now
		return true
	end
end

-- ===== Cows =====
local function buildCow(cf, golden)
	local cow = Instance.new("Model")
	cow.Name = golden and "GoldenCow" or "Cow"
	local white = golden and Color3.fromRGB(255, 205, 40) or Color3.fromRGB(245, 245, 245)
	local mat = golden and Enum.Material.Neon or Enum.Material.SmoothPlastic
	local body = Util.part({ Name = "Body", Size = Vector3.new(2.8, 2.8, 5.2), Color = white, Material = mat, CFrame = cf * CFrame.new(0, 3, 0) }, cow)
	if not golden then
		for _, off in { Vector3.new(1.42, 0.6, 1), Vector3.new(-1.42, -0.2, -1.2), Vector3.new(1.42, -0.3, -1.4) } do
			Util.part({ Size = Vector3.new(0.2, 1.3, 1.3), Color = Color3.fromRGB(30, 30, 30), CanCollide = false, CFrame = cf * CFrame.new(Vector3.new(0, 3, 0) + off) }, cow)
		end
	end
	local head = Util.part({ Name = "Head", Size = Vector3.new(1.9, 1.9, 1.9), Color = white, Material = mat, CFrame = cf * CFrame.new(0, 3.8, -3.3) }, cow)
	local face = Instance.new("Decal")
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = head
	for _, sx in { -1, 1 } do
		Util.part({ Size = Vector3.new(0.3, 1, 0.3), Color = Color3.fromRGB(240, 220, 160), CanCollide = false, CFrame = cf * CFrame.new(sx * 1, 5, -3.3) }, cow)
		for _, sz in { -1.9, 1.9 } do
			Util.part({ Size = Vector3.new(0.7, 2, 0.7), Color = white, Material = mat, CFrame = cf * CFrame.new(sx * 0.9, 1, sz) }, cow)
		end
	end
	cow.WorldPivot = cf
	cow.Parent = workspace
	return cow
end

local function wander(cow, bounds)
	task.spawn(function()
		while cow.Parent do
			local pos = cow:GetPivot().Position
			local target = Vector3.new(math.random(bounds.x1, bounds.x2), 0, math.random(bounds.z1, bounds.z2))
			local dist = (target - pos * Vector3.new(1, 0, 1)).Magnitude
			if dist > 4 then
				Util.tweenModel(cow, CFrame.lookAt(target, target + (target - pos * Vector3.new(1, 0, 1)).Unit), dist / 5).Completed:Wait()
			end
			task.wait(math.random(2, 8))
		end
	end)
end

local COW_BOUNDS = {
	{ x1 = -28, x2 = 28, z1 = -26, z2 = 26 }, -- plaza
	{ x1 = -10, x2 = 10, z1 = -190, z2 = -85 }, -- bazaar road
}

local function spawnCow(golden)
	local bounds = COW_BOUNDS[math.random(#COW_BOUNDS)]
	local cow = buildCow(CFrame.new(math.random(bounds.x1, bounds.x2), 0, math.random(bounds.z1, bounds.z2)), golden)
	local body = cow.Body
	local cd = perPlayerCooldown(golden and 45 or 4)
	local pp = Util.prompt(body, golden and "Milk the GOLDEN COW!" or "Pet the Cow", golden and "Rare golden cow" or "Cow", { hold = golden and 1.2 or 0, dist = 11 })
	pp.Triggered:Connect(function(player)
		if not cd(player) then
			return
		end
		Util.say(cow, golden and "MOOOO ✨" or "Moooo.", 2)
		if golden then
			giveLoot(player, 3)
		else
			State.pay(player, math.random(1, 4), "Cow vibes")
		end
	end)
	wander(cow, bounds)
	return cow
end

-- ===== Mr. Poopsie: the goofy poop-emoji mascot (generic cartoon gag, kid-friendly) =====
local function spawnPoopsie()
	local brown = Color3.fromRGB(120, 72, 38)
	local m = Instance.new("Model")
	m.Name = "MrPoopsie"
	local cf = CFrame.new(10, 0, 14)
	local base = Util.part({ Name = "Body", Shape = Enum.PartType.Ball, Size = Vector3.new(5, 3, 5), Color = brown, CFrame = cf * CFrame.new(0, 1.5, 0) }, m)
	Util.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(3.8, 2.4, 3.8), Color = brown, CFrame = cf * CFrame.new(0, 3.5, 0) }, m)
	local top = Util.part({ Name = "Head", Shape = Enum.PartType.Ball, Size = Vector3.new(2.4, 1.8, 2.4), Color = brown, CFrame = cf * CFrame.new(0, 5.1, 0) }, m)
	for _, sx in { -0.6, 0.6 } do
		Util.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.9, 0.3), Color = Color3.new(1, 1, 1), CanCollide = false, CFrame = cf * CFrame.new(sx, 3.9, -1.7) }, m)
		Util.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.3, 0.4, 0.2), Color = Color3.new(0, 0, 0), CanCollide = false, CFrame = cf * CFrame.new(sx, 3.9, -1.85) }, m)
	end
	Util.part({ Size = Vector3.new(1.2, 0.25, 0.2), Color = Color3.new(0, 0, 0), CanCollide = false, CFrame = cf * CFrame.new(0, 3.2, -1.8) }, m)
	m.WorldPivot = cf
	m.Parent = workspace
	Util.billboard(top, "MR. POOPSIE 💩", { y = 2, w = 240, h = 40, color = Color3.fromRGB(255, 230, 160) })
	local cd = perPlayerCooldown(30)
	Util.prompt(base, "Squeeze Mr. Poopsie", "He squeaks. Something pops out!", { hold = 0.5, dist = 11 }).Triggered:Connect(function(player)
		if not cd(player) then
			State.notify(player, "💩 Mr. Poopsie needs a minute to recover.", Color3.fromRGB(255, 220, 160))
			return
		end
		Util.say(m, "SQUEEEEAK 💩", 2)
		local id = giveLoot(player, 1)
		R.Announce:FireAllClients("💩 " .. player.DisplayName .. " squeezed Mr. Poopsie and he coughed up " .. Config.Items[id].emoji .. " " .. Config.Items[id].name .. "!", "funny")
	end)
	wander(m, COW_BOUNDS[1])
end

-- ===== Scrapyard (junk pile you dig through) =====
local function buildScrapyard(world)
	local base = Vector3.new(62, 0, -165)
	local pile = Instance.new("Model")
	pile.Name = "Scrapyard"
	local top
	for i = 1, 18 do
		local part = Util.part({
			Size = Vector3.new(math.random(20, 50) / 10, math.random(10, 30) / 10, math.random(20, 50) / 10),
			Color = Color3.fromRGB(math.random(90, 200), math.random(90, 180), math.random(70, 150)),
			Material = Enum.Material.Metal,
			CFrame = CFrame.new(base + Vector3.new(math.random(-6, 6), math.random(1, 5), math.random(-6, 6))) * CFrame.Angles(math.random(), math.random() * 6, math.random()),
		}, pile)
		top = top or part
	end
	local hub = Util.part({ Name = "Hub", Size = Vector3.new(6, 6, 6), Transparency = 1, CanCollide = false, CFrame = CFrame.new(base + Vector3.new(0, 3, 0)) }, pile)
	Util.billboard(hub, "KABADI SCRAPYARD\nDig for treasure!", { y = 6, w = 300, h = 60, color = Color3.fromRGB(255, 230, 120), maxDist = 120 })
	pile.Parent = workspace
	local digs, cd = {}, perPlayerCooldown(Config.DIG_COOLDOWN)
	Util.prompt(hub, "Dig through scrap", "Every " .. Config.DIG_JACKPOT_EVERY .. "th dig finds something RARE", { hold = 1.2, dist = 14 }).Triggered:Connect(function(player)
		if not cd(player) then
			return
		end
		digs[player] = (digs[player] or 0) + 1
		if digs[player] % Config.DIG_JACKPOT_EVERY == 0 then
			giveLoot(player, 3)
		else
			State.pay(player, math.random(5, 15), "Scrap sold (" .. digs[player] % Config.DIG_JACKPOT_EVERY .. "/" .. Config.DIG_JACKPOT_EVERY .. ")")
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		digs[p] = nil
	end)
end

-- ===== Goods River: sacks and crates of random goods drift by =====
local function buildRiver(world)
	local x, z1, z2 = 95, -50, -210
	local water = Util.part({ Name = "GoodsRiver", Size = Vector3.new(22, 1, math.abs(z2 - z1)), Color = Color3.fromRGB(70, 96, 52), Material = Enum.Material.Glass, Transparency = 0.1, CanCollide = false, CFrame = CFrame.new(x, -0.3, (z1 + z2) / 2) }, world)
	Util.billboard(water, "THE GOODS RIVER 🌊", { y = 6, w = 400, h = 60, color = Color3.fromRGB(200, 235, 170), maxDist = 200 })
	local cd = perPlayerCooldown(4)
	local fished = {}
	local kinds = {
		{ "Sack of Goods", Color3.fromRGB(190, 155, 100), Vector3.new(3, 2.4, 3) },
		{ "Mystery Crate", Color3.fromRGB(160, 110, 60), Vector3.new(3, 3, 3) },
		{ "Wicker Basket", Color3.fromRGB(215, 180, 110), Vector3.new(3.2, 2, 3.2) },
		{ "Barrel of Stuff", Color3.fromRGB(70, 110, 170), Vector3.new(2.8, 3, 2.8) },
	}
	local function spawnFloater()
		local k = kinds[math.random(#kinds)]
		local part = Util.part({ Name = "Floater", Size = k[3], Color = k[2], Material = Enum.Material.Wood, CanCollide = false, CFrame = CFrame.new(x + math.random(-6, 6), 1.1, z1) }, workspace)
		Util.billboard(part, k[1], { y = 2.6, w = 200, h = 30, color = Color3.fromRGB(255, 240, 180), maxDist = 60 })
		local pp = Util.prompt(part, "Fish it out!", k[1], { hold = 0.8, dist = 22 })
		local taken = false
		pp.Triggered:Connect(function(player)
			if taken or not cd(player) then
				return
			end
			taken = true
			part:Destroy()
			fished[player] = (fished[player] or 0) + 1
			if fished[player] % 4 == 0 then
				giveLoot(player, 3)
			else
				local id = Loot.roll(1, player)
				if Config.Items[id].rarity == "Common" or Config.Items[id].rarity == "Uncommon" then
					State.addItem(player, id, 1)
					State.notify(player, "Fished out: " .. Config.Items[id].emoji .. " " .. Config.Items[id].name .. " (every 4th catch is RARE!)", Color3.fromRGB(180, 235, 255))
				else
					giveLoot(player, 1)
				end
			end
		end)
		task.spawn(function()
			local dur = math.abs(z2 - z1) / 6
			local t0 = os.clock()
			while part.Parent and os.clock() - t0 < dur do
				part.CFrame = part.CFrame * CFrame.new(0, 0, 0) + Vector3.new(0, math.sin(os.clock() * 2 + part.Position.Z) * 0.01, -0.2)
				task.wait(1 / 30)
			end
			if part.Parent then
				part:Destroy()
			end
		end)
	end
	task.spawn(function()
		while true do
			spawnFloater()
			task.wait(2.5)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		fished[p] = nil
	end)
end

-- ===== Crowded market clutter (sacks, crates, scrap) =====
local function clutter(world)
	local folder = Instance.new("Folder")
	folder.Name = "Clutter"
	folder.Parent = world
	local cols = { Color3.fromRGB(190, 155, 100), Color3.fromRGB(160, 110, 60), Color3.fromRGB(230, 90, 70), Color3.fromRGB(80, 160, 210), Color3.fromRGB(240, 190, 60) }
	for _ = 1, 90 do
		local side = math.random() < 0.5 and -1 or 1
		local pos = Vector3.new(side * math.random(18, 40), 0, math.random(-195, -85))
		local s = Vector3.new(math.random(15, 35) / 10, math.random(10, 30) / 10, math.random(15, 35) / 10)
		Util.part({ Size = s, Color = cols[math.random(#cols)], Material = Enum.Material.Fabric, CFrame = CFrame.new(pos + Vector3.new(0, s.Y / 2, 0)) * CFrame.Angles(0, math.random() * 6, 0) }, folder)
	end
end

-- ===== River Raja: four-armed river fish-man boss =====
local BOSS_HP = 150
local bossModel, bossHp

local function buildRaja(cf)
	local skin = Color3.fromRGB(70, 185, 165)
	local scale = Color3.fromRGB(40, 140, 130)
	local m = Util.person(cf, { name = "RiverRaja", shirt = scale, pants = Color3.fromRGB(35, 110, 105), skin = skin })
	local function P(props)
		props.CFrame = cf * props.CFrame
		props.CanCollide = false
		return Util.part(props, m)
	end
	-- four arms: two pairs, one pair holding the trident
	for _, sx in { -1, 1 } do
		P({ Name = "Arm", Size = Vector3.new(0.7, 2, 0.7), Color = skin, CFrame = CFrame.new(sx * 1.4, 3.6, 0) })
		P({ Name = "Arm", Size = Vector3.new(0.7, 2, 0.7), Color = skin, CFrame = CFrame.new(sx * 1.5, 2, -0.2) * CFrame.Angles(0, 0, math.rad(sx * 20)) })
		P({ Size = Vector3.new(0.15, 1.1, 0.8), Color = scale, CFrame = CFrame.new(sx * 1.8, 3.6, 0.1) }) -- arm fins
		P({ Size = Vector3.new(0.15, 0.9, 0.8), Color = scale, CFrame = CFrame.new(sx * 1.95, 2, -0.1) })
		for g = 0, 2 do -- gills
			P({ Size = Vector3.new(0.08, 0.5, 0.3), Color = Color3.fromRGB(20, 80, 80), CFrame = CFrame.new(sx * 1.01, 3.6 - g * 0.35, -0.3) })
		end
		P({ Size = Vector3.new(0.2, 1.1, 1.2), Color = scale, CFrame = CFrame.new(sx * 0.85, 4.8, 0.2) * CFrame.Angles(0, 0, math.rad(sx * 25)) }) -- head fins
	end
	P({ Size = Vector3.new(0.2, 1.6, 1.4), Color = scale, CFrame = CFrame.new(0, 5.4, 0.3) }) -- crest fin
	-- seaweed hair
	for i = 1, 7 do
		local x = (i - 4) * 0.28
		P({ Size = Vector3.new(0.25, 2.2 + (i % 3) * 0.6, 0.25), Color = Color3.fromRGB(30 + i * 5, 120 + i * 6, 70), Material = Enum.Material.Grass, CFrame = CFrame.new(x, 4.1, 0.75) })
	end
	-- trident
	local tx = 2.2
	P({ Name = "TridentPole", Size = Vector3.new(0.3, 7, 0.3), Color = Color3.fromRGB(235, 200, 90), Material = Enum.Material.Metal, CFrame = CFrame.new(tx, 3.5, -0.8) })
	P({ Size = Vector3.new(1.4, 0.25, 0.25), Color = Color3.fromRGB(235, 200, 90), Material = Enum.Material.Metal, CFrame = CFrame.new(tx, 7, -0.8) })
	for _, dx in { -0.6, 0, 0.6 } do
		P({ Size = Vector3.new(0.22, 1.4, 0.22), Color = Color3.fromRGB(255, 225, 120), Material = Enum.Material.Metal, CFrame = CFrame.new(tx + dx, 7.7, -0.8) })
	end
	m:ScaleTo(2)
	return m
end

local function runBossEvent(Combat)
	R.Announce:FireAllClients("🌊 The Goods River is BUBBLING... RIVER RAJA rises in " .. Config.EVENT_COUNTDOWN .. " seconds!", "tier")
	task.wait(Config.EVENT_COUNTDOWN)
	local riverPos = Vector3.new(95, 0, -50)
	local boss = buildRaja(CFrame.new(riverPos))
	bossModel, bossHp = boss, BOSS_HP
	local _, label = Util.billboard(boss.Head, "RIVER RAJA", { y = 6, w = 380, h = 60, color = Color3.fromRGB(120, 255, 230), maxDist = 400, onTop = true })
	R.Announce:FireAllClients("🔱 RIVER RAJA has risen from the Goods River! Hit him with chappals (F) and spicy puri (G), follow him for tips, and grab his Golden Pearl!", "legendary")
	local lines = { "BLUB BLUB! Who touched my river?!", "Four arms, zero patience!", "I am the Raja of Goods!", "Nobody fishes in MY river without tipping!" }
	local follow, pos = {}, riverPos
	local t0 = os.clock()
	task.spawn(function()
		while boss.Parent and bossHp > 0 and os.clock() - t0 < Config.EVENT_WALK_SECONDS do
			local nxt = Vector3.new(math.random(-25, 25), 0, math.random(-140, 20))
			local d = (nxt - pos).Magnitude
			Util.tweenModel(boss, CFrame.lookAt(nxt, nxt + (nxt - pos)), d / 7).Completed:Wait()
			pos = nxt
			Util.say(boss, lines[math.random(#lines)], 3)
			task.wait(2)
		end
	end)
	local tick = 0
	while boss.Parent and bossHp > 0 and os.clock() - t0 < Config.EVENT_WALK_SECONDS do
		task.wait(1)
		tick += 1
		local left = math.max(0, math.floor(Config.EVENT_WALK_SECONDS - (os.clock() - t0)))
		label.Text = ("RIVER RAJA 🔱 HP %d%% · %d:%02d"):format(math.max(0, math.floor(bossHp / BOSS_HP * 100)), left // 60, left % 60)
		local bpos = boss:GetPivot().Position
		for _, p in Players:GetPlayers() do
			local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if hrp and (hrp.Position - bpos).Magnitude < 20 then
				follow[p] = (follow[p] or 0) + 1
				if follow[p] % 15 == 0 then
					State.pay(p, Config.EVENT_FOLLOW_TIP, "Raja tip!")
				end
				-- trident splash: harmless slapstick launch
				if tick % 20 == 0 then
					hrp.AssemblyLinearVelocity = Vector3.new(0, 70, 0) + (hrp.Position - bpos).Unit * 30
					Combat.stun(p, 1.5)
				end
			end
		end
		if tick % 20 == 0 then
			Util.say(boss, "TRIDENT SPLASH! 🌊", 2)
		end
	end
	local defeated = bossHp <= 0
	local dropPos = boss:GetPivot().Position
	R.Announce:FireAllClients(defeated and "🔱 RIVER RAJA IS DEFEATED! His GOLDEN PEARL dropped - FIGHT FOR IT!" or "🔱 River Raja gets bored and drops his GOLDEN PEARL! FIGHT FOR IT!", "legendary")
	local pearl = Util.part({ Name = "RajaPearl", Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3, 3), Color = Color3.fromRGB(255, 245, 220), Material = Enum.Material.Neon, CanCollide = false, CFrame = CFrame.new(dropPos + Vector3.new(0, 3, 0)) }, workspace)
	Util.billboard(pearl, "🦪 GOLDEN PEARL", { y = 3, w = 300, h = 44, color = Color3.fromRGB(255, 230, 120), maxDist = 400, onTop = true })
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 230, 150)
	light.Range = 40
	light.Brightness = 4
	light.Parent = pearl
	local claimed = false
	Util.prompt(pearl, "GRAB THE PEARL", "Hold to grab (3s)", { hold = 3, dist = 10 }).Triggered:Connect(function(player)
		if claimed then
			return
		end
		claimed = true
		pearl:Destroy()
		State.addItem(player, "raja_pearl", 1)
		R.LootReveal:FireClient(player, "raja_pearl")
		R.Announce:FireAllClients("🦪 " .. player.DisplayName .. " GRABBED THE GOLDEN PEARL! Everyone chase them!", "legendary")
	end)
	task.delay(120, function()
		if pearl.Parent then
			pearl:Destroy()
		end
	end)
	Util.say(boss, "Fine, take it! BLUB!", 3)
	task.wait(3)
	Util.tweenModel(boss, CFrame.new(riverPos), 6).Completed:Wait()
	boss:Destroy()
	bossModel = nil
end

function Extras.init(map, Combat)
	Combat.onBossHit = function(player, kind)
		if not bossModel or not bossModel.Parent or bossHp <= 0 then
			return
		end
		bossHp -= kind == "puri" and 12 or 8
		Util.say(bossModel, kind == "puri" and "TOO SPICY!! BLUB!" or "OW! My fins!", 2)
	end
	clutter(map.world)
	buildScrapyard(map.world)
	spawnPoopsie()
	buildRiver(map.world)
	for _ = 1, Config.COW_COUNT do
		spawnCow(false)
	end
	task.spawn(function()
		while true do
			task.wait(Config.GOLDEN_COW_INTERVAL)
			R.Announce:FireAllClients("✨🐄 A GOLDEN COW has wandered into town! Milk it for a RARE item!", "legendary")
			local cow = spawnCow(true)
			task.wait(Config.GOLDEN_COW_LIFETIME)
			if cow.Parent then
				cow:Destroy()
			end
		end
	end)
	task.spawn(function()
		task.wait(Config.EVENT_FIRST_DELAY)
		while true do
			runBossEvent(Combat)
			task.wait(Config.EVENT_INTERVAL)
		end
	end)
end

return Extras
