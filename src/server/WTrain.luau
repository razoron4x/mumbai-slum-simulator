-- The Mumbai local line (picks 5 + 65): a railway yard south of the map with three stations, two local trains you can
-- hop onto, chai selling on the moving train, ticket-checker (TC) dodging, and express trains that shove you off the
-- tracks (funny, never lethal). Trains are physics assemblies driven by a LinearVelocity so riders get carried.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.Config)
local WR = require(ReplicatedStorage.Shared.WorldRemotes)
local WorldCfg = require(ReplicatedStorage.Shared.WorldCfg)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local WLib = require(script.Parent.WLib)

local WTrain = {}
local C = WLib.C

local TRACK_Z = { A = 352, B = 368 } -- A runs east, B runs west
local FLOOR_TOP = 1.2
local CAR_LEN, CARS = 16, 3
local TRAIN_HALF = (CAR_LEN * CARS + 2) / 2
local STATIONS = {
	colony = { name = "Colony Halt", x = -330 },
	junction = { name = "Chowk Junction", x = 50 },
	beach = { name = "Chowpatty Road", x = 530 },
}
local LINE_W, LINE_E = -420, 760
WTrain.stations = STATIONS
WTrain.trackZ = TRACK_Z
WTrain.trains = {}

local kettle = {} -- [Player] = cups left
local ticketUntil = {} -- [Player] = os.clock() expiry
local combo = {} -- [Player] = { n, t }
local riding = {} -- [Player] = train model or nil
local lastFine = {}
local lastClose = {}

local function toast(player, text, kind)
	WR.Toast:FireClient(player, text, kind or "yellow")
end

-- ===== yard =====
local function buildYard(folder)
	WLib.slab(folder, LINE_W - 20, LINE_E + 20, 320, 405, C(128, 112, 92), Enum.Material.Pebble)
	for name, z in TRACK_Z do
		-- ballast bed, two rails, sleepers
		WLib.box(folder, Vector3.new(LINE_E - LINE_W + 40, 0.3, 7), CFrame.new((LINE_W + LINE_E) / 2, 0.15, z), C(92, 88, 84), Enum.Material.Pebble, { CanCollide = true, Name = "Ballast" .. name })
		for _, dz in { -1.6, 1.6 } do
			WLib.box(folder, Vector3.new(LINE_E - LINE_W + 40, 0.28, 0.35), CFrame.new((LINE_W + LINE_E) / 2, 0.42, z + dz), C(150, 150, 156), Enum.Material.Metal, { Name = "Rail" })
		end
		for x = LINE_W, LINE_E, 9 do
			WLib.box(folder, Vector3.new(0.9, 0.18, 6), CFrame.new(x, 0.34, z), C(70, 54, 40), Enum.Material.Wood, { CanCollide = false, CastShadow = false })
		end
	end
	-- gravel strip between the tracks
	WLib.box(folder, Vector3.new(LINE_E - LINE_W + 40, 0.3, 11), CFrame.new((LINE_W + LINE_E) / 2, 0.15, 360), C(110, 104, 96), Enum.Material.Pebble, { Name = "TrackGap" })
	-- buffer stops at both ends
	for _, z in TRACK_Z do
		for _, x in { LINE_W - 10, LINE_E + 10 } do
			WLib.box(folder, Vector3.new(2, 3, 6), CFrame.new(x, 1.5, z), C(200, 60, 40), Enum.Material.Metal)
		end
	end
end

local function lampPost(folder, x, z)
	WLib.box(folder, Vector3.new(0.5, 10, 0.5), CFrame.new(x, 5, z), C(50, 50, 56), Enum.Material.Metal)
	WLib.box(folder, Vector3.new(1.6, 0.6, 1.6), CFrame.new(x, 10.2, z), C(255, 230, 150), Enum.Material.Neon, { CanCollide = false, Name = "NightLamp" })
end

