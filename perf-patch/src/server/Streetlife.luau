-- Street dressing: potholes, patchy half-dead grass, parked mopeds, bus stops and joke billboards (fictional brands only).
local Util = require(script.Parent.Util)
local Extras = require(script.Parent.Extras)
local Neighborhood = require(script.Parent.Neighborhood)
local Players = game:GetService("Players")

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

Streetlife.holes = {} -- { x0, x1, z0, z1, depth } real pits cut into the road

-- Cut an axis-aligned box out of every flat slab (road asphalt, ground tiles) it touches, leaving a floor at floorY.
local function cutRect(hx0, hx1, hz0, hz1, floorY, names)
	local box = CFrame.new((hx0 + hx1) / 2, 0.1, (hz0 + hz1) / 2)
	for _, p in workspace:GetPartBoundsInBox(box, Vector3.new(hx1 - hx0, 0.8, hz1 - hz0)) do
		if p.ClassName == "Part" and p.Anchored and names[p.Name] and p.Shape == Enum.PartType.Block and p.Orientation == Vector3.zero then
			local pos, sz = p.Position, p.Size
			local px0, px1, py0, py1, pz0, pz1 = pos.X - sz.X / 2, pos.X + sz.X / 2, pos.Y - sz.Y / 2, pos.Y + sz.Y / 2, pos.Z - sz.Z / 2, pos.Z + sz.Z / 2
			local cx0, cx1, cz0, cz1 = math.max(hx0, px0), math.min(hx1, px1), math.max(hz0, pz0), math.min(hz1, pz1)
			if cx1 - cx0 > 0.05 and cz1 - cz0 > 0.05 then
				local function piece(x0, x1, y0, y1, z0, z1)
					if x1 - x0 > 0.05 and y1 - y0 > 0.05 and z1 - z0 > 0.05 then
						local c = p:Clone()
						c.Size = Vector3.new(x1 - x0, y1 - y0, z1 - z0)
						c.CFrame = CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
						c.Parent = p.Parent
					end
				end
				local parent = p.Parent
				piece(px0, cx0, py0, py1, pz0, pz1)
				piece(cx1, px1, py0, py1, pz0, pz1)
				piece(cx0, cx1, py0, py1, pz0, cz0)
				piece(cx0, cx1, py0, py1, cz1, pz1)
				piece(cx0, cx1, py0, math.min(py1, floorY), cz0, cz1)
				p:Destroy()
			end
		end
	end
end

