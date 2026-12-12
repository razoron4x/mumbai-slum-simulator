-- A dense, rundown, overcrowded district: lanes lined with stalls, enterable shacks and apartment
-- blocks, DIY stick-and-scrap shanties (some super cramped), a leaning mega tower, heavy smog,
-- litter everywhere, and junk piles to dig through.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Extras = require(script.Parent.Extras)
local Litter = require(script.Parent.Litter)
local Shops = require(script.Parent.Shops)
local Districts = require(script.Parent.Districts)
local Story = require(script.Parent.Story)
local Temples = require(script.Parent.Temples)

local Neighborhood = {}
local Shacks = require(script.Parent.Shacks)

local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- run-down, faded palette
local WALLS = {
	C(150, 120, 95), C(120, 105, 90), C(140, 135, 120), C(105, 115, 110), C(150, 100, 85),
	C(125, 120, 135), C(160, 135, 90), C(95, 110, 125), C(110, 100, 85), C(170, 150, 120),
}
local ROOFS = { C(96, 66, 50), C(80, 80, 84), C(110, 60, 44), C(80, 88, 80), C(64, 60, 56) }
local TARPS = { C(40, 80, 150), C(160, 90, 40), C(40, 100, 70), C(140, 50, 55), C(30, 30, 34), C(30, 30, 34) }
local BRANCH = { C(86, 62, 42), C(70, 52, 36), C(104, 78, 52), C(60, 48, 36) }
local PLANKS = { C(100, 76, 52), C(84, 64, 44), C(118, 92, 62), C(70, 60, 50), C(92, 80, 66) }
local MATS = { Enum.Material.Concrete, Enum.Material.Brick, Enum.Material.Slate, Enum.Material.Concrete }