local function buildPlatform(folder, st, northSide)
	local z1, z2 = northSide and 336 or 374, northSide and 346 or 384
	local zc = (z1 + z2) / 2
	local x1, x2 = st.x - 70, st.x + 70
	local deck = WLib.box(folder, Vector3.new(x2 - x1, FLOOR_TOP, z2 - z1), CFrame.new(st.x, FLOOR_TOP / 2, zc), C(176, 168, 150), Enum.Material.Concrete, { Name = "PlatformDeck" })
	-- yellow safety line at the track edge
	local edgeZ = northSide and z2 - 0.9 or z1 + 0.9
	WLib.box(folder, Vector3.new(x2 - x1, 0.06, 0.7), CFrame.new(st.x, FLOOR_TOP + 0.03, edgeZ), C(250, 210, 40), Enum.Material.SmoothPlastic, { CanCollide = false })
	-- steps at both ends, and low back-edge steps so you can walk up anywhere
	local backZ = northSide and z1 - 0.9 or z2 + 0.9
	WLib.box(folder, Vector3.new(x2 - x1, 0.6, 1.8), CFrame.new(st.x, 0.3, backZ), C(150, 144, 130), Enum.Material.Concrete)
	-- roof canopy over the middle
	local roofZ = northSide and zc - 1 or zc + 1
	WLib.box(folder, Vector3.new(60, 0.5, 9), CFrame.new(st.x, 11.5, roofZ), C(176, 66, 52), Enum.Material.Metal, { Name = "Canopy" })
	for dx = -26, 26, 26 do
		WLib.box(folder, Vector3.new(0.6, 10.3, 0.6), CFrame.new(st.x + dx, 6.15, northSide and z1 + 1.5 or z2 - 1.5), C(60, 60, 66), Enum.Material.Metal)
	end
	-- station name board (both sides)
	local board = WLib.box(folder, Vector3.new(26, 3, 0.4), CFrame.new(st.x, 9.6, northSide and z1 + 1.2 or z2 - 1.2), C(30, 60, 120), Enum.Material.SmoothPlastic, { Name = "StationBoard" })
	WLib.sign(board, st.name:upper(), Enum.NormalId.Front, C(255, 255, 255), C(30, 60, 120), 24)
	WLib.sign(board, st.name:upper(), Enum.NormalId.Back, C(255, 255, 255), C(30, 60, 120), 24)
	for dx = -60, 60, 30 do
		lampPost(folder, st.x + dx, northSide and z1 + 1 or z2 - 1)
	end
	-- benches
	for dx = -40, 40, 40 do
		local bz = northSide and z1 + 3 or z2 - 3
		WLib.box(folder, Vector3.new(7, 0.5, 1.6), CFrame.new(st.x + dx, FLOOR_TOP + 1.2, bz), C(120, 82, 50), Enum.Material.Wood)
		WLib.box(folder, Vector3.new(0.5, 1.2, 1.2), CFrame.new(st.x + dx - 3, FLOOR_TOP + 0.6, bz), C(60, 60, 66), Enum.Material.Metal)
		WLib.box(folder, Vector3.new(0.5, 1.2, 1.2), CFrame.new(st.x + dx + 3, FLOOR_TOP + 0.6, bz), C(60, 60, 66), Enum.Material.Metal)
	end
	return zc
end

local function ticketBooth(folder, st, z)
	local m = Instance.new("Model")
	m.Name = "TicketMachine"
	m.Parent = folder
	local body = WLib.box(m, Vector3.new(2.6, 5, 2), CFrame.new(st.x + 22, FLOOR_TOP + 2.5, z), C(220, 80, 50), Enum.Material.Metal)
	WLib.box(m, Vector3.new(2, 1.4, 0.2), CFrame.new(st.x + 22, FLOOR_TOP + 3.4, z + (z < 360 and 1.05 or -1.05)), C(40, 220, 140), Enum.Material.Neon, { CanCollide = false })
	Util.billboard(body, "TICKETS Rs 15", { y = 4, w = 220, h = 34, color = C(255, 240, 150), maxDist = 40 })
	local pp = Util.prompt(body, "Buy Ticket (Rs 15)", "Ticket Machine", { hold = 0.2, dist = 10 })
	pp.Triggered:Connect(function(player)
		if (ticketUntil[player] or 0) > os.clock() + 60 then
			toast(player, "You already have a ticket!", "green")
			return
		end
		if not State.spend(player, 15) then
			toast(player, "Need Rs 15 for a ticket!", "red")
			return
		end
		ticketUntil[player] = os.clock() + 600
		toast(player, "Ticket bought. Valid for 10 minutes. TC cannot touch you.", "green")
	end)
end

local function kettleVendor(folder, st, z)
	local npc = WLib.npc(folder, CFrame.lookAt(Vector3.new(st.x - 18, FLOOR_TOP, z), Vector3.new(st.x - 18, FLOOR_TOP, 360)), "Kettle Kaka", "vendor", {
		tag = "Kettle Kaka (chai kettles)",
		action = "Buy Chai Kettle",
		hold = 0.2,
		onTalk = function(player)
			if (kettle[player] or 0) >= 10 then
				toast(player, "Your kettle is already full. Go sell on the train!", "yellow")
				return
			end
			if not State.spend(player, 60) then
				toast(player, "A full kettle costs Rs 60. Come back with more!", "red")
				return
			end
			kettle[player] = 10
			WR.Train:FireClient(player, "kettle", 10)
			toast(player, "10 cups ready! Hop on a train and shout: Chai, chai, garam chai!", "green")
		end,
	})
	WLib.voice(npc, "vendor")
	WLib.box(folder, Vector3.new(3, 1.6, 2), CFrame.new(st.x - 18, FLOOR_TOP + 0.8, z + (z < 360 and -2.4 or 2.4)), C(180, 140, 70), Enum.Material.WoodPlanks)