local function potholes(folder, rng, map)
	-- wait for the river carve to swap the ground for tiles, so the pits cut the real ground
	local waited = 0
	while waited < 120 and not (map.world:FindFirstChild("GroundTiles") and not map.world:FindFirstChild("Ground")) do
		task.wait(1)
		waited += 1
	end
	local names = { Ground = true }
	for _, r in Neighborhood.roads do
		names[r.name] = true
	end
	local n = 0
	for _, r in Neighborhood.roads do
		local w, len = r.x2 - r.x1, r.z2 - r.z1
		local alongZ = len > w
		local length = alongZ and len or w
		local width = alongZ and w or len
		for _ = 1, math.floor(length / 20) do
			local t = rng:NextNumber(4, length - 4)
			local o = rng:NextNumber(2.5, width - 2.5)
			local x = alongZ and (r.x1 + o) or (r.x1 + t)
			local z = alongZ and (r.z1 + t) or (r.z1 + o)
			if Extras.riverDist(x, z) > Extras.RIVER_W / 2 + 26 then
				local depth = rng:NextNumber(1.3, 2)
				local hw, hd = rng:NextNumber(2.4, 4.4), rng:NextNumber(2, 3.8)
				local x0, x1, z0, z1 = x - hw / 2, x + hw / 2, z - hd / 2, z + hd / 2
				cutRect(x0, x1, z0, z1, -depth, names)
				-- a second, smaller bite makes the outline ragged instead of a clean box
				local sx, sz = rng:NextNumber(-0.35, 0.35) * hw, rng:NextNumber(-0.35, 0.35) * hd
				local bw, bd = hw * rng:NextNumber(0.5, 0.8), hd * rng:NextNumber(0.5, 0.8)
				local ex0, ex1, ez0, ez1 = x + sx - bw / 2, x + sx + bw / 2, z + sz - bd / 2, z + sz + bd / 2
				cutRect(ex0, ex1, ez0, ez1, -depth, names)
				local u0, u1, v0, v1 = math.min(x0, ex0), math.max(x1, ex1), math.min(z0, ez0), math.max(z1, ez1)
				table.insert(Streetlife.holes, { u0, u1, v0, v1, depth })
				-- dirty puddle at the bottom
				Util.part({ Name = "PotholePuddle", Size = Vector3.new(hw - 0.5, 0.1, hd - 0.5), Color = C(66, 80, 88), Material = Enum.Material.Glass, Transparency = 0.2, Reflectance = 0.15, CanCollide = false, CastShadow = false, CFrame = CFrame.new(x, -depth + 0.3, z) }, folder)
				-- broken lips and chunks that fell in
				for _ = 1, 9 do
					local ang = rng:NextNumber(0, math.pi * 2)
					local px, pz = x + math.cos(ang) * (hw / 2 + rng:NextNumber(-0.1, 0.5)), z + math.sin(ang) * (hd / 2 + rng:NextNumber(-0.1, 0.5))
					local c = rng:NextNumber(0.35, 1.0)
					local h = rng:NextNumber(0.1, 0.3)
					Util.part({ Name = "PotholeChunk", Size = Vector3.new(c, h, c * rng:NextNumber(0.5, 1)), Color = rng:NextNumber() < 0.5 and C(78, 76, 76) or C(112, 106, 100), Material = Enum.Material.Asphalt, CanCollide = false, CastShadow = false, CFrame = CFrame.new(px, 0.3 + h / 2, pz) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, 3), rng:NextNumber(-0.2, 0.2)) }, folder)
				end
				for _ = 1, 3 do
					local c = rng:NextNumber(0.4, 0.9)
					Util.part({ Name = "PotholeRubble", Size = Vector3.new(c, c * 0.6, c), Color = C(96, 90, 84), Material = Enum.Material.Concrete, CanCollide = false, CastShadow = false, CFrame = CFrame.new(x + rng:NextNumber(-hw / 3, hw / 3), -depth + 0.4, z + rng:NextNumber(-hd / 3, hd / 3)) * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0) }, folder)
				end
				if rng:NextNumber() < 0.5 then -- crack running out of the hole
					Util.part({ Name = "Crack", Size = Vector3.new(0.18, 0.05, rng:NextNumber(4, 9)), Color = C(30, 28, 26), CanCollide = false, CastShadow = false, CFrame = CFrame.new(x, 0.34, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0) * CFrame.new(0, 0, 4.5) }, folder)
				end
				n += 1
				if n % 6 == 0 then
					task.wait()
				end
			end
		end
	end
	-- stepping into a pit trips you if you were moving fast
	local lastTrip = {}
	while true do
		task.wait(0.15)
		for _, pl in Players:GetPlayers() do
			local char = pl.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hrp and hum and hum.Health > 0 and hrp.Position.Y < 2.7 and hrp.Position.Y > -3 then
				local pp = hrp.Position
				for _, h in Streetlife.holes do
					if pp.X > h[1] and pp.X < h[2] and pp.Z > h[3] and pp.Z < h[4] then
						local now = os.clock()
						if (lastTrip[pl] or 0) + 2.5 < now and hrp.AssemblyLinearVelocity.Magnitude > 9 then
							lastTrip[pl] = now
							hum:ChangeState(Enum.HumanoidStateType.FallingDown)
						end
						break
					end
				end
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

local Props = require(script.Parent.Props)
local moped = function(parent, rng, x, z, yaw)
	return Props.moped(parent, rng, x, z, yaw)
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
		Util.billboard(sign, "🚌 BUS STOP - Route 7 to Anywhere Else", { y = 0, w = 300, h = 34, color = C(30, 40, 120), maxDist = 110 })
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