Neighborhood.homes = {} -- enterable buildings: { pos, w, d }
Neighborhood.stalls = {} -- { pos, toLane } for haggling pairs
Neighborhood.roads = {
	{ name = "Spice Lane", x1 = -81, x2 = -69, z1 = -330, z2 = -60 },
	{ name = "Chor Bazaar Lane", x1 = -250, x2 = 60, z1 = -242, z2 = -228 },
	{ name = "Dabba Lane", x1 = -250, x2 = -62, z1 = -36, z2 = -24 },
	{ name = "Bazaar Lane North", x1 = -12, x2 = 12, z1 = -330, z2 = -185 },
	{ name = "Kabadi Road", x1 = -330, x2 = 330, z1 = 118, z2 = 130 },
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

local function nearRiver(x, z, margin)
	return Extras.riverDist(x, z) < (margin or 26)
end

local function pick(rng, t)
	return t[rng:NextInteger(1, #t)]
end

local function addRect(x, z, w, d)
	table.insert(rects, { x1 = x - w / 2 - 1.5, x2 = x + w / 2 + 1.5, z1 = z - d / 2 - 1.5, z2 = z + d / 2 + 1.5 })
end
Shacks.addRect = addRect

local function chimney(folder, rng, cf, h, w)
	if rng:NextNumber() < 0.4 then
		local ch = Util.part({ Size = Vector3.new(1.2, 3, 1.2), Color = C(70, 56, 48), Material = Enum.Material.Brick, CFrame = cf * CFrame.new(rng:NextNumber(-w / 3, w / 3), h + 2, 0) }, folder)
		Util.smoke(ch, 3, 0.35, C(95, 90, 86))
	end
end

-- A box building you can walk into: 4 walls with a door gap in front, floor, roof
local function hollowBox(folder, rng, cf, w, h, d, wall, mat, variant)
	table.insert(Neighborhood.homes, { pos = cf.Position, w = w, d = d })
	local t = 0.8
	local doorW, doorH = 4.4, math.min(6.5, h - 1.2)
	local function P(props)
		props.CFrame = cf * props.CFrame
		props.Material = props.Material or mat
		props.variant = variant
		return Util.part(props, folder)
	end
	P({ Size = Vector3.new(w, 0.5, d), Color = C(70, 62, 54), Material = Enum.Material.Concrete, CFrame = CFrame.new(0, 0.25, 0) }) -- floor
	P({ Size = Vector3.new(w, h, t), Color = wall, CFrame = CFrame.new(0, h / 2, d / 2 - t / 2) }) -- back
	P({ Size = Vector3.new(t, h, d), Color = wall, CFrame = CFrame.new(-w / 2 + t / 2, h / 2, 0) })
	P({ Size = Vector3.new(t, h, d), Color = wall, CFrame = CFrame.new(w / 2 - t / 2, h / 2, 0) })
	local doorX = rng:NextNumber(-w / 4, w / 4)
	local leftW = (doorX - doorW / 2) - (-w / 2)
	local rightW = (w / 2) - (doorX + doorW / 2)
	P({ Size = Vector3.new(leftW, h, t), Color = wall, CFrame = CFrame.new(-w / 2 + leftW / 2, h / 2, -d / 2 + t / 2) })
	P({ Size = Vector3.new(rightW, h, t), Color = wall, CFrame = CFrame.new(w / 2 - rightW / 2, h / 2, -d / 2 + t / 2) })
	P({ Size = Vector3.new(doorW, h - doorH, t), Color = wall, CFrame = CFrame.new(doorX, doorH + (h - doorH) / 2, -d / 2 + t / 2) })
	-- window slits (decor)
	for _, sx in { -1, 1 } do
		Util.part({ Size = Vector3.new(0.2, 1.6, 2), Color = C(255, 205, 120), Material = Enum.Material.Neon, CanCollide = false, CFrame = cf * CFrame.new(sx * (w / 2 + 0.05), h * 0.6, rng:NextNumber(-d / 4, d / 4)) }, folder)
	end
	-- a few props inside
	if rng:NextNumber() < 0.5 then
		P({ Size = Vector3.new(2.2, 1.6, 2.2), Color = pick(rng, PLANKS), Material = Enum.Material.WoodPlanks, variant = "RottenWood", CFrame = CFrame.new(rng:NextNumber(-w / 3, w / 3), 1.1, d / 2 - 2) })
	end
	if rng:NextNumber() < 0.15 then
		local light = Instance.new("PointLight")
		light.Range = 16
		light.Brightness = 0.8
		light.Color = C(255, 200, 130)
		light.Parent = Util.part({ Size = Vector3.new(0.5, 0.5, 0.5), Transparency = 1, CanCollide = false, CFrame = cf * CFrame.new(0, h - 1, 0) }, folder)
	end
	return doorH
end

local function shack(folder, rng, x, z, w, d)
	local h = rng:NextInteger(7, 11)
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(rng:NextNumber(-5, 5)), 0)
	hollowBox(folder, rng, cf, w, h, d, pick(rng, WALLS), pick(rng, MATS), "MoldyConcrete")
	Util.part({ Name = "Roof", Size = Vector3.new(w + 1.4, 0.4, d + 1.4), Color = pick(rng, ROOFS), Material = Enum.Material.CorrodedMetal, variant = "RustMetal", CFrame = cf * CFrame.new(0, h + 0.4, 0) * CFrame.Angles(math.rad(rng:NextNumber(-6, 6)), 0, 0) }, folder)
	if rng:NextNumber() < 0.4 then
		local h2 = rng:NextInteger(5, 7)
		Util.part({ Size = Vector3.new(w - 2, h2, d - 2), Color = pick(rng, WALLS), Material = Enum.Material.Brick, CFrame = cf * CFrame.new(rng:NextNumber(-1, 1), h + 0.6 + h2 / 2, 0) }, folder)
		Util.part({ Name = "Roof", Size = Vector3.new(w, 0.4, d), Color = pick(rng, ROOFS), Material = Enum.Material.CorrodedMetal, CFrame = cf * CFrame.new(0, h + h2 + 1, 0) }, folder)
		chimney(folder, rng, cf, h + h2, w)
	else
		chimney(folder, rng, cf, h, w)
	end
	if rng:NextNumber() < 0.5 then
		Util.part({ Size = Vector3.new(w * 0.7, 0.2, d * 0.8), Color = pick(rng, TARPS), Material = Enum.Material.Fabric, CFrame = cf * CFrame.new(0, h + 1, 0) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-12, 12))) }, folder)
	end
	addRect(x, z, w, d)
end

