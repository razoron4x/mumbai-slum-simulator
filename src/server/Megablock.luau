-- "The Stack": Call Center Row rebuilt as a Kowloon-style walled-city megablock. Up to 6 storeys of fused buildings
-- on a 16-stud grid with 4-stud alleys between them, connected at every level by plank bridges, with interior ramps
-- (switchback stairs), exterior ladders, rooftop paths, wires, pipes, laundry and signs. Loot, thugs and cops are
-- spread through the levels. Each building is one Atomic model so it streams in and out as a unit.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(script.Parent.Util)

local Megablock = {}
local C = Color3.fromRGB

local STOREY = 7.5 -- floor to floor
local FW = 12 -- building footprint
local HALF = FW / 2
local PITCH = 16 -- 4-stud alleys
local DOORW, DOORH = 3.6, 5
local DOORZ = 3.9 -- east/west doors sit here so bridges between neighbours line up

local WALLS = { C(150, 120, 95), C(120, 105, 90), C(140, 135, 120), C(105, 115, 110), C(150, 100, 85), C(125, 120, 135), C(160, 135, 90), C(95, 110, 125), C(170, 95, 70), C(90, 130, 120), C(180, 150, 110) }
local MATS = { Enum.Material.Concrete, Enum.Material.Concrete, Enum.Material.Brick, Enum.Material.CorrodedMetal, Enum.Material.Plaster }
local NEON = { C(255, 205, 120), C(150, 210, 255), C(255, 240, 200), C(255, 120, 150), C(140, 255, 170), C(40, 44, 52), C(40, 44, 52) }
local SIGNS = { "☎️ HOLD MUSIC LTD", "🦷 DENTIST (no license)", "🍜 NOODLES 24H", "💊 PHARMACY?", "☎️ PLEASE HOLD CORP", "🏨 HOTEL (hourly)", "📱 PHONE REPAIR", "✂️ BARBER", "☎️ BUFFERING & CO.", "🍛 CHEAP THALI", "📦 NO QUESTIONS STORAGE" }
local CLOTH = { C(230, 90, 120), C(70, 170, 200), C(240, 190, 60), C(110, 190, 110), C(235, 130, 50), C(240, 240, 230) }
local pick = function(rng, t)
	return t[rng:NextInteger(1, #t)]
end

local function sgnOf(s) -- which side the stair slot is on at floor s
	return s % 2 == 0 and 1 or -1
end

-- wall along one side of a building; hgt tall; gap for a door when `door`
local function wall(model, bx, bz, side, y, hgt, door, col, mat, thick)
	local alongX = side == "N" or side == "S"
	local cx, cz = bx, bz
	if side == "N" then
		cz += HALF
	elseif side == "S" then
		cz -= HALF
	elseif side == "E" then
		cx += HALF
	else
		cx -= HALF
	end
	local dc = alongX and 0 or DOORZ
	local function seg(a, b, yo, hh)
		local l = b - a
		if l < 0.2 or hh < 0.1 then
			return
		end
		local m = (a + b) / 2
		local size = alongX and Vector3.new(l, hh, thick) or Vector3.new(thick, hh, l)
		local pos = alongX and Vector3.new(cx + m, y + yo + hh / 2, cz) or Vector3.new(cx, y + yo + hh / 2, cz + m)
		Util.part({ Size = size, CFrame = CFrame.new(pos), Color = col, Material = mat }, model)
	end
	if door then
		seg(-HALF, dc - DOORW / 2, 0, hgt)
		seg(dc + DOORW / 2, HALF, 0, hgt)
		if hgt > DOORH then
			seg(dc - DOORW / 2, dc + DOORW / 2, DOORH, hgt - DOORH)
		end
	else
		seg(-HALF, HALF, 0, hgt)
	end
end

-- floor slab with the stair slot cut out (top surface at y)
local function slab(model, bx, bz, y, slotSide, col)
	local function piece(x0, x1, z0, z1)
		Util.part({ Size = Vector3.new(x1 - x0, 0.5, z1 - z0), CFrame = CFrame.new(bx + (x0 + x1) / 2, y - 0.25, bz + (z0 + z1) / 2), Color = col, Material = Enum.Material.Concrete }, model)
	end
	if slotSide == 0 then
		piece(-HALF, HALF, -HALF, HALF)
	elseif slotSide > 0 then
		piece(-HALF, 2.2, -HALF, HALF)
		piece(2.2, HALF, 1.2, HALF)
	else
		piece(-2.2, HALF, -HALF, HALF)
		piece(-HALF, -2.2, 1.2, HALF)
	end
end

local function ramp(model, bx, bz, y0, sgn)
	local x = bx + sgn * 4.1
	local a = Vector3.new(x, y0, bz - 5.7)
	local b = Vector3.new(x, y0 + STOREY, bz + 1.2)
	local len = (b - a).Magnitude
	local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -0.25, 0)
	Util.part({ Name = "Stairs", Size = Vector3.new(3.6, 0.5, len), CFrame = cf, Color = C(110, 100, 90), Material = Enum.Material.Concrete }, model)
end

local function building(folder, rng, cell, ctx)
	local bx, bz, h = cell.x, cell.z, cell.h
	local model = Instance.new("Model")
	model.Name = ("Stack_%d_%d"):format(cell.i, cell.j)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local col = pick(rng, WALLS)
	local mat = pick(rng, MATS)
	local floorCol = C(96, 92, 88)
	local doors = cell.doors
	for s = 1, h do
		local y = (s - 1) * STOREY
		local scol = rng:NextNumber() < 0.35 and pick(rng, WALLS) or col
		local smat = rng:NextNumber() < 0.25 and pick(rng, MATS) or mat
		if s >= 2 then
			slab(model, bx, bz, y, sgnOf(s), floorCol)
		end
		for _, side in { "N", "S", "E", "W" } do
			local d = doors[side][s]
			if d == nil then
				d = rng:NextNumber() < (s == 1 and 0.9 or 0.4)
			end
			wall(model, bx, bz, side, y, STOREY - 0.5, d, scol, smat, 0.6)
		end
		ramp(model, bx, bz, y, sgnOf(s + 1))
		-- interior clutter under the stairs: mattress, boxes, a TV
		local sg = sgnOf(s)
		Util.part({ Size = Vector3.new(2.6, 0.7, 2.4), CFrame = CFrame.new(bx - sg * 4.6, y + 0.35, bz - 1.5), Color = pick(rng, CLOTH), Material = Enum.Material.Fabric }, model)
		Util.part({ Size = Vector3.new(1.6, 1.4, 1.6), CFrame = CFrame.new(bx - sg * 3.8, y + 1.4, bz - 1.5), Color = C(150, 110, 70), Material = Enum.Material.WoodPlanks }, model)
		Util.part({ Size = Vector3.new(3, 0.15, 0.5), CFrame = CFrame.new(bx, y + STOREY - 0.8, bz), Color = C(255, 250, 230), Material = Enum.Material.Neon, CanCollide = false }, model)
		if rng:NextNumber() < 0.18 then
			local l = Instance.new("PointLight")
			l.Range = 22
			l.Brightness = 1.1
			l.Color = pick(rng, { C(255, 220, 150), C(170, 220, 255), C(255, 160, 170) })
			l.Parent = model:FindFirstChildWhichIsA("BasePart")
		end
		-- exterior: window glow patches, AC boxes, laundry
		for _ = 1, 2 do
			local side = pick(rng, { "N", "S", "E", "W" })
			local off = rng:NextNumber(-4, 4)
			local px, pz, sx, sz
			if side == "N" or side == "S" then
				px, pz, sx, sz = bx + off, bz + (side == "N" and HALF + 0.35 or -HALF - 0.35), 2.4, 0.12
			else
				px, pz, sx, sz = bx + (side == "E" and HALF + 0.35 or -HALF - 0.35), bz + off * 0.6, 0.12, 2.4
			end
			Util.part({ Size = Vector3.new(sx, 1.8, sz), CFrame = CFrame.new(px, y + rng:NextNumber(2.2, 4.4), pz), Color = pick(rng, NEON), Material = Enum.Material.Neon, CanCollide = false }, model)
			if rng:NextNumber() < 0.35 then
				Util.part({ Size = Vector3.new(sx > 1 and 1.8 or 1, 1.4, sz > 1 and 1.8 or 1), CFrame = CFrame.new(px + (sx < 1 and (side == "E" and 0.6 or -0.6) or 0), y + 5.4, pz + (sz < 1 and (side == "N" and 0.6 or -0.6) or 0)), Color = C(225, 225, 230), Material = Enum.Material.Plastic, CanCollide = false }, model)
			end
		end
		-- stash crates are scattered through the levels (not floor 1: that is the alley)
		if s >= 2 and rng:NextNumber() < 0.16 and ctx.crates < 46 then
			ctx.crates += 1
			ctx.lootCrate(model, Vector3.new(bx - sg * 4, y, bz + 0.5), s >= 5 and 4 or 3, s >= 5 and "📦 Top-floor stash" or "📦 Stash")
		end
		-- upstairs people: thugs, cops, residents
		if s >= 2 and rng:NextNumber() < 0.14 and #ctx.npcs < 34 then
			table.insert(ctx.npcs, { pos = Vector3.new(bx - sg * 0.5, y, bz + 2.4), face = Vector3.new(0, 0, -1) })
		end
	end
	-- roof: slab with stair slot, parapet, tank, aerial, laundry, antenna
	local ry = h * STOREY
	slab(model, bx, bz, ry, sgnOf(h + 1), floorCol)
	for _, side in { "N", "S", "E", "W" } do
		local d = doors[side][h + 1]
		wall(model, bx, bz, side, ry, 1.1, d == true, col, Enum.Material.Concrete, 0.5)
	end
	local sgR = sgnOf(h + 1)
	if rng:NextNumber() < 0.7 then
		Util.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 2.8, 2.8), CFrame = CFrame.new(bx - sgR * 3.5, ry + 2.6, bz + 3.5) * CFrame.Angles(0, 0, math.rad(90)), Color = pick(rng, { C(40, 90, 170), C(30, 30, 34), C(150, 150, 155) }), Material = Enum.Material.Plastic }, model)
		for _, dx in { -1, 1 } do
			Util.part({ Size = Vector3.new(0.3, 1.8, 0.3), CFrame = CFrame.new(bx - sgR * 3.5 + dx, ry + 0.9, bz + 3.5), Color = C(60, 60, 64), Material = Enum.Material.Metal }, model)
		end
	end
	Util.part({ Size = Vector3.new(0.2, rng:NextNumber(5, 10), 0.2), CFrame = CFrame.new(bx - sgR * 5, ry + 4, bz - 4), Color = C(50, 50, 54), Material = Enum.Material.Metal, CanCollide = false }, model)
	if rng:NextNumber() < 0.6 then -- washing line on the roof
		for _, dx in { -2.4, 2.4 } do
			Util.part({ Size = Vector3.new(0.2, 3, 0.2), CFrame = CFrame.new(bx - sgR * 3 + dx, ry + 1.5, bz - 2.8), Color = C(80, 70, 60), Material = Enum.Material.Wood, CanCollide = false }, model)
		end
		Util.part({ Size = Vector3.new(4.8, 0.06, 0.06), CFrame = CFrame.new(bx - sgR * 3, ry + 2.8, bz - 2.8), Color = C(220, 210, 190), CanCollide = false }, model)
		for k = -1, 1 do
			Util.part({ Size = Vector3.new(0.9, 1.4, 0.08), CFrame = CFrame.new(bx - sgR * 3 + k * 1.4, ry + 2, bz - 2.8), Color = pick(rng, CLOTH), Material = Enum.Material.Fabric, CanCollide = false }, model)
		end
	end
	-- vertical pipe up one corner, climbable ladder up an alley face
	if rng:NextNumber() < 0.6 then
		Util.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(ry, 0.55, 0.55), CFrame = CFrame.new(bx + HALF + 0.5, ry / 2, bz + HALF + 0.5) * CFrame.Angles(0, 0, math.rad(90)), Color = pick(rng, { C(110, 110, 114), C(130, 80, 55), C(60, 70, 60) }), Material = Enum.Material.Metal, CanCollide = false }, model)
	end
	local lside = rng:NextNumber() < 0.5 and 1 or -1
	local ladder = Instance.new("TrussPart")
	ladder.Name = "Ladder"
	ladder.Anchored = true
	ladder.Size = Vector3.new(2, ry + 2, 2)
	ladder.Color = C(100, 80, 60)
	ladder.Material = Enum.Material.Metal
	ladder.CFrame = CFrame.new(bx + rng:NextNumber(3.2, 4.6) * (rng:NextNumber() < 0.5 and 1 or -1), (ry + 2) / 2, bz + lside * (HALF + 1.2))
	ladder.Parent = model
	-- a facade sign
	if rng:NextNumber() < 0.55 then
		local sy = rng:NextNumber(3, math.max(4, ry - 3))
		local sidez = rng:NextNumber() < 0.5 and 1 or -1
		local sign = Util.part({ Size = Vector3.new(4.2, 1.6, 0.3), CFrame = CFrame.new(bx + rng:NextNumber(-3, 3), sy, bz + sidez * (HALF + 0.5)), Color = pick(rng, { C(230, 60, 80), C(60, 200, 160), C(250, 200, 60), C(80, 120, 230) }), Material = Enum.Material.Neon, CanCollide = false }, model)
		if ctx.signs < 40 then
			ctx.signs += 1
			Util.billboard(sign, pick(rng, SIGNS), { y = 0, w = 220, h = 26, color = C(30, 20, 20), maxDist = 70 })
		end
	end
	-- everything under the roof counts as indoors (tagged for the air-quality and meditation systems)
	local zone = Util.part({ Name = "IndoorZone", Size = Vector3.new(FW, h * STOREY, FW), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, CFrame = CFrame.new(bx, h * STOREY / 2, bz) }, model)
	CollectionService:AddTag(zone, "Indoor")
	model.Parent = folder
