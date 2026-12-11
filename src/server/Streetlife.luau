-- Street dressing: potholes, patchy half-dead grass, parked mopeds, bus stops and joke billboards (fictional brands only).
local Util = require(script.Parent.Util)
local Extras = require(script.Parent.Extras)
local Neighborhood = require(script.Parent.Neighborhood)

local Streetlife = {}
local C = Color3.fromRGB

local function guard(name, fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		warn("[Streetlife] " .. name .. ": " .. tostring(err))
	end
end

local function openAt(x, z, margin)
	return not Neighborhood.inRect(x, z) and Extras.riverDist(x, z) > (Extras.RIVER_W / 2 + (margin or 6)) and (x * x + z * z) > 64 * 64
end

local function potholes(folder, rng)
	local n = 0
	for _, r in Neighborhood.roads do
		local w, len = r.x2 - r.x1, r.z2 - r.z1
		local alongZ = len > w
		local length = alongZ and len or w
		local width = alongZ and w or len
		for _ = 1, math.floor(length / 16) do
			local t = rng:NextNumber(0, length)
			local o = rng:NextNumber(0.5, width - 0.5)
			local x = alongZ and (r.x1 + o) or (r.x1 + t)
			local z = alongZ and (r.z1 + t) or (r.z1 + o)
			local sz = rng:NextNumber(2.2, 5)
			Util.part({ Name = "PotholeRim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.06, sz + 1.2, sz + 1.2), Color = C(104, 100, 96), Material = Enum.Material.Concrete, CanCollide = false, CastShadow = false, CFrame = CFrame.new(x, 0.32, z) * CFrame.Angles(0, 0, math.rad(90)) }, folder)
			local inner = Util.part({ Name = "Pothole", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, sz, sz * rng:NextNumber(0.7, 1)), Color = rng:NextNumber() < 0.35 and C(70, 78, 84) or C(26, 24, 22), Material = rng:NextNumber() < 0.35 and Enum.Material.Glass or Enum.Material.Asphalt, CanCollide = false, CastShadow = false, CFrame = CFrame.new(x, 0.36, z) * CFrame.Angles(0, rng:NextNumber(0, 3), math.rad(90)) }, folder)
			if rng:NextNumber() < 0.5 then -- crack
				Util.part({ Name = "Crack", Size = Vector3.new(0.18, 0.05, rng:NextNumber(4, 9)), Color = C(30, 28, 26), CanCollide = false, CastShadow = false, CFrame = CFrame.new(x, 0.34, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0) }, folder)
			end
			n += 1
			if n % 40 == 0 then
				task.wait()
			end
		end
	end
end

local function grass(folder, rng)
	local placed, tries = 0, 0
	while placed < 240 and tries < 2400 do
		tries += 1
		local x, z = rng:NextNumber(-330, 330), rng:NextNumber(-430, 280)
		if openAt(x, z) and not Neighborhood.onRoad(x, z, 3) then
			local sz = rng:NextNumber(5, 15)
			local alive = rng:NextNumber() < 0.5
			Util.part({ Name = "GrassPatch", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, sz, sz * rng:NextNumber(0.6, 1)), Color = alive and C(98, 120, 56) or C(140, 128, 74), Material = Enum.Material.Grass, CanCollide = false, CastShadow = false, CFrame = CFrame.new(x, 0.05, z) * CFrame.Angles(0, rng:NextNumber(0, 3), math.rad(90)) }, folder)
			for _ = 1, rng:NextInteger(2, 4) do
				local h = rng:NextNumber(0.9, 2)
				Util.part({ Name = "Tuft", Size = Vector3.new(0.12, h, 0.5), Color = rng:NextNumber() < 0.5 and C(150, 140, 78) or C(100, 126, 56), Material = Enum.Material.Grass, CanCollide = false, CastShadow = false, CFrame = CFrame.new(x + rng:NextNumber(-sz / 3, sz / 3), h / 2, z + rng:NextNumber(-sz / 3, sz / 3)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 3), rng:NextNumber(-0.3, 0.3)) }, folder)
			end
			placed += 1
			if placed % 30 == 0 then
				task.wait()
			end
		end
	end
end

