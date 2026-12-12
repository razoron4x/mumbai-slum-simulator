-- Builds the whole Chai Chowk + Bazaar Lane map out of simple parts.
local Lighting = game:GetService("Lighting")
local Util = require(script.Parent.Util)

local Map = {}

Map.SLOT_COUNT = 8
Map.RING_RADIUS = 50
Map.TRADER_POS = Vector3.new(0, 0, -150)
Map.BAG_COOLDOWNS = {}

local function bunting(folder, a, b)
	local colors = {
		Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 190, 40), Color3.fromRGB(80, 200, 120),
		Color3.fromRGB(80, 160, 255), Color3.fromRGB(230, 100, 220),
	}
	local steps = 14
	for i = 0, steps do
		local t = i / steps
		local pos = a:Lerp(b, t) - Vector3.new(0, math.sin(t * math.pi) * 2, 0)
		Util.part({ Size = Vector3.new(1.2, 1.6, 0.2), Color = colors[(i % #colors) + 1], CanCollide = false, CFrame = CFrame.new(pos) }, folder)
	end
end

local function makeBag(folder, pos)
	local m = Instance.new("Model")
	m.Name = "GarbageBag"
	local black = Color3.fromRGB(24, 24, 27)
	local yaw = CFrame.Angles(0, math.random() * 6, 0)
	local sack = Util.part({ Name = "Sack", Shape = Enum.PartType.Ball, Size = Vector3.new(3.8, 3.4, 3.6), Color = black, Material = Enum.Material.SmoothPlastic, Reflectance = 0.08, variant = "GarbageBag", CFrame = CFrame.new(pos + Vector3.new(0, 1.6, 0)) * yaw }, m)
	Util.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(2.4, 2.2, 2.2), Color = Color3.fromRGB(34, 32, 30), Material = Enum.Material.SmoothPlastic, Reflectance = 0.06, CanCollide = false, CFrame = sack.CFrame * CFrame.new(1.1, -0.5, 0.6) }, m)
	Util.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.1, 1.1, 1.1), Color = black, Material = Enum.Material.SmoothPlastic, CanCollide = false, CFrame = sack.CFrame * CFrame.new(0, 1.85, 0) }, m) -- knotted top
	Util.part({ Size = Vector3.new(0.12, 0.9, 0.12), Color = black, CanCollide = false, CFrame = sack.CFrame * CFrame.new(0.35, 2.4, 0) * CFrame.Angles(0, 0, 0.5) }, m)
	Util.billboard(sack, "GARBAGE BAG", { y = 2.6, w = 140, h = 30, color = Color3.fromRGB(255, 235, 150), maxDist = 14 })
	Util.prompt(sack, "Open Bag", "Garbage Bag (free!)", { hold = 0.4, dist = 8, pickup = true })
	m.PrimaryPart = sack
	m.Parent = folder
	return m
end

