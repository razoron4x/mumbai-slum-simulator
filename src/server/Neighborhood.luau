-- A dense, rundown, overcrowded district: lanes lined with stalls, blocks of shacks and chawl
-- buildings with alleys to hide in, heavy smog, chimney smoke, litter, and junk piles to dig through.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Extras = require(script.Parent.Extras)
local Litter = require(script.Parent.Litter)
local Shops = require(script.Parent.Shops)

local Neighborhood = {}

local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local WALLS = {
	C(196, 150, 110), C(170, 120, 90), C(200, 190, 160), C(130, 150, 140), C(190, 110, 90),
	C(150, 140, 170), C(210, 170, 90), C(110, 140, 170), C(120, 160, 120), C(205, 140, 150),
}
local ROOFS = { C(120, 80, 60), C(90, 90, 95), C(140, 70, 50), C(100, 110, 100), C(80, 75, 70) }
local TARPS = { C(50, 110, 200), C(230, 120, 40), C(60, 150, 90), C(200, 60, 70), C(230, 200, 60) }
local MATS = { Enum.Material.Concrete, Enum.Material.Brick, Enum.Material.Slate, Enum.Material.Concrete }

-- lanes (rectangles) the buildings must stay out of
Neighborhood.stalls = {} -- { pos, toLane } for haggling pairs
Neighborhood.roads = {
	{ name = "Spice Lane", x1 = -81, x2 = -69, z1 = -330, z2 = -60 },
	{ name = "Chor Bazaar Lane", x1 = -250, x2 = 60, z1 = -242, z2 = -228 },
	{ name = "Dabba Lane", x1 = -250, x2 = -62, z1 = -36, z2 = -24 },
	{ name = "Bazaar Lane North", x1 = -12, x2 = 12, z1 = -330, z2 = -185 },
}
local rects = {} -- building footprints

local function onRoad(x, z, margin)
	for _, r in Neighborhood.roads do
		if x > r.x1 - margin and x < r.x2 + margin and z > r.z1 - margin and z < r.z2 + margin then
			return true
		end
	end
	return false
end

local function inRect(x, z)
	for _, r in rects do
		if x > r.x1 and x < r.x2 and z > r.z1 and z < r.z2 then
			return true
		end
	end
	return false
end

local function awayFromRiver(x, z)
	return x > Extras.riverX(z) - 20
end

local function pick(rng, t)
	return t[rng:NextInteger(1, #t)]
end

local function chimney(folder, rng, cf, h, w)
	if rng:NextNumber() < 0.45 then
		local ch = Util.part({ Size = Vector3.new(1.2, 3, 1.2), Color = C(90, 70, 60), Material = Enum.Material.Brick, CFrame = cf * CFrame.new(rng:NextNumber(-w / 3, w / 3), h + 2, 0) }, folder)
		Util.smoke(ch, 3, 0.35, C(105, 100, 95))
	end
end

local function shack(folder, rng, x, z, w, d)
	local h = rng:NextInteger(6, 10)
	local wall = pick(rng, WALLS)
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(rng:NextNumber(-5, 5)), 0)
	Util.part({ Size = Vector3.new(w, h, d), Color = wall, Material = pick(rng, MATS), CFrame = cf * CFrame.new(0, h / 2, 0) }, folder)
	Util.part({ Size = Vector3.new(w + 1.2, 0.4, d + 1.2), Color = pick(rng, ROOFS), Material = Enum.Material.CorrodedMetal, CFrame = cf * CFrame.new(0, h + 0.4, 0) * CFrame.Angles(math.rad(rng:NextNumber(-7, 7)), 0, 0) }, folder)
	Util.part({ Size = Vector3.new(2.2, 4, 0.3), Color = C(35, 28, 25), CanCollide = false, CFrame = cf * CFrame.new(rng:NextNumber(-w / 3, w / 3), 2, d / 2 + 0.05) }, folder)
	Util.part({ Size = Vector3.new(1.8, 1.6, 0.3), Color = C(255, 220, 140), Material = Enum.Material.Neon, CanCollide = false, CFrame = cf * CFrame.new(rng:NextNumber(-w / 3, w / 3), h - 2.2, -d / 2 - 0.05) }, folder)
	if rng:NextNumber() < 0.4 then
		local h2 = rng:NextInteger(4, 6)
		Util.part({ Size = Vector3.new(w - 2, h2, d - 2), Color = pick(rng, WALLS), Material = Enum.Material.Brick, CFrame = cf * CFrame.new(rng:NextNumber(-1, 1), h + 0.6 + h2 / 2, 0) }, folder)
		Util.part({ Size = Vector3.new(w, 0.4, d), Color = pick(rng, ROOFS), Material = Enum.Material.CorrodedMetal, CFrame = cf * CFrame.new(0, h + h2 + 1, 0) }, folder)
		chimney(folder, rng, cf, h + h2, w)
	else
		chimney(folder, rng, cf, h, w)
	end
	if rng:NextNumber() < 0.5 then
		Util.part({ Size = Vector3.new(w * 0.7, 0.2, d * 0.8), Color = pick(rng, TARPS), Material = Enum.Material.Fabric, CFrame = cf * CFrame.new(0, h + 1, 0) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-12, 12))) }, folder)
	end
	if rng:NextNumber() < 0.3 then
		for i = -2, 2 do
			Util.part({ Size = Vector3.new(1, 1.6, 0.1), Color = pick(rng, TARPS), Material = Enum.Material.Fabric, CanCollide = false, CFrame = cf * CFrame.new(i * 1.6, h - 1, d / 2 + 1.2) }, folder)
		end
	end
	table.insert(rects, { x1 = x - w / 2 - 1.5, x2 = x + w / 2 + 1.5, z1 = z - d / 2 - 1.5, z2 = z + d / 2 + 1.5 })
