-- "Basti Gully": a long, ENCLOSED lane of two-storey painted slum houses right next to the plaza.
-- Facades touch on both sides, upper floors lean in, tin roofs, balconies, overhead cable tangles,
-- washing lines, a gully-cricket courtyard and chai stalls. Built before Neighborhood so the rest of
-- the district leaves room for it. Plain parts, so it works without any uploaded assets.
local Util = require(script.Parent.Util)
local Extras = require(script.Parent.Extras)
local Neighborhood = require(script.Parent.Neighborhood)
local Districts = require(script.Parent.Districts)

local Gully = {}
local C = Color3.fromRGB

local PAINT = { C(70, 150, 190), C(220, 120, 140), C(230, 190, 80), C(90, 170, 130), C(225, 140, 70), C(150, 110, 190), C(200, 80, 70), C(240, 225, 195), C(110, 150, 215), C(60, 130, 120) }
local DOORS = { C(120, 60, 40), C(40, 70, 120), C(30, 100, 80), C(150, 90, 30), C(70, 40, 70) }
local CLOTH = { C(235, 90, 130), C(250, 200, 50), C(70, 160, 230), C(240, 240, 235), C(60, 190, 120), C(250, 130, 40), C(170, 80, 200) }
local ROOFS = { C(110, 70, 52), C(90, 94, 100), C(60, 100, 150), C(130, 70, 50), C(30, 30, 34) }

local LANE_W = 9
local LENGTH = 112
local DEPTH = 11

local LEN_REGION = { w = LANE_W + DEPTH * 2 + 6 } -- footprint width across the lane

-- candidate corridors: cardinal directions starting just outside the plaza, shifted sideways
local function candidates()
	local list = {}
	for _, lat in { 0, 40, -40, 80, -80, 120, -120 } do
		for _, d in { { 0, -1 }, { -1, 0 }, { 1, 0 }, { 0, 1 } } do
			table.insert(list, { dir = Vector3.new(d[1], 0, d[2]), lat = lat })
		end
	end
	return list
end

local function inBounds(b, x, z, m)
	return x > b.x1 - m and x < b.x2 + m and z > b.z1 - m and z < b.z2 + m
end

local function clear(origin, dir)
	local side = Vector3.new(-dir.Z, 0, dir.X)
	for i = 0, LENGTH, 8 do
		for _, o in { -LEN_REGION.w / 2, 0, LEN_REGION.w / 2 } do
			local p = origin + dir * i + side * o
			if Neighborhood.inRect(p.X, p.Z) or Extras.riverDist(p.X, p.Z) < 24 or Neighborhood.onRoad(p.X, p.Z, 1) or inBounds(Districts.maze, p.X, p.Z, 6) or inBounds(Districts.callCenter, p.X, p.Z, 6) or ((p.X - 175) ^ 2 + (p.Z - 150) ^ 2) < 70 ^ 2 or (p.X ^ 2 + p.Z ^ 2) < 62 ^ 2 or Neighborhood.inRect(p.X, p.Z) then
				return false
			end
		end
	end
	return true
end