local Ads = require(script.Parent.Ads)
local Landmarks = require(script.Parent.Landmarks)
local Anim = nil

local function billboards(folder, rng)
	local n = 0
	for i = 1, 34 do
		local ad = Ads.BOARDS[(i - 1) % #Ads.BOARDS + 1]
		local x, z
		for _ = 1, 80 do
			local ang = rng:NextNumber(0, math.pi * 2)
			local r = rng:NextNumber(72, 250)
			local sx, sz = math.cos(ang) * r, math.sin(ang) * r - 20
			if sz > -400 and openAt(sx, sz, 14) and not Neighborhood.inRect(sx + 9, sz) and not Neighborhood.inRect(sx - 9, sz) and not Neighborhood.onRoad(sx, sz, 4) then
				x, z = sx, sz
				break
			end
		end
		if x then
			local cf = CFrame.lookAt(Vector3.new(x, 0, z), Vector3.new(0, 0, -30)) -- face the middle of town
			for _, sx in { -7, 7 } do
				Util.part({ Name = "BoardLeg", Size = Vector3.new(0.9, 15, 0.9), Color = C(64, 62, 60), Material = Enum.Material.Metal, CFrame = cf * CFrame.new(sx, 7.5, 0.6) }, folder)
			end
			local panel = Util.part({ Name = "Billboard", Size = Vector3.new(18, 9, 0.6), Color = ad[2], Material = Enum.Material.SmoothPlastic, CFrame = cf * CFrame.new(0, 15.5, 0) }, folder)
			Ads.text(panel, ad[1], Enum.NormalId.Front, nil, 40)
			for _, sx in { -5, 5 } do
				local lamp = Util.part({ Size = Vector3.new(1, 0.5, 1), Color = C(255, 240, 180), Material = Enum.Material.Neon, CanCollide = false, CFrame = cf * CFrame.new(sx, 20.4, -0.8) }, folder)
			end
			Neighborhood.addRect(x, z, 18, 3)
			n += 1
		end
	end
end

-- street fires with smoke, and people warming their hands
local function fires(folder, rng)
	local made, tries = 0, 0
	while made < 34 and tries < 600 do
		tries += 1
		local x, z = rng:NextNumber(-320, 320), rng:NextNumber(-430, 270)
		if openAt(x, z, 10) and not Neighborhood.onRoad(x, z, 2) then
			local barrel = rng:NextNumber() < 0.5
			local base = Vector3.new(x, 0, z)
			local fireAt
			if barrel then
				Util.part({ Name = "FireBarrel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 2.4, 2.4), Color = C(110, 70, 52), Material = Enum.Material.CorrodedMetal, CFrame = CFrame.new(x, 1.5, z) * CFrame.Angles(0, 0, math.rad(90)) }, folder)
				fireAt = Util.part({ Name = "FireSpot", Size = Vector3.new(1.6, 0.4, 1.6), Transparency = 1, CanCollide = false, CFrame = CFrame.new(x, 3.1, z) }, folder)
			else
				for k = 1, 7 do
					local a = k / 7 * math.pi * 2
					Util.part({ Name = "FireStone", Shape = Enum.PartType.Ball, Size = Vector3.new(1.1, 0.9, 1.1), Color = C(96, 92, 88), Material = Enum.Material.Slate, CFrame = CFrame.new(x + math.cos(a) * 1.7, 0.4, z + math.sin(a) * 1.7) }, folder)
				end
				Util.part({ Name = "Embers", Size = Vector3.new(2.4, 0.2, 2.4), Color = C(50, 30, 20), Material = Enum.Material.Slate, CanCollide = false, CFrame = CFrame.new(x, 0.1, z) }, folder)
				fireAt = Util.part({ Name = "FireSpot", Size = Vector3.new(1.6, 0.4, 1.6), Transparency = 1, CanCollide = false, CFrame = CFrame.new(x, 0.9, z) }, folder)
			end
			local fire = Instance.new("Fire")
			fire.Size = 5
			fire.Heat = 8
			fire.Color = C(255, 150, 40)
			fire.SecondaryColor = C(220, 60, 20)
			fire.Parent = fireAt
			local sm = Instance.new("Smoke")
			sm.Size = 4
			sm.Opacity = 0.35
			sm.RiseVelocity = 5
			sm.Color = C(70, 66, 62)
			sm.Parent = fireAt
			local l = Instance.new("PointLight")
			l.Color = C(255, 150, 70)
			l.Range = 20
			l.Brightness = 1.3
			l.Parent = fireAt
			-- people warming their hands, facing the flames
			for k = 1, rng:NextInteger(2, 3) do
				pcall(function()
					local a = (k / 3 + rng:NextNumber(0, 0.2)) * math.pi * 2
					local p = base + Vector3.new(math.cos(a) * 3.6, 0, math.sin(a) * 3.6)
					local m = Util.person(CFrame.lookAt(p, base), { name = "Warming up", role = "citizen" })
					Util.setActivity(m, "warm")
					m:SetAttribute("Phase", rng:NextNumber(0, 6))
					if k == 1 and rng:NextNumber() < 0.5 then
						Util.say(m, ({ "Cold night. Good fire.", "Do not put the plastic in. Okay, a little plastic.", "Who has chai?" })[rng:NextInteger(1, 3)], 4)
					end
				end)
			end
			Neighborhood.addRect(x, z, 8, 8)
			made += 1
			if made % 4 == 0 then
				task.wait()
			end
		end
	end
end

-- people sleeping rough on cardboard and rags along the walls
local function homeless(folder, rng)
	local made, tries = 0, 0
	while made < 38 and tries < 900 do
		tries += 1
		local x, z = rng:NextNumber(-320, 320), rng:NextNumber(-430, 270)
		-- hug a building: free ground with a building edge within a few studs
		if openAt(x, z, 10) and (Neighborhood.inRect(x + 5, z) or Neighborhood.inRect(x - 5, z) or Neighborhood.inRect(x, z + 5) or Neighborhood.inRect(x, z - 5)) and not Neighborhood.onRoad(x, z, 1) then
			local yaw = rng:NextNumber(0, math.pi)
			Util.part({ Name = "CardboardBed", Size = Vector3.new(3, 0.12, 6.4), Color = C(176, 140, 96), Material = Enum.Material.Fabric, CanCollide = false, CFrame = CFrame.new(x, 0.08, z) * CFrame.Angles(0, yaw, 0) }, folder)
			local blanket = Util.part({ Name = "Blanket", Size = Vector3.new(2.6, 0.3, 4.2), Color = ({ C(120, 60, 60), C(60, 80, 110), C(90, 90, 70), C(140, 110, 60) })[rng:NextInteger(1, 4)], Material = Enum.Material.Fabric, CanCollide = false, CFrame = CFrame.new(x, 0.4, z + 0.5) * CFrame.Angles(0, yaw, 0) }, folder)
			pcall(function()
				local m = Util.person(CFrame.new(x, 0, z), { name = "Sleeping", role = "beggar" })
				m:PivotTo(CFrame.new(x, 0.75, z - 0.6) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(-90), 0, 0))

				if rng:NextNumber() < 0.5 then -- a tin bowl with a few coins
					Util.part({ Name = "BegBowl", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 1.2, 1.2), Color = C(150, 150, 158), Material = Enum.Material.Metal, CanCollide = false, CFrame = CFrame.new(x + math.cos(yaw) * 2.6, 0.2, z - math.sin(yaw) * 2.6) * CFrame.Angles(0, 0, math.rad(90)) }, folder)
				end
			end)
			made += 1
			if made % 5 == 0 then
				task.wait()
			end
		end
	end
end

-- a street dance number with a boombox: filmy hand-in-the-air choreography
local function dancers(folder, rng)
	for g = 1, 5 do
		local c = Landmarks.place(8, 70, 200)
		if c then
			Util.part({ Name = "Boombox", Size = Vector3.new(2.6, 1.4, 1), Color = C(30, 30, 34), Material = Enum.Material.SmoothPlastic, CFrame = CFrame.new(c.X, 0.8, c.Z - 3) }, folder)
			Util.part({ Name = "Speaker", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 0.9, 0.9), Color = C(90, 90, 94), Material = Enum.Material.Metal, CanCollide = false, CFrame = CFrame.new(c.X - 0.7, 0.8, c.Z - 3.55) * CFrame.Angles(0, math.rad(90), 0) }, folder)
			local lead
			for k = 1, 5 do
				pcall(function()
					local row, col = math.floor((k - 1) / 3), (k - 1) % 3
					local p = c + Vector3.new((col - 1) * 3.2, 0, row * 3.4 - 0.5)
					local m = Util.person(CFrame.lookAt(p, p + Vector3.new(0, 0, -1)), { name = "Dancer", role = "citizen" })
					Util.setActivity(m, "dance")
					m:SetAttribute("Phase", k * 0.35 * (g % 2 + 1))
					lead = lead or m
				end)
			end
			if lead then
				Util.say(lead, ({ "Ek, do, teen, char!", "Hero entry! Slow motion!", "Everyone, hook step!" })[(g % 3) + 1], 5)
			end
			task.wait()
		end
	end