local MOPEDS = { C(190, 40, 40), C(40, 80, 170), C(30, 30, 34), C(225, 225, 220), C(40, 130, 80), C(230, 170, 30) }
local function moped(parent, rng, x, z, yaw)
	local m = Instance.new("Model")
	m.Name = "Moped"
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
	local body = MOPEDS[rng:NextInteger(1, #MOPEDS)]
	local function P(props, l)
		props.CFrame = cf * l
		return Util.part(props, m)
	end
	for _, zz in { -2, 2 } do
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.7, 2.2, 2.2), Color = C(24, 24, 26), Material = Enum.Material.Rubber }, CFrame.new(0, 1.1, zz) * CFrame.Angles(0, 0, math.rad(90)))
	end
	P({ Name = "Body", Size = Vector3.new(1.2, 1.2, 3.4), Color = body, Material = Enum.Material.Metal }, CFrame.new(0, 1.9, 0.3))
	P({ Size = Vector3.new(1.1, 0.4, 2), Color = C(30, 26, 24), Material = Enum.Material.Fabric }, CFrame.new(0, 2.7, 0.8))
	P({ Size = Vector3.new(2.2, 0.2, 0.2), Color = C(60, 60, 64), Material = Enum.Material.Metal }, CFrame.new(0, 3.2, -1.7))
	P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7), Color = C(255, 240, 180), Material = Enum.Material.Neon, CanCollide = false }, CFrame.new(0, 2.8, -2.1))
	P({ Size = Vector3.new(0.3, 1.5, 0.3), Color = C(60, 60, 64), Material = Enum.Material.Metal }, CFrame.new(0, 2, -1.8))
	m.Parent = parent
end

local function mopeds(folder, rng)
	local n = 0
	for _, r in Neighborhood.roads do
		local w, len = r.x2 - r.x1, r.z2 - r.z1
		local alongZ = len > w
		local length = alongZ and len or w
		for _ = 1, math.max(1, math.floor(length / 26)) do
			local t = rng:NextNumber(4, length - 4)
			local side = rng:NextNumber() < 0.5 and -1 or 1
			local x = alongZ and (side < 0 and r.x1 - 2.4 or r.x2 + 2.4) or (r.x1 + t)
			local z = alongZ and (r.z1 + t) or (side < 0 and r.z1 - 2.4 or r.z2 + 2.4)
			if not Neighborhood.inRect(x, z) then
				moped(folder, rng, x, z, (alongZ and 0 or math.rad(90)) + rng:NextNumber(-0.25, 0.25))
				n += 1
				if n % 12 == 0 then
					task.wait()
				end
			end
		end
	end
	-- a few tipped over and parked in the plaza fringe
	for _ = 1, 10 do
		local a = rng:NextNumber(0, math.pi * 2)
		moped(folder, rng, math.cos(a) * 56, math.sin(a) * 56, rng:NextNumber(0, 6.28))
	end
end