end

-- ===== footbridge (safe way to cross the yard) =====
local function footbridge(folder, x)
	local top = 13
	WLib.box(folder, Vector3.new(8, 0.8, 54), CFrame.new(x, top, 360), C(120, 126, 134), Enum.Material.Metal, { Name = "BridgeDeck" })
	for _, s in { -1, 1 } do
		WLib.box(folder, Vector3.new(0.4, 3, 54), CFrame.new(x + s * 3.8, top + 1.8, 360), C(80, 88, 100), Enum.Material.Metal, { CanCollide = true })
		for _, z in { 340, 380 } do
			WLib.box(folder, Vector3.new(1, top, 1), CFrame.new(x + s * 3.4, top / 2, z), C(70, 74, 82), Enum.Material.Metal)
		end
	end
	WLib.box(folder, Vector3.new(8, 0.5, 54), CFrame.new(x, top + 4.6, 360), C(176, 66, 52), Enum.Material.Metal, { CanCollide = false })
	-- stairs: 11 solid steps up each end (rise ~1.18 each)
	local steps = 11
	for j = 1, steps do
		local h = j * top / steps
		local len = 1.7
		WLib.box(folder, Vector3.new(8, h, len), CFrame.new(x, h / 2, 320 + (j - 1) * len), C(150, 146, 140), Enum.Material.Concrete, { Name = "Step" })
		WLib.box(folder, Vector3.new(8, h, len), CFrame.new(x, h / 2, 405 - (j - 1) * len), C(150, 146, 140), Enum.Material.Concrete, { Name = "Step" })
	end
end

-- ===== train =====
local function weld(root, part, offset)
	local w = Instance.new("Weld")
	w.Part0 = root
	w.Part1 = part
	w.C0 = offset
	w.Parent = part
	return w
end

local function carPart(model, root, cf, size, color, material, props, offset)
	local p = Instance.new("Part")
	p.Anchored = false
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Massless = true
	for k, v in props or {} do
		p[k] = v
	end
	p.CFrame = cf * offset
	p.Parent = model
	if root then
		weld(root, p, CFrame.new(0, -(FLOOR_TOP - 0.25), 0) * offset) -- offsets are given relative to the train frame at ground level
	end
	return p
end

local PASSENGER_SHIRTS = { C(70, 130, 220), C(220, 70, 110), C(90, 190, 120), C(240, 190, 60), C(150, 90, 210), C(240, 120, 50) }