-- Taller apartment block: walk-in ground floor, solid upper floors with balconies and windows
local function chawl(folder, rng, x, z, w, d)
	local floors = rng:NextInteger(4, 7)
	local fh = 5.5
	local cf = CFrame.new(x, 0, z)
	local wall = pick(rng, WALLS)
	hollowBox(folder, rng, cf, w, fh + 1, d, wall, pick(rng, MATS), "MoldyConcrete")
	local upperH = (floors - 1) * fh
	Util.part({ Size = Vector3.new(w, upperH, d), Color = wall, Material = pick(rng, MATS), variant = "MoldyConcrete", CFrame = cf * CFrame.new(0, fh + 1 + upperH / 2, 0) }, folder)
	for f = 1, floors do
		local y = (f - 1) * fh + 1
		Util.part({ Size = Vector3.new(w + 0.6, 0.35, 1.8), Color = C(86, 82, 78), Material = Enum.Material.Concrete, CFrame = cf * CFrame.new(0, y + 0.2, -d / 2 - 0.9) }, folder)
		-- every floor gets its own window layout: count, size, spacing, lit or dark, grilles, shutters, AC boxes
		local nwin = rng:NextInteger(1, math.max(2, math.floor(w / 3.2)))
		local gap = w / (nwin + 1)
		local jitter = rng:NextNumber(0.1, 0.9)
		for k = 1, nwin do
			if rng:NextNumber() < 0.88 then
				local ww, wh = rng:NextNumber(1.3, 2.6), rng:NextNumber(1.8, 3)
				local wx = -w / 2 + k * gap + rng:NextNumber(-jitter, jitter)
				local wy = y + rng:NextNumber(2.4, 3.4)
				local lit = rng:NextNumber() < 0.35
				local fz = -d / 2 - 0.05
				Util.part({ Name = "WindowPane", Size = Vector3.new(ww, wh, 0.25), Color = lit and pick(rng, { C(255, 205, 120), C(255, 232, 170), C(180, 215, 255) }) or C(30, 30, 34), Material = lit and Enum.Material.Neon or Enum.Material.Glass, CanCollide = false, CFrame = cf * CFrame.new(wx, wy, fz) }, folder)
				local style = rng:NextInteger(1, 5)
				if style == 1 then -- iron grille
					for g = -1, 1 do
						Util.part({ Size = Vector3.new(0.08, wh, 0.08), Color = C(28, 28, 30), Material = Enum.Material.Metal, CanCollide = false, CFrame = cf * CFrame.new(wx + g * ww / 3, wy, fz - 0.2) }, folder)
					end
				elseif style == 2 then -- painted wooden shutter hanging open
					Util.part({ Size = Vector3.new(ww * 0.5, wh, 0.1), Color = pick(rng, { C(40, 110, 120), C(150, 60, 50), C(70, 100, 60), C(190, 150, 60) }), Material = Enum.Material.Wood, CanCollide = false, CFrame = cf * CFrame.new(wx + ww * 0.7, wy, fz - 0.3) * CFrame.Angles(0, rng:NextNumber(-0.9, 0.9), 0) }, folder)
				elseif style == 3 then -- window AC unit
					Util.part({ Name = "ACUnit", Size = Vector3.new(1.7, 1.2, 1.1), Color = pick(rng, { C(225, 225, 230), C(200, 196, 186), C(170, 170, 174) }), Material = Enum.Material.Plastic, CanCollide = false, CFrame = cf * CFrame.new(wx, wy - wh * 0.15, fz - 0.55) }, folder)
					Util.part({ Size = Vector3.new(1.5, 0.12, 0.05), Color = C(70, 70, 74), CanCollide = false, CFrame = cf * CFrame.new(wx, wy - wh * 0.15 + 0.2, fz - 1.12) }, folder)
				elseif style == 4 then -- curtain half drawn
					Util.part({ Size = Vector3.new(ww * 0.45, wh * 0.9, 0.08), Color = pick(rng, { C(200, 90, 100), C(220, 200, 150), C(90, 120, 180), C(230, 230, 225) }), Material = Enum.Material.Fabric, CanCollide = false, CFrame = cf * CFrame.new(wx - ww * 0.2, wy, fz - 0.15) }, folder)
				end
			end
		end
		if rng:NextNumber() < 0.3 then -- stained patch / hand-painted band on the wall
			Util.part({ Size = Vector3.new(rng:NextNumber(2, w * 0.6), rng:NextNumber(0.4, 1.2), 0.08), Color = pick(rng, { C(150, 70, 55), C(60, 90, 110), C(210, 190, 120), C(70, 70, 66) }), Material = Enum.Material.Concrete, Transparency = 0.15, CanCollide = false, CFrame = cf * CFrame.new(rng:NextNumber(-w / 4, w / 4), y + rng:NextNumber(1, 4.5), -d / 2 - 0.04) }, folder)
		end
		if f > 1 and rng:NextNumber() < 0.5 then
			Util.part({ Size = Vector3.new(0.1, 1.6, 4), Color = pick(rng, TARPS), Material = Enum.Material.Fabric, CanCollide = false, CFrame = cf * CFrame.new(w / 2 + 0.05, y + 3, 0) }, folder)
		end
	end
	local top = fh + 1 + upperH
	Util.part({ Name = "Roof", Size = Vector3.new(w + 1, 0.5, d + 1), Color = C(70, 70, 74), CFrame = cf * CFrame.new(0, top + 0.25, 0) }, folder)
	local tank = Util.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.4, 3.4, 3.4), Color = C(50, 70, 100), Material = Enum.Material.Metal, CFrame = cf * CFrame.new(rng:NextNumber(-w / 3, w / 3), top + 2, 0) * CFrame.Angles(0, 0, math.rad(90)) }, folder)
	if rng:NextNumber() < 0.5 then
		Util.smoke(tank, 3, 0.3, C(100, 96, 92))
	end
	addRect(x, z, w, d)
end

