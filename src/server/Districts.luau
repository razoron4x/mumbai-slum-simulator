-- New high-level districts: the Gully slum maze (long narrow alleys, dead ends, doors popping out)
-- and Call Center Row (tall, wobbly, broken-down towers). Both are thug/cop country with better
-- loot, and sparking electrical hazards. Geometry is plain parts grouped in named models so the
-- visuals thread can reskin them later.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Story = require(script.Parent.Story)
local Extras = require(script.Parent.Extras)

local Districts = {}
local C = Color3.fromRGB

-- bounds (also read by Neighborhood to leave room, by Crowds for walkers, by Police/Crowds for patrols)
Districts.maze = { x1 = -330, x2 = -110, z1 = 138, z2 = 288 }
Districts.callCenter = { x1 = 150, x2 = 338, z1 = -330, z2 = -70 }
Districts.zones = {} -- walkable street rects for NPC walkers
Districts.hazards = {}

local WALLS = { C(150, 120, 95), C(120, 105, 90), C(140, 135, 120), C(105, 115, 110), C(150, 100, 85), C(125, 120, 135), C(160, 135, 90), C(95, 110, 125) }
local GLASS = { C(255, 205, 120), C(150, 210, 255), C(255, 240, 200), C(40, 44, 52), C(40, 44, 52) }
local NAMES = { "CHAI & CHAT SUPPORT", "PLEASE HOLD CORP", "WRONG NUMBER INC.", "HOLD MUSIC LTD", "YOUR CALL IS IMPORTANT", "DIAL-A-NAMASTE", "BUFFERING & CO.", "TURN IT OFF AND ON", "PRESS 1 FOR CHAI" }