local function passenger(t, model, root, cf, offset, facing)
	local shirt = PASSENGER_SHIRTS[math.random(#PASSENGER_SHIRTS)]
	local skin = C(math.random(150, 215), math.random(105, 160), math.random(70, 120))
	local p = { }
	local o = offset * CFrame.Angles(0, facing, 0)
	p.torso = carPart(model, root, cf, Vector3.new(1.6, 1.8, 1), shirt, Enum.Material.Fabric, { CanCollide = false, Name = "Rider" }, o * CFrame.new(0, 0.9, 0))
	p.head = carPart(model, root, cf, Vector3.new(1.2, 1.2, 1.2), skin, Enum.Material.SmoothPlastic, { CanCollide = false, Shape = Enum.PartType.Ball }, o * CFrame.new(0, 2.3, 0))
	carPart(model, root, cf, Vector3.new(1.6, 0.8, 1.6), C(50, 50, 80), Enum.Material.Fabric, { CanCollide = false }, o * CFrame.new(0, 0.2, -0.5))
	if math.random() < 0.5 then
		carPart(model, root, cf, Vector3.new(1.3, 0.35, 1.3), C(245, 245, 245), Enum.Material.Fabric, { CanCollide = false }, o * CFrame.new(0, 2.95, 0))
	end
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Sell Chai"
	pp.ObjectText = "Passenger"
	pp.HoldDuration = 0.15
	pp.MaxActivationDistance = 9
	pp.RequiresLineOfSight = false
	pp.Parent = p.torso
	p.prompt = pp
	p.model = model
	pp.Triggered:Connect(function(player)
		WTrain.sellChai(player, t, p)
	end)
	return p
end

local function buildTrain(name, dirX, trackZ, color)
	local model = Instance.new("Model")
	model.Name = name
	model:SetAttribute("Train", true)
	local face = dirX > 0 and 0 or math.pi
	local cf = CFrame.new(0, 0, trackZ) * CFrame.Angles(0, face, 0) -- local +X is the nose
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(CAR_LEN, 0.5, 8.6)
	root.Color = C(70, 66, 70)
	root.Material = Enum.Material.Metal
	root.Anchored = false
	root.CustomPhysicalProperties = PhysicalProperties.new(1, 2, 0, 100, 1)
	root.TopSurface, root.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	root.CFrame = cf * CFrame.new(0, FLOOR_TOP - 0.25, 0)
	root.Parent = model
	model.PrimaryPart = root
	local t = { name = name, model = model, root = root, dir = dirX, passengers = {}, speed = 0, trackZ = trackZ, express = false }
	local floorOff = CFrame.new(0, FLOOR_TOP - 0.25, 0)
	local c0 = cf
	for i = 1, CARS do
		local cx = (i - (CARS + 1) / 2) * (CAR_LEN + 0.2)
		local function at(x, y, z)
			return CFrame.new(cx + x, FLOOR_TOP + y, z)
		end
		local carRoot = root
		if i ~= 2 then
			-- all cars are welded to the middle car's root part; the middle floor IS the root, others get a floor part
			local fl = carPart(model, root, c0, Vector3.new(CAR_LEN, 0.5, 8.6), C(70, 66, 70), Enum.Material.Metal, { CustomPhysicalProperties = PhysicalProperties.new(1, 2, 0, 100, 1), Name = "Floor" }, at(0, -0.25, 0))
			_ = fl
		end
		-- body: cream lower band + red stripe, half walls with a wide open door gap in the middle
		for _, s in { -1, 1 } do
			for _, hx in { -5.5, 5.5 } do
				carPart(model, carRoot, c0, Vector3.new(5, 3.2, 0.4), color, Enum.Material.Metal, { Name = "Wall" }, at(hx, 1.6, s * 4.2))
				carPart(model, carRoot, c0, Vector3.new(5, 1.2, 0.3), C(250, 240, 210), Enum.Material.Metal, { CanCollide = false }, at(hx, 3.8, s * 4.25))
			end
			-- window bars (decorative)
			carPart(model, carRoot, c0, Vector3.new(CAR_LEN - 1, 0.25, 0.25), C(40, 40, 46), Enum.Material.Metal, { CanCollide = false }, at(0, 5.2, s * 4.2))
			-- poles at the door edges
			for _, px in { -2.8, 2.8 } do
				carPart(model, carRoot, c0, Vector3.new(0.3, 7, 0.3), C(220, 220, 225), Enum.Material.Metal, { CanCollide = false }, at(px, 3.5, s * 3.6))
			end
		end
		carPart(model, carRoot, c0, Vector3.new(CAR_LEN, 0.5, 9), C(236, 230, 215), Enum.Material.Metal, { CanCollide = false, Name = "Roof" }, at(0, 7.5, 0))
		-- hanging grab-straps rail and ceiling light
		carPart(model, carRoot, c0, Vector3.new(CAR_LEN - 2, 0.3, 0.3), C(200, 200, 205), Enum.Material.Metal, { CanCollide = false }, at(0, 6.9, 0))
		carPart(model, carRoot, c0, Vector3.new(CAR_LEN - 4, 0.15, 1.2), C(255, 245, 200), Enum.Material.Neon, { CanCollide = false, CastShadow = false }, at(0, 7.2, 0))
		-- benches along both sides
		for _, s in { -1, 1 } do
			for _, hx in { -5.5, 5.5 } do
				carPart(model, carRoot, c0, Vector3.new(5, 0.4, 1.8), C(190, 120, 60), Enum.Material.WoodPlanks, { CanCollide = false }, at(hx, 1.4, s * 3.0))
			end
		end
		-- passengers seated on the benches (4 per car); the nose car has the cab so its front stays clear
		for k, spot in { { -6, 1 }, { 5, 1 }, { -5, -1 }, { 6, -1 } } do
			if math.random() < 0.85 then
				local s = spot[2]
				table.insert(t.passengers, passenger(t, model, root, c0, CFrame.new(cx + spot[1], FLOOR_TOP + 1.6, s * 3.0), s > 0 and math.pi or 0))
			end
			_ = k
		end
		-- nose and tail: cab fronts with destination board and headlight
		if i == CARS or i == 1 then
			local endX = (i == CARS) and (CAR_LEN / 2 - 0.2) or -(CAR_LEN / 2 - 0.2)
			local nose = (i == CARS)
			carPart(model, carRoot, c0, Vector3.new(0.5, 7, 8.6), color, Enum.Material.Metal, { Name = "Nose" }, at(endX, 3.5 + 0, 0))
			carPart(model, carRoot, c0, Vector3.new(0.3, 2, 5), C(150, 200, 230), Enum.Material.Glass, { CanCollide = false, Transparency = 0.35 }, at(endX + (nose and 0.1 or -0.1), 4.8, 0))
			local lamp = carPart(model, carRoot, c0, Vector3.new(0.4, 1, 1), nose and C(255, 250, 200) or C(255, 60, 40), Enum.Material.Neon, { CanCollide = false }, at(endX + (nose and 0.2 or -0.2), 2.4, 2.6))
			local lamp2 = carPart(model, carRoot, c0, Vector3.new(0.4, 1, 1), nose and C(255, 250, 200) or C(255, 60, 40), Enum.Material.Neon, { CanCollide = false }, at(endX + (nose and 0.2 or -0.2), 2.4, -2.6))
			_, _ = lamp, lamp2
		end
	end
	-- liveries: wheels (decor)
	for i = 1, CARS do
		local cx = (i - (CARS + 1) / 2) * (CAR_LEN + 0.2)
		for _, wx in { -5, 5 } do
			for _, s in { -1, 1 } do
				carPart(model, root, c0, Vector3.new(0.5, 1.4, 1.4), C(40, 40, 46), Enum.Material.Metal, { CanCollide = false, Shape = Enum.PartType.Cylinder }, CFrame.new(cx + wx, 0.6, s * 2.4) * CFrame.Angles(0, math.rad(90), 0))
			end
		end
	end
	-- LinearVelocity + orientation lock so the train rides smoothly and carries standing passengers
	local att = Instance.new("Attachment")
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.MaxForce = 1e9
	lv.VectorVelocity = Vector3.zero
	lv.Parent = root
	local al = Instance.new("AlignOrientation")
	al.Mode = Enum.OrientationAlignmentMode.OneAttachment
	al.Attachment0 = att
	al.RigidityEnabled = true
	al.CFrame = cf.Rotation
	al.Parent = root
	t.lv = lv
	t.al = al
	-- headboard text
	local board = carPart(model, root, c0, Vector3.new(0.2, 1.4, 4), C(20, 20, 24), Enum.Material.SmoothPlastic, { CanCollide = false }, CFrame.new((CARS - 1) / 2 * (CAR_LEN + 0.2) + CAR_LEN / 2 + 0.15, FLOOR_TOP + 6, 0))
	t.board = WLib.sign(board, "LOCAL", Enum.NormalId.Right, C(255, 200, 60), C(20, 20, 24), 36)
	return t
end

-- ===== driving =====
local function setX(t, x)
	t.root.CFrame = CFrame.new(x, FLOOR_TOP - 0.25, t.trackZ) * CFrame.Angles(0, t.dir > 0 and 0 or math.pi, 0)
	t.al.CFrame = CFrame.Angles(0, t.dir > 0 and 0 or math.pi, 0)
	t.root.AssemblyLinearVelocity = Vector3.zero
	t.speed = 0
	t.lv.VectorVelocity = Vector3.zero
end

local function driveTo(t, target, vmax, stopAtEnd)
	local accel, decel = 12, 15
	while true do
		local dt = RunService.Heartbeat:Wait()
		local x = t.root.Position.X
		local d = (target - x) * t.dir -- distance remaining along travel
		if stopAtEnd then
			if d <= 0.4 or (d < 3 and t.speed < 1.2) then
				break
			end
			local want = math.min(vmax, math.sqrt(2 * decel * math.max(d, 0)) + 1)
			if t.speed < want then
				t.speed = math.min(want, t.speed + accel * dt)
			else
				t.speed = math.max(want, t.speed - decel * 1.2 * dt)
			end
		else
			if d <= 0 then
				break
			end
			t.speed = math.min(vmax, t.speed + accel * 1.6 * dt)
		end
		t.lv.VectorVelocity = Vector3.new(t.dir * t.speed, 0, 0)
	end
	if stopAtEnd then
		t.speed = 0
		t.lv.VectorVelocity = Vector3.zero
	end
end

local function playersOn(t)
	local out = {}
	local x0 = t.root.Position.X
	for _, pl in Players:GetPlayers() do
		local r = WLib.rootOf(pl)
		if r then
			local p = r.Position
			if math.abs(p.X - x0) < TRAIN_HALF + 1 and math.abs(p.Z - t.trackZ) < 4.6 and p.Y > FLOOR_TOP and p.Y < FLOOR_TOP + 9 then
				table.insert(out, pl)
			end
		end
	end
	return out
end

local function platformSpot(t, stKey)
	local st = STATIONS[stKey]
	local north = t.trackZ == TRACK_Z.A
	return Vector3.new(st.x + math.random(-18, 18), FLOOR_TOP + 4, north and 341 or 379)
end

local function dwell(t, stKey, secs, terminal)
	local st = STATIONS[stKey]
	WR.Train:FireAllClients("arrive", st.name, t.name)
	for _, p in t.passengers do
		p.prompt.Enabled = true
	end
	local t0 = os.clock()
	local announced = false
	while os.clock() - t0 < secs do
		task.wait(0.5)
		if terminal and not announced and os.clock() - t0 > secs - 5 then
			announced = true
			for _, pl in playersOn(t) do
				toast(pl, "LAST STOP: " .. st.name .. ". Everybody out!", "yellow")
			end
		end
	end
	if terminal then
		for _, pl in playersOn(t) do
			local r = WLib.rootOf(pl)
			if r then
				r.CFrame = CFrame.new(platformSpot(t, stKey))
				r.AssemblyLinearVelocity = Vector3.zero
			end
		end
	end
end

local function runLocal(t, order)
	-- order: list of station keys in travel order. First one is where the train starts its day.
	local startX = STATIONS[order[1]].x
	setX(t, startX - t.dir * 0) -- sits at the first stop
	task.wait(4 + math.random() * 3)
	while true do
		for i, key in order do
			if i > 1 then
				driveTo(t, STATIONS[key].x, 56, true)
			end
			local nextName = order[i + 1] and STATIONS[order[i + 1]].name or "(empty run)"
			dwell(t, key, 16, i == #order)
			WR.Train:FireAllClients("next", t.name, nextName)
		end
		-- empty run off the end of the line, then back to the start
		driveTo(t, t.dir > 0 and LINE_E - 40 or LINE_W + 40, 40, false)
		t.lv.VectorVelocity = Vector3.zero
		t.speed = 0
		task.wait(1)
		setX(t, STATIONS[order[1]].x - t.dir * 700)
		driveTo(t, STATIONS[order[1]].x, 56, true)
		dwell(t, order[1], 16, false)
	end
end

-- ===== express (dodge!) =====
local function waitOrNow(secs)
	local t0 = os.clock()
	while os.clock() - t0 < secs and not WTrain.expressNow do
		task.wait(0.5)
	end
	WTrain.expressNow = false
end

local function runExpress(t)
	waitOrNow(40)
	while true do
		local useA = math.random() < 0.5
		t.trackZ = useA and TRACK_Z.A or TRACK_Z.B
		t.dir = useA and 1 or -1
		local startX = useA and LINE_W - 160 or LINE_E + 160
		local endX = useA and LINE_E + 160 or LINE_W - 160
		setX(t, startX)
		t.express = true
		WR.Train:FireAllClients("warn", useA and "A" or "B", 7)
		task.wait(7)
		driveTo(t, endX, 140, false)
		t.lv.VectorVelocity = Vector3.zero
		t.express = false
		setX(t, startX - t.dir * 400)
		waitOrNow(55 + math.random() * 30)
	end
end

-- ===== hits, riding, TC =====
local function isRiding(player, t)
	local r = WLib.rootOf(player)
	if not r then
		return false
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character }
	local hit = workspace:Raycast(r.Position, Vector3.new(0, -7, 0), params)
	return hit ~= nil and hit.Instance:IsDescendantOf(t.model)
end

local function bonk(player, t)
	local r = WLib.rootOf(player)
	if not r or not WLib.cooldown(lastFine, player, 4) then
		return
	end
	local away = (r.Position.Z - t.trackZ) >= 0 and 1 or -1
	r.AssemblyLinearVelocity = Vector3.new(t.dir * 30, 55, away * 70)
	pcall(function()
		require(script.Parent.Combat).stun(player, 2)
	end)
	local fee = math.min(25, (State.get(player) or { rupees = 0 }).rupees)
	if fee > 0 then
		State.spend(player, fee)
	end
	WR.Train:FireClient(player, "hit", fee)
end

local function trainHeartbeat(accum)
	for _, t in WTrain.trains do
		if t.root and t.root.Parent then
			local x0 = t.root.Position.X
			for _, pl in Players:GetPlayers() do
				local r = WLib.rootOf(pl)
				if r then
					local p = r.Position
					local dx = p.X - x0
					local dz = math.abs(p.Z - t.trackZ)
					if math.abs(dx) < TRAIN_HALF + 3 and dz < 5.4 then
						if t.speed > 9 then
							if isRiding(pl, t) then
								if riding[pl] ~= t then
									riding[pl] = t
									WR.Train:FireClient(pl, "board", t.name, (ticketUntil[pl] or 0) > os.clock())
								end
							elseif p.Y < FLOOR_TOP + 6 then
								-- standing in the path of the train
								local inFront = dx * t.dir > TRAIN_HALF - 12
								if inFront or t.express then
									bonk(pl, t)
								end
							end
						elseif isRiding(pl, t) and riding[pl] ~= t then
							riding[pl] = t
							WR.Train:FireClient(pl, "board", t.name, (ticketUntil[pl] or 0) > os.clock())
						end
					else
						if riding[pl] == t then
							riding[pl] = nil
							WR.Train:FireClient(pl, "leave", t.name)
						end
						-- close call: express passing within a few studs of the track
						if t.express and t.speed > 100 and math.abs(dx) < 14 and dz > 5.4 and dz < 9 and WLib.cooldown(lastClose, pl, 20) then
							State.pay(pl, 12, "Close call!")
							WR.Toast:FireClient(pl, "CLOSE CALL! Express missed you by a hair. +Rs 12", "orange")
						end
					end
				end
			end
		end
	end
	_ = accum
end

local tcActive = false
local function spawnTC(t)
	if tcActive then
		return
	end
	tcActive = true
	local model = Instance.new("Model")
	model.Name = "TicketChecker"
	local root = t.root
	local welds = {}
	-- offsets are relative to the root part (whose centre sits 0.25 below the floor top)
	local function piece(size, color, shape, off)
		local p = Instance.new("Part")
		p.Size = size
		p.Color = color
		p.Shape = shape or Enum.PartType.Block
		p.Massless = true
		p.CanCollide = false
		p.Material = Enum.Material.Fabric
		p.CFrame = root.CFrame * off
		p.Parent = model
		local w = Instance.new("Weld")
		w.Part0 = root
		w.Part1 = p
		w.C0 = off
		w.Parent = p
		table.insert(welds, { w = w, c0 = off })
		return p
	end
	local frontX = (CARS * CAR_LEN) / 2 - 4
	piece(Vector3.new(1.8, 2, 1.1), C(25, 25, 40), nil, CFrame.new(frontX, 1.25, 0))
	piece(Vector3.new(1.8, 2.4, 1.1), C(245, 245, 245), nil, CFrame.new(frontX, 3.45, 0))
	local head = piece(Vector3.new(1.4, 1.4, 1.4), C(190, 140, 100), Enum.PartType.Ball, CFrame.new(frontX, 5.2, 0))
	piece(Vector3.new(1.7, 0.9, 1.7), C(25, 25, 40), nil, CFrame.new(frontX, 5.95, 0))
	model.PrimaryPart = head
	model.Parent = t.model
	Util.billboard(head, "TICKET CHECKER", { y = 2, w = 220, h = 34, color = C(255, 90, 70), maxDist = 40 })
	WR.Bubble:FireAllClients(head, "Ticket dikhao! Ticket!", "TC")
	for _, pl in playersOn(t) do
		if (ticketUntil[pl] or 0) < os.clock() then
			WR.Train:FireClient(pl, "tc")
		end
	end
	task.spawn(function()
		local sweepStart = os.clock()
		local dur = 22
		while os.clock() - sweepStart < dur and model.Parent do
			local a = (os.clock() - sweepStart) / dur
			local localX = frontX - a * (CARS * CAR_LEN - 8)
			for _, e in welds do
				e.w.C0 = CFrame.new(localX, e.c0.Position.Y, e.c0.Position.Z)
			end
			-- catch riders without tickets that the TC walks past
			for _, pl in playersOn(t) do
				local r = WLib.rootOf(pl)
				if r and (ticketUntil[pl] or 0) < os.clock() then
					local lp = root.CFrame:PointToObjectSpace(r.Position)
					if math.abs(lp.X - localX) < 4 and WLib.cooldown(lastFine, pl, 8) then
						local have = (State.get(pl) or { rupees = 0 }).rupees
						local fine = math.min(40, have)
						if fine > 0 then
							State.spend(pl, fine)
						end
						local spot = Vector3.new(r.Position.X, FLOOR_TOP + 4, t.trackZ == TRACK_Z.A and 341 or 379)
						r.CFrame = CFrame.new(spot)
						r.AssemblyLinearVelocity = Vector3.zero
						WR.Train:FireClient(pl, "caught", fine)
					end
				end
			end
			task.wait(0.15)
		end
		model:Destroy()
		tcActive = false
	end)
end

function WTrain.sellChai(player, t, p)
	local cups = kettle[player] or 0
	if cups <= 0 then
		toast(player, "No chai left! Refill your kettle at a platform (Kettle Kaka).", "red")
		return
	end
	if t.speed < 0 then
		return
	end
	if p.until_ and p.until_ > os.clock() then
		return
	end
	p.until_ = os.clock() + 25
	p.prompt.Enabled = false
	task.delay(25, function()
		if p.prompt.Parent then
			p.prompt.Enabled = true
		end
	end)
	kettle[player] = cups - 1
	local cb = combo[player]
	if not cb or os.clock() - cb.t > 7 then
		cb = { n = 0, t = os.clock() }
	end
	cb.n += 1
	cb.t = os.clock()
	combo[player] = cb
	local mult = math.min(2.4, 1 + 0.2 * (cb.n - 1))
	local pay = math.floor((math.random(18, 32) + (t.speed > 20 and 8 or 0)) * mult + 0.5) -- moving-train hawking pays extra
	State.pay(player, pay, cb.n > 1 and ("Chai x" .. cb.n .. " combo!") or "Train chai!")
	WR.Combo:FireClient(player, cb.n, "TRAIN CHAI")
	WR.Train:FireClient(player, "kettle", kettle[player])
	State.addXp(player, 3)
	pcall(function()
		require(script.Parent.Story).event(player, "served")
	end)
	local lines = { "Wah, garam chai!", "Ek aur dena!", "Keep the change, bhai!", "Best chai on the line!" }
	WR.Bubble:FireAllClients(p.head, lines[math.random(#lines)], "CHAI")
	local w = WLib.data(player)
	if w then
		w.trainChai = (w.trainChai or 0) + 1
	end
end

-- ===== init =====
function WTrain.init()
	local folder = WLib.folder("RailYard")
	buildYard(folder)
	local zN = 341
	local zS = 379
	for key, st in STATIONS do
		buildPlatform(folder, st, true)
		buildPlatform(folder, st, false)
		ticketBooth(folder, st, zN)
		ticketBooth(folder, st, zS)
		_ = key
	end
	kettleVendor(folder, STATIONS.junction, zN)
	kettleVendor(folder, STATIONS.beach, zN)
	kettleVendor(folder, STATIONS.colony, zN)
	footbridge(folder, STATIONS.junction.x + 28)
	-- train model folder lives in workspace.World so streaming keeps it simple
	local lineA = buildTrain("LocalA", 1, TRACK_Z.A, C(200, 62, 50))
	local lineB = buildTrain("LocalB", -1, TRACK_Z.B, C(40, 110, 170))
	local express = buildTrain("DabbaExpress", 1, TRACK_Z.A, C(255, 190, 40))
	express.express = false
	for _, p in express.passengers do
		p.prompt.Enabled = false
	end
	for _, t in { lineA, lineB, express } do
		t.model.Parent = folder
		table.insert(WTrain.trains, t)
	end
	setX(lineA, STATIONS.colony.x)
	setX(lineB, STATIONS.beach.x)
	setX(express, LINE_W - 600)
	task.spawn(runLocal, lineA, { "colony", "junction", "beach" })
	task.spawn(runLocal, lineB, { "beach", "junction", "colony" })
	task.spawn(runExpress, express)
	-- TC rounds
	task.spawn(function()
		while true do
			task.wait(6)
			if not tcActive then
				for _, t in { lineA, lineB } do
					if t.speed > 20 then
						local unticketed = false
						for _, pl in playersOn(t) do
							if (ticketUntil[pl] or 0) < os.clock() then
								unticketed = true
							end
						end
						if unticketed and math.random() < 0.4 then
							spawnTC(t)
							task.wait(30)
							break
						end
					end
				end
			end
		end
	end)
	local accum = 0
	RunService.Heartbeat:Connect(function(dt)
		accum += dt
		if accum >= 0.12 then
			trainHeartbeat(accum)
			accum = 0
		end
	end)
	Players.PlayerRemoving:Connect(function(pl)
		kettle[pl], ticketUntil[pl], combo[pl], riding[pl] = nil, nil, nil, nil
	end)
	_ = Config
	_ = WorldCfg
end

-- for /demo: put the player on the junction platform with a ticket and kettle
function WTrain.demoPlace(player, key)
	local st = STATIONS[key or "junction"]
	local r = WLib.rootOf(player)
	if r then
		r.CFrame = CFrame.lookAt(Vector3.new(st.x, FLOOR_TOP + 4, 341), Vector3.new(st.x + 20, FLOOR_TOP + 4, 352))
	end
	kettle[player] = 10
	ticketUntil[player] = os.clock() + 600
	WR.Train:FireClient(player, "kettle", 10)
end

return WTrain