-- DIY shanty of planks, sticks, branches and scrap. tiny = super cramped but still passable.
local function stickShack(folder, rng, x, z, tiny)
	local w = tiny and rng:NextNumber(3.4, 4.6) or rng:NextNumber(6, 9)
	local d = tiny and rng:NextNumber(3.6, 5.2) or rng:NextNumber(6, 9)
	local h = tiny and rng:NextNumber(4.6, 5.4) or rng:NextNumber(5.5, 7)
	local doorW = tiny and 2.3 or 3
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(rng:NextNumber(-12, 12)), 0)
	local function P(props)
		props.CFrame = cf * props.CFrame
		return Util.part(props, folder)
	end
	local function wall(len, center, rotY, gap)
		-- vertical planks of uneven height with small leans
		local n = math.max(3, math.floor(len / 1.3))
		local bw = len / n
		for i = 1, n do
			local px = -len / 2 + (i - 0.5) * bw
			if not (gap and math.abs(px - gap) < doorW / 2) then
				local ph = h * rng:NextNumber(0.82, 1)
				P({ Size = Vector3.new(bw + 0.05, ph, 0.3), Color = pick(rng, PLANKS), Material = Enum.Material.WoodPlanks, variant = "RottenWood", CFrame = CFrame.new(center) * CFrame.Angles(0, rotY, 0) * CFrame.new(px, ph / 2, 0) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-2.5, 2.5))) })
			end
		end
	end
	wall(w, Vector3.new(0, 0, d / 2), 0, nil) -- back
	wall(d, Vector3.new(-w / 2, 0, 0), math.rad(90), nil)
	wall(d, Vector3.new(w / 2, 0, 0), math.rad(90), nil)
	wall(w, Vector3.new(0, 0, -d / 2), 0, rng:NextNumber(-w / 4, w / 4)) -- front with a door gap
	-- corner posts and leaning branches
	for _, cx in { -1, 1 } do
		for _, cz in { -1, 1 } do
			P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(h + 0.8, 0.45, 0.45), Color = pick(rng, BRANCH), Material = Enum.Material.Wood, CFrame = CFrame.new(cx * w / 2, h / 2 + 0.2, cz * d / 2) * CFrame.Angles(0, 0, math.rad(90)) })
		end
	end
	for _ = 1, 3 do
		local side = rng:NextInteger(0, 1) == 0 and -1 or 1
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(h + 1.5, 0.3, 0.3), Color = pick(rng, BRANCH), Material = Enum.Material.Wood, CanCollide = false, CFrame = CFrame.new(side * (w / 2 + 0.5), h / 2, rng:NextNumber(-d / 3, d / 3)) * CFrame.Angles(0, 0, math.rad(90 - side * rng:NextNumber(8, 18))) })
	end
	-- patchwork roof: scrap sheets, tarp, rafters
	local roofMat = rng:NextNumber() < 0.5 and Enum.Material.CorrodedMetal or Enum.Material.Fabric
	P({ Size = Vector3.new(w + 1.2, 0.25, d / 2 + 0.9), Color = roofMat == Enum.Material.Fabric and pick(rng, TARPS) or pick(rng, ROOFS), Material = roofMat, variant = roofMat == Enum.Material.CorrodedMetal and "RustMetal" or nil, CFrame = CFrame.new(0, h + 0.3, -d / 4) * CFrame.Angles(math.rad(rng:NextNumber(-8, 4)), 0, 0) })
	P({ Size = Vector3.new(w + 0.8, 0.25, d / 2 + 0.9), Color = pick(rng, ROOFS), Material = Enum.Material.CorrodedMetal, variant = "RustMetal", CFrame = CFrame.new(0, h + 0.5, d / 4) * CFrame.Angles(math.rad(rng:NextNumber(-4, 8)), 0, 0) })
	for i = 1, 3 do
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(w + 1.4, 0.3, 0.3), Color = pick(rng, BRANCH), Material = Enum.Material.Wood, CanCollide = false, CFrame = CFrame.new(0, h + 0.7, -d / 2 + i * d / 4) * CFrame.Angles(0, 0, math.rad(90)) })
	end
	if not tiny and rng:NextNumber() < 0.4 then
		local ch = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.6, 0.9, 0.9), Color = C(60, 56, 52), Material = Enum.Material.Metal, CFrame = CFrame.new(w / 4, h + 1.8, d / 4) * CFrame.Angles(0, 0, math.rad(90)) })
		Util.smoke(ch, 2.5, 0.3, C(100, 95, 90))
	end
	addRect(x, z, w, d)
end

-- Cheap background building for far districts (3 parts)
local function filler(folder, rng, x, z)
	local w, d, h = rng:NextInteger(8, 12), rng:NextInteger(8, 12), rng:NextInteger(7, 18)
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(rng:NextNumber(-4, 4)), 0)
	Util.part({ Size = Vector3.new(w, h, d), Color = pick(rng, WALLS), Material = pick(rng, MATS), CFrame = cf * CFrame.new(0, h / 2, 0) }, folder)
	Util.part({ Size = Vector3.new(w + 1, 0.4, d + 1), Color = pick(rng, ROOFS), Material = Enum.Material.CorrodedMetal, CFrame = cf * CFrame.new(0, h + 0.2, 0) }, folder)
	Util.part({ Size = Vector3.new(2.2, 4, 0.3), Color = C(30, 24, 22), CanCollide = false, CFrame = cf * CFrame.new(0, 2, -d / 2 - 0.05) }, folder)
	addRect(x, z, w, d)
