-- Rooftop Run + Cloud Island: a spiral stair at the top of the Tin-Roof Colony leads to a floating-block parkour
-- course (about 2-3 minutes) that climbs to a cloud island. Up there the spin dealers give boosted rare odds, the
-- Sky Boutique sells exclusive outfits, and loot luck is better. Falling is safe: you drop back to your last checkpoint.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local Util = require(script.Parent.Util)
local State = require(script.Parent.State)
local Pois = require(script.Parent.Pois)
local Spinners = require(script.Parent.Spinners)

local Sky = {}
local C = Color3.fromRGB

local STEPS, STEP_RISE = 24, 1.1
local LAND_Y = STEPS * STEP_RISE -- top of the landing platform
local SPIRAL_R = 44
local BLOCKS = 64
local CP_EVERY = 16
local ISLAND_R = 30

Sky.landing = nil -- Vector3 standing spot on the landing
Sky.checkpoints = {} -- { pos = Vector3 (standing spot), label }
Sky.islandCenter = nil -- Vector3 (top surface, centre)
Sky.exit = nil -- Vector3 ground spot at the foot of the stairs
Sky.ready = false

local active = {} -- [Player] = checkpoint index (0 = landing)

local PALETTE = { C(255, 150, 30), C(0, 150, 150), C(230, 70, 130), C(70, 80, 190), C(240, 190, 50), C(90, 170, 90) }

local function part(props, parent)
	return Util.part(props, parent)
end

local function ball(parent, pos, d, color, transp)
	return part({ Shape = Enum.PartType.Ball, Size = Vector3.new(d, d, d), CFrame = CFrame.new(pos), Color = color or C(255, 255, 255), Material = Enum.Material.SmoothPlastic, Transparency = transp or 0, CanCollide = false, CastShadow = false }, parent)
end

-- somewhere in the Tin-Roof Colony with clear ground for the stair and clear air for the spiral
local function findSpot()
	local params = OverlapParams.new()
	local best, bestD
	for x = -300, -130, 20 do
		for z = -300, 30, 20 do
			local o = Vector3.new(x, 0, z)
			local cc = o + Vector3.new(SPIRAL_R, 0, 0)
			local stairClear = #workspace:GetPartBoundsInBox(CFrame.new(o + Vector3.new(-6, 14.5, 0)), Vector3.new(30, 27, 22), params) == 0
			if stairClear then
				local airClear = #workspace:GetPartBoundsInBox(CFrame.new(cc + Vector3.new(0, 70, 0)), Vector3.new(104, 80, 104), params) == 0
				if airClear then
					local d = (Vector3.new(x, 0, z) - Vector3.new(-100, 0, -20)).Magnitude
					if not bestD or d < bestD then
						best, bestD = o, d
					end
				end
			end
		end
	end
	if not best then
		warn("[Sky] no clear spot found in the colony, using the fallback")
	end
	return best or Vector3.new(-250, 0, -140)
end

local function crumble(p, home)
	local busy = false
	p.Touched:Connect(function(hit)
		if busy or not hit.Parent or not hit.Parent:FindFirstChildOfClass("Humanoid") then
			return
		end
		busy = true
		TweenService:Create(p, TweenInfo.new(0.7), { Color = C(220, 60, 40) }):Play()
		task.wait(0.8)
		TweenService:Create(p, TweenInfo.new(0.35), { Transparency = 1 }):Play()
		task.wait(0.35)
		p.CanCollide = false
		task.wait(3.5)
		p.Color, p.CanCollide = home, true
		TweenService:Create(p, TweenInfo.new(0.4), { Transparency = 0 }):Play()
		busy = false
	end)
end

local function flag(parent, pos, color)
	part({ Size = Vector3.new(0.4, 9, 0.4), CFrame = CFrame.new(pos + Vector3.new(0, 4.5, 0)), Color = C(235, 235, 230), Material = Enum.Material.Metal, CanCollide = false }, parent)
	part({ Size = Vector3.new(4.5, 2.6, 0.2), CFrame = CFrame.new(pos + Vector3.new(2.3, 7.6, 0)), Color = color, Material = Enum.Material.Fabric, CanCollide = false }, parent)