end

-- a film shoot in the street: camera, reflector, a director who is never happy
local function filmShoot(folder, rng)
	local c = Landmarks.place(10, 75, 190)
	if not c then
		return
	end
	local function P(props, ox, oy, oz)
		props.CFrame = CFrame.new(c.X + ox, oy, c.Z + oz) * (props.rot or CFrame.new())
		props.rot = nil
		return Util.part(props, folder)
	end
	for k = 0, 2 do -- tripod legs
		local a = k / 3 * math.pi * 2
		P({ Size = Vector3.new(0.25, 4.2, 0.25), Color = C(40, 40, 44), Material = Enum.Material.Metal, rot = CFrame.new(math.cos(a) * 0.9, 0, math.sin(a) * 0.9) * CFrame.Angles(math.sin(a) * 0.3, 0, -math.cos(a) * 0.3) }, 0, 2.1, 0)
	end
	P({ Name = "FilmCamera", Size = Vector3.new(1.6, 1.4, 2.6), Color = C(30, 30, 34), Material = Enum.Material.SmoothPlastic }, 0, 4.9, 0)
	P({ Size = Vector3.new(1.0, 1.0, 1.4), Color = C(20, 20, 22), Material = Enum.Material.SmoothPlastic }, 0, 4.9, -1.8)
	P({ Name = "Reflector", Size = Vector3.new(5, 5, 0.2), Color = C(225, 225, 230), Material = Enum.Material.Metal, rot = CFrame.Angles(-0.15, 0.5, 0) }, 9, 3.2, -4)
	local chair = P({ Name = "DirectorChair", Size = Vector3.new(1.8, 0.3, 1.8), Color = C(150, 40, 40), Material = Enum.Material.Fabric }, -5, 2, 2)
	P({ Size = Vector3.new(1.8, 1.8, 0.2), Color = C(150, 40, 40), Material = Enum.Material.Fabric }, -5, 3, 2.9)
	local board = P({ Name = "Clapperboard", Size = Vector3.new(3, 2, 0.2), Color = C(24, 24, 26), Material = Enum.Material.SmoothPlastic }, 3, 2.4, -2)
	Util.billboard(board, "SCENE 12  TAKE 7", { y = 0, w = 200, h = 28, color = C(255, 255, 255), maxDist = 60 })
	pcall(function()
		local dir = Util.person(CFrame.lookAt(c + Vector3.new(-3.5, 0, 2), c + Vector3.new(6, 0, -4)), { name = "Director", role = "citizen" })
		Util.say(dir, "Cut! Again! More emotion! Where is the rain machine?", 5)
		local hero = Util.person(CFrame.lookAt(c + Vector3.new(6, 0, -5), c + Vector3.new(0, 0, 0)), { name = "Hero", role = "citizen" })
		Util.setActivity(hero, "dance")
		local crew = Util.person(CFrame.lookAt(c + Vector3.new(8, 0, -2.4), c + Vector3.new(6, 0, -5)), { name = "Light boy", role = "citizen" })
		Util.say(crew, "Reflector is heavy, sir.", 4)
	end)
