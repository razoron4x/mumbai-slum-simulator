-- Day/night cycle with lantern-lit streets and night vendors (64), weather states (73: clear, smog, heat, monsoon) and
-- the polished MONSOON event (6): flooded streets, wet roads, crashing waves, floating paper boats and umbrella-parachute loot.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Shared.Config)
local WR = require(ReplicatedStorage.Shared.WorldRemotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local WLib = require(script.Parent.WLib)

local WWeather = {}
local C = WLib.C

WWeather.state = "clear" -- clear | smog | heat | monsoon
WWeather.hour = 16.5
local DAY_SECONDS = 840 -- a full 24h cycle
local MONSOON_EVERY = 1800
local MONSOON_FIRST = 360
local MONSOON_LEN = 270

local base -- baseline lighting captured after the other modules set theirs
local lanterns = {}
local nightVendors = {}
local drops = 0
local flood = {}
local wetParts = {}
local monsoonUntil = 0
local nextMonsoon = os.clock() + MONSOON_FIRST

local function sunF(h)
	-- 0 at night, 1 at noon; smooth dusk and dawn
	local f = math.sin(math.pi * (h - 6) / 12)
	if f < 0 then
		return 0
	end
	return math.sqrt(f)
end

local function scaleColor(c, k)
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end

local function mix(a, b, t)
	return a:Lerp(b, math.clamp(t, 0, 1))
end

-- blend of weather overlays, eased in `w` (0..1 per state)
local wx = { monsoon = 0, smog = 0, heat = 0 }

local function applyLighting()
	if not base then
		return
	end
	local f = sunF(WWeather.hour)
	local dim = 0.28 + 0.72 * f
	local amb = 0.45 + 0.55 * f
	local b = base.Brightness * dim
	local ambient = scaleColor(base.Ambient, amb)
	local outdoor = scaleColor(base.OutdoorAmbient, amb)
	local fogEnd = base.FogEnd
	local fogColor = scaleColor(base.FogColor, 0.35 + 0.65 * f)
	local expo = base.Exposure
	local m, s, h = wx.monsoon, wx.smog, wx.heat
	b *= 1 - 0.38 * m - 0.18 * s + 0.1 * h
	ambient = mix(ambient, C(70, 80, 100), 0.5 * m)
	outdoor = mix(outdoor, C(80, 92, 112), 0.55 * m)
	fogColor = mix(fogColor, C(110, 120, 135), m)
	fogColor = mix(fogColor, C(150, 135, 110), 0.7 * s)
	fogColor = mix(fogColor, C(255, 205, 140), 0.35 * h)
	fogEnd = fogEnd * (1 - 0.55 * m - 0.35 * s)
	expo += 0.25 * h - 0.2 * m
	Lighting.Brightness = b
	Lighting.Ambient = ambient
	Lighting.OutdoorAmbient = outdoor
	Lighting.FogColor = fogColor
	Lighting.FogEnd = fogEnd
	Lighting.ExposureCompensation = expo
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmo and base.AtmoDensity then
		atmo.Density = base.AtmoDensity + 0.25 * m + 0.18 * s
		atmo.Haze = base.AtmoHaze + 1.4 * m + 1.2 * s
		atmo.Color = mix(base.AtmoColor, C(150, 160, 175), m * 0.7 + s * 0.3)
	end
end

-- ===== lanterns (night) =====
local function lampAt(folder, x, z)
	local post = WLib.box(folder, Vector3.new(0.5, 9, 0.5), CFrame.new(x, 4.5, z), C(46, 44, 50), Enum.Material.Metal)
	post.Name = "LanternPost"
	local head = WLib.box(folder, Vector3.new(1.5, 1.8, 1.5), CFrame.new(x, 9.6, z), C(255, 205, 120), Enum.Material.Neon, { CanCollide = false, CastShadow = false, Name = "Lantern" })
	WLib.box(folder, Vector3.new(2, 0.4, 2), CFrame.new(x, 10.7, z), C(46, 44, 50), Enum.Material.Metal, { CanCollide = false })
	local light = Instance.new("PointLight")
	light.Color = C(255, 196, 120)
	light.Range = 26
	light.Brightness = 1.8
	light.Shadows = false
	light.Enabled = false
	light.Parent = head
	table.insert(lanterns, { head = head, light = light })
end

local function buildLanterns(folder)
	-- ring around the plaza, then both sides of Bazaar Lane
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2 + 0.26
		local x, z = math.cos(a) * 66, math.sin(a) * 66
		if WLib.free(Vector3.new(x, 5, z), Vector3.new(3, 10, 3)) then
			lampAt(folder, x, z)
		end
	end
	for z = -70, -190, -30 do
		for _, x in { -20, 20 } do
			if WLib.free(Vector3.new(x, 5, z), Vector3.new(3, 10, 3)) then
				lampAt(folder, x, z)
			end
		end
	end
end

local function setNight(on)
	for _, l in lanterns do
		l.light.Enabled = on
		l.head.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
		l.head.Color = on and C(255, 205, 120) or C(150, 128, 90)
	end
end

-- ===== night vendors =====
local NIGHT_SPOTS = { Vector3.new(34, 0, -56), Vector3.new(-34, 0, -56), Vector3.new(58, 0, 20), Vector3.new(-58, 0, 22) }
local SNACKS = { "vada_pav", "masala_soda", "bhel_puri", "kulfi_stick" }
local NIGHT_NAMES = { "Midnight Maggi Wala", "Moonlight Kulfi Wala", "Late-Night Vada Pav", "Insomnia Chai" }

local function spawnNightVendors(folder)
	for i, spot in NIGHT_SPOTS do
		if WLib.free(spot + Vector3.new(0, 4, 0), Vector3.new(7, 8, 6)) then
			local m = Instance.new("Model")
			m.Name = "NightVendor"
			m.Parent = folder
			WLib.box(m, Vector3.new(5, 2.4, 2.6), CFrame.new(spot + Vector3.new(0, 1.2, 0)), C(150, 70, 40), Enum.Material.WoodPlanks)
			local canopy = WLib.box(m, Vector3.new(6, 0.4, 3.6), CFrame.new(spot + Vector3.new(0, 5.6, 0)), C(220, 60, 90), Enum.Material.Fabric, { CanCollide = false })
			for _, dx in { -2.6, 2.6 } do
				WLib.box(m, Vector3.new(0.3, 5.6, 0.3), CFrame.new(spot + Vector3.new(dx, 2.8, -1.4)), C(60, 50, 40), Enum.Material.Wood)
			end
			local bulb = WLib.box(m, Vector3.new(1, 1, 1), CFrame.new(spot + Vector3.new(0, 4.8, 0)), C(255, 220, 130), Enum.Material.Neon, { CanCollide = false })
			local light = Instance.new("PointLight")
			light.Range, light.Brightness, light.Color, light.Shadows = 18, 1.4, C(255, 210, 130), false
			light.Parent = bulb
			local npc = WLib.npc(m, CFrame.lookAt(spot + Vector3.new(0, 0, 3.2), spot + Vector3.new(0, 0, 8)), NIGHT_NAMES[i], "vendor", {
				tag = NIGHT_NAMES[i] .. " (night only!)",
				action = "Buy Night Snack (Rs 30)",
				onTalk = function(player)
					if not State.spend(player, 30) then
						WLib.note(player, "A night snack costs Rs 30.", C(255, 150, 120))
						return
					end
					WLib.give(player, SNACKS[math.random(#SNACKS)], 1, "night special")
					pcall(function()
						require(script.Parent.Loot).lucky[player] = os.clock() + 60
					end)
					WLib.note(player, "Night luck! Better loot for 60 seconds.", C(190, 150, 255))
				end,
			})
			WLib.voice(npc, "vendor")
			_ = canopy
			table.insert(nightVendors, m)
		end
	end
end

local function clearNightVendors()
	for _, m in nightVendors do
		m:Destroy()
	end
	table.clear(nightVendors)
end

-- ===== flood + wet roads =====
local function floodTargets()
	local out = {}
	local world = workspace:FindFirstChild("World")
	local plaza = world and world:FindFirstChild("ChowkPlaza")
	local road = world and world:FindFirstChild("BazaarRoad")
	if plaza then
		table.insert(out, { cf = CFrame.new(0, -0.6, 0) * CFrame.Angles(0, 0, math.rad(90)), size = Vector3.new(0.3, 118, 118), shape = Enum.PartType.Cylinder })
		table.insert(wetParts, plaza)
	end
	if road then
		table.insert(out, { cf = CFrame.new(0, -0.6, -120), size = Vector3.new(36, 0.3, 140), shape = Enum.PartType.Block })
		table.insert(wetParts, road)
	end
	return out
end

local function raiseFlood(on)
	if on and #flood == 0 then
		local folder = WLib.folder("MonsoonFlood")
		for _, t in floodTargets() do
			local w = Instance.new("Part")
			w.Name = "FloodWater"
			w.Anchored = true
			w.CanCollide = false
			w.CanQuery = false
			w.CanTouch = false
			w.CastShadow = false
			w.Shape = t.shape
			w.Size = t.size
			w.CFrame = t.cf
			w.Color = C(70, 100, 120)
			w.Material = Enum.Material.Glass
			w.Reflectance = 0.25
			w.Transparency = 0.3
			w.Parent = folder
			table.insert(flood, w)
			local up = t.cf + Vector3.new(0, 1.6, 0)
			TweenService:Create(w, TweenInfo.new(18, Enum.EasingStyle.Sine), { CFrame = up }):Play()
		end
		for _, p in wetParts do
			TweenService:Create(p, TweenInfo.new(10), { Reflectance = 0.3 }):Play()
		end
	elseif not on then
		for _, w in flood do
			local down = w.CFrame - Vector3.new(0, 1.4, 0)
			TweenService:Create(w, TweenInfo.new(20, Enum.EasingStyle.Sine), { CFrame = down }):Play()
			task.delay(21, function()
				w:Destroy()
			end)
		end
		table.clear(flood)
		for _, p in wetParts do
			TweenService:Create(p, TweenInfo.new(15), { Reflectance = 0 }):Play()
		end
		table.clear(wetParts)
	end
end

-- ===== crashing waves (monsoon) =====
-- A half-round wall of water with a foam crest rolls across the plaza or bazaar road, shoves people it passes, then
-- crashes with a spray of foam. Cheap: three anchored parts and a few emitters per wave, destroyed at the end.
local function foamEmitter(parent, rate)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(C(235, 245, 255))
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 8) })
	e.Lifetime = NumberRange.new(0.8, 1.6)
	e.Speed = NumberRange.new(10, 22)
	e.SpreadAngle = Vector2.new(60, 60)
	e.EmissionDirection = Enum.NormalId.Top
	e.Rate = rate
	e.Enabled = false
	e.Parent = parent
	return e
end

local function spawnWave(startPos, dir, width, dist, secs)
	local folder = WLib.folder("MonsoonFlood")
	local h = 7
	local right = dir:Cross(Vector3.yAxis)
	local function mk(name, size, color, transp, mat)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Shape = Enum.PartType.Cylinder
		p.Size = size
		p.Color = color
		p.Material = mat or Enum.Material.Glass
		p.Transparency = transp
		p.Parent = folder
		return p
	end
	local body = mk("WaveBody", Vector3.new(width, h * 2, h * 2), C(60, 110, 140), 0.25)
	local foam = mk("WaveFoam", Vector3.new(width, h * 0.9, h * 0.9), C(240, 248, 255), 0.1, Enum.Material.SmoothPlastic)
	local emitters = {}
	for i = 0, 4 do
		local a = Instance.new("Attachment")
		a.Position = Vector3.new(-width / 2 + width * i / 4, 0, 0)
		a.Parent = foam
		table.insert(emitters, foamEmitter(a, 40))
	end
	local function place(d, bodyScale, crash)
		local pos = startPos + dir * d
		local cf = CFrame.lookAt(pos, pos + dir)
		body.CFrame = cf * CFrame.new(0, 0, 0)
		body.Size = Vector3.new(width, h * 2 * bodyScale, h * 2 * bodyScale)
		foam.CFrame = cf * CFrame.new(0, h * bodyScale * 0.85, -h * 0.3 + (crash or 0))
	end
	place(0, 0.3)
	for _, e in emitters do
		e.Enabled = true
	end
	local hit = {}
	local t0 = os.clock()
	local crashAt = dist * 0.82
	local conn
	conn = game:GetService("RunService").Heartbeat:Connect(function()
		local t = (os.clock() - t0) / secs
		if t >= 1 then
			conn:Disconnect()
			return
		end
		local d = dist * t
		-- grows as it rolls in, collapses in the last stretch
		local scale = d < crashAt and (0.3 + 0.7 * math.min(1, d / (dist * 0.35))) or math.max(0.1, 1 - (d - crashAt) / (dist - crashAt) * 0.9)
		place(d, scale, d >= crashAt and (d - crashAt) * 0.5 or 0)
		local center = startPos + dir * d
		for _, pl in Players:GetPlayers() do
			local r = WLib.rootOf(pl)
			if r and not hit[pl] then
				local rel = r.Position - center
				if math.abs(rel:Dot(dir)) < 7 and math.abs(rel:Dot(right)) < width / 2 and rel.Y < 14 then
					hit[pl] = true
					local mass = r.AssemblyMass
					r:ApplyImpulse(dir * mass * 55 + Vector3.new(0, mass * 38, 0))
					WR.Toast:FireClient(pl, "SPLASH! The monsoon wave got you.", "blue")
				end
			end
		end
	end)
	task.delay(secs * 0.82, function()
		for _, e in emitters do
			e:Emit(25)
		end
		WR.Weather:FireAllClients("wave", startPos + dir * crashAt)
		-- loose floaters (boats, ducks) get thrown
		for _, part in folder:GetChildren() do
			if part:IsA("Model") and part.PrimaryPart and not part.PrimaryPart.Anchored then
				if (part.PrimaryPart.Position - (startPos + dir * crashAt)).Magnitude < width / 2 then
					part.PrimaryPart:ApplyImpulse(dir * part.PrimaryPart.AssemblyMass * 40 + Vector3.new(0, part.PrimaryPart.AssemblyMass * 30, 0))
				end
			end
		end
	end)
	task.delay(secs + 1.5, function()
		for _, e in emitters do
			e.Enabled = false
		end
		TweenService:Create(foam, TweenInfo.new(1), { Transparency = 1 }):Play()
		TweenService:Create(body, TweenInfo.new(1), { Transparency = 1 }):Play()
		task.wait(1.5)
		body:Destroy()
		foam:Destroy()
	end)
end

-- send a wave rolling toward whoever is standing on the plaza or the bazaar road
local function waveNear(root, secs)
	local p = root.Position
	local dir, width
	if math.abs(p.X) < 22 and p.Z < -50 and p.Z > -190 then
		dir, width = Vector3.new(0, 0, 1), 34
	elseif p.Magnitude < 62 then
		dir = math.random() < 0.5 and Vector3.new(1, 0, 0) or Vector3.new(0, 0, 1)
		if math.random() < 0.5 then
			dir = -dir
		end
		width = 46
	else
		return false
	end
	spawnWave(Vector3.new(p.X, 0.5, p.Z) - dir * 70, dir, width, 150, secs or 8)
	return true
end

function WWeather.sendWave(player)
	local r = WLib.rootOf(player)
	return r and waveNear(r, 8)
end

-- ===== umbrella-parachute loot + floating boats =====
local function streetPoint()
	local pl = Players:GetPlayers()
	if #pl == 0 then
		return nil
	end
	local root = WLib.rootOf(pl[math.random(#pl)])
	if not root then
		return nil
	end
	local a = math.random() * math.pi * 2
	local d = 20 + math.random() * 45
	return Vector3.new(root.Position.X + math.cos(a) * d, 0, root.Position.Z + math.sin(a) * d)
end

local UMB = { C(230, 60, 80), C(250, 190, 40), C(60, 150, 230), C(90, 190, 110), C(180, 90, 220) }

local function spawnUmbrellaDrop()
	if drops >= 5 then
		return
	end
	local p = streetPoint()
	if not p or not WLib.free(p + Vector3.new(0, 4, 0), Vector3.new(3, 8, 3)) then
		return
	end
	drops += 1
	local gold = math.random() < 0.06
	local col = gold and C(255, 205, 60) or UMB[math.random(#UMB)]
	local m = Instance.new("Model")
	m.Name = "UmbrellaDrop"
	local crate = WLib.box(m, Vector3.new(2.4, 2, 2.4), CFrame.new(p.X, 70, p.Z), C(150, 108, 60), Enum.Material.WoodPlanks, { CanCollide = false })
	local canopy = WLib.ball(m, 9, CFrame.new(p.X, 78, p.Z), col, Enum.Material.Fabric, { CanCollide = false })
	canopy.Size = Vector3.new(9, 4, 9)
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2
		WLib.box(m, Vector3.new(0.12, 8, 0.12), CFrame.lookAt(Vector3.new(p.X, 74, p.Z) + Vector3.new(math.cos(a) * 2, 0, math.sin(a) * 2), Vector3.new(p.X, 71, p.Z)), C(40, 40, 44), Enum.Material.Metal, { CanCollide = false })
	end
	Util.billboard(crate, gold and "GOLDEN UMBRELLA DROP" or "UMBRELLA DROP", { y = 3, w = 260, h = 36, color = gold and C(255, 230, 90) or C(255, 255, 255), maxDist = 90 })
	m.Parent = WLib.folder("MonsoonFlood")
	local land = CFrame.new(p.X, 1.5, p.Z)
	local ti = TweenInfo.new(16, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	for _, part in m:GetChildren() do
		if part:IsA("BasePart") then
			TweenService:Create(part, ti, { CFrame = part.CFrame - Vector3.new(0, 70 - 1.5 + (part == crate and 0 or 0), 0) }):Play()
		end
	end
	task.delay(17, function()
		if not m.Parent then
			return
		end
		local taken = false
		local pp = Util.prompt(crate, "Open Drop", "Umbrella crate", { hold = 0.3, dist = 11 })
		pp.Triggered:Connect(function(player)
			if taken then
				return
			end
			taken = true
			pp:Destroy()
			local Loot = require(script.Parent.Loot)
			local id = Loot.roll(2, player)
			WLib.give(player, id, 1, "monsoon drop")
			local umb = gold and "golden_umbrella" or (math.random() < 0.35 and "monsoon_umbrella" or nil)
			if umb then
				WLib.give(player, umb, 1)
			end
			State.pay(player, math.random(30, 90), "Monsoon drop!")
			task.delay(0.5, function()
				m:Destroy()
			end)
		end)
		task.delay(75, function()
			if m.Parent then
				m:Destroy()
			end
		end)
	end)
	m.Destroying:Connect(function()
		drops = math.max(0, drops - 1)
	end)
	_ = land
end

local function spawnBoat()
	local x = math.random(-10, 10)
	local m = Instance.new("Model")
	m.Name = "PaperBoat"
	local duck = math.random() < 0.1
	local hull = WLib.box(m, Vector3.new(3.6, 1.4, 2), CFrame.new(x, 1.4, -62), duck and C(255, 220, 50) or C(250, 250, 245), Enum.Material.SmoothPlastic, { CanCollide = false })
	if duck then
		WLib.ball(m, 1.6, CFrame.new(x + 1, 2.6, -62), C(255, 225, 60), Enum.Material.SmoothPlastic, { CanCollide = false })
	else
		local sail = WLib.box(m, Vector3.new(0.2, 2.2, 1.8), CFrame.new(x, 3, -62), C(255, 255, 255), Enum.Material.SmoothPlastic, { CanCollide = false })
		_ = sail
	end
	Util.billboard(hull, duck and "GIANT RUBBER DUCK" or "PAPER BOAT", { y = 2, w = 200, h = 34, color = C(255, 255, 255), maxDist = 60 })
	m.Parent = WLib.folder("MonsoonFlood")
	local pp = Util.prompt(hull, "Grab Boat", duck and "Rubber Duck" or "Paper Boat", { hold = 0.2, dist = 10 })
	local taken = false
	pp.Triggered:Connect(function(player)
		if taken then
			return
		end
		taken = true
		WLib.give(player, duck and "rubber_duck" or "paper_boat", 1)
		m:Destroy()
	end)
	local dur = 36
	for _, part in m:GetChildren() do
		if part:IsA("BasePart") then
			TweenService:Create(part, TweenInfo.new(dur, Enum.EasingStyle.Linear), { CFrame = part.CFrame + Vector3.new(math.random(-8, 8), 0, -150) }):Play()
		end
	end
	task.delay(dur, function()
		if m.Parent then
			m:Destroy()
		end
	end)
end

-- ===== state machine =====
local function setWeather(state, announce)
	local prev = WWeather.state
	if prev == state then
		return
	end
	WWeather.state = state
	workspace:SetAttribute("Weather", state)
	WR.Weather:FireAllClients("state", state)
	local goal = { monsoon = state == "monsoon" and 1 or 0, smog = state == "smog" and 1 or 0, heat = state == "heat" and 1 or 0 }
	task.spawn(function()
		for _ = 1, 30 do
			for k, v in goal do
				wx[k] += (v - wx[k]) * 0.14
			end
			task.wait(0.5)
		end
		for k, v in goal do
			wx[k] = v
		end
	end)
	if announce then
		WR.Toast:FireAllClients(announce, state == "monsoon" and "blue" or "orange")
	end
	if state == "monsoon" then
		raiseFlood(true)
	elseif prev == "monsoon" then
		raiseFlood(false)
	end
end
WWeather.set = setWeather

function WWeather.startMonsoon()
	if WWeather.state == "monsoon" then
		return
	end
	setWeather("monsoon", "THE MONSOON HAS ARRIVED! Streets flood, umbrella crates drop from the sky, and loot luck is boosted.")
	monsoonUntil = os.clock() + MONSOON_LEN
end

function WWeather.init()
	task.wait(7)
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	base = {
		Brightness = Lighting.Brightness, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient, FogEnd = Lighting.FogEnd,
		FogColor = Lighting.FogColor, Exposure = Lighting.ExposureCompensation,
		AtmoDensity = atmo and atmo.Density, AtmoHaze = atmo and atmo.Haze, AtmoColor = atmo and atmo.Color,
	}
	workspace:SetAttribute("Weather", "clear")
	local folder = WLib.folder("NightLife")
	pcall(buildLanterns, folder)

	-- luck: monsoon + smog roll loot twice. Heat wave: stall customers tip more.
	local Loot = require(script.Parent.Loot)
	local origRoll = Loot.roll
	Loot.roll = function(minOrder, player)
		local id = origRoll(minOrder, player)
		local st = WWeather.state
		if st == "monsoon" or (st == "smog" and math.random() < 0.3) then
			local id2 = origRoll(minOrder, player)
			local a, b = Config.Items[id], Config.Items[id2]
			if a and b and Config.Rarities[b.rarity].order > Config.Rarities[a.rarity].order then
				return id2
			end
		end
		return id
	end
	WLib.onServed(function(player)
		if WWeather.state == "heat" then
			local p = State.get(player)
			if p then
				State.pay(player, math.floor(Config.Tiers[p.tier].serve * 0.5), "Heat wave tip!")
			end
		end
	end)

	Players.PlayerAdded:Connect(function(pl)
		task.wait(3)
		WR.Weather:FireClient(pl, "state", WWeather.state)
	end)

	-- main loop
	local last = os.clock()
	local wasNight, lampsOn = nil, nil
	local nextRandom = os.clock() + 420
	local nextDrop, nextBoat, nextWave = 0, 0, os.clock() + 12
	local warned = false
	while true do
		task.wait(1)
		local now = os.clock()
		local dt = now - last
		last = now
		WWeather.hour = (WWeather.hour + dt * 24 / DAY_SECONDS) % 24
		workspace:SetAttribute("Hour", WWeather.hour)
		Lighting.ClockTime = WWeather.hour
		applyLighting()
		local night = WWeather.hour >= 19 or WWeather.hour < 5.5
		if night ~= wasNight then
			wasNight = night
			if night then
				pcall(spawnNightVendors, folder)
				WR.Toast:FireAllClients("Night falls. Lanterns light the streets and night vendors open.", "purple")
			else
				clearNightVendors()
				if WWeather.hour > 5 then
					WR.Toast:FireAllClients("Sunrise over Mumbai. Night vendors have gone home.", "yellow")
				end
			end
		end
		local wantLamps = WWeather.hour >= 18 or WWeather.hour < 6
		if wantLamps ~= lampsOn then
			lampsOn = wantLamps
			setNight(wantLamps)
		end
		-- schedule
		if WWeather.state ~= "monsoon" then
			if not warned and now > nextMonsoon - 30 then
				warned = true
				WR.Toast:FireAllClients("Dark clouds are gathering... MONSOON in 30 seconds!", "blue")
			end
			if now >= nextMonsoon then
				warned = false
				WWeather.startMonsoon()
				nextMonsoon = now + MONSOON_EVERY
			elseif now >= nextRandom then
				nextRandom = now + 360 + math.random() * 240
				local roll = math.random()
				if WWeather.state ~= "clear" then
					setWeather("clear", "The air clears up.")
				elseif roll < 0.35 then
					setWeather("smog", "Smog day: visibility is low but scrap is richer.")
				elseif roll < 0.6 then
					setWeather("heat", "Heat wave! Thirsty customers tip +50%.")
				end
			end
		else
			if now >= monsoonUntil then
				setWeather("clear", "The monsoon fades. Streets drain. Dry again... mostly.")
			else
				if now >= nextDrop then
					nextDrop = now + 9 + math.random() * 6
					pcall(spawnUmbrellaDrop)
				end
				if now >= nextBoat then
					nextBoat = now + 7 + math.random() * 6
					pcall(spawnBoat)
				end
				if now >= nextWave then
					nextWave = now + 22 + math.random() * 14
					local list = Players:GetPlayers()
					local pl = list[math.random(math.max(1, #list))]
					local r = pl and WLib.rootOf(pl)
					if r and waveNear(r, 8) and math.random() < 0.5 then
						task.delay(4, function()
							local r2 = WLib.rootOf(pl)
							if r2 then
								waveNear(r2, 8)
							end
						end)
					end
				end
			end
		end
	end
end

return WWeather