end

-- Fills a rectangle with buildings on a loose grid; the gaps become alleys and hiding corners
local function block(folder, rng, x1, x2, z1, z2, skip, outer)
	local x = x1
	while x < x2 do
		local z = z1
		while z < z2 do
			local px, pz = x + rng:NextNumber(-2, 2), z + rng:NextNumber(-2, 2)
			if rng:NextNumber() < 0.855 and not inRect(px, pz) and not onRoad(px, pz, 10) and not nearRiver(px, pz, 24) and not (skip and skip(px, pz)) then
				local roll = rng:NextNumber()
				if outer then
					if roll < 0.5 then
						filler(folder, rng, px, pz)
					elseif roll < 0.8 then
						Shacks.build(folder, rng, px, pz)
					else
						stickShack(folder, rng, px, pz, false)
					end
				elseif roll < 0.1 then
					chawl(folder, rng, px, pz, rng:NextInteger(11, 16), rng:NextInteger(10, 13))
				elseif roll < 0.24 then
					shack(folder, rng, px, pz, rng:NextInteger(8, 11), rng:NextInteger(8, 11))
				elseif roll < 0.88 then
					Shacks.build(folder, rng, px, pz)
				else
					stickShack(folder, rng, px, pz, false)
				end
			end
			z += 9 + rng:NextInteger(0, 1)
		end
		x += 9 + rng:NextInteger(0, 1)
	end
end

-- Super cramped little shanties squeezed into every gap
local function squeeze(folder, rng, x1, x2, z1, z2, count)
	local placed, tries = 0, 0
	while placed < count and tries < count * 12 do
		tries += 1
		local x, z = rng:NextNumber(x1, x2), rng:NextNumber(z1, z2)
		if not inRect(x, z) and not onRoad(x, z, 6) and not nearRiver(x, z, 22) then
			if rng:NextNumber() < 0.3 then
				Shacks.tent(folder, rng, x, z)
			else
				stickShack(folder, rng, x, z, true)
			end
			placed += 1
		end
	end
end