local function pick(rng, t)
	return t[rng:NextInteger(1, #t)]
end

-- ===== electrical hazards =====
local zapperCount = 0
local function zapper(folder, rng, x, z, h)
	-- keep only 2 of every 5 (60% fewer electrical boxes)
	zapperCount += 1
	if zapperCount % 5 > 1 then
		return
	end
	local model = Instance.new("Model")
	model.Name = "ElectricHazard"
	model.Parent = folder
	local base = Util.part({ Name = "Transformer", Size = Vector3.new(3, 4.5, 3), Color = C(90, 94, 92), Material = Enum.Material.Metal, CFrame = CFrame.new(x, 2.25, z) }, model)
	Util.part({ Size = Vector3.new(3.4, 0.6, 3.4), Color = C(60, 62, 60), Material = Enum.Material.Metal, CFrame = CFrame.new(x, 4.8, z) }, model)
	local warn = Util.part({ Size = Vector3.new(1.6, 1.6, 0.2), Color = C(255, 210, 40), Material = Enum.Material.Neon, CanCollide = false, CFrame = CFrame.new(x, 2.6, z - 1.55) }, model)
	Util.billboard(warn, "⚡", { y = 0, w = 40, h = 40, color = C(40, 30, 0), onTop = true, maxDist = 40 })
	-- tangled wires hanging off it
	for i = 1, 4 do
		local ang = rng:NextNumber(0, math.pi * 2)
		local len = rng:NextNumber(4, 8)
		-- each wire starts on the box and ends lying on the ground, nothing ends in mid-air
		local a = Vector3.new(x + math.cos(ang) * 1.5, 4.6 - i * 0.4, z + math.sin(ang) * 1.5)
		local b = Vector3.new(x + math.cos(ang) * len, 0.15, z + math.sin(ang) * len)
		Util.part({ Size = Vector3.new(0.18, 0.18, (b - a).Magnitude), Color = C(20, 18, 18), Material = Enum.Material.SmoothPlastic, CanCollide = false, CastShadow = false, CFrame = CFrame.lookAt((a + b) / 2, b) }, model)
	end
	local att = Instance.new("Attachment")
	att.Position = Vector3.new(0, 2.6, 0)
	att.Parent = base
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(C(160, 220, 255))
	sparks.LightEmission = 1
	sparks.Lifetime = NumberRange.new(0.3, 0.7)
	sparks.Speed = NumberRange.new(8, 18)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Size = NumberSequence.new(0.5, 0)
	sparks.Rate = 0
	sparks.Parent = att
	local light = Instance.new("PointLight")
	light.Color = C(150, 210, 255)
	light.Range = 14
	light.Brightness = 0
	light.Parent = base
	table.insert(Districts.hazards, { pos = Vector3.new(x, 2.5, z), base = base, sparks = sparks, light = light, last = {} })
end

Districts.zapper = zapper

local function zapPlayer(Combat, player, hz)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not hrp or hum.Health <= 0 then
		return
	end
	if hum.Health > Config.ZAP_DAMAGE + 10 then
		hum:TakeDamage(Config.ZAP_DAMAGE)
	end
	local away = Vector3.new(hrp.Position.X - hz.pos.X, 0, hrp.Position.Z - hz.pos.Z)
	away = away.Magnitude > 0.1 and away.Unit or Vector3.new(0, 0, 1)
	hrp.AssemblyLinearVelocity = away * 55 + Vector3.new(0, 45, 0)
	if Combat then
		Combat.stun(player, 0.9)
	end
	hz.sparks:Emit(40)
	hz.light.Brightness = 6
	task.delay(0.25, function()
		hz.light.Brightness = 0
	end)
	local head = char:FindFirstChild("Head")
	if head then
		local bg = Util.billboard(head, "⚡ BZZZT!", { y = 2.8, w = 200, h = 40, color = C(140, 220, 255), onTop = true })
		Debris:AddItem(bg, 1.5)
		local snd = Instance.new("Sound")
		snd.SoundId = Config.Sounds.coin
		snd.PlaybackSpeed = 0.4
		snd.Volume = 0.7
		snd.Parent = head
		snd:Play()
		Debris:AddItem(snd, 2)
	end
end

local lastAnnounce = 0
local function hazardLoop(Combat)
	task.spawn(function()
		local tick = 0
		while true do
			task.wait(0.25)
			tick += 1
			local list = {}
			for _, pl in Players:GetPlayers() do
				local h = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
				if h then
					table.insert(list, { pl = pl, pos = h.Position })
				end
			end
			if #list > 0 then
				for _, hz in Districts.hazards do
					for _, e in list do
						local d = e.pos - hz.pos
						if math.abs(d.Y) < 8 and Vector3.new(d.X, 0, d.Z).Magnitude < 6 and (hz.last[e.pl] or 0) < os.clock() then
							hz.last[e.pl] = os.clock() + 2
							zapPlayer(Combat, e.pl, hz)
							if os.clock() - lastAnnounce > 10 then
								lastAnnounce = os.clock()
								R.Announce:FireAllClients("⚡ " .. e.pl.DisplayName .. " grabbed a LIVE WIRE! BZZZT! 🤣", "funny")
							end
						elseif tick % 6 == 0 and math.random() < 0.4 and Vector3.new(d.X, 0, d.Z).Magnitude < 70 then
							hz.sparks:Emit(math.random(3, 8)) -- idle crackle, only near players
						end
					end
				end
			end
		end
	end)
end

-- ===== search crate (district loot) =====
local function lootCrate(folder, pos, minOrder, label)
	local crate = Util.part({ Name = "StashCrate", Size = Vector3.new(3, 2.4, 3), Color = C(120, 90, 55), Material = Enum.Material.WoodPlanks, CFrame = CFrame.new(pos + Vector3.new(0, 1.2, 0)) }, folder)
	Util.billboard(crate, label or "📦 Stash", { y = 2.5, w = 140, h = 24, color = C(255, 230, 140), maxDist = 45 })
	local cd = {}
	Util.prompt(crate, "Search", "Might be good stuff here", { hold = 1, dist = 9, pickup = true }).Triggered:Connect(function(player)
		if not Util.canGrab(player, crate) then
			return
		end
		if cd[player] and os.clock() - cd[player] < 60 then
			State.notify(player, "Already picked clean. Check back soon.", C(255, 200, 120))
			return
		end
		cd[player] = os.clock()
		State.addXp(player, 6)
		Story.event(player, "stash")
		Extras.giveLoot(player, minOrder)
	end)
end

-- ===== The Gully: slum maze =====
local function buildMaze(world, rng, H)
	local B = Districts.maze
	local folder = Instance.new("Folder")
	folder.Name = "Gully"
	folder.Parent = world
	local PITCH, DEPTH, ALLEY = 19, 14, 5
	local rows = math.floor((B.z2 - B.z1) / PITCH)
	for k = 0, rows - 1 do
		local zc = B.z1 + k * PITCH + DEPTH / 2
		local x = B.x1
		-- alley z-range just north of this strip, used for zones + doors
		local alleyZ = B.z1 + k * PITCH + DEPTH + ALLEY / 2
		if k < rows - 1 then
			table.insert(Districts.zones, { x1 = B.x1 + 6, x2 = B.x2 - 6, z1 = math.floor(alleyZ - 1), z2 = math.ceil(alleyZ + 1) })
		end
		while x < B.x2 do
			local w = rng:NextInteger(10, 18)
			if x + w > B.x2 then
				w = B.x2 - x
			end
			if w < 6 then
				break
			end
			local h = rng:NextInteger(9, 24)
			local px = x + w / 2
			if not H.nearRiver(px, zc, 18) then
				local tilt = rng:NextNumber(-0.02, 0.02)
				local cf = CFrame.new(px, 0, zc) * CFrame.Angles(0, 0, tilt)
				local wall = pick(rng, WALLS)
				Util.part({ Size = Vector3.new(w, h, DEPTH), Color = wall, Material = H.pick(rng, H.MATS), variant = "MoldyConcrete", CFrame = cf * CFrame.new(0, h / 2, 0) }, folder)
				-- upper floor overhangs into the alley: deeper, tighter gully
				if rng:NextNumber() < 0.6 then
					local oh = Vector3.new(w - 1, 5, 2)
					Util.part({ Size = Vector3.new(oh.X, oh.Y, DEPTH + 3), Color = pick(rng, WALLS), Material = Enum.Material.Concrete, CFrame = cf * CFrame.new(0, math.min(h, 10) + 2.5, 1.5) }, folder)
				end
				Util.part({ Size = Vector3.new(w + 1, 0.5, DEPTH + 1), Color = C(70, 66, 62), Material = Enum.Material.CorrodedMetal, CFrame = cf * CFrame.new(0, h + 0.25, 0) }, folder)
				H.addRect(px, zc, w, DEPTH)
				-- doors on both faces: dark openings, some swung open into the alley
				for _, side in { -1, 1 } do
					if rng:NextNumber() < 0.75 then
						local dx = rng:NextNumber(-w / 2 + 2.5, w / 2 - 2.5)
						local face = cf * CFrame.new(dx, 0, side * (DEPTH / 2))
						local open = rng:NextNumber() < 0.55
						Util.part({ Size = Vector3.new(3.6, 6.5, 0.4), Color = open and C(18, 14, 12) or pick(rng, { C(100, 60, 40), C(40, 80, 110), C(120, 40, 40) }), CanCollide = false, CFrame = face * CFrame.new(0, 3.25, side * 0.1) }, folder)
						if open then
							local slab = Util.part({ Size = Vector3.new(3.3, 6.2, 0.3), Color = C(110, 80, 50), Material = Enum.Material.WoodPlanks, CanCollide = false, CFrame = face * CFrame.new(side * 0 + 1.7, 3.2, side * 1.6) * CFrame.Angles(0, side * math.rad(70), 0) }, folder)
							local g = Instance.new("PointLight")
							g.Range = 9
							g.Brightness = 0.6
							g.Color = C(255, 190, 110)
							g.Parent = slab
						end
						if rng:NextNumber() < 0.4 then
							Util.part({ Size = Vector3.new(4.4, 0.3, 2), Color = pick(rng, { C(40, 80, 150), C(160, 90, 40), C(140, 50, 55) }), Material = Enum.Material.Fabric, CanCollide = false, CFrame = face * CFrame.new(0, 7.2, side * 1) * CFrame.Angles(side * -0.25, 0, 0) }, folder)
						end
					end
				end
			end
			x += w
			-- cross-alley gap, sometimes
			if rng:NextNumber() < 0.3 then
				x += ALLEY
			end
		end
	end
	-- dead-end walls and stash crates at the west end of each alley, a few mid-maze alcoves too
	for k = 0, rows - 2 do
		local alleyZ = B.z1 + k * PITCH + DEPTH + ALLEY / 2
		if rng:NextNumber() < 0.7 then
			lootCrate(folder, Vector3.new(B.x1 + 3, 0, alleyZ), 2, "📦 Dead-end stash")
		end
		if k % 2 == 0 then
			zapper(folder, rng, B.x1 + rng:NextNumber(30, 190), alleyZ, 0)
		end
	end
	-- laundry lines and hanging wires across alleys
	for _ = 1, 40 do
		local k = rng:NextInteger(0, rows - 2)
		local alleyZ = B.z1 + k * PITCH + DEPTH + ALLEY / 2
		local x = rng:NextNumber(B.x1 + 8, B.x2 - 8)
		Util.part({ Size = Vector3.new(0.12, 0.12, ALLEY + 1), Color = C(25, 22, 22), CanCollide = false, CFrame = CFrame.new(x, rng:NextNumber(8, 12), alleyZ) }, folder)
		if rng:NextNumber() < 0.6 then
			Util.part({ Size = Vector3.new(1.6, 2, 0.1), Color = pick(rng, { C(230, 230, 220), C(200, 60, 80), C(60, 110, 200), C(240, 190, 60) }), Material = Enum.Material.Fabric, CanCollide = false, CFrame = CFrame.new(x, 10, alleyZ + rng:NextNumber(-1.5, 1.5)) }, folder)
		end
	end
	-- gate sign
	local sign = Util.part({ Size = Vector3.new(16, 3, 0.4), Color = C(60, 40, 30), CFrame = CFrame.new(B.x2 + 4, 14, B.z1 + 4) }, folder)
	Util.billboard(sign, "THE GULLY", { y = 0, w = 320, h = 70, color = C(255, 200, 120), maxDist = 140 })
end

-- ===== Call Center Row =====
local function tower(folder, rng, H, x, z)
	local model = Instance.new("Model")
	model.Name = "WobblyTower"
	model.Parent = folder
	model:SetAttribute("Wobble", true)
	game:GetService("CollectionService"):AddTag(model, "Wobble") -- client picks these up as they stream in
	model:SetAttribute("Phase", rng:NextNumber(0, 6))
	local w, d = rng:NextInteger(15, 21), rng:NextInteger(15, 21)
	local segments = rng:NextInteger(3, 5)
	local y = 0
	local wall = pick(rng, { C(110, 112, 120), C(130, 118, 105), C(95, 105, 115), C(120, 100, 100) })
	local lobby = rng:NextNumber() < 0.45
	local ox, oz = 0, 0
	for s = 1, segments do
		local sh = s == 1 and 9 or rng:NextInteger(18, 30)
		local sw, sd = w - (s - 1) * rng:NextNumber(0, 1.2), d - (s - 1) * rng:NextNumber(0, 1.2)
		ox += rng:NextNumber(-1.8, 1.8)
		oz += rng:NextNumber(-1.8, 1.8)
		local cf = CFrame.new(x + ox, y, z + oz) * CFrame.Angles(0, 0, rng:NextNumber(-0.035, 0.035)) * CFrame.Angles(rng:NextNumber(-0.03, 0.03), 0, 0)
		if s == 1 and lobby then
			H.hollowBox(model, rng, cf * CFrame.new(0, 0, 0), sw, sh, sd, wall, Enum.Material.Concrete, "MoldyConcrete")
		else
			Util.part({ Size = Vector3.new(sw, sh, sd), Color = wall, Material = Enum.Material.Concrete, variant = "MoldyConcrete", CFrame = cf * CFrame.new(0, sh / 2, 0) }, model)
		end
		-- window bands (some dark, some flickering warm/cool)
		if s > 1 or not lobby then
			for band = 1, math.floor(sh / 6) do
				local gc = pick(rng, GLASS)
				local by = band * 6 - 1
				Util.part({ Size = Vector3.new(sw - 1.5, 2, 0.2), Color = gc, Material = Enum.Material.Neon, CanCollide = false, CFrame = cf * CFrame.new(0, by, -sd / 2 - 0.05) }, model)
				Util.part({ Size = Vector3.new(0.2, 2, sd - 1.5), Color = pick(rng, GLASS), Material = Enum.Material.Neon, CanCollide = false, CFrame = cf * CFrame.new(sw / 2 + 0.05, by, 0) }, model)
			end
		end
		-- broken chunk bites out of one corner on upper floors
		if s > 1 and rng:NextNumber() < 0.5 then
			Util.part({ Size = Vector3.new(sw / 2, 4, sd / 2), Color = C(30, 28, 28), CanCollide = false, CFrame = cf * CFrame.new(sw / 4, sh - 1, -sd / 4) }, model)
		end
		y += sh
		if s == segments then
			-- ragged roof: broken slab, antenna and a water tank
			Util.part({ Size = Vector3.new(sw * 0.7, 1, sd * 0.7), Color = C(70, 68, 66), Material = Enum.Material.CorrodedMetal, CFrame = cf * CFrame.new(-sw * 0.1, sh + 0.5, 0) * CFrame.Angles(0, 0.2, 0.08) }, model)
			Util.part({ Size = Vector3.new(0.3, rng:NextInteger(6, 14), 0.3), Color = C(40, 40, 44), CFrame = cf * CFrame.new(sw * 0.25, sh + 6, sd * 0.2) }, model)
		end
	end
	model.WorldPivot = CFrame.new(x, 0, z)
	if rng:NextNumber() < 0.6 then
		local sign = Util.part({ Size = Vector3.new(w, 3, 0.4), Color = C(30, 30, 36), Material = Enum.Material.SmoothPlastic, CFrame = CFrame.new(x + ox * 0, 14, z - d / 2 - 0.5) }, model)
		Util.billboard(sign, "☎️ " .. pick(rng, NAMES), { y = 0, w = 280, h = 40, color = C(255, 220, 120), maxDist = 90, onTop = false })
	end
	H.addRect(x, z, w + 2, d + 2)
end

local function buildCallCenter(world, rng, H)
	local B = Districts.callCenter
	local folder = Instance.new("Folder")
	folder.Name = "CallCenterRow"
	folder.Parent = world
	-- the Kowloon-style megablock replaces the old tower rows (falls back to them if it fails)
	do
		local ok, res = pcall(function()
			local avoid = { Vector3.new(210, 0, -130), Vector3.new(260, 0, -200), Vector3.new(220, 0, -270), Vector3.new(300, 0, -150), Vector3.new(180, 0, -190) }
			return require(script.Parent.Megablock).build(folder, rng, { addRect = H.addRect, nearRiver = H.nearRiver, zones = Districts.zones }, B, { lootCrate = lootCrate, zapper = zapper }, avoid)
		end)
		if ok then
			return
		end
		warn("[Districts] megablock failed, using towers: " .. tostring(res))
		folder:ClearAllChildren()
	end
	local PITCH = 34
	local rowZ = {}
	local z = B.z2 - 20
	while z > B.z1 + 10 do
		table.insert(rowZ, z)
		z -= PITCH
	end
	for _, zz in rowZ do
		local x = B.x1 + 20
		while x < B.x2 - 10 do
			if not H.nearRiver(x, zz, 22) and rng:NextNumber() < 0.92 then
				tower(folder, rng, H, x, zz)
			end
			x += PITCH
		end
		-- street between rows
		table.insert(Districts.zones, { x1 = B.x1 + 8, x2 = B.x2 - 8, z1 = math.floor(zz - PITCH / 2 - 2), z2 = math.floor(zz - PITCH / 2 + 2) })
		-- loot crates and live wires in the street
		for _ = 1, 2 do
			lootCrate(folder, Vector3.new(rng:NextNumber(B.x1 + 12, B.x2 - 12), 0, zz - PITCH / 2 + rng:NextNumber(-2, 2)), 3, "📦 Office stash")
		end
		for _ = 1, 3 do
			zapper(folder, rng, rng:NextNumber(B.x1 + 12, B.x2 - 12), zz - PITCH / 2 + rng:NextNumber(-3, 3), 0)
		end
	end
	-- the road in, with a level gate sign
	local sign = Util.part({ Size = Vector3.new(24, 4, 0.5), Color = C(30, 30, 36), CFrame = CFrame.new((B.x1 + B.x2) / 2, 12, B.z2 + 4) }, folder)
	Util.billboard(sign, "CALL CENTER ROW", { y = 0, w = 360, h = 70, color = C(255, 220, 120), maxDist = 200 })
end

function Districts.build(world, H)
	local rng = Random.new(4242)
	buildMaze(world, rng, H)
	buildCallCenter(world, rng, H)
	-- a few live wires around the main neighborhood too
	local f = Instance.new("Folder")
	f.Name = "StreetHazards"
	f.Parent = world
	for _, p in { Vector3.new(120, 0, 100), Vector3.new(-100, 0, 100), Vector3.new(200, 0, 100), Vector3.new(-200, 0, -40), Vector3.new(60, 0, -100) } do
		zapper(f, rng, p.X, p.Z, 0)
	end
end

function Districts.init(Combat)
	hazardLoop(Combat)
end

return Districts