end

-- Taller apartment block with balconies, windows, a water tank
local function chawl(folder, rng, x, z, w, d)
	local floors = rng:NextInteger(3, 5)
	local fh = 5
	local cf = CFrame.new(x, 0, z)
	local wall = pick(rng, WALLS)
	Util.part({ Size = Vector3.new(w, floors * fh, d), Color = wall, Material = pick(rng, MATS), CFrame = cf * CFrame.new(0, floors * fh / 2, 0) }, folder)
	for f = 1, floors do
		local y = (f - 1) * fh
		Util.part({ Size = Vector3.new(w + 0.6, 0.35, 1.8), Color = C(110, 105, 100), Material = Enum.Material.Concrete, CFrame = cf * CFrame.new(0, y + 0.2, d / 2 + 0.9) }, folder)
		for i = -1, 1 do
			Util.part({ Size = Vector3.new(1.8, 2.4, 0.25), Color = rng:NextNumber() < 0.45 and C(255, 215, 130) or C(40, 38, 42), Material = rng:NextNumber() < 0.45 and Enum.Material.Neon or Enum.Material.Glass, CanCollide = false, CFrame = cf * CFrame.new(i * (w / 3.4), y + 2.8, d / 2 + 0.05) }, folder)
		end
		if f > 1 and rng:NextNumber() < 0.5 then
			Util.part({ Size = Vector3.new(0.1, 1.6, 4), Color = pick(rng, TARPS), Material = Enum.Material.Fabric, CanCollide = false, CFrame = cf * CFrame.new(w / 2 + 0.05, y + 3, 0) }, folder)
		end
	end
	local top = floors * fh
	Util.part({ Size = Vector3.new(w + 1, 0.5, d + 1), Color = C(85, 85, 90), CFrame = cf * CFrame.new(0, top + 0.25, 0) }, folder)
	local tank = Util.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 3, 3), Color = C(60, 90, 140), Material = Enum.Material.Metal, CFrame = cf * CFrame.new(rng:NextNumber(-w / 3, w / 3), top + 2, 0) * CFrame.Angles(0, 0, math.rad(90)) }, folder)
	if rng:NextNumber() < 0.5 then
		Util.smoke(tank, 3, 0.3, C(110, 105, 100))
	end
	table.insert(rects, { x1 = x - w / 2 - 1.5, x2 = x + w / 2 + 1.5, z1 = z - d / 2 - 1.5, z2 = z + d / 2 + 2.5 })
end

-- Fills a rectangle with a loose grid of buildings; gaps become alleys and hiding corners
local function block(folder, rng, x1, x2, z1, z2, skip)
	local x = x1
	while x < x2 do
		local z = z1
		while z < z2 do
			local px, pz = x + rng:NextNumber(-1.5, 1.5), z + rng:NextNumber(-1.5, 1.5)
			if rng:NextNumber() < 0.9 and not inRect(px, pz) and not onRoad(px, pz, 10) and not awayFromRiver(px, pz) and not (skip and skip(px, pz)) then
				if rng:NextNumber() < 0.25 then
					chawl(folder, rng, px, pz, rng:NextInteger(11, 15), rng:NextInteger(9, 12))
				else
					shack(folder, rng, px, pz, rng:NextInteger(7, 12), rng:NextInteger(7, 12))
				end
			end
			z += 15 + rng:NextInteger(0, 2)
		end
		x += 15 + rng:NextInteger(0, 2)
	end