-- Asphalt, bunting and market stalls along each lane
local function dressLane(folder, rng, lane)
	local w, len = lane.x2 - lane.x1, lane.z2 - lane.z1
	local alongZ = len > w
	Util.part({ Name = lane.name, Size = Vector3.new(w, 0.3, len), Color = C(78, 76, 76), Material = Enum.Material.Asphalt, CFrame = CFrame.new((lane.x1 + lane.x2) / 2, 0.15, (lane.z1 + lane.z2) / 2) }, folder)
	local cols = { C(200, 70, 60), C(210, 160, 40), C(70, 150, 100), C(70, 130, 200), C(190, 90, 180) }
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
		if not nearRiver(a.X, a.Z, 20) then
			for j = 0, 10 do
				local p = a:Lerp(b, j / 10) - Vector3.new(0, math.sin(j / 10 * math.pi) * 2, 0)
				Util.part({ Size = Vector3.new(1.2, 1.6, 0.2), Color = cols[(i + j) % #cols + 1], CanCollide = false, CastShadow = false, CFrame = CFrame.new(p) }, folder)
			end
			for k, sp in { stallA, stallB } do
				if rng:NextNumber() < 0.75 and not inRect(sp.X, sp.Z) then
					local toLane = alongZ and Vector3.new(k == 1 and 1 or -1, 0, 0) or Vector3.new(0, 0, k == 1 and 1 or -1)
					table.insert(Neighborhood.stalls, { pos = sp, toLane = toLane })
					Util.part({ Size = Vector3.new(6, 3.5, 4), Color = C(110, 78, 50), Material = Enum.Material.WoodPlanks, variant = "RottenWood", CFrame = CFrame.new(sp + Vector3.new(0, 1.75, 0)) }, folder)
					local aw = Util.part({ Size = Vector3.new(7.5, 0.4, 5.5), Color = pick(rng, TARPS), Material = Enum.Material.Fabric, CFrame = CFrame.new(sp + Vector3.new(0, 7, 0)) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-6, 6))) }, folder)
					for _, dx in { -3, 3 } do
						Util.part({ Size = Vector3.new(0.4, 7, 0.4), Color = C(70, 50, 36), CFrame = CFrame.new(sp + Vector3.new(dx, 3.5, 2.4)) }, folder)
					end
					if rng:NextNumber() < 0.4 then
						Util.smoke(aw, 2.5, 0.25, C(130, 126, 122))
					end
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
	local pp = Util.prompt(hub, "Dig through junk", "Might be something good in here", { hold = 1.2, dist = 10, pickup = true })
	pp.Triggered:Connect(function(player)
		local now = os.clock()
		if now < until_ or not Util.canGrab(player, hub) then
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
		State.addXp(player, 3)
		Story.event(player, "dig")
		if roll < 0.25 then
			State.pay(player, math.random(5, 20), "Junk sold!")
		elseif roll < 0.5 then
			local scraps = { "scrap_metal", "bottle_bundle", "cardboard_bundle", "old_newspaper", "copper_wire" }
			local id = scraps[math.random(#scraps)]
			State.addItem(player, id, 1)
			State.notify(player, "♻️ Found " .. Config.Items[id].emoji .. " " .. Config.Items[id].name .. "! Rag-pickers pay extra.", Color3.fromRGB(150, 230, 140))
		elseif roll < 0.82 then
			Extras.giveLoot(player, 1)
		elseif roll < 0.96 then
			Extras.giveLoot(player, 2)
		else
			Extras.giveLoot(player, 3)
		end
	end)
end

-- ===== The leaning mega tower =====
local function buildTower(world, rng, pos)
	local model = Instance.new("Model")
	model.Name = "RunDownTower"
	local cf = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(2.4)) -- permanent lean
	local function P(props)
		props.CFrame = cf * props.CFrame
		return Util.part(props, model)
	end
	local W, FLOORS, FH, BASE = 38, 28, 5.4, 9
	local H = FLOORS * FH
	-- lobby pillars + slab
	P({ Size = Vector3.new(W + 4, 0.8, W + 4), Color = C(80, 78, 76), Material = Enum.Material.Concrete, CFrame = CFrame.new(0, 0.4, 0) })
	for _, px in { -1, -0.33, 0.33, 1 } do
		for _, pz in { -1, 1 } do
			P({ Size = Vector3.new(3, BASE, 3), Color = C(88, 86, 82), Material = Enum.Material.Concrete, variant = "MoldyConcrete", CFrame = CFrame.new(px * (W / 2 - 2), BASE / 2, pz * (W / 2 - 2)) })
		end
	end
	P({ Size = Vector3.new(W, 0.8, W), Color = C(76, 74, 72), Material = Enum.Material.Concrete, CFrame = CFrame.new(0, BASE, 0) })
	-- core
	P({ Size = Vector3.new(W - 3, H, W - 3), Color = C(62, 64, 64), Material = Enum.Material.Concrete, variant = "MoldyConcrete", CFrame = CFrame.new(0, BASE + H / 2, 0) })
	for _, cx in { -1, 1 } do
		for _, cz in { -1, 1 } do
			P({ Size = Vector3.new(2.4, H, 2.4), Color = C(92, 90, 86), Material = Enum.Material.Concrete, variant = "MoldyConcrete", CFrame = CFrame.new(cx * (W / 2 - 0.6), BASE + H / 2, cz * (W / 2 - 0.6)) })
		end
	end
	-- facade: glass strips per floor per side; some missing (holes), some cracked, some lit
	local faces = { { Vector3.new(0, 0, -W / 2), 0 }, { Vector3.new(0, 0, W / 2), 0 }, { Vector3.new(-W / 2, 0, 0), math.rad(90) }, { Vector3.new(W / 2, 0, 0), math.rad(90) } }
	local holeFloors = {}
	for f = 1, FLOORS do
		local y = BASE + (f - 0.5) * FH
		P({ Size = Vector3.new(W + 0.6, 0.5, W + 0.6), Color = C(90, 88, 86), Material = Enum.Material.Concrete, CFrame = CFrame.new(0, BASE + f * FH, 0) })
		for fi, face in faces do
			local roll = rng:NextNumber()
			local fcf = CFrame.new(face[1]) * CFrame.Angles(0, face[2], 0)
			if roll < 0.12 then
				-- a big hole: dark cavity with hanging debris
				local hw = rng:NextNumber(8, 16)
				local hx = rng:NextNumber(-8, 8)
				P({ Size = Vector3.new(hw, FH - 0.6, 3), Color = C(12, 12, 14), CanCollide = false, CFrame = fcf * CFrame.new(hx, y, 0) })
				P({ Size = Vector3.new(0.4, 3.5, 0.4), Color = C(60, 50, 44), Material = Enum.Material.CorrodedMetal, CanCollide = false, CFrame = fcf * CFrame.new(hx + hw / 2 - 1, y - 0.8, -0.4) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-25, 25))) })
				if rng:NextNumber() < 0.35 then
					local s = P({ Size = Vector3.new(1, 1, 1), Transparency = 1, CanCollide = false, CFrame = fcf * CFrame.new(hx, y, -1) })
					Util.smoke(s, 6, 0.5, C(70, 66, 62))
				end
			else
				local lit = rng:NextNumber() < 0.18
				local glass = P({ Size = Vector3.new(W - 3, FH - 1.6, 0.5), Color = lit and C(255, 214, 140) or C(40, 70, 78), Material = lit and Enum.Material.Neon or Enum.Material.Glass, Transparency = lit and 0 or 0.3, variant = (not lit) and "CrackedGlass" or nil, CanCollide = false, CFrame = fcf * CFrame.new(0, y, -0.3) })
				if roll > 0.7 then
					-- cracked: a few white fracture lines
					for _ = 1, 3 do
						P({ Size = Vector3.new(rng:NextNumber(3, 9), 0.1, 0.1), Color = C(225, 232, 235), CanCollide = false, CFrame = fcf * CFrame.new(rng:NextNumber(-12, 12), y + rng:NextNumber(-1, 1), -0.6) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-60, 60))) })
					end
				end
			end
		end
	end
	-- mold and rust streaks
	for _ = 1, 70 do
		local face = faces[rng:NextInteger(1, 4)]
		local fcf = CFrame.new(face[1]) * CFrame.Angles(0, face[2], 0)
		local mold = rng:NextNumber() < 0.65
		P({ Size = Vector3.new(rng:NextNumber(2, 7), rng:NextNumber(3, mold and 12 or 26), 0.12), Color = mold and C(52, 84, 44) or C(96, 56, 36), Transparency = 0.2, CanCollide = false, CFrame = fcf * CFrame.new(rng:NextNumber(-15, 15), BASE + rng:NextNumber(4, H - 4), -0.8) })
	end
	-- roof junk, antennas, a crooked tank and a red beacon
	P({ Size = Vector3.new(W + 1, 1, W + 1), Color = C(70, 70, 72), Material = Enum.Material.Concrete, CFrame = CFrame.new(0, BASE + H + 0.5, 0) })
	local tank = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(6, 6, 6), Color = C(86, 70, 56), Material = Enum.Material.Metal, CFrame = CFrame.new(-8, BASE + H + 4, 6) * CFrame.Angles(0, 0, math.rad(80)) })
	Util.smoke(tank, 5, 0.4, C(80, 76, 72))
	for i = 1, 4 do
		P({ Size = Vector3.new(0.3, rng:NextNumber(8, 18), 0.3), Color = C(60, 60, 64), CanCollide = false, CFrame = CFrame.new(rng:NextNumber(-14, 14), BASE + H + 10, rng:NextNumber(-14, 14)) * CFrame.Angles(math.rad(rng:NextNumber(-12, 12)), 0, math.rad(rng:NextNumber(-12, 12))) })
	end
	local beacon = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Color = C(255, 40, 40), Material = Enum.Material.Neon, CanCollide = false, CFrame = CFrame.new(10, BASE + H + 3, -10) })
	local bl = Instance.new("PointLight")
	bl.Color, bl.Range, bl.Brightness = C(255, 40, 40), 40, 3
	bl.Parent = beacon
	-- broken sign
	local sign = P({ Size = Vector3.new(30, 6, 1), Color = C(30, 30, 34), CFrame = CFrame.new(0, BASE + 8, -W / 2 - 1.2) })
	Util.billboard(sign, "ME_A-C_RP", { y = 0, w = 420, h = 90, color = C(220, 70, 60), maxDist = 400 })
	-- rubble around the base
	for _ = 1, 30 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(W / 2 + 2, W / 2 + 16)
		Util.part({ Size = Vector3.new(rng:NextNumber(1.5, 4), rng:NextNumber(0.8, 2.5), rng:NextNumber(1.5, 4)), Color = pick(rng, { C(86, 84, 80), C(60, 58, 56), C(100, 70, 50) }), Material = Enum.Material.Concrete, CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * r, 0.7, math.sin(a) * r)) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 6), rng:NextNumber(-0.4, 0.4)) }, model)
	end
	model.WorldPivot = CFrame.new(pos) -- sways around its base (animated on the client)
	model.Parent = world
	return model