end

function Megablock.build(folder, rng, H, B, helpers, avoid)
	local mega = Instance.new("Folder")
	mega.Name = "TheStack"
	mega.Parent = folder
	local ax, zc = (B.x1 + B.x2) / 2, (B.z1 + B.z2) / 2
	-- paved base so the district reads differently from the mud
	Util.part({ Name = "StackPlaza", Size = Vector3.new(B.x2 - B.x1, 0.3, B.z2 - B.z1), Color = C(84, 80, 76), Material = Enum.Material.Concrete, CFrame = CFrame.new(ax, 0.15, zc) }, mega)
	-- cells
	local grid = {}
	local cells = {}
	local i = 0
	local bx = B.x1 + 14
	while bx < B.x2 - 14 do
		grid[i] = {}
		local j = 0
		local bz = B.z2 - 14
		while bz > B.z1 + 14 do
			local skip = math.abs(bx - ax) < 16 or math.abs(bz - zc) < 16 -- main avenue and cross street
			for _, p in avoid or {} do
				if (p.X - bx) ^ 2 + (p.Z - bz) ^ 2 < 14 ^ 2 then
					skip = true
				end
			end
			if not skip and H.nearRiver(bx, bz, 22) then
				skip = true
			end
			if not skip and rng:NextNumber() < 0.04 then
				skip = true -- a light well
			end
			if not skip then
				local d = math.clamp(math.sqrt(((bx - ax) / ((B.x2 - B.x1) / 2)) ^ 2 + ((bz - zc) / ((B.z2 - B.z1) / 2)) ^ 2), 0, 1)
				local hgt = math.clamp(math.floor(2.6 + (1 - d) * 3.6 + rng:NextNumber(-1, 1.2) + 0.5), 2, 6)
				local cell = { i = i, j = j, x = bx, z = bz, h = hgt, doors = { N = {}, S = {}, E = {}, W = {} } }
				grid[i][j] = cell
				table.insert(cells, cell)
			end
			j += 1
			bz -= PITCH
		end
		i += 1
		bx += PITCH
	end
	-- bridges between neighbours (east: i+1, south: j+1 = lower z)
	local ctxWires = 0
	local function bridge(a, b, alongX, s)
		local y = (s - 1) * STOREY
		if alongX then
			Util.part({ Name = "PlankBridge", Size = Vector3.new(PITCH - FW + 1.2, 0.4, 3.2), CFrame = CFrame.new((a.x + b.x) / 2, y - 0.2, a.z + DOORZ), Color = C(120, 92, 60), Material = Enum.Material.WoodPlanks }, mega)
			for _, dz in { -1.5, 1.5 } do
				Util.part({ Size = Vector3.new(PITCH - FW + 1.2, 0.1, 0.1), CFrame = CFrame.new((a.x + b.x) / 2, y + 1, a.z + DOORZ + dz), Color = C(190, 170, 130), Material = Enum.Material.Fabric, CanCollide = false }, mega)
			end
		else
			Util.part({ Name = "PlankBridge", Size = Vector3.new(3.2, 0.4, PITCH - FW + 1.2), CFrame = CFrame.new(a.x, y - 0.2, (a.z + b.z) / 2), Color = C(120, 92, 60), Material = Enum.Material.WoodPlanks }, mega)
			for _, dx in { -1.5, 1.5 } do
				Util.part({ Size = Vector3.new(0.1, 0.1, PITCH - FW + 1.2), CFrame = CFrame.new(a.x + dx, y + 1, (a.z + b.z) / 2), Color = C(190, 170, 130), Material = Enum.Material.Fabric, CanCollide = false }, mega)
			end
		end
	end
	-- roofed alley: a full-width floor slab across the gap at level s, lit from below, so the alley below becomes
	-- an enclosed hallway between two building walls (and the slab itself is a walkway between the buildings)
	local function canopy(cx, cz, sx, sz, s, lamps)
		local y = (s - 1) * STOREY
		local roofPart = Util.part({ Name = "AlleyRoof", Size = Vector3.new(sx, 0.5, sz), CFrame = CFrame.new(cx, y - 0.25, cz), Color = C(88, 84, 80), Material = Enum.Material.Concrete }, mega)
		local long = math.max(sx, sz)
		Util.part({ Size = sx > sz and Vector3.new(long * 0.8, 0.12, 0.3) or Vector3.new(0.3, 0.12, long * 0.8), CFrame = CFrame.new(cx, y - 0.6, cz), Color = pick(rng, NEON), Material = Enum.Material.Neon, CanCollide = false, CastShadow = false }, mega)
		if lamps and rng:NextNumber() < 0.3 then
			local l = Instance.new("PointLight")
			l.Range = 16
			l.Brightness = 0.9
			l.Color = C(255, 210, 150)
			l.Parent = roofPart
		end
		if s == 2 then
			local zone = Util.part({ Name = "IndoorZone", Size = Vector3.new(sx, STOREY - 0.5, sz), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, CFrame = CFrame.new(cx, (STOREY - 0.5) / 2, cz) }, mega)
			CollectionService:AddTag(zone, "Indoor")
		end
	end
	local function wireAcross(a, b, alongX)
		local y1, y2 = rng:NextNumber(8.8, 13), rng:NextNumber(8.8, 13) -- clear of the alley roofs
		local p0, p1
		if alongX then
			p0 = Vector3.new(a.x + HALF + 0.3, y1, a.z + rng:NextNumber(-4, 0))
			p1 = Vector3.new(b.x - HALF - 0.3, y2, p0.Z)
		else
			p0 = Vector3.new(a.x + rng:NextNumber(-4, 4), y1, a.z - HALF - 0.3)
			p1 = Vector3.new(p0.X, y2, b.z + HALF + 0.3)
		end
		Util.part({ Size = Vector3.new(0.12, 0.12, (p1 - p0).Magnitude), CFrame = CFrame.lookAt((p0 + p1) / 2 - Vector3.new(0, 0.5, 0), p1), Color = C(14, 14, 16), CanCollide = false, CastShadow = false }, mega)
		if rng:NextNumber() < 0.3 then -- laundry hung across the gap
			for k = 1, 3 do
				local q = p0:Lerp(p1, k / 4)
				Util.part({ Size = Vector3.new(0.9, 1.5, 0.08), CFrame = CFrame.new(q.X, q.Y - 1.4, q.Z), Color = pick(rng, CLOTH), Material = Enum.Material.Fabric, CanCollide = false }, mega)
			end
		end
	end
	for _, a in cells do
		for _, nb in { { 1, 0 }, { 0, 1 } } do
			local b = grid[a.i + nb[1]] and grid[a.i + nb[1]][a.j + nb[2]]
			if b then
				local alongX = nb[1] == 1
				local sideA, sideB = alongX and "E" or "S", alongX and "W" or "N"
				local top = math.min(a.h, b.h) + 1
				local linked = false
				for s = 2, top do
					if s == 2 or rng:NextNumber() < 0.62 then
						linked = true
						a.doors[sideA][s], b.doors[sideB][s] = true, true
						-- even levels get a solid roofed walkway across the gap, odd levels a plank bridge: stacked, that closes the alley in
						if s % 2 == 0 then
							local gap = PITCH - FW
							if alongX then
								canopy((a.x + b.x) / 2, a.z, gap + 0.4, FW, s, true)
							else
								canopy(a.x, (a.z + b.z) / 2, FW, gap + 0.4, s, true)
							end
						else
							bridge(a, b, alongX, s)
						end
					end
				end
				-- the 4x4 crossing where four alleys meet gets a roof too
				local e, so = grid[a.i + 1] and grid[a.i + 1][a.j], grid[a.i][a.j + 1]
				if alongX and e and so and a.h >= 2 and so.h >= 2 and e.h >= 2 then
					canopy(a.x + PITCH / 2, a.z - PITCH / 2, PITCH - FW + 0.4, PITCH - FW + 0.4, 2, false)
				end
				if rng:NextNumber() < 0.7 then
					wireAcross(a, b, alongX)
				end
				a.doors[sideA][1], b.doors[sideB][1] = true, true
			end
		end
	end
	-- build the buildings
	local ctx = { crates = 0, signs = 0, npcs = {}, lootCrate = helpers.lootCrate }
	for n, cell in cells do
		building(mega, rng, cell, ctx)
		H.addRect(cell.x, cell.z, FW + 1, FW + 1)
	end
	-- alley hazards and ground stash
	for _ = 1, 14 do
		local cell = cells[rng:NextInteger(1, #cells)]
		helpers.zapper(mega, rng, cell.x + HALF + PITCH / 2 - 6, cell.z + rng:NextNumber(-5, 5), 0)
	end
	for _ = 1, 10 do
		local cell = cells[rng:NextInteger(1, #cells)]
		helpers.lootCrate(mega, Vector3.new(cell.x + 8, 0, cell.z + rng:NextNumber(-4, 4)), 3, "📦 Alley stash")
	end
	-- ground corner markers for the corner-encounter system (thugs, cops, beggars)
	local function marker(tag, n)
		for _ = 1, n do
			local cell = cells[rng:NextInteger(1, #cells)]
			local p = Instance.new("Part")
			p.Name = tag
			p.Size = Vector3.new(1, 1, 1)
			p.Transparency = 1
			p.CanCollide = false
			p.CanQuery = false
			p.Anchored = true
			p.Position = Vector3.new(cell.x + 8, 0.5, cell.z + rng:NextNumber(-4, 4))
			p:SetAttribute("Facing", p.Position + Vector3.new(0, 0, -20))
			p.Parent = mega
			CollectionService:AddTag(p, tag)
		end
	end
	marker("CornerThug", 12)
	marker("CornerCop", 6)
	marker("CornerBeggar", 8)
	-- upstairs people
	task.spawn(function()
		task.wait(8)
		local LINES = { "Level six is nicer. Only nicer.", "I have lived here forty years. The stairs are worse.", "Which floor are you looking for? Nobody knows.", "Mind the gap. There is no gap. Mind it anyway.", "Do not lean on that wire." }
		for n, spot in ctx.npcs do
			pcall(function()
				local r = n % 4
				local role = r == 0 and "police" or r == 1 and "thug" or "citizen"
				local m = Util.person(CFrame.lookAt(spot.pos, spot.pos + spot.face), { name = role == "thug" and "Stack Thug" or role == "police" and "Constable" or "Resident", role = role })
				if role == "thug" then
					m:SetAttribute("Fightable", true)
					m:SetAttribute("MaxHP", Config.THUG_HP)
					m:SetAttribute("HP", Config.THUG_HP)
					m:SetAttribute("Role", "thug")
				elseif role == "citizen" and n % 3 == 0 then
					Util.say(m, LINES[(n % #LINES) + 1], 4)
				end
			end)
			task.wait(0.2)
		end
	end)
	-- walkable streets for the crowd system: the avenue and cross street
	table.insert(H.zones, { x1 = ax - 9, x2 = ax + 9, z1 = B.z1 + 8, z2 = B.z2 - 8 })
	table.insert(H.zones, { x1 = B.x1 + 8, x2 = B.x2 - 8, z1 = zc - 9, z2 = zc + 9 })
	-- entrance sign
	local sign = Util.part({ Size = Vector3.new(24, 4, 0.5), Color = C(30, 30, 36), CFrame = CFrame.new(ax, 12, B.z2 + 4) }, mega)
	Util.billboard(sign, "THE STACK", { y = 0, w = 380, h = 70, color = C(255, 220, 120), maxDist = 200 })
	return #cells
end

return Megablock