end

-- Asphalt, bunting and market stalls along each lane
local function dressLane(folder, rng, lane)
	local w, len = lane.x2 - lane.x1, lane.z2 - lane.z1
	local alongZ = len > w
	Util.part({ Name = lane.name, Size = Vector3.new(w, 0.3, len), Color = C(95, 92, 90), Material = Enum.Material.Asphalt, CFrame = CFrame.new((lane.x1 + lane.x2) / 2, 0.15, (lane.z1 + lane.z2) / 2) }, folder)
	local cols = { C(255, 80, 80), C(255, 190, 40), C(80, 200, 120), C(80, 160, 255), C(230, 100, 220) }
	local step = 22
	local n = math.floor((alongZ and len or w) / step)
	for i = 0, n do
		local t = i * step + 8
		local a, b, stallA, stallB
		if alongZ then
			local z = lane.z1 + t
			a, b = Vector3.new(lane.x1 - 3, 14, z), Vector3.new(lane.x2 + 3, 14, z)
			stallA, stallB = Vector3.new(lane.x1 - 4.5, 0, z), Vector3.new(lane.x2 + 4.5, 0, z)
		else
			local x = lane.x1 + t
			a, b = Vector3.new(x, 14, lane.z1 - 3), Vector3.new(x, 14, lane.z2 + 3)
			stallA, stallB = Vector3.new(x, 0, lane.z1 - 4.5), Vector3.new(x, 0, lane.z2 + 4.5)
		end
		for j = 0, 10 do
			local p = a:Lerp(b, j / 10) - Vector3.new(0, math.sin(j / 10 * math.pi) * 2, 0)
			Util.part({ Size = Vector3.new(1.2, 1.6, 0.2), Color = cols[(i + j) % #cols + 1], CanCollide = false, CastShadow = false, CFrame = CFrame.new(p) }, folder)
		end
		for k, sp in { stallA, stallB } do
			if rng:NextNumber() < 0.75 and not inRect(sp.X, sp.Z) then
				local toLane = alongZ and Vector3.new(k == 1 and 1 or -1, 0, 0) or Vector3.new(0, 0, k == 1 and 1 or -1)
				table.insert(Neighborhood.stalls, { pos = sp, toLane = toLane })
				Util.part({ Size = Vector3.new(6, 3.5, 4), Color = C(150, 100, 60), Material = Enum.Material.WoodPlanks, CFrame = CFrame.new(sp + Vector3.new(0, 1.75, 0)) }, folder)
				local aw = Util.part({ Size = Vector3.new(7.5, 0.4, 5.5), Color = pick(rng, TARPS), Material = Enum.Material.Fabric, CFrame = CFrame.new(sp + Vector3.new(0, 7, 0)) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-6, 6))) }, folder)
				for _, dx in { -3, 3 } do
					Util.part({ Size = Vector3.new(0.4, 7, 0.4), Color = C(90, 60, 40), CFrame = CFrame.new(sp + Vector3.new(dx, 3.5, 2.4)) }, folder)
				end
				if rng:NextNumber() < 0.4 then
					Util.smoke(aw, 2.5, 0.25, C(150, 145, 140))
				end
			end
		end
	end
end

-- Diggable junk pile: any kind of pile plus a prompt
local function diggable(folder, rng, pos, kind)
	local parts, model = Litter.buildPile(folder, rng, pos, kind)
	local hub = Util.part({ Name = "Hub", Size = Vector3.new(5, 4, 5), Transparency = 1, CanCollide = false, CFrame = CFrame.new(pos + Vector3.new(0, 2, 0)) }, model)
	local lastDig = {}
	local until_ = 0
	local pp = Util.prompt(hub, "Dig through junk", "Might be something good in here", { hold = 1.2, dist = 10 })
	pp.Triggered:Connect(function(player)
		local now = os.clock()
		if now < until_ then
			return
		end
		if lastDig[player] and now - lastDig[player] < Config.DIG_COOLDOWN then
			return
		end
		lastDig[player] = now
		until_ = now + 20
		pp.Enabled = false
		for _, p in parts do
			p.Transparency = 0.6
		end
		task.delay(20, function()
			if model.Parent then
				pp.Enabled = true
				for _, p in parts do
					p.Transparency = 0
				end
			end
		end)
		local roll = math.random()
		if roll < 0.5 then
			State.pay(player, math.random(5, 20), "Junk sold!")
		elseif roll < 0.82 then
			Extras.giveLoot(player, 1)
		elseif roll < 0.96 then
			Extras.giveLoot(player, 2)
		else
			Extras.giveLoot(player, 3)
		end
	end)