local function build(map, index)
	local rng = Random.new(4242 + (index or 1) * 37)
	local found
	for _, c in candidates() do
		local side = Vector3.new(-c.dir.Z, 0, c.dir.X)
		local origin = c.dir * 66 + side * c.lat
		if clear(origin, c.dir) then
			found = { origin = origin, dir = c.dir }
			break
		end
	end
	if not found then
		warn("[Gully] no clear spot for the gully; skipped")
		return
	end
	local origin, dir = found.origin, found.dir
	local yaw = math.atan2(-dir.X, -dir.Z) -- local +X runs along dir
	-- we use local x = along the lane, z = across it; base maps local axes onto the world
	local base = CFrame.fromMatrix(origin, dir, Vector3.yAxis)
	local folder = Instance.new("Folder")
	folder.Name = index == 1 and "BastiGully" or ("BastiGully" .. index)
	folder.Parent = map.world

	-- reserve the footprint so the neighbourhood leaves it alone
	local corners = {}
	for _, x in { 0, LENGTH } do
		for _, z in { -LEN_REGION.w / 2, LEN_REGION.w / 2 } do
			table.insert(corners, (base * CFrame.new(x, 0, z)).Position)
		end
	end
	local minX, maxX, minZ, maxZ = 1e9, -1e9, 1e9, -1e9
	for _, p in corners do
		minX, maxX = math.min(minX, p.X), math.max(maxX, p.X)
		minZ, maxZ = math.min(minZ, p.Z), math.max(maxZ, p.Z)
	end
	Neighborhood.addRect((minX + maxX) / 2, (minZ + maxZ) / 2, maxX - minX, maxZ - minZ)
	if index == 1 then
		Gully.footprint = { x1 = minX, x2 = maxX, z1 = minZ, z2 = maxZ }
	end
	-- walking zone along the lane centre for street crowds
	local a, b = (base * CFrame.new(4, 0, 0)).Position, (base * CFrame.new(LENGTH - 4, 0, 0)).Position
	local half = LANE_W / 2 - 1.5
	local zone = { x1 = math.floor(math.min(a.X, b.X) - (math.abs(dir.Z) > 0.5 and half or 0)), x2 = math.ceil(math.max(a.X, b.X) + (math.abs(dir.Z) > 0.5 and half or 0)), z1 = math.floor(math.min(a.Z, b.Z) - (math.abs(dir.X) > 0.5 and half or 0)), z2 = math.ceil(math.max(a.Z, b.Z) + (math.abs(dir.X) > 0.5 and half or 0)) }
	if index == 1 then
		Gully.zone = zone
	else
		table.insert(Districts.zones, zone)
	end

	local function P(props, x, y, z, rx, ry, rz)
		props.CFrame = base * CFrame.new(x, y, z) * CFrame.Angles(rx or 0, ry or 0, rz or 0)
		return Util.part(props, folder)
	end

	-- lane floor with dark puddles
	P({ Name = "GullyFloor", Size = Vector3.new(LENGTH, 0.4, LANE_W + 2), Color = C(88, 82, 76), Material = Enum.Material.Concrete, variant = "MoldyConcrete" }, LENGTH / 2, 0.1, 0)
	for _ = 1, 10 do
		P({ Size = Vector3.new(rng:NextNumber(3, 7), 0.05, rng:NextNumber(1.5, 3)), Color = C(50, 55, 58), Material = Enum.Material.Glass, Transparency = 0.2, Reflectance = 0.25, CanCollide = false }, rng:NextNumber(6, LENGTH - 6), 0.33, rng:NextNumber(-3, 3))
	end

	-- the cricket courtyard: houses on the north side stop for a gap in the middle
	local gapA, gapB = LENGTH * 0.45, LENGTH * 0.45 + 22
	-- the chai stall nook on the other side
	local nookA, nookB = LENGTH * 0.18, LENGTH * 0.18 + 12

	local function house(side, x0, w)
		local h1, h2 = 7, rng:NextNumber(6, 8)
		local paint = PAINT[rng:NextInteger(1, #PAINT)]
		local zc = side * (LANE_W / 2 + DEPTH / 2)
		local face = side * (LANE_W / 2)
		local cx = x0 + w / 2
		-- ground floor + leaning upper floor
		P({ Name = "House", Size = Vector3.new(w, h1, DEPTH), Color = paint, Material = Enum.Material.Concrete, variant = "MoldyConcrete" }, cx, h1 / 2, zc)
		local lean = rng:NextNumber(0.3, 1.4)
		P({ Name = "Upper", Size = Vector3.new(w, h2, DEPTH + lean), Color = PAINT[rng:NextInteger(1, #PAINT)], Material = Enum.Material.Concrete, variant = "MoldyConcrete" }, cx, h1 + h2 / 2, zc - side * lean / 2 + 0 )
		P({ Size = Vector3.new(w + 0.4, 0.5, 1.2), Color = C(70, 66, 62), Material = Enum.Material.Concrete }, cx, h1, face - side * 0.2)
		-- door and windows
		local doorX = cx + rng:NextNumber(-w / 4, w / 4)
		P({ Name = "Door", Size = Vector3.new(2.4, 4.6, 0.3), Color = DOORS[rng:NextInteger(1, #DOORS)], Material = Enum.Material.Wood, CanCollide = false }, doorX, 2.4, face - side * 0.16)
		for wi = 1, 2 do
			local wx = cx + (wi == 1 and -1 or 1) * w * 0.28
			P({ Size = Vector3.new(2, 2.4, 0.3), Color = C(30, 34, 40), Material = Enum.Material.Glass, CanCollide = false }, wx, h1 + 3.4, face - side * (0.1 + lean))
			if rng:NextNumber() < 0.6 then
				P({ Size = Vector3.new(1, 2.6, 0.2), Color = DOORS[rng:NextInteger(1, #DOORS)], Material = Enum.Material.Wood, CanCollide = false }, wx - 1.4, h1 + 3.4, face - side * (0.2 + lean))
				P({ Size = Vector3.new(1, 2.6, 0.2), Color = DOORS[rng:NextInteger(1, #DOORS)], Material = Enum.Material.Wood, CanCollide = false }, wx + 1.4, h1 + 3.4, face - side * (0.2 + lean))
			end
		end
		-- balcony with railing on about half the upper floors
		if rng:NextNumber() < 0.55 then
			local bx = cx + rng:NextNumber(-w / 5, w / 5)
			P({ Size = Vector3.new(5, 0.4, 2), Color = C(110, 104, 98), Material = Enum.Material.Concrete }, bx, h1 + 0.2, face - side * (1.5 + lean))
			P({ Size = Vector3.new(5, 1.6, 0.2), Color = C(60, 56, 52), Material = Enum.Material.Metal, Transparency = 0.15 }, bx, h1 + 1.2, face - side * (2.5 + lean))
		end
		-- AC box, pipes
		if rng:NextNumber() < 0.45 then
			P({ Size = Vector3.new(2, 1.4, 1.2), Color = C(215, 215, 210), Material = Enum.Material.SmoothPlastic }, cx + rng:NextNumber(-w / 3, w / 3), h1 + 5.3, face - side * (0.8 + lean))
		end
		-- tin roof, tilted, with a tarp or tank on some
		local top = h1 + h2
		P({ Name = "Roof", Size = Vector3.new(w + 0.8, 0.4, DEPTH + lean + 1.6), Color = ROOFS[rng:NextInteger(1, #ROOFS)], Material = Enum.Material.CorrodedMetal, variant = "RustMetal" }, cx, top + 0.6, zc - side * lean / 2, 0, 0, side * rng:NextNumber(0.04, 0.12))
		if rng:NextNumber() < 0.35 then
			P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 3, 3), Color = C(40, 70, 130), Material = Enum.Material.Plastic }, cx, top + 2.4, zc, 0, 0, math.rad(90))
		end
		for _ = 1, rng:NextInteger(0, 2) do
			P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 2.2, 2.2), Color = C(26, 26, 28), Material = Enum.Material.Rubber, CanCollide = false }, cx + rng:NextNumber(-w / 3, w / 3), top + 1.2, zc + rng:NextNumber(-2, 2), 0, 0, math.rad(90)) -- tyre weighing the roof down
		end
	end

	for side = -1, 1, 2 do
		local x = 0
		while x < LENGTH - 6 do
			local w = rng:NextNumber(8, 12)
			local blocked = (side == 1 and x + w > gapA and x < gapB) or (side == -1 and x + w > nookA and x < nookB)
			if blocked then
				x = (side == 1 and gapB or nookB)
			else
				house(side, x, w)
				x += w + rng:NextNumber(0, 0.4)
			end
		end
	end

	-- upper-floor "bridge" planks and arches so the lane feels enclosed
	for i = 1, 7 do
		local x = 12 + (i - 1) * 15 + rng:NextNumber(-2, 2)
		if not (x > gapA - 2 and x < gapB + 2) then
			P({ Name = "BridgeBeam", Size = Vector3.new(1.4, 0.5, LANE_W + 1), Color = C(86, 62, 42), Material = Enum.Material.WoodPlanks, variant = "RottenWood" }, x, 8.2 + rng:NextNumber(0, 2), 0)
			local cloth = CLOTH[rng:NextInteger(1, #CLOTH)]
			P({ Name = "Tarp", Size = Vector3.new(rng:NextNumber(4, 7), 0.15, LANE_W - 1), Color = cloth, Material = Enum.Material.Fabric, CanCollide = false, Transparency = 0.1 }, x + 3, 9.6, 0, 0, 0, rng:NextNumber(-0.06, 0.06))
		end
	end

	-- overhead cable tangles (dark thin parts sagging between facades) + washing lines with clothes
	for i = 1, 22 do
		local x = rng:NextNumber(4, LENGTH - 4)
		local y = rng:NextNumber(9, 15)
		for _ = 1, rng:NextInteger(2, 4) do
			local dx = rng:NextNumber(-3, 3)
			local sag = rng:NextNumber(0.5, 1.6)
			local half = (LANE_W + 1) / 2 + 0.5
			-- two segments meeting in the middle make a visible sag
			local len = math.sqrt(half ^ 2 + sag ^ 2)
			local ang = math.atan2(sag, half)
			P({ Name = "Cable", Size = Vector3.new(0.14, 0.14, len), Color = C(16, 16, 18), Material = Enum.Material.SmoothPlastic, CanCollide = false }, x + dx, y - sag / 2, -half / 2, ang, 0, 0)
			P({ Name = "Cable", Size = Vector3.new(0.14, 0.14, len), Color = C(16, 16, 18), Material = Enum.Material.SmoothPlastic, CanCollide = false }, x + dx, y - sag / 2, half / 2, -ang, 0, 0)
		end
		if i % 3 == 0 then
			-- washing line
			local ly = rng:NextNumber(9, 12)
			P({ Name = "WashLine", Size = Vector3.new(0.1, 0.1, LANE_W + 1), Color = C(200, 200, 195), Material = Enum.Material.Fabric, CanCollide = false }, x, ly, 0)
			for k = -3, 3 do
				if rng:NextNumber() < 0.75 then
					P({ Name = "Cloth", Size = Vector3.new(0.12, rng:NextNumber(2, 3.4), rng:NextNumber(1, 1.7)), Color = CLOTH[rng:NextInteger(1, #CLOTH)], Material = Enum.Material.Fabric, CanCollide = false }, x, ly - 1.4, k * 1.25 + rng:NextNumber(-0.2, 0.2), rng:NextNumber(-0.1, 0.1), 0, 0)
				end
			end
		end
	end

	-- entrance arch + sign at the plaza end
	for _, s in { -1, 1 } do
		P({ Size = Vector3.new(1.4, 12, 1.4), Color = C(150, 40, 40), Material = Enum.Material.Concrete }, 1, 6, s * (LANE_W / 2 + 0.2))
	end
	local sign = P({ Name = "GullySign", Size = Vector3.new(1, 2.6, LANE_W + 2), Color = C(245, 190, 40), Material = Enum.Material.SmoothPlastic }, 1, 12.4, 0)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Left
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 50
	sg.Parent = sign
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = "🛺 BASTI GALLI NO. 7 🏏"
	lbl.TextScaled = true
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextColor3 = C(40, 20, 10)
	lbl.Parent = sg
	local sg2 = sg:Clone()
	sg2.Face = Enum.NormalId.Right
	sg2.Parent = sign

	-- warm string lights down the lane
	for i = 1, 10 do
		local lamp = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.8, 0.8), Color = C(255, 200, 100), Material = Enum.Material.Neon, CanCollide = false }, 6 + i * 10, 11.2, rng:NextNumber(-2, 2))
		local light = Instance.new("PointLight")
		light.Color = C(255, 190, 110)
		light.Range = 16
		light.Brightness = 1.2
		light.Parent = lamp
	end

	-- ===== chai stall in the nook =====
	do
		local cx = (nookA + nookB) / 2
		local cz = -(LANE_W / 2 + 4)
		P({ Name = "ChaiCounter", Size = Vector3.new(6, 3, 2.4), Color = C(120, 80, 50), Material = Enum.Material.WoodPlanks, variant = "RottenWood" }, cx, 1.5, cz)
		P({ Size = Vector3.new(7.4, 0.3, 4.4), Color = C(235, 110, 40), Material = Enum.Material.Fabric }, cx, 7.2, cz, 0, 0, 0.1)
		for _, dx in { -3.4, 3.4 } do
			P({ Size = Vector3.new(0.3, 7.2, 0.3), Color = C(80, 60, 40), Material = Enum.Material.Wood }, cx + dx, 3.6, cz - 1.8)
		end
		P({ Name = "Kettle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 1.6, 1.6), Color = C(190, 190, 200), Material = Enum.Material.Metal, CanCollide = false }, cx - 1, 3.8, cz, 0, 0, math.rad(90))
		for g = 0, 4 do
			P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.7, 0.5, 0.5), Color = C(235, 220, 200), Material = Enum.Material.Glass, Transparency = 0.2, CanCollide = false }, cx + 0.6 + g * 0.6, 3.3, cz + 0.4, 0, 0, math.rad(90))
		end
		for _, dx in { -3, 3 } do
			P({ Size = Vector3.new(1.4, 1.2, 1.4), Color = C(70, 100, 160), Material = Enum.Material.Plastic }, cx + dx, 0.8, cz + 3.4) -- stools
		end
		local signp = P({ Size = Vector3.new(5, 1.2, 0.2), Color = C(30, 40, 30), Material = Enum.Material.SmoothPlastic }, cx, 8.6, cz - 1.8)
		Util.billboard(signp, "☕ CHAI 5₹", { y = 1.6, w = 160, h = 40, color = C(250, 230, 200), maxDist = 40 })
	end

	-- ===== gully cricket courtyard =====
	local pitchX = (gapA + gapB) / 2
	do
		local cz = LANE_W / 2 + DEPTH / 2
		P({ Size = Vector3.new(22, 0.2, DEPTH), Color = C(176, 150, 110), Material = Enum.Material.Sand }, pitchX, 0.3, cz)
		-- chalk crease + stumps (a bucket and a painted wicket on the wall)
		P({ Size = Vector3.new(0.3, 0.05, 8), Color = C(245, 245, 240), Material = Enum.Material.SmoothPlastic, CanCollide = false }, pitchX - 6, 0.43, cz)
		P({ Size = Vector3.new(0.3, 0.05, 8), Color = C(245, 245, 240), Material = Enum.Material.SmoothPlastic, CanCollide = false }, pitchX + 6, 0.43, cz)
		for i = -1, 1 do
			P({ Name = "Stump", Size = Vector3.new(0.25, 2.6, 0.25), Color = C(220, 190, 120), Material = Enum.Material.Wood, CanCollide = false }, pitchX + 8, 1.6, cz + i * 0.55)
		end
		P({ Size = Vector3.new(0.5, 0.15, 1.8), Color = C(230, 220, 190), Material = Enum.Material.Wood, CanCollide = false }, pitchX + 8, 3, cz)
		-- back wall of the courtyard
		P({ Size = Vector3.new(24, 12, 1), Color = C(205, 150, 90), Material = Enum.Material.Concrete }, pitchX, 6, LANE_W / 2 + DEPTH + 0.5)
		-- the ball and a plastic bat
		P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7), Color = C(200, 40, 40), Material = Enum.Material.SmoothPlastic, CanCollide = false }, pitchX - 2, 0.7, cz + 1)
		P({ Size = Vector3.new(0.5, 3.4, 0.3), Color = C(210, 170, 100), Material = Enum.Material.Wood, CanCollide = false }, pitchX + 6.5, 1.8, cz - 1.5, 0, 0, 0.3)
		local flag = P({ Size = Vector3.new(4, 1, 0.2), Color = C(30, 80, 140), Material = Enum.Material.SmoothPlastic, CanCollide = false }, pitchX, 11, LANE_W / 2 + DEPTH)
		Util.billboard(flag, "🏏 GULLY CRICKET", { y = 1.4, w = 200, h = 40, color = C(255, 255, 255), maxDist = 50 })
	end

	-- people: kids playing cricket, a chai-wala and customers
	task.spawn(function()
		local function at(x, z, faceX, faceZ)
			local pos = (base * CFrame.new(x, 0, z)).Position
			local look = (base * CFrame.new(faceX, 0, faceZ)).Position
			return CFrame.lookAt(pos, Vector3.new(look.X, pos.Y, look.Z))
		end
		local cz = LANE_W / 2 + DEPTH / 2
		local ok, err = pcall(function()
			Util.person(at(pitchX + 7, cz, pitchX - 6, cz), { name = "Wicketkeeper Kid", role = "kid" })
			Util.person(at(pitchX - 6, cz - 1, pitchX + 6, cz), { name = "Bowler Kid", role = "kid" })
			Util.person(at(pitchX + 5, cz + 1, pitchX - 6, cz), { name = "Batting Kid", role = "kid" })
			local nx = (nookA + nookB) / 2
			Util.person(at(nx, -(LANE_W / 2 + 6), nx, -3), { name = "Chai Wala", role = "vendor" })
			Util.person(at(nx - 3, -(LANE_W / 2 + 2), nx, -(LANE_W / 2 + 4)), { name = "Chai Customer", role = "citizen" })
			Util.person(at(nx + 3, -(LANE_W / 2 + 2), nx, -(LANE_W / 2 + 4)), { name = "Chai Customer", role = "citizen" })
		end)
		if not ok then
			warn("[Gully] people failed: " .. tostring(err))
		end
	end)
end

-- three enclosed alleys, each on its own side of the plaza
function Gully.init(map)
	for i = 1, 3 do
		local ok, err = pcall(build, map, i)
		if not ok then
			warn("[Gully] " .. i .. ": " .. tostring(err))
		end
	end
end

return Gully