local function busStops(folder, rng)
	local stops = {}
	local function try(r, t, side)
		local w, len = r.x2 - r.x1, r.z2 - r.z1
		local alongZ = len > w
		local x = alongZ and (side < 0 and r.x1 - 5 or r.x2 + 5) or (r.x1 + t)
		local z = alongZ and (r.z1 + t) or (side < 0 and r.z1 - 5 or r.z2 + 5)
		if Neighborhood.inRect(x, z) or Neighborhood.inRect(x + 4, z + 4) or Neighborhood.inRect(x - 4, z - 4) then
			return nil
		end
		return x, z, alongZ, side
	end
	for _, r in Neighborhood.roads do
		if #stops >= 4 then
			break
		end
		local len = math.max(r.x2 - r.x1, r.z2 - r.z1)
		if len > 80 then
			for _ = 1, 10 do
				local x, z, alongZ, side = try(r, rng:NextNumber(10, len - 10), rng:NextNumber() < 0.5 and -1 or 1)
				if x then
					table.insert(stops, { x = x, z = z, alongZ = alongZ, side = side })
					break
				end
			end
		end
	end
	for k, s in stops do
		-- face the road: local -Z points at the road
		local face = s.alongZ and Vector3.new(-s.side, 0, 0) or Vector3.new(0, 0, -s.side)
		local cf = CFrame.lookAt(Vector3.new(s.x, 0, s.z), Vector3.new(s.x, 0, s.z) + face)
		local function P(props, l)
			props.CFrame = cf * l
			return Util.part(props, folder)
		end
		for _, sx in { -3.2, 3.2 } do
			P({ Name = "StopPost", Size = Vector3.new(0.4, 8, 0.4), Color = C(60, 60, 64), Material = Enum.Material.Metal }, CFrame.new(sx, 4, 0))
		end
		P({ Name = "StopRoof", Size = Vector3.new(8.4, 0.4, 4.4), Color = C(150, 70, 50), Material = Enum.Material.CorrodedMetal }, CFrame.new(0, 8.2, 0.2) * CFrame.Angles(0.06, 0, 0))
		P({ Name = "StopBack", Size = Vector3.new(6.4, 4.4, 0.3), Color = C(60, 120, 170), Material = Enum.Material.Metal }, CFrame.new(0, 4.2, 2))
		P({ Name = "StopBench", Size = Vector3.new(5.6, 0.4, 1.4), Color = C(110, 84, 56), Material = Enum.Material.WoodPlanks }, CFrame.new(0, 2, 1.2))
		local sign = P({ Name = "StopSign", Size = Vector3.new(4, 1.6, 0.3), Color = C(235, 235, 235), Material = Enum.Material.SmoothPlastic }, CFrame.new(0, 9.6, -1.4))
		Util.billboard(sign, "🚌 BUS STOP — Route 7 to Anywhere Else", { y = 0, w = 300, h = 34, color = C(30, 40, 120), maxDist = 110 })
		for _ = 1, 3 do -- people waiting
			pcall(function()
				local p = (cf * CFrame.new(rng:NextNumber(-2.4, 2.4), 0.2, rng:NextNumber(-0.8, 0.4))).Position
				local m = Util.person(CFrame.lookAt(p, p + face), { name = "Waiting", role = "citizen" })
				if rng:NextNumber() < 0.5 then
					Util.say(m, ({ "The bus is late. As always.", "Route 7 is a legend. Nobody has seen it.", "I have been here since morning." })[rng:NextInteger(1, 3)], 4)
				end
			end)
		end
		if k == 1 then -- a battered bus parked at the first stop
			local bcf = CFrame.lookAt(Vector3.new(s.x, 0, s.z) + face * 13, Vector3.new(s.x, 0, s.z) + face * 13 + (s.alongZ and Vector3.new(0, 0, 1) or Vector3.new(1, 0, 0)))
			local function B(props, l)
				props.CFrame = bcf * l
				return Util.part(props, folder)
			end
			B({ Name = "Bus", Size = Vector3.new(5, 5, 15), Color = C(200, 70, 50), Material = Enum.Material.CorrodedMetal }, CFrame.new(0, 3.6, 0))
			B({ Size = Vector3.new(5.1, 1.8, 15.1), Color = C(235, 220, 170), Material = Enum.Material.Metal, CanCollide = false }, CFrame.new(0, 2, 0))
			for z = -5.5, 5.5, 2.75 do
				B({ Size = Vector3.new(5.2, 1.5, 1.8), Color = C(150, 190, 210), Material = Enum.Material.Glass, Transparency = 0.3, CanCollide = false }, CFrame.new(0, 4.6, z))
			end
			for _, wz in { -4.5, 4.5 } do
				for _, wx in { -2.5, 2.5 } do
					B({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 2.6, 2.6), Color = C(24, 24, 26), Material = Enum.Material.Rubber, CanCollide = false }, CFrame.new(wx, 1.3, wz) * CFrame.Angles(0, 0, math.rad(90)))
				end
			end
			local dest = B({ Size = Vector3.new(4, 1, 0.2), Color = C(20, 20, 24), Material = Enum.Material.SmoothPlastic, CanCollide = false }, CFrame.new(0, 5.8, -7.55))
			Util.billboard(dest, "ROUTE 7 → NOT IN SERVICE", { y = 0, w = 260, h = 28, color = C(255, 190, 60), maxDist = 90 })
			Neighborhood.addRect(s.x + face.X * 13, s.z + face.Z * 13, 8, 17)
		end
		Neighborhood.addRect(s.x, s.z, 9, 6)
	end
end

