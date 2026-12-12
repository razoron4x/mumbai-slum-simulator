-- New places: Chowpatty beach (68), the leather and pottery artisan lanes (66) and the secret alleys with graffiti clues (69).
-- They sit on ground slabs outside the original map: the beach east of Kabadi Road, the artisan quarter south of the rail yard.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local WR = require(ReplicatedStorage.Shared.WorldRemotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local WLib = require(script.Parent.WLib)

local WZones = {}
local C = WLib.C
local cd = {}

WZones.beachGate = Vector3.new(356, 0, 124)
WZones.artisanGate = Vector3.new(78, 0, 412)
WZones.secretSpots = {} -- { id, pos }

local function building(parent, x, z, w, d, h, wall, roof, label)
	local b = WLib.box(parent, Vector3.new(w, h, d), CFrame.new(x, h / 2, z), wall, Enum.Material.Concrete, { Name = "Facade" })
	WLib.box(parent, Vector3.new(w + 1, 0.8, d + 1), CFrame.new(x, h + 0.4, z), roof, Enum.Material.Slate, { CanCollide = false })
	return b
end

local function awning(parent, x, y, z, w, color, faceSouth)
	WLib.box(parent, Vector3.new(w, 0.3, 4), CFrame.new(x, y, z + (faceSouth and 2 or -2)) * CFrame.Angles(math.rad(faceSouth and -14 or 14), 0, 0), color, Enum.Material.Fabric, { CanCollide = false })
end

-- ===== Chowpatty beach =====
local function buildBeach(folder)
	local SAND = C(226, 200, 150)
	local s = WLib.slab(folder, 340, 650, 20, 320, SAND, Enum.Material.Sand, -0.98)
	s.Name = "BeachSand"
	-- ramp down into the sea, sea bed, water, and an invisible wall far out
	local ramp = WLib.box(folder, Vector3.new(31, 1, 300), CFrame.new(655, -1.74, 170) * CFrame.Angles(0, 0, -math.atan(2.52 / 30)), SAND, Enum.Material.Sand, { Name = "BeachRamp" })
	_ = ramp
	WLib.box(folder, Vector3.new(330, 2, 400), CFrame.new(835, -3.5, 120), C(190, 170, 130), Enum.Material.Sand, { Name = "SeaBed" })
	local water = WLib.box(folder, Vector3.new(330, 2.6, 400), CFrame.new(835, -1.2, 120), C(40, 130, 170), Enum.Material.Glass, { CanCollide = false, CanQuery = false, Transparency = 0.45, Reflectance = 0.2, Name = "Sea" })
	WLib.box(folder, Vector3.new(2, 40, 400), CFrame.new(1000, 20, 120), C(0, 0, 0), Enum.Material.SmoothPlastic, { Transparency = 1, Name = "SeaWall" })
	WLib.box(folder, Vector3.new(330, 40, 2), CFrame.new(835, 20, -80), C(0, 0, 0), Enum.Material.SmoothPlastic, { Transparency = 1, Name = "SeaWall" })
	WLib.box(folder, Vector3.new(330, 40, 2), CFrame.new(835, 20, 320), C(0, 0, 0), Enum.Material.SmoothPlastic, { Transparency = 1, Name = "SeaWall" })
	-- gentle wave strip that rocks in and out (one tween)
	local foam = WLib.box(folder, Vector3.new(2, 0.1, 300), CFrame.new(648, 0.05, 170), C(255, 255, 255), Enum.Material.SmoothPlastic, { CanCollide = false, Transparency = 0.35, Name = "Foam" })
	game:GetService("TweenService"):Create(foam, TweenInfo.new(3.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { CFrame = foam.CFrame + Vector3.new(7, 0, 0), Transparency = 0.9 }):Play()
	_ = water

	-- promenade road + gate arch where Kabadi Road ends
	WLib.box(folder, Vector3.new(14, 0.2, 300), CFrame.new(356, 0.12, 170), C(88, 86, 88), Enum.Material.Asphalt, { Name = "Promenade" })
	local g = WZones.beachGate
	for _, dz in { -10, 10 } do
		WLib.box(folder, Vector3.new(2.4, 14, 2.4), CFrame.new(g.X, 7, g.Z + dz), C(70, 150, 190), Enum.Material.Concrete)
	end
	local arch = WLib.box(folder, Vector3.new(1.6, 4, 24), CFrame.new(g.X, 14.5, g.Z), C(250, 190, 60), Enum.Material.SmoothPlastic)
	WLib.sign(arch, "CHOWPATTY BEACH", Enum.NormalId.Left, C(40, 20, 10), C(250, 190, 60), 30)
	WLib.sign(arch, "CHOWPATTY BEACH", Enum.NormalId.Right, C(40, 20, 10), C(250, 190, 60), 30)

	-- umbrellas, loungers, sandcastles
	local COLS = { C(230, 60, 80), C(250, 190, 40), C(60, 150, 230), C(90, 190, 110), C(180, 90, 220), C(255, 140, 50) }
	for i = 1, 10 do
		local x, z = 400 + (i % 5) * 38 + math.random(-6, 6), 70 + math.floor(i / 5) * 70 + math.random(-10, 10) + (i % 2) * 40
		WLib.box(folder, Vector3.new(0.3, 8, 0.3), CFrame.new(x, 4, z), C(240, 240, 240), Enum.Material.Metal, { CanCollide = false })
		local top = WLib.cyl(folder, 0.5, 11, CFrame.new(x, 8.2, z), COLS[(i % #COLS) + 1], Enum.Material.Fabric, { CanCollide = false })
		top.Size = Vector3.new(0.5, 11, 11)
		WLib.box(folder, Vector3.new(5, 0.8, 2), CFrame.new(x + 4, 0.6, z + 1), C(250, 250, 250), Enum.Material.Fabric)
	end
	for i = 1, 3 do
		local x, z = 470 + i * 40, 250 + math.random(-20, 20)
		for k = 0, 2 do
			WLib.cyl(folder, 2, 9 - k * 2.6, CFrame.new(x, 1 + k * 2, z), C(220, 188, 130), Enum.Material.Sand)
		end
		WLib.box(folder, Vector3.new(0.2, 3, 0.2), CFrame.new(x, 8.5, z), C(120, 80, 50), Enum.Material.Wood, { CanCollide = false })
		WLib.box(folder, Vector3.new(1.6, 1, 0.1), CFrame.new(x + 0.9, 9.4, z), C(255, 100, 60), Enum.Material.Fabric, { CanCollide = false })
	end
	-- lifeguard tower
	local tx, tz = 560, 60
	for _, dx in { -2.6, 2.6 } do
		for _, dz in { -2.6, 2.6 } do
			WLib.box(folder, Vector3.new(0.5, 9, 0.5), CFrame.new(tx + dx, 4.5, tz + dz), C(240, 240, 240), Enum.Material.Wood)
		end
	end
	WLib.box(folder, Vector3.new(7, 0.5, 7), CFrame.new(tx, 9, tz), C(250, 90, 60), Enum.Material.WoodPlanks)
	WLib.box(folder, Vector3.new(8, 0.5, 8), CFrame.new(tx, 13, tz), C(250, 90, 60), Enum.Material.Fabric, { CanCollide = false })
	-- pier into the sea
	WLib.box(folder, Vector3.new(80, 0.8, 8), CFrame.new(690, 0.6, 200), C(130, 94, 60), Enum.Material.WoodPlanks, { Name = "Pier" })
	for x = 655, 725, 14 do
		for _, dz in { -3.5, 3.5 } do
			WLib.box(folder, Vector3.new(0.7, 5, 0.7), CFrame.new(x, -1.2, 200 + dz), C(90, 66, 44), Enum.Material.Wood)
		end
		WLib.box(folder, Vector3.new(0.8, 0.8, 0.8), CFrame.new(x, 3.6, 203.6), C(255, 220, 140), Enum.Material.Neon, { CanCollide = false })
	end
end

-- Bhel puri stall: buy bhel (Rs 20), serve it to beachgoers (Rs 35 each), plus a kulfi cart.
local function beachFood(folder)
	local spot = Vector3.new(384, 0, 150)
	local stall = Instance.new("Model")
	stall.Name = "BhelStall"
	stall.Parent = folder
	WLib.box(stall, Vector3.new(8, 3, 3.2), CFrame.new(spot + Vector3.new(0, 1.5, 0)), C(200, 80, 50), Enum.Material.WoodPlanks)
	WLib.box(stall, Vector3.new(9, 0.4, 5), CFrame.new(spot + Vector3.new(0, 6.4, 0.2)), C(250, 190, 40), Enum.Material.Fabric, { CanCollide = false })
	for _, dx in { -4, 4 } do
		WLib.box(stall, Vector3.new(0.4, 6.4, 0.4), CFrame.new(spot + Vector3.new(dx, 3.2, 1.8)), C(80, 56, 40), Enum.Material.Wood)
	end
	-- the pile of puffed rice, tomatoes and sev
	WLib.ball(stall, 2.6, CFrame.new(spot + Vector3.new(-2, 3.5, 0)), C(245, 225, 160), Enum.Material.SmoothPlastic, { CanCollide = false })
	WLib.ball(stall, 1.1, CFrame.new(spot + Vector3.new(0.5, 3.3, 0)), C(220, 50, 40), Enum.Material.SmoothPlastic, { CanCollide = false })
	WLib.ball(stall, 1.1, CFrame.new(spot + Vector3.new(2.2, 3.3, 0)), C(250, 190, 50), Enum.Material.SmoothPlastic, { CanCollide = false })
	local board = WLib.box(stall, Vector3.new(8, 2.2, 0.3), CFrame.new(spot + Vector3.new(0, 8.4, 1.8)), C(90, 40, 30), Enum.Material.SmoothPlastic)
	WLib.sign(board, "BHEL BHAI'S BHEL PURI", Enum.NormalId.Back, C(255, 230, 140), C(90, 40, 30), 26)
	WLib.sign(board, "BHEL BHAI'S BHEL PURI", Enum.NormalId.Front, C(255, 230, 140), C(90, 40, 30), 26)
	local vendor = WLib.npc(stall, CFrame.lookAt(spot + Vector3.new(0, 0, -2.4), spot + Vector3.new(30, 0, -2.4)), "Bhel Bhai", "vendor", {
		tag = "Bhel Bhai (bhel puri)",
		action = "Order Bhel Puri (Rs 20)",
		onTalk = function(player)
			if not State.spend(player, 20) then
				WLib.note(player, "Bhel puri is Rs 20!", C(255, 150, 120))
				return
			end
			WLib.give(player, "bhel_puri", 1)
			State.notify(player, "Now serve it to a beachgoer for Rs 35!", C(255, 230, 140))
		end,
	})
	WLib.voice(vendor, "vendor")
	-- kulfi cart
	local ks = spot + Vector3.new(0, 0, 40)
	WLib.box(stall, Vector3.new(5, 2.4, 3), CFrame.new(ks + Vector3.new(0, 1.2, 0)), C(250, 250, 250), Enum.Material.Metal)
	WLib.box(stall, Vector3.new(5.6, 0.3, 3.6), CFrame.new(ks + Vector3.new(0, 5, 0)), C(90, 170, 230), Enum.Material.Fabric, { CanCollide = false })
	local kn = WLib.npc(stall, CFrame.lookAt(ks + Vector3.new(0, 0, -2.4), ks + Vector3.new(30, 0, -2.4)), "Kulfi Kaka", "vendor", {
		tag = "Kulfi Kaka (kulfi)",
		action = "Buy Kulfi (Rs 30)",
		onTalk = function(player)
			if State.spend(player, 30) then
				WLib.give(player, "kulfi_stick", 1)
			else
				WLib.note(player, "Kulfi is Rs 30!", C(255, 150, 120))
			end
		end,
	})
	WLib.voice(kn, "vendor")
	-- beachgoers who want bhel
	local servedAt = {}
	for i = 1, 5 do
		local pos = Vector3.new(420 + i * 24, 0, 200 + (i % 3) * 28)
		local who = WLib.npc(folder, CFrame.lookAt(pos, pos + Vector3.new(30, 0, 0)), "Beachgoer", "citizen", {
			tag = "Beachgoer (hungry)",
			action = "Serve Bhel Puri",
			onTalk = function(player)
				if servedAt[i] and os.clock() - servedAt[i] < 20 then
					WLib.note(player, "They are still chewing. Wait a bit.", C(255, 210, 140))
					return
				end
				if not State.removeItem(player, "bhel_puri", 1) then
					WLib.note(player, "You need a Bhel Puri from Bhel Bhai first!", C(255, 190, 120))
					return
				end
				servedAt[i] = os.clock()
				State.pay(player, 35, "Bhel served!")
				State.addXp(player, 4)
				WR.Bubble:FireAllClients(pos, "Mmm, tangy! More sev!", "YUM")
			end,
		})
		_ = who
	end
	-- shells along the waterline
	for i = 1, 10 do
		local pos = Vector3.new(628 + math.random(-4, 4), 0.3, 40 + i * 27)
		local shell = WLib.ball(folder, 1.6, CFrame.new(pos), C(250, 210, 200), Enum.Material.SmoothPlastic, { CanCollide = false, Name = "Shell" })
		shell.Size = Vector3.new(1.6, 0.9, 1.3)
		local pp = Util.prompt(shell, "Pick Shell", "Pretty Shell", { hold = 0.2, dist = 8 })
		pp.Triggered:Connect(function(player)
			if shell.Transparency >= 1 then
				return
			end
			shell.Transparency = 1
			pp.Enabled = false
			WLib.give(player, "sea_shell", 1)
			task.delay(90, function()
				shell.Transparency = 0
				pp.Enabled = true
			end)
		end)
	end
end

-- ===== artisan quarter =====
local WALLS = { C(176, 130, 96), C(150, 140, 126), C(190, 150, 110), C(130, 110, 100), C(170, 120, 96), C(140, 150, 156) }
local ROOFS = { C(110, 72, 56), C(90, 90, 96), C(120, 64, 50) }
local LANE_X1, LANE_X2 = -300, 120

local function stitchStation(folder, x, z, faceSouth)
	local m = Instance.new("Model")
	m.Name = "StitchBench"
	m.Parent = folder
	local bench = WLib.box(m, Vector3.new(6, 2, 2.4), CFrame.new(x, 1, z), C(120, 80, 50), Enum.Material.WoodPlanks)
	WLib.box(m, Vector3.new(2, 0.5, 1.4), CFrame.new(x, 2.3, z), C(170, 110, 60), Enum.Material.Leather, { CanCollide = false })
	local cnt = 0
	local pp = Util.prompt(bench, "Stitch Leather", "Apprentice work", { hold = 1.4, dist = 8 })
	pp.Triggered:Connect(function(player)
		if not WLib.cooldown(cd, player, 5) then
			return
		end
		cnt += 1
		State.pay(player, 25, "Stitched!")
		State.addXp(player, 3)
		if cnt % 5 == 0 then
			WLib.give(player, "leather_wallet", 1, "master stitch")
		end
		WR.Bubble:FireAllClients(bench, ({ "Careful with the thread!", "Tight stitches, tight budget.", "Ustad says: wow." })[math.random(3)], "NICE")
	end)
	return m
end

local function potteryWheel(folder, x, z)
	local m = Instance.new("Model")
	m.Name = "PotteryWheel"
	m.Parent = folder
	local base = WLib.cyl(m, 1.4, 4, CFrame.new(x, 0.7, z), C(110, 80, 60), Enum.Material.Concrete)
	WLib.cyl(m, 0.3, 3.4, CFrame.new(x, 1.6, z), C(160, 110, 80), Enum.Material.Slate, { CanCollide = false })
	WLib.ball(m, 1.8, CFrame.new(x, 2.5, z), C(190, 112, 70), Enum.Material.SmoothPlastic, { CanCollide = false })
	local pp = Util.prompt(base, "Spin a Pot", "Potter's wheel", { hold = 1.6, dist = 8 })
	pp.Triggered:Connect(function(player)
		if not WLib.cooldown(cd, player, 6) then
			return
		end
		WLib.give(player, "clay_pot", 1, "hand-spun")
		State.addXp(player, 3)
		WR.Bubble:FireAllClients(base, "Round and round we go!", "POT")
	end)
	return m
end

local function kiln(folder, x, z)
	local m = Instance.new("Model")
	m.Name = "Kiln"
	m.Parent = folder
	local body = WLib.cyl(m, 6, 7, CFrame.new(x, 3, z), C(160, 80, 55), Enum.Material.Brick)
	WLib.ball(m, 7, CFrame.new(x, 6, z), C(160, 80, 55), Enum.Material.Brick)
	local mouth = WLib.box(m, Vector3.new(2.4, 2.4, 0.6), CFrame.new(x, 1.6, z + 3.4), C(255, 120, 30), Enum.Material.Neon, { CanCollide = false })
	_ = mouth
	Util.smoke(body, 4, 0.35, C(110, 100, 96))
	return m
end

local function buildArtisans(folder)
	WLib.slab(folder, -440, 780, 405, 700, C(142, 120, 94), Enum.Material.Mud, -1)
	WLib.box(folder, Vector3.new(LANE_X2 - LANE_X1 + 60, 0.2, 12), CFrame.new((LANE_X1 + LANE_X2) / 2, 0.1, 446), C(118, 106, 96), Enum.Material.Cobblestone, { Name = "LeatherLane" })
	WLib.box(folder, Vector3.new(LANE_X2 - LANE_X1 + 60, 0.2, 12), CFrame.new((LANE_X1 + LANE_X2) / 2, 0.1, 506), C(118, 106, 96), Enum.Material.Cobblestone, { Name = "PotteryLane" })
	-- entrance from the footbridge stairs
	WLib.box(folder, Vector3.new(10, 0.2, 40), CFrame.new(78, 0.1, 428), C(118, 106, 96), Enum.Material.Cobblestone, { Name = "LaneEntrance" })
	local gate = WLib.box(folder, Vector3.new(16, 3, 0.5), CFrame.new(78, 11, 410), C(110, 60, 40), Enum.Material.WoodPlanks, { Name = "ArtisanGate" })
	WLib.sign(gate, "ARTISAN LANES: LEATHER & POTTERY", Enum.NormalId.Back, C(255, 230, 170), C(110, 60, 40), 22)
	WLib.sign(gate, "ARTISAN LANES: LEATHER & POTTERY", Enum.NormalId.Front, C(255, 230, 170), C(110, 60, 40), 22)
	for _, dx in { -8, 8 } do
		WLib.box(folder, Vector3.new(0.8, 12, 0.8), CFrame.new(78 + dx, 6, 410), C(70, 50, 40), Enum.Material.Wood)
	end
	-- buildings: row A (north of leather lane, z 420..438), row B (z 452..498 deep), row C (z 514..534)
	local rng = Random.new(77)
	local secretGaps = { [4] = true, [9] = true, [13] = true } -- row B indices that are secret alleys
	local pitch = 26
	local idx = 0
	for x = LANE_X1, LANE_X2, pitch do
		idx += 1
		local w = pitch - 5
		local wall, roof = WALLS[rng:NextInteger(1, #WALLS)], ROOFS[rng:NextInteger(1, #ROOFS)]
		if math.abs(x - 78) > 14 then
			building(folder, x, 429, w, 18, rng:NextInteger(8, 13), wall, roof)
			awning(folder, x, 6, 438.5, w - 2, C(220, 90, 60), true)
			local sign = WLib.box(folder, Vector3.new(w - 6, 2.2, 0.3), CFrame.new(x, 8.8, 438.4), C(60, 40, 30), Enum.Material.WoodPlanks, { CanCollide = false })
			WLib.sign(sign, ({ "BAGS & BELTS", "CHAPPAL ADDA", "WALLET WALA", "SATCHELS", "LEATHER LOVE" })[rng:NextInteger(1, 5)], Enum.NormalId.Front, C(255, 230, 170), C(60, 40, 30), 22)
			-- hanging leather goods
			for k = 1, 3 do
				WLib.box(folder, Vector3.new(1.4, 2, 0.5), CFrame.new(x - 5 + k * 3.4, 3.6, 439.4), C(120 + k * 20, 78, 46), Enum.Material.Leather, { CanCollide = false })
			end
		end
		-- row B: leather side faces north, pottery side faces south
		if secretGaps[idx] then
			WZones.secretSpots[#WZones.secretSpots + 1] = { id = "alley" .. idx, pos = Vector3.new(x, 0, 478), gap = x }
		else
			building(folder, x, 476, w, 46, rng:NextInteger(9, 14), WALLS[rng:NextInteger(1, #WALLS)], ROOFS[rng:NextInteger(1, #ROOFS)])
			-- pots lined up on the pottery side
			for k = 1, 4 do
				WLib.ball(folder, 2, CFrame.new(x - 6 + k * 3.2, 1, 498.2), C(190, 100 + k * 10, 60), Enum.Material.SmoothPlastic, { CanCollide = false })
			end
			awning(folder, x, 6, 497.7, w - 2, C(60, 130, 160), false)
		end
		-- row C
		building(folder, x, 525, w, 20, rng:NextInteger(8, 12), WALLS[rng:NextInteger(1, #WALLS)], ROOFS[rng:NextInteger(1, #ROOFS)])
		for k = 1, 3 do
			WLib.cyl(folder, 2.6, 2.2, CFrame.new(x - 6 + k * 4, 1.3, 514.4), C(200, 112, 70), Enum.Material.SmoothPlastic, { CanCollide = false })
		end
	end
	-- workstations, kiln, artisans
	local leatherNames = { "Ustad Rafiq", "Stitching Salma" }
	local potNames = { "Kumhar Kaka", "Matka Mausi" }
	for i, x in { -230, -90 } do
		stitchStation(folder, x, 442, true)
		local n = WLib.npc(folder, CFrame.lookAt(Vector3.new(x + 4, 0, 442), Vector3.new(x - 10, 0, 442)), leatherNames[i], "vendor", {
			tag = leatherNames[i] .. " (leather)",
			activity = "sweep",
			onTalk = function(player)
				WR.Dialog:FireClient(player, leatherNames[i], { "Leather from Dharavi-style lanes goes to bags all over the world, bhaiya.", "Try the stitching bench. Every fifth stitch is a free wallet. Do not tell my accountant." })
			end,
		})
		WLib.voice(n, "vendor")
	end
	for i, x in { -170, 10 } do
		potteryWheel(folder, x, 508)
		kiln(folder, x + 12, 508)
		local n = WLib.npc(folder, CFrame.lookAt(Vector3.new(x - 5, 0, 508), Vector3.new(x + 10, 0, 508)), potNames[i], "vendor", {
			tag = potNames[i] .. " (pottery)",
			onTalk = function(player)
				WR.Dialog:FireClient(player, potNames[i], { "Clay from the earth, fire from the kiln, rupees from you. That is the circle of pottery.", "Spin a pot on the wheel. Pappu the Trader pays well for good pots." })
			end,
		})
		WLib.voice(n, "vendor")
	end
end

-- ===== secret alleys with graffiti clues (69) =====
local CLUES = {
	"PSST. The chai is cold where the pots sleep.  >>>",
	"3rd gap from the gate. No sign. No fear.  >>>",
	"I hid my lunch AND my loot in the narrow one.",
	"If you can read this, you are standing too far from the wall.",
	"Pigeons know. Pigeons always know.  ^ ^ ^",
}

local function graffitiWall(folder, pos, text, face)
	local wall = WLib.box(folder, Vector3.new(10, 6, 0.6), CFrame.new(pos + Vector3.new(0, 3, 0)) * CFrame.Angles(0, face or 0, 0), C(150, 140, 130), Enum.Material.Concrete, { Name = "GraffitiWall" })
	for _, f in { Enum.NormalId.Front, Enum.NormalId.Back } do
		WLib.sign(wall, text, f, C(255, 90, 160), false, 26)
	end
	return wall
end

local function buildSecrets(folder)
	local found = {}
	local list = WZones.secretSpots
	for i, s in list do
		-- the dead-end alley is open at the lane side; paint an arrow on the lane-side wall edge
		local clue = CLUES[(i - 1) % #CLUES + 1]
		local wall = WLib.box(folder, Vector3.new(4, 7, 0.4), CFrame.new(s.gap, 3.5, 454.3), C(160, 150, 138), Enum.Material.Concrete, { CanCollide = false, Name = "AlleyMouth" })
		WLib.sign(wall, "^", Enum.NormalId.Front, C(255, 90, 160), false, 30)
		WLib.box(folder, Vector3.new(7, 11, 1), CFrame.new(s.gap, 5.5, 499.5), C(150, 140, 126), Enum.Material.Concrete, { Name = "AlleyDeadEnd" })
		-- the stash crate at the far end
		local crate = WLib.box(folder, Vector3.new(3, 2.4, 2.4), CFrame.new(s.gap, 1.2, 496), C(130, 94, 60), Enum.Material.WoodPlanks, { Name = "StashCrate" })
		WLib.box(folder, Vector3.new(3.2, 0.4, 2.6), CFrame.new(s.gap, 2.6, 496), C(60, 200, 160), Enum.Material.Neon, { CanCollide = false })
		local pp = Util.prompt(crate, "Open Stash", "Graffiti Stash", { hold = 0.5, dist = 8 })
		pp.Triggered:Connect(function(player)
			local w = WLib.data(player)
			if not w then
				return
			end
			if w.secrets[s.id] then
				WLib.note(player, "You already looted this stash. Find the others!", C(255, 210, 140))
				return
			end
			w.secrets[s.id] = true
			WLib.give(player, "graffiti_stash", 1, "secret alley")
			State.pay(player, math.random(120, 320), "Secret found!")
			local n = 0
			for _ in w.secrets do
				n += 1
			end
			WLib.note(player, ("Secret alleys found: %d of %d"):format(n, #list), C(255, 150, 210))
			if n >= #list then
				State.pay(player, 1500, "STREET DETECTIVE!")
				WLib.give(player, "bazaar_ticket", 3, "detective bonus")
				WR.Toast:FireAllClients(player.DisplayName .. " found ALL the secret alleys! Street Detective!", "yellow")
			end
			WLib.pushBook(player)
		end)
		graffitiWall(folder, Vector3.new(s.gap - 8, 0, 452.2), clue, 0) -- tags next to the alley mouth
		_ = found
	end
end

-- Graffiti hint walls in the first map too (plaza edge + bazaar entrance), when there is free room
local function mapHints(folder)
	local spots = { { Vector3.new(-36, 0, 66), 0 }, { Vector3.new(30, 0, 66), 0 }, { Vector3.new(24, 0, -66), math.pi } }
	local texts = { "SOUTH of the tracks, potters keep secrets.", "Look for the pink arrow. Narrow is where the money hides.", "Chowk Junction -> bridge -> Artisan Lanes. Trust me." }
	local n = 0
	for i, s in spots do
		if WLib.free(s[1] + Vector3.new(0, 3, 0), Vector3.new(11, 7, 2)) then
			n += 1
			graffitiWall(folder, s[1], texts[i], s[2])
		end
	end
	return n
end

function WZones.init()
	local folder = WLib.folder("NewZones")
	local ok, err = pcall(buildBeach, folder)
	if not ok then
		warn("[WZones] beach: " .. tostring(err))
	end
	ok, err = pcall(beachFood, folder)
	if not ok then
		warn("[WZones] beach food: " .. tostring(err))
	end
	ok, err = pcall(buildArtisans, folder)
	if not ok then
		warn("[WZones] artisans: " .. tostring(err))
	end
	ok, err = pcall(buildSecrets, folder)
	if not ok then
		warn("[WZones] secrets: " .. tostring(err))
	end
	pcall(mapHints, folder)
	_ = Config
end

return WZones