function Map.build()
	local world = Instance.new("Folder")
	world.Name = "World"
	world.Parent = workspace

	-- remove template leftovers
	for _, n in { "Baseplate", "SpawnLocation" } do
		local old = workspace:FindFirstChild(n)
		if old then
			old:Destroy()
		end
	end

	-- warm evening light
	Lighting.ClockTime = 17.3
	Lighting.Ambient = Color3.fromRGB(140, 110, 90)
	Lighting.OutdoorAmbient = Color3.fromRGB(170, 130, 100)
	Lighting.Brightness = 2.5
	Lighting.FogColor = Color3.fromRGB(255, 200, 150)
	Lighting.FogEnd = 1200

	-- ground + roads
	Util.part({ Name = "Ground", Size = Vector3.new(760, 2, 760), Color = Color3.fromRGB(150, 128, 98), Material = Enum.Material.Mud, CFrame = CFrame.new(0, -1, -60) }, world)
	Util.part({ Name = "ChowkPlaza", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 120, 120), Color = Color3.fromRGB(235, 140, 70), Material = Enum.Material.Cobblestone, CFrame = CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.rad(90)) }, world)
	Util.part({ Name = "BazaarRoad", Size = Vector3.new(36, 0.34, 140), Color = Color3.fromRGB(80, 78, 78), Material = Enum.Material.Asphalt, CFrame = CFrame.new(0, 0.17, -120) }, world)

	-- fallback spawn in the plaza
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = Vector3.new(0, 0.5, 8)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = world

	-- Safe zone over the whole spawn plaza: tagged "SafeZone" so combat can refuse PvP inside it
	local safe = Util.part({ Name = "SpawnSafeZone", Shape = Enum.PartType.Cylinder, Size = Vector3.new(80, 130, 130), Transparency = 1, CanCollide = false, CanTouch = false, CastShadow = false, CFrame = CFrame.new(0, 30, 0) * CFrame.Angles(0, 0, math.rad(90)) }, world)
	safe:SetAttribute("SafeZone", true)
	game:GetService("CollectionService"):AddTag(safe, "SafeZone")

	-- Chai Chowk landmark: giant vada pav statue in the middle
	local statue = Instance.new("Model")
	statue.Name = "GiantVadaPav"
	Util.part({ Size = Vector3.new(10, 3, 10), Color = Color3.fromRGB(170, 160, 150), Material = Enum.Material.Concrete, CFrame = CFrame.new(0, 1.5, 0) }, statue)
	Util.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(11, 7, 11), Color = Color3.fromRGB(235, 185, 110), CFrame = CFrame.new(0, 7, 0) }, statue)
	Util.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(7, 4, 7), Color = Color3.fromRGB(220, 150, 40), CFrame = CFrame.new(0, 7.2, 0) }, statue)
	Util.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(11, 5, 11), Color = Color3.fromRGB(235, 185, 110), CFrame = CFrame.new(0, 10.5, 0) }, statue)
	Util.part({ Size = Vector3.new(0.8, 5, 0.8), Color = Color3.fromRGB(60, 170, 60), CFrame = CFrame.new(3, 13, 0) * CFrame.Angles(0, 0, math.rad(-25)) }, statue)
	statue.Parent = world
	Util.billboard(statue:FindFirstChildWhichIsA("BasePart"), "THE GIANT VADA PAV", { y = 14, w = 300, h = 48, color = Color3.fromRGB(255, 220, 120), maxDist = 140 })

	-- Welcome gate shaped like a rickshaw (yellow + black), on the way to Bazaar Lane
	for _, x in { -14, 14 } do
		Util.part({ Size = Vector3.new(3, 16, 3), Color = Color3.fromRGB(20, 20, 20), CFrame = CFrame.new(x, 8, -62) }, world)
	end
	local arch = Util.part({ Name = "RickshawGate", Size = Vector3.new(34, 6, 4), Color = Color3.fromRGB(255, 205, 40), CFrame = CFrame.new(0, 16, -62) }, world)
	Util.part({ Size = Vector3.new(36, 1.5, 6), Color = Color3.fromRGB(20, 20, 20), CFrame = CFrame.new(0, 19.5, -62) }, world)
	Util.billboard(arch, "🛺 BAZAAR LANE ➜", { y = 0, w = 420, h = 70, color = Color3.fromRGB(20, 20, 20), maxDist = 220 })
	for _, x in { -9, 9 } do
		Util.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 4, 4), Color = Color3.fromRGB(20, 20, 20), CFrame = CFrame.new(x, 14, -62) * CFrame.Angles(0, math.rad(90), 0) }, world)
	end

	-- Title banner above the plaza
	local banner = Util.part({ Size = Vector3.new(40, 8, 1), Color = Color3.fromRGB(255, 90, 60), Material = Enum.Material.Neon, CFrame = CFrame.new(0, 26, 24) }, world)
	Util.billboard(banner, "WELCOME TO CHAI CHOWK!", { y = 0, w = 600, h = 100, color = Color3.new(1, 1, 1), maxDist = 400 })

	-- Plot slots in a ring around the plaza
	local slotCFrames, slotSpawns = {}, {}
	for i = 1, Map.SLOT_COUNT do
		local ang = (i - 1) / Map.SLOT_COUNT * math.pi * 2
		local pos = Vector3.new(math.cos(ang) * Map.RING_RADIUS, 0, math.sin(ang) * Map.RING_RADIUS)
		local cf = CFrame.lookAt(pos, Vector3.new(0, 0, 0))
		slotCFrames[i] = cf
		local pad = Instance.new("SpawnLocation")
		pad.Name = "PlotSpawn" .. i
		pad.Anchored = true
		pad.Size = Vector3.new(6, 1, 6)
		pad.CFrame = cf * CFrame.new(9, 0.5, -8)
		pad.Transparency = 1
		pad.CanCollide = false
		pad.Neutral = true
		pad.Enabled = true -- players only use it through Player.RespawnLocation
		pad.Duration = 3
		pad.Parent = world
		slotSpawns[i] = pad
	end

	-- Bazaar Lane: bunting, stalls, scrap
	local deco = Instance.new("Folder")
	deco.Name = "Decor"
	deco.Parent = world
	for z = -100, -190, -18 do
		bunting(deco, Vector3.new(-22, 14, z), Vector3.new(22, 14, z))
	end
	local stallColors = { Color3.fromRGB(255, 120, 60), Color3.fromRGB(80, 170, 255), Color3.fromRGB(120, 210, 120), Color3.fromRGB(240, 100, 180) }
	for i, z in { -95, -120, -145, -170 } do
		for _, side in { -1, 1 } do
			local x = side * 28
			Util.part({ Size = Vector3.new(7, 4, 7), Color = Color3.fromRGB(150, 100, 60), Material = Enum.Material.Wood, CFrame = CFrame.new(x, 2, z) }, deco)
			Util.part({ Size = Vector3.new(9, 0.5, 9), Color = stallColors[(i + (side > 0 and 1 or 0) - 1) % #stallColors + 1], CFrame = CFrame.new(x, 8, z) * CFrame.Angles(0, 0, math.rad(side * 6)) }, deco)
			for _, dx in { -3.5, 3.5 } do
				Util.part({ Size = Vector3.new(0.5, 8, 0.5), Color = Color3.fromRGB(90, 60, 40), CFrame = CFrame.new(x + dx, 4, z + 3.5) }, deco)
			end
		end
	end

	-- Scrap Row: garbage bags scattered at the end of the lane
	local bagFolder = Instance.new("Folder")
	bagFolder.Name = "GarbageBags"
	bagFolder.Parent = world
	local bagSpots = {
		Vector3.new(-12, 0, -110), Vector3.new(12, 0, -118), Vector3.new(-10, 0, -132),
		Vector3.new(11, 0, -140), Vector3.new(-12, 0, -168), Vector3.new(12, 0, -176),
	}
	local bags = {}
	for _, pos in bagSpots do
		table.insert(bags, makeBag(bagFolder, pos))
	end

	-- Pappu the Trader
	local traderCF = CFrame.lookAt(Map.TRADER_POS + Vector3.new(0, 0, 0), Map.TRADER_POS + Vector3.new(0, 0, 10))
	Util.part({ Name = "TraderStall", Size = Vector3.new(14, 4, 5), Color = Color3.fromRGB(160, 90, 50), Material = Enum.Material.Wood, CFrame = traderCF * CFrame.new(0, 2, 5) }, world)
	Util.part({ Size = Vector3.new(16, 0.6, 7), Color = Color3.fromRGB(255, 200, 40), CFrame = traderCF * CFrame.new(0, 11, 4) }, world)
	for _, dx in { -7, 7 } do
		Util.part({ Size = Vector3.new(0.6, 11, 0.6), Color = Color3.fromRGB(90, 60, 40), CFrame = traderCF * CFrame.new(dx, 5.5, 7) }, world)
	end
	local trader = Util.person(traderCF, { name = "Trader", shirt = Color3.fromRGB(255, 255, 255), pants = Color3.fromRGB(120, 60, 30), hat = Color3.fromRGB(230, 40, 60), mustache = true })
	trader.Parent = world
	local torso = trader:FindFirstChild("HumanoidRootPart")
	Util.billboard(trader.Head, "PAPPU THE TRADER", { y = 3.2, w = 260, h = 40, color = Color3.fromRGB(255, 230, 120) })
	Util.billboard(trader.Head, "Haggle & sell everything!", { y = 1.5, w = 260, h = 24, color = Color3.new(1, 1, 1) })
	local sellPrompt = Util.prompt(torso, "Haggle & Sell All", "Pappu the Trader", { hold = 0.3, dist = 12 })

	return {
		world = world,
		slotCFrames = slotCFrames,
		slotSpawns = slotSpawns,
		bags = bags,
		trader = trader,
		sellPrompt = sellPrompt,
	}
end

return Map