end

local function buildStairs(folder, o)
	local pc = o + Vector3.new(-14, 0, 0) -- stair pillar
	part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(LAND_Y, 6, 6), CFrame = CFrame.new(pc + Vector3.new(0, LAND_Y / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = C(150, 110, 80), Material = Enum.Material.Brick }, folder)
	for i = 1, STEPS do
		local a = math.rad((i - STEPS) * 15)
		local pos = pc + Vector3.new(math.cos(a) * 7.5, i * STEP_RISE - STEP_RISE / 2, math.sin(a) * 7.5)
		part({ Size = Vector3.new(6, STEP_RISE, 4.4), CFrame = CFrame.new(pos) * CFrame.Angles(0, -a, 0), Color = PALETTE[(i % #PALETTE) + 1], Material = Enum.Material.WoodPlanks }, folder)
	end
	-- landing slab, a support post and a sign
	local land = part({ Size = Vector3.new(12, 1, 12), CFrame = CFrame.new(o.X, LAND_Y - 0.5, o.Z), Color = C(240, 190, 50), Material = Enum.Material.WoodPlanks }, folder)
	part({ Size = Vector3.new(2.4, LAND_Y, 2.4), CFrame = CFrame.new(o.X + 4, LAND_Y / 2, o.Z + 4), Color = C(120, 90, 70), Material = Enum.Material.Wood }, folder)
	flag(folder, o + Vector3.new(-3.5, LAND_Y, 4), C(255, 150, 30))
	local sign = part({ Size = Vector3.new(11, 3.4, 0.5), CFrame = CFrame.new(o.X, LAND_Y + 5, o.Z - 6) * CFrame.Angles(0, math.pi, 0), Color = C(30, 22, 40), Material = Enum.Material.SmoothPlastic, CanCollide = false }, folder)
	Util.billboard(sign, "ROOFTOP RUN\nParkour to the Cloud Island", { y = 0, w = 340, h = 90, color = C(255, 210, 90), maxDist = 160 })
	Util.billboard(land, "Falling is safe. You respawn at your last checkpoint.", { y = 3, w = 260, h = 40, color = C(220, 235, 255), maxDist = 40 })
	-- walk back down
	local post = part({ Size = Vector3.new(1.4, 3, 1.4), CFrame = CFrame.new(o.X - 3, LAND_Y + 1.5, o.Z - 4.5), Color = C(90, 160, 90), Material = Enum.Material.Wood, CanCollide = false }, folder)
	Util.prompt(post, "Climb down", "Leave the Rooftop Run", { dist = 8 }).Triggered:Connect(function(player)
		Sky.leave(player)
	end)
	-- floor-level welcome sign by the first step
	local gate = part({ Size = Vector3.new(10, 3, 0.5), CFrame = CFrame.new(o.X - 14 + 7.5, 5, o.Z + 5.5), Color = C(30, 22, 40), Material = Enum.Material.SmoothPlastic, CanCollide = false }, folder)
	Util.billboard(gate, "ROOFTOP RUN\nClimb up. 2-3 minutes to the Cloud Island!", { y = 0, w = 320, h = 70, color = C(255, 210, 90), maxDist = 90 })
	Pois.add("Rooftop Run (Cloud Island)", "☁️", o, "parkour")
	return land
end

local function buildBlocks(folder, cc, rng)
	local y = LAND_Y
	local theta = math.pi
	local list = {}
	for k = 1, BLOCKS do
		local spacing = rng:NextNumber(11, 12.8)
		local r = SPIRAL_R + math.sin(k * 1.3) * 3
		if k > BLOCKS - 8 then
			r = SPIRAL_R + (SPIRAL_R - 6 - SPIRAL_R) * ((k - (BLOCKS - 8)) / 8)
		end
		theta += spacing / r
		y += k == 1 and 2 or rng:NextNumber(1.8, 3.6)
		local pos = cc + Vector3.new(math.cos(theta) * r, y, math.sin(theta) * r)
		local face = CFrame.new(pos) * CFrame.Angles(0, -theta + math.pi / 2, 0) -- local Z runs along the spiral
		local isCp = k % CP_EVERY == 0 and k < BLOCKS
		local kind = "static"
		if not isCp and k > 3 and k < BLOCKS - 1 then
			local roll = rng:NextNumber()
			kind = roll < 0.22 and "crumble" or roll < 0.42 and "beam" or roll < 0.56 and "small" or "static"
		end
		local color = PALETTE[rng:NextInteger(1, #PALETTE)]
		local size = Vector3.new(7, 1.4, 7)
		if isCp then
			size, color = Vector3.new(12, 1.4, 12), C(90, 190, 110)
		elseif kind == "beam" then
			size = Vector3.new(3.2, 1.4, 9)
		elseif kind == "small" then
			size = Vector3.new(4.6, 1.4, 4.6)
		elseif k == BLOCKS then
			size, color = Vector3.new(9, 1.4, 9), C(255, 215, 90)
		end
		local b = part({ Size = size, CFrame = face, Color = color, Material = kind == "crumble" and Enum.Material.Slate or Enum.Material.WoodPlanks }, folder)
		b.Name = "Block" .. k
		if kind == "crumble" then
			b.Color = C(210, 170, 110)
			crumble(b, b.Color)
			part({ Size = Vector3.new(size.X + 0.2, 0.3, 0.5), CFrame = face * CFrame.new(0, 0.75, 0), Color = C(230, 80, 60), Material = Enum.Material.Neon, CanCollide = false }, folder)
		end
		-- a little cloud puff under every block
		ball(folder, pos + Vector3.new(0, -2.6, 0), rng:NextNumber(4.5, 6.5), C(255, 255, 255), 0.15)
		if isCp then
			local n = k // CP_EVERY
			flag(folder, pos + Vector3.new(4, 0.7, 4), PALETTE[n])
			Util.billboard(b, "Checkpoint " .. n, { y = 5, w = 200, h = 34, color = C(190, 255, 200), maxDist = 90 })
			table.insert(Sky.checkpoints, { pos = pos + Vector3.new(0, 3.5, 0), label = "Checkpoint " .. n })
		end
		table.insert(list, { pos = pos, theta = theta })
	end
	return list, y
end

local function buildIsland(folder, center, rng, arrival)
	-- center = top surface centre
	local disc = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, ISLAND_R * 2, ISLAND_R * 2), CFrame = CFrame.new(center - Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = C(250, 250, 255), Material = Enum.Material.SmoothPlastic }, folder)
	disc.Name = "IslandTop"
	-- fluffy rim and belly
	for i = 1, 30 do
		local a = i / 30 * math.pi * 2
		ball(folder, center + Vector3.new(math.cos(a) * (ISLAND_R - 1), -2.5 - rng:NextNumber(0, 2), math.sin(a) * (ISLAND_R - 1)), rng:NextNumber(9, 14), C(245, 247, 255), 0.05)
	end
	for _ = 1, 22 do
		local a, rr = rng:NextNumber(0, math.pi * 2), rng:NextNumber(0, ISLAND_R - 6)
		ball(folder, center + Vector3.new(math.cos(a) * rr, -rng:NextNumber(5, 11), math.sin(a) * rr), rng:NextNumber(10, 18), C(235, 240, 252), 0.1)
	end
	-- marigold garland round the edge, with a glow of warm light
	for i = 1, 48 do
		local a = i / 48 * math.pi * 2
		if math.abs(((a - arrival + math.pi) % (math.pi * 2)) - math.pi) > 0.3 then
			ball(folder, center + Vector3.new(math.cos(a) * (ISLAND_R - 2), 0.7, math.sin(a) * (ISLAND_R - 2)), 1.3, i % 2 == 0 and C(255, 150, 20) or C(255, 190, 40)).Material = Enum.Material.Neon
		end
	end
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness = C(255, 220, 160), 60, 1.2
	glow.Parent = disc
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkle.Rate, sparkle.Lifetime = 6, NumberRange.new(2, 4)
	sparkle.Speed, sparkle.SpreadAngle = NumberRange.new(0.5, 1.5), Vector2.new(180, 180)
	sparkle.Size = NumberSequence.new(0.5)
	sparkle.Color = ColorSequence.new(C(255, 230, 150))
	sparkle.Parent = disc
	-- welcome arch on the arrival side
	local ax, az = math.cos(arrival) * (ISLAND_R - 5), math.sin(arrival) * (ISLAND_R - 5)
	local arch = CFrame.new(center + Vector3.new(ax, 0, az)) * CFrame.Angles(0, -arrival + math.pi / 2, 0)
	for _, dx in { -5, 5 } do
		part({ Size = Vector3.new(1.4, 11, 1.4), CFrame = arch * CFrame.new(dx, 5.5, 0), Color = C(240, 190, 50), Material = Enum.Material.Wood, CanCollide = false }, folder)
	end
	local top = part({ Size = Vector3.new(13, 3.2, 0.8), CFrame = arch * CFrame.new(0, 11.5, 0), Color = C(30, 22, 40), Material = Enum.Material.SmoothPlastic, CanCollide = false }, folder)
	Util.billboard(top, "CLOUD BAZAAR", { y = 0, w = 340, h = 80, color = C(255, 215, 100), maxDist = 200 })
	-- a kite to ride home
	local kite = part({ Size = Vector3.new(4, 0.4, 5), CFrame = CFrame.new(center + Vector3.new(-ISLAND_R + 6, 4, 6)) * CFrame.Angles(0.5, 0.8, 0), Color = C(230, 70, 130), Material = Enum.Material.Fabric, CanCollide = false }, folder)
	Util.billboard(kite, "Kite ride home", { y = 3, w = 200, h = 30, color = C(255, 230, 240), maxDist = 40 })
	Util.prompt(kite, "Ride kite", "Fly back to the slum", { hold = 0.4, dist = 10 }).Triggered:Connect(function(player)
		Sky.leave(player)
	end)
	-- the sky dealers (banners face +z, so they stand in a row north of the centre)
	local spots = {
		{ "sky_fashion", "fashion", center + Vector3.new(-14, 0, -12), "Sky Boutique Begum", "vendor" },
		{ "sky_arms", "arms", center + Vector3.new(0, 0, -15), "Cloud Arms Dealer", "thug" },
		{ "sky_weapons", "weapons", center + Vector3.new(14, 0, -12), "Cloud Weapon Walla", "thug" },
	}
	for _, s in spots do
		Spinners.addSky(s[1], s[2], s[3], s[4], s[5])
	end
	-- the local luck bonus (Loot.roll reads these)
	workspace:SetAttribute("SkyIsland", center)
	workspace:SetAttribute("SkyIslandR", ISLAND_R + 4)
	Pois.add("Cloud Bazaar", "☁️", Vector3.new(center.X, 0, center.Z), "parkour")
end

local function hrpOf(player)
	local ch = player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart")
end

function Sky.leave(player)
	active[player] = nil
	local root = hrpOf(player)
	if root and Sky.exit then
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.new(Sky.exit + Vector3.new(0, 4, 0))
	end
end

-- teleport helper for demos
function Sky.goto(player, pos)
	local root = hrpOf(player)
	if root then
		pcall(function()
			player:RequestStreamAroundAsync(pos, 3)
		end)
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
	end
end

local function watch(cc, o)
	local landing = Sky.landing
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.2 then
			return
		end
		acc = 0
		for _, player in Players:GetPlayers() do
			local root = hrpOf(player)
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 then
				local pos = root.Position
				local idx = active[player]
				local flat = Vector3.new(pos.X - landing.X, 0, pos.Z - landing.Z).Magnitude
				if not idx and flat < 7 and math.abs(pos.Y - landing.Y) < 5 then
					idx = 0
					active[player] = 0
					State.notify(player, "Rooftop Run started! Checkpoints save your progress.", C(255, 220, 120))
				end
				if idx then
					for i, cp in Sky.checkpoints do
						if i > idx and Vector3.new(pos.X - cp.pos.X, 0, pos.Z - cp.pos.Z).Magnitude < 7 and math.abs(pos.Y - cp.pos.Y) < 5 then
							idx = i
							active[player] = i
							State.notify(player, cp.label .. " reached!", C(150, 255, 170))
						end
					end
					local base = idx == 0 and landing or Sky.checkpoints[idx].pos
					local nearCourse = Vector3.new(pos.X - cc.X, 0, pos.Z - cc.Z).Magnitude < 80
					if nearCourse and (pos.Y < base.Y - 26 or (pos.Y < 8 and base.Y > 20)) then
						root.AssemblyLinearVelocity = Vector3.zero
						root.CFrame = CFrame.new(base + Vector3.new(0, 3, 0))
						State.notify(player, "Whoops! Back to your checkpoint. No penalty.", C(255, 200, 120))
					end
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(pl)
		active[pl] = nil
	end)
	local function hook(pl)
		pl.CharacterAdded:Connect(function()
			active[pl] = nil
		end)
	end
	Players.PlayerAdded:Connect(hook)
	for _, pl in Players:GetPlayers() do
		hook(pl)
	end
end

function Sky.init()
	local folder = Instance.new("Folder")
	folder.Name = "SkyParkour"
	local o = findSpot()
	local cc = o + Vector3.new(SPIRAL_R, 0, 0)
	local rng = Random.new(2026)
	buildStairs(folder, o)
	Sky.landing = Vector3.new(o.X, LAND_Y + 3, o.Z)
	Sky.exit = Vector3.new(o.X - 14 + 7.5, 3, o.Z + 4)
	local blocks, topY = buildBlocks(folder, cc, rng)
	local last = blocks[#blocks]
	Sky.islandCenter = Vector3.new(cc.X, topY, cc.Z)
	buildIsland(folder, Sky.islandCenter, rng, last.theta)
	table.insert(Sky.checkpoints, { pos = Sky.islandCenter + Vector3.new(0, 3.5, 0) + Vector3.new(math.cos(last.theta), 0, math.sin(last.theta)) * 22, label = "Cloud Island" })
	folder.Parent = workspace
	Sky.ready = true
	watch(cc, o)
	-- Tell clients nothing special: prompts and billboards stream like the rest of the world
	CollectionService:AddTag(folder, "SkyParkour")
	CollectionService:AddTag(folder, "PerfTune")
end

-- Showcase: Sky.demo(player, "parkour" | "cloud"), a cinematic hop through the course or around the island
function Sky.demo(player, which)
	if not Sky.ready then
		return
	end
	active[player] = nil
	R.Tour:FireClient(player, "begin")
	local function shot(pos, secs)
		Sky.goto(player, pos)
		task.wait(1.5)
		R.Tour:FireClient(player, "shot", pos, secs)
		task.wait(secs)
	end
	if which == "parkour" then
		shot(Sky.landing, 3.5)
		for i = 1, #Sky.checkpoints - 1 do
			shot(Sky.checkpoints[i].pos, 3.5)
		end
	else
		local c = Sky.islandCenter
		shot(c + Vector3.new(0, 3, 14), 4)
		shot(c + Vector3.new(0, 3, -4), 5)
		shot(c + Vector3.new(-14, 3, -8), 4)
	end
	R.Tour:FireClient(player, "end")
end

return Sky