local ADS = {
	{ "ESCAPE THE SLUMS!\nMove to the United States of Bloxburg 🏡", C(40, 110, 200) },
	{ "McDHABA 🍔\nMaharaja Paneer Burger.\n100% No Beef. Now hiring!", C(220, 80, 40) },
	{ "GOLDEN CHAI™\nNow with 30% more chai!", C(200, 150, 40) },
	{ "JUGAAD BANK\nWe lend you hope.\n40% interest.", C(60, 130, 90) },
	{ "NOW HIRING!\nCall Center Row.\nNo experience. No salary.", C(120, 70, 170) },
	{ "SHARMA JI'S TUITION\nYour son WILL get 99%.", C(190, 60, 80) },
	{ "RICKSHAW AIRLINES ✈️\nWindow seat guaranteed.\n(No windows.)", C(50, 150, 170) },
	{ "TIRED OF THIS RIVER?\nTry a different river!", C(90, 120, 60) },
	{ "MONSOON UMBRELLAS\nGuaranteed 5 leaks or less.", C(70, 80, 160) },
	{ "BIRYANI KING\nEat before the thieves do.", C(210, 120, 30) },
	{ "LOST YOUR HAT?\nCall 1-800-NOT-ME", C(160, 90, 130) },
	{ "BECOME A BILLIONAIRE!\nStep 1: Pick up trash.\nStep 2: ...", C(220, 180, 50) },
	{ "SPEED BRAKE™ SCOOTERS\nBrakes sold separately.", C(200, 60, 60) },
	{ "CLEAN RIVER INITIATIVE\nComing soon since 1987.", C(50, 130, 120) },
}
local function billboards(folder, rng)
	local used, tries = 0, 0
	local spots = {}
	for i = 1, #ADS do
		local ang = (i / #ADS) * math.pi * 2 + 0.2
		local r = rng:NextNumber(72, 150)
		table.insert(spots, { math.cos(ang) * r, math.sin(ang) * r - 10 })
	end
	for i, a in ADS do
		local x, z
		for _ = 1, 60 do
			local sx, sz = spots[i][1] + rng:NextNumber(-30, 30), spots[i][2] + rng:NextNumber(-30, 30)
			if openAt(sx, sz, 14) and not Neighborhood.inRect(sx + 9, sz) and not Neighborhood.inRect(sx - 9, sz) and not Neighborhood.onRoad(sx, sz, 4) then
				x, z = sx, sz
				break
			end
		end
		if x then
			local cf = CFrame.lookAt(Vector3.new(x, 0, z), Vector3.new(0, 0, 0)) -- face the plaza
			for _, sx in { -7, 7 } do
				Util.part({ Name = "BoardLeg", Size = Vector3.new(0.9, 15, 0.9), Color = C(64, 62, 60), Material = Enum.Material.Metal, CFrame = cf * CFrame.new(sx, 7.5, 0.6) }, folder)
			end
			local panel = Util.part({ Name = "Billboard", Size = Vector3.new(18, 9, 0.6), Color = a[2], Material = Enum.Material.SmoothPlastic, CFrame = cf * CFrame.new(0, 15.5, 0) }, folder)
			local sg = Instance.new("SurfaceGui")
			sg.Face = Enum.NormalId.Front
			sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			sg.PixelsPerStud = 40
			sg.Parent = panel
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1)
			tl.BackgroundTransparency = 1
			tl.Text = a[1]
			tl.TextScaled = true
			tl.Font = Enum.Font.FredokaOne
			tl.TextColor3 = C(255, 255, 255)
			tl.TextStrokeTransparency = 0.4
			tl.Parent = sg
			-- tattered rear + spotlights
			for _, sx in { -5, 5 } do
				local lamp = Util.part({ Size = Vector3.new(1, 0.5, 1), Color = C(255, 240, 180), Material = Enum.Material.Neon, CanCollide = false, CFrame = cf * CFrame.new(sx, 20.4, -0.8) }, folder)
				local l = Instance.new("PointLight")
				l.Range = 24
				l.Brightness = 1.2
				l.Parent = lamp
			end
			Neighborhood.addRect(x, z, 18, 3)
			used += 1
		end
	end
end

function Streetlife.init(map)
	local folder = Instance.new("Folder")
	folder.Name = "Streetlife"
	folder.Parent = map.world
	local rng = Random.new(8181)
	for name, fn in { potholes = potholes, grass = grass, mopeds = mopeds, busStops = busStops, billboards = billboards } do
		task.spawn(guard, name, fn, folder, rng)
	end
end

return Streetlife