end

-- a small slum school: tin roof, a blackboard, benches, a teacher and a lot of children
local function school(folder, rng)
	local c = Landmarks.place(13, 80, 200)
	if not c then
		return
	end
	local function P(props, ox, oy, oz)
		props.CFrame = CFrame.new(c.X + ox, oy, c.Z + oz)
		return Util.part(props, folder)
	end
	P({ Name = "SchoolFloor", Size = Vector3.new(22, 0.4, 14), Color = C(150, 140, 126), Material = Enum.Material.Concrete }, 0, 0.2, 0)
	for _, e in { { 0, 7, 22, 0.5 }, { -11, 0, 0.5, 14 }, { 11, 0, 0.5, 14 } } do
		P({ Name = "SchoolWall", Size = Vector3.new(e[3], 7, e[4]), Color = C(190, 168, 120), Material = Enum.Material.Concrete }, e[1], 3.9, e[2])
	end
	P({ Size = Vector3.new(7.5, 7, 0.5), Color = C(190, 168, 120), Material = Enum.Material.Concrete }, -7.25, 3.9, -7)
	P({ Size = Vector3.new(7.5, 7, 0.5), Color = C(190, 168, 120), Material = Enum.Material.Concrete }, 7.25, 3.9, -7)
	P({ Size = Vector3.new(7, 2.4, 0.5), Color = C(190, 168, 120), Material = Enum.Material.Concrete }, 0, 5.9, -7)
	P({ Name = "SchoolRoof", Size = Vector3.new(24, 0.4, 16), Color = C(120, 130, 140), Material = Enum.Material.CorrodedMetal }, 0, 7.6, 0)
	local board = P({ Name = "Blackboard", Size = Vector3.new(9, 3.6, 0.2), Color = C(30, 52, 40), Material = Enum.Material.SmoothPlastic }, 0, 4.2, 6.6)
	Ads.text(board, "2 + 2 = ?\nMonsoon: why it rains in class", Enum.NormalId.Front, nil, 30)
	for r = 0, 2 do
		for k = -2, 2 do
			P({ Name = "Bench", Size = Vector3.new(2.6, 1.4, 1.4), Color = C(130, 96, 62), Material = Enum.Material.WoodPlanks }, k * 3.6, 0.9, -3 + r * 3)
		end
	end
	local sign = P({ Size = Vector3.new(14, 1.8, 0.3), Color = C(250, 244, 220), Material = Enum.Material.SmoothPlastic }, 0, 9.4, -7.4)
	Ads.text(sign, "BASTI PRIMARY SCHOOL\nTin Roof Division", Enum.NormalId.Front, nil, 30)
	sign.Color = C(40, 70, 120)
	pcall(function()
		local t = Util.person(CFrame.lookAt(c + Vector3.new(0, 0.4, 5), c + Vector3.new(0, 0.4, -2)), { name = "Teacher", role = "citizen" })
		Util.say(t, "Quiet! Page twelve. Whoever is talking, stop.", 5)
		for k = 1, 9 do
			local kid = Util.person(CFrame.lookAt(c + Vector3.new(((k - 1) % 5 - 2) * 3.6, 0.4, -3.9 + math.floor((k - 1) / 5) * 3), c + Vector3.new(0, 0.4, 6)), { name = "Student", role = "citizen" })
			kid:ScaleTo(0.65)
			if k % 4 == 0 then
				Util.say(kid, ({ "Teacher, he copied!", "May I go out?", "I forgot my homework. The cow ate it." })[(k % 3) + 1], 4)
			end
		end
	end)
	-- the yard: a cricket stump and a ball
	P({ Name = "Stumps", Size = Vector3.new(0.6, 2.4, 0.6), Color = C(200, 170, 110), Material = Enum.Material.Wood, CanCollide = false }, 14, 1.2, 0)
	for _, dz in { -0.5, 0.5 } do
		P({ Size = Vector3.new(0.2, 2.4, 0.2), Color = C(200, 170, 110), Material = Enum.Material.Wood, CanCollide = false }, 14, 1.2, dz)
	end