end

function Neighborhood.init(map)
	local rng = Random.new(77)
	local folder = Instance.new("Folder")
	folder.Name = "Neighborhood"
	folder.Parent = map.world

	Shops.build(folder, rects) -- real shops with shopkeepers (placed first so nothing overlaps them)

	-- lanes
	for _, lane in Neighborhood.roads do
		dressLane(folder, rng, lane)
	end

	-- blocks of buildings (the scrapyard stays clear)
	local function scrapyardClear(x, z)
		return (x - 55) ^ 2 + (z + 175) ^ 2 < 20 ^ 2
	end
	block(folder, rng, -250, -46, -330, -70, scrapyardClear) -- west district
	block(folder, rng, -250, -62, -62, 60, nil) -- south-west, Dabba Lane
	block(folder, rng, 42, 80, -330, -70, scrapyardClear) -- east strip
	block(folder, rng, -46, 46, -330, -200, function(x, z)
		return false
	end) -- north, behind the trader
	-- hem in the plaza
	for i = 0, 55 do
		local ang = i / 56 * math.pi * 2
		local r = rng:NextNumber(84, 115)
		local x, z = math.cos(ang) * r, math.sin(ang) * r
		local inLane = z < 0 and math.abs(x) < 28
		if not inLane and not awayFromRiver(x, z) and not onRoad(x, z, 8) then
			if rng:NextNumber() < 0.3 then
				chawl(folder, rng, x, z, rng:NextInteger(11, 15), rng:NextInteger(9, 12))
			else
				shack(folder, rng, x, z, rng:NextInteger(8, 13), rng:NextInteger(8, 13))
			end
		end
	end

	-- placement filter shared by piles and litter
	local function reject(x, z)
		if inRect(x, z) or awayFromRiver(x, z) then
			return true
		end
		if x * x + z * z < 62 * 62 then
			return true -- keep the plot ring tidy
		end
		if math.abs(x) < 14 and z < -62 and z > -190 then
			return true -- keep Bazaar Lane walkable
		end
		return false
	end

	-- junk piles in varied types: ~45 diggable, ~110 pure scenery
	local diggableFolder = Instance.new("Folder")
	diggableFolder.Name = "DiggablePiles"
	diggableFolder.Parent = folder
	local sceneryFolder = Instance.new("Folder")
	sceneryFolder.Name = "SceneryPiles"
	sceneryFolder.Parent = folder
	local nDig, nScenery, tries = 0, 0, 0
	while (nDig < 45 or nScenery < 110) and tries < 3000 do
		tries += 1
		local x, z = rng:NextNumber(-250, 78), rng:NextNumber(-330, 60)
		if not reject(x, z) and not ((x - 55) ^ 2 + (z + 175) ^ 2 < 400) then
			local kind = Litter.kinds[rng:NextInteger(1, #Litter.kinds)]
			if nDig < 45 and (nScenery >= 110 or rng:NextNumber() < 0.3) then
				diggable(diggableFolder, rng, Vector3.new(x, 0, z), kind)
				nDig += 1
			elseif nScenery < 110 then
				Litter.buildPile(sceneryFolder, rng, Vector3.new(x, 0, z), kind)
				nScenery += 1
			end
		end
	end

	-- litter everywhere
	Litter.scatter(folder, rng, 1100, reject)

	-- heavy smog: thick fog, haze, warm dirty tint (visual only)
	Lighting.ClockTime = 16.2
	Lighting.Brightness = 2
	Lighting.Ambient = C(120, 100, 85)
	Lighting.OutdoorAmbient = C(145, 120, 95)
	Lighting.FogColor = C(175, 150, 115)
	Lighting.FogStart = 25
	Lighting.FogEnd = 360
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmo.Density = 0.55
	atmo.Offset = 0.25
	atmo.Color = C(205, 175, 130)
	atmo.Decay = C(140, 105, 75)
	atmo.Glare = 0
	atmo.Haze = 3.4
	atmo.Parent = Lighting
	local cc = Lighting:FindFirstChild("HazeTint") or Instance.new("ColorCorrectionEffect")
	cc.Name = "HazeTint"
	cc.TintColor = C(255, 232, 195)
	cc.Saturation = -0.1
	cc.Contrast = 0.08
	cc.Parent = Lighting
	local bloom = Lighting:FindFirstChild("SmogBloom") or Instance.new("BloomEffect")
	bloom.Name = "SmogBloom"
	bloom.Intensity = 0.3
	bloom.Size = 30
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
end

return Neighborhood