end

function Neighborhood.init(map)
	local rng = Random.new(77)
	local folder = Instance.new("Folder")
	folder.Name = "Neighborhood"
	folder.Parent = map.world

	Shops.build(folder, rects) -- real shops with shopkeepers (placed first so nothing overlaps them)

	-- new districts: Gully slum maze (south-west) and Call Center Row (north-east)
	Temples.build(map.world, { addRect = addRect, inRect = inRect, nearRiver = nearRiver, onRoad = onRoad })
	Districts.build(map.world, { hollowBox = hollowBox, addRect = addRect, nearRiver = nearRiver, pick = pick, MATS = MATS })

	-- the leaning mega tower stands alone in the south-east field
	local towerPos = Vector3.new(175, 0, 150)
	buildTower(map.world, rng, towerPos)
	addRect(towerPos.X, towerPos.Z, 80, 80)

	for _, lane in Neighborhood.roads do
		dressLane(folder, rng, lane)
	end

	local function scrapyardClear(x, z)
		return (x - 55) ^ 2 + (z + 175) ^ 2 < 20 ^ 2
	end
	-- detailed core districts
	block(folder, rng, -330, -46, -330, -70, scrapyardClear)
	block(folder, rng, -330, -62, -62, 60, nil)
	block(folder, rng, 42, 80, -330, -70, scrapyardClear)
	block(folder, rng, -46, 46, -330, -200, nil)
	-- outer districts: south, east of the river, far north (cheaper buildings fill the horizon)
	local M, CCB = Districts.maze, Districts.callCenter
	local function reserved(px, pz)
		return (px > M.x1 - 6 and px < M.x2 + 6 and pz > M.z1 - 6 and pz < M.z2 + 6) or (px > CCB.x1 - 6 and px < CCB.x2 + 6 and pz > CCB.z1 - 6 and pz < CCB.z2 + 6)
	end
	block(folder, rng, -330, 330, 70, 280, reserved, true)
	block(folder, rng, 150, 340, -330, 60, reserved, true)
	block(folder, rng, -330, 340, -440, -335, nil, true)
	-- hem in the plaza
	for i = 0, 89 do
		local ang = i / 90 * math.pi * 2
		local r = rng:NextNumber(66, 90)
		local x, z = math.cos(ang) * r, math.sin(ang) * r
		local inLane = z < 0 and math.abs(x) < 28
		if not inLane and not nearRiver(x, z, 24) and not onRoad(x, z, 8) and not inRect(x, z) then
			local roll = rng:NextNumber()
			if roll < 0.3 then
				chawl(folder, rng, x, z, rng:NextInteger(15, 20), rng:NextInteger(12, 15))
			elseif roll < 0.6 then
				shack(folder, rng, x, z, rng:NextInteger(10, 15), rng:NextInteger(10, 14))
			elseif roll < 0.85 then
				Shacks.build(folder, rng, x, z)
			else
				stickShack(folder, rng, x, z, false)
			end
		end
	end
	-- cramped little shanties squeezed into every gap
	squeeze(folder, rng, -330, -46, -330, 60, 300)
	squeeze(folder, rng, 42, 80, -330, -70, 14)
	squeeze(folder, rng, -46, 46, -330, -200, 14)

	-- placement filter shared by piles and litter
	local function reject(x, z)
		if inRect(x, z) or nearRiver(x, z, 15) then
			return true
		end
		if math.abs(x) < 14 and z < -62 and z > -190 then
			return true -- keep Bazaar Lane walkable
		end
		return false
	end

	local diggableFolder = Instance.new("Folder")
	diggableFolder.Name = "DiggablePiles"
	diggableFolder.Parent = folder
	local sceneryFolder = Instance.new("Folder")
	sceneryFolder.Name = "SceneryPiles"
	sceneryFolder.Parent = folder
	local nDig, nScenery, tries = 0, 0, 0
	while (nDig < 50 or nScenery < 150) and tries < 4000 do
		tries += 1
		local x, z = rng:NextNumber(-330, 200), rng:NextNumber(-330, 110)
		if not reject(x, z) and x * x + z * z > 64 * 64 and not ((x - 55) ^ 2 + (z + 175) ^ 2 < 400) then
			local kind = Litter.kinds[rng:NextInteger(1, #Litter.kinds)]
			if nDig < 50 and (nScenery >= 150 or rng:NextNumber() < 0.3) then
				diggable(diggableFolder, rng, Vector3.new(x, 0, z), kind)
				nDig += 1
			elseif nScenery < 150 then
				Litter.buildPile(sceneryFolder, rng, Vector3.new(x, 0, z), kind)
				nScenery += 1
			end
		end
	end

	-- litter everywhere, extra around home and along the river
	Litter.scatter(folder, rng, 1200, reject)
	Litter.scatter(folder, rng, 450, function(x, z)
		return inRect(x, z) or nearRiver(x, z, 12) or (x * x + z * z) < 8 * 8
	end, { x1 = -105, x2 = 105, z1 = -105, z2 = 105 })

	Shacks.spawnResidents()

	-- heavy smog (visual only)
	Lighting.ClockTime = 16.2
	Lighting.Brightness = 2
	Lighting.Ambient = C(120, 100, 85)
	Lighting.OutdoorAmbient = C(145, 120, 95)
	Lighting.FogColor = C(170, 146, 112)
	Lighting.FogStart = 40
	Lighting.FogEnd = 520
	Lighting.EnvironmentSpecularScale = 0.8
	Lighting.EnvironmentDiffuseScale = 0.6
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmo.Density = 0.5
	atmo.Offset = 0.25
	atmo.Color = C(205, 175, 130)
	atmo.Decay = C(140, 105, 75)
	atmo.Glare = 0
	atmo.Haze = 3.2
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

Neighborhood.inRect = inRect
Neighborhood.addRect = addRect
Neighborhood.nearRiver = nearRiver
Neighborhood.onRoad = onRoad

return Neighborhood