end

-- big lattice cell/radio towers with panel antennas, dishes and a blinking red light
local function towers(folder, rng)
	local made, tries = 0, 0
	while made < 9 and tries < 400 do
		tries += 1
		local x, z = rng:NextNumber(-320, 320), rng:NextNumber(-430, 270)
		if openAt(x, z, 16) and not Neighborhood.onRoad(x, z, 6) and not Neighborhood.inRect(x + 6, z) and not Neighborhood.inRect(x - 6, z) and not Neighborhood.inRect(x, z + 6) and not Neighborhood.inRect(x, z - 6) then
			local tall = made < 2 and 64 or 42
			local sections = math.floor(tall / 8)
			for sct = 1, sections do
				local k = 1 - (sct - 1) / (sections + 2)
				local half = 3.4 * k
				local y0 = (sct - 1) * 8
				for _, sx in { -1, 1 } do
					for _, sz in { -1, 1 } do
						Util.part({ Name = "TowerLeg", Size = Vector3.new(0.4, 8, 0.4), Color = C(150, 150, 154), Material = Enum.Material.Metal, CFrame = CFrame.new(x + sx * half, y0 + 4, z + sz * half) }, folder)
					end
				end
				for _, e in { { 0, -half, half * 2, 0.2 }, { 0, half, half * 2, 0.2 }, { -half, 0, 0.2, half * 2 }, { half, 0, 0.2, half * 2 } } do
					Util.part({ Name = "TowerBrace", Size = Vector3.new(e[3], 0.25, e[4]), Color = C(140, 140, 146), Material = Enum.Material.Metal, CanCollide = false, CFrame = CFrame.new(x + e[1], y0 + 8, z + e[2]) }, folder)
				end
				Util.part({ Name = "TowerCross", Size = Vector3.new(half * 2.4, 0.2, 0.2), Color = C(140, 140, 146), Material = Enum.Material.Metal, CanCollide = false, CFrame = CFrame.new(x, y0 + 4, z) * CFrame.Angles(0, math.rad(45), math.rad(18)) }, folder)
			end
			for k = 0, 2 do -- panel antennas around the top
				local a = k / 3 * math.pi * 2
				Util.part({ Name = "PanelAntenna", Size = Vector3.new(1.2, 3.4, 0.4), Color = C(225, 225, 228), Material = Enum.Material.SmoothPlastic, CanCollide = false, CFrame = CFrame.new(x + math.cos(a) * 2.2, tall - 3, z + math.sin(a) * 2.2) * CFrame.Angles(0, -a + math.pi / 2, 0) }, folder)
			end
			Util.part({ Name = "TowerDish", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 3.6, 3.6), Color = C(235, 235, 238), Material = Enum.Material.Metal, CanCollide = false, CFrame = CFrame.new(x + 2.4, tall - 8, z) * CFrame.Angles(0, 0, 0) }, folder)
			local beacon = Util.part({ Name = "Beacon", Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2), Color = C(255, 40, 30), Material = Enum.Material.Neon, CanCollide = false, CFrame = CFrame.new(x, tall + 1, z) }, folder)
			Util.part({ Size = Vector3.new(0.2, 3, 0.2), Color = C(150, 150, 154), CanCollide = false, CFrame = CFrame.new(x, tall + 1.5, z) }, folder)
			task.spawn(function()
				while beacon.Parent do
					beacon.Transparency = 0
					task.wait(0.8)
					beacon.Transparency = 0.85
					task.wait(0.8)
				end
			end)
			Neighborhood.addRect(x, z, 10, 10)
			made += 1
		end
	end
end

function Streetlife.init(map)
	local folder = Instance.new("Folder")
	folder.Name = "Streetlife"
	folder.Parent = map.world
	local rng = Random.new(8181)
	for name, fn in { potholes = potholes, grass = grass, mopeds = mopeds, busStops = busStops, billboards = billboards, fires = fires, homeless = homeless, dancers = dancers, filmShoot = filmShoot, school = school, towers = towers } do
		task.spawn(guard, name, fn, folder, rng, map)
	end
end

return Streetlife
