-- River: carved deep trench with stepped banks, a downstream current that shoves players (client applies
-- it from attributes), soap foam patches, sewage streams leaking in from the slums, and people bathing / swimming.
local Players = game:GetService("Players")
local Util = require(script.Parent.Util)
local Extras = require(script.Parent.Extras)
local Neighborhood = require(script.Parent.Neighborhood)

local RiverLife = {}
local C = Color3.fromRGB
local W = Extras.RIVER_W

local function pathData()
	local pts = Extras.riverPath()
	local cum = { 0 }
	for i = 2, #pts do
		cum[i] = cum[i - 1] + (pts[i] - pts[i - 1]).Magnitude
	end
	local total = cum[#pts]
	local function pathAt(sv)
		sv = math.clamp(sv, 0, total)
		for i = 2, #pts do
			if cum[i] >= sv then
				local t = (sv - cum[i - 1]) / math.max(cum[i] - cum[i - 1], 0.001)
				return pts[i - 1]:Lerp(pts[i], t), (pts[i] - pts[i - 1]).Unit
			end
		end
		return pts[#pts], Vector3.new(0, 0, -1)
	end
	return pts, total, pathAt
end

-- Replace the flat ground slab with tiles whose heights follow the river: a deep trench with stepped banks, so the
-- river sits well below street level. Coarse tiles away from the river, 4-stud cells (merged into runs) near it.
local function carve(map, folder)
	local ground = map.world:FindFirstChild("Ground")
	if not ground then
		return
	end
	local pts = Extras.riverPath()
	local function dist(x, z)
		local best = math.huge
		for i = 1, #pts - 1 do
			local ax, az, bx, bz = pts[i].X, pts[i].Z, pts[i + 1].X, pts[i + 1].Z
			local dx, dz = bx - ax, bz - az
			local l2 = dx * dx + dz * dz
			local t = l2 > 0 and math.clamp(((x - ax) * dx + (z - az) * dz) / l2, 0, 1) or 0
			local ex, ez = x - (ax + dx * t), z - (az + dz * t)
			local d2 = ex * ex + ez * ez
			if d2 < best then
				best = d2
			end
		end
		return math.sqrt(best)
	end
	local tiles = Instance.new("Folder")
	tiles.Name = "GroundTiles"
	tiles.Parent = map.world
	local base, mat = ground.Color, ground.Material
	local x0, x1, z0, z1 = ground.Position.X - ground.Size.X / 2, ground.Position.X + ground.Size.X / 2, ground.Position.Z - ground.Size.Z / 2, ground.Position.Z + ground.Size.Z / 2
	local function slab(cx, cz, w, d, top, color)
		Util.part({ Name = "Ground", Size = Vector3.new(w, top + 14, d), Color = color or base, Material = mat, CFrame = CFrame.new(cx, (top - 14) / 2, cz) }, tiles)
	end
	local COARSE, FINE = 40, 4
	local count = 0
	local x = x0
	while x < x1 do
		local z = z0
		while z < z1 do
			local cx, cz = x + COARSE / 2, z + COARSE / 2
			if dist(cx, cz) - COARSE * 0.72 > 24 then
				slab(cx, cz, math.min(COARSE, x1 - x), math.min(COARSE, z1 - z), 0)
			else
				for fz = z, math.min(z + COARSE, z1) - FINE, FINE do
					local runStart, runY
					local function flush(endX)
						if runStart then
							local top = runY
							local col = top >= 0 and base or top >= -2.5 and C(120, 98, 70) or top >= -4 and C(84, 66, 46) or C(40, 34, 26)
							slab((runStart + endX) / 2, fz + FINE / 2, endX - runStart, FINE, top, col)
							count += 1
						end
					end
					for fx = x, math.min(x + COARSE, x1) - FINE, FINE do
						local y = Extras.bankY(dist(fx + FINE / 2, fz + FINE / 2))
						if y ~= runY then
							flush(fx)
							runStart, runY = fx, y
						end
					end
					flush(math.min(x + COARSE, x1))
				end
			end
			z += COARSE
		end
		x += COARSE
		task.wait()
	end
	ground:Destroy() -- only now, so nobody falls through while the tiles are being laid
end

-- the client pushes the player along this heading (set as attributes so there is no per-frame network traffic)
local function current(map)
	local pts = Extras.riverPath()
	task.spawn(function()
		while true do
			task.wait(0.12)
			for _, pl in Players:GetPlayers() do
				local char = pl.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				if hrp then
					local pos = hrp.Position
					local bestI, best = 1, math.huge
					for i = 1, #pts do
						local dx, dz = pts[i].X - pos.X, pts[i].Z - pos.Z
						local d = dx * dx + dz * dz
						if d < best then
							best, bestI = d, i
						end
					end
					if math.sqrt(best) < W / 2 + 1 and pos.Y < -0.4 then
						local a, b = pts[math.max(bestI - 1, 1)], pts[math.min(bestI + 1, #pts)]
						local tan = (b - a)
						tan = Vector3.new(tan.X, 0, tan.Z).Unit
						char:SetAttribute("RiverDir", tan)
					elseif char:GetAttribute("RiverDir") then
						char:SetAttribute("RiverDir", nil)
					end
				end
			end
		end
	end)
end

-- bubbly soap foam clusters that drift downstream
local function foam(map, folder)
	local rng = Random.new(5151)
	local pts, total, pathAt = pathData()
	local flow = {}
	for n = 1, 40 do
		local m = Instance.new("Model")
		m.Name = "SoapFoam"
		local base = Util.part({ Name = "FoamBase", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, rng:NextNumber(5, 9), rng:NextNumber(4, 8)), Color = C(235, 240, 235), Material = Enum.Material.SmoothPlastic, Transparency = 0.3, CanCollide = false, CastShadow = false, CFrame = CFrame.new(0, 0.35 - Extras.RIVER_DROP, 0) * CFrame.Angles(0, 0, math.rad(90)) }, m)
		for _ = 1, rng:NextInteger(7, 12) do
			local sz = rng:NextNumber(0.8, 2)
			Util.part({ Name = "Bubble", Shape = Enum.PartType.Ball, Size = Vector3.new(sz, sz * 0.8, sz), Color = C(250, 252, 250), Material = Enum.Material.SmoothPlastic, Transparency = rng:NextNumber(0.1, 0.4), CanCollide = false, CastShadow = false, CFrame = CFrame.new(rng:NextNumber(-3, 3), 0.5 - Extras.RIVER_DROP + sz * 0.3, rng:NextNumber(-2.5, 2.5)) }, m)
		end
		local em = Instance.new("ParticleEmitter")
		em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		em.Color = ColorSequence.new(C(255, 255, 255))
		em.Size = NumberSequence.new(0.4, 0.9)
		em.Lifetime = NumberRange.new(2, 3.5)
		em.Rate = 4
		em.Speed = NumberRange.new(0.5, 1.5)
		em.SpreadAngle = Vector2.new(180, 180)
		em.Acceleration = Vector3.new(0, 1.2, 0)
		em.Transparency = NumberSequence.new(0.2, 1)
		em.LightEmission = 0.2
		em.Parent = base
		local puff = Instance.new("ParticleEmitter") -- foam oozing up and drifting off
		puff.Texture = "rbxasset://textures/particles/smoke_main.dds"
		puff.Color = ColorSequence.new(C(245, 248, 245))
		puff.Size = NumberSequence.new(1.6, 3.2)
		puff.Lifetime = NumberRange.new(2.5, 4)
		puff.Rate = 2.5
		puff.Speed = NumberRange.new(0.3, 1)
		puff.Acceleration = Vector3.new(0, 0.6, 0)
		puff.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
		puff.Parent = base
		m.PrimaryPart = base
		m.Parent = folder
		table.insert(flow, { m = m, s = rng:NextNumber(0, total), off = rng:NextNumber(-12, 12), v = rng:NextNumber(0.8, 1.8) })
	end
	task.spawn(function()
		while true do
			task.wait(0.2)
			for _, f in flow do
				f.s += f.v * 0.2
				if f.s > total then
					f.s = 0
				end
				local pos, tan = pathAt(f.s)
				local side = Vector3.new(-tan.Z, 0, tan.X)
				local wp = pos + side * f.off
				f.m:PivotTo(CFrame.new(wp.X, 0.35 - Extras.RIVER_DROP, wp.Z) * CFrame.Angles(0, math.atan2(tan.X, tan.Z), 0))
			end
		end
	end)
end

-- small murky sewage streams that run from the slums into the river
local function streams(map, folder)
	local rng = Random.new(6262)
	local pts = Extras.riverPath()
	local made, tries = 0, 0
	while made < 22 and tries < 500 do
		tries += 1
		local i = rng:NextInteger(3, #pts - 3)
		local p = pts[i]
		local tan = (pts[i + 1] - pts[i - 1]).Unit
		local side = Vector3.new(-tan.Z, 0, tan.X) * (rng:NextNumber() < 0.5 and -1 or 1)
		-- walk outward until we hit a building (or run 70 studs)
		local start = p + side * 22
		local len = 0
		for step = 6, 70, 4 do
			local q = start + side * step
			if Neighborhood.inRect(q.X, q.Z) or Neighborhood.onRoad(q.X, q.Z, 2) then
				break
			end
			len = step
		end
		if len >= 22 then
			local endP = start + side * len
			local mid = (start + endP) / 2
			local cf = CFrame.lookAt(Vector3.new(mid.X, 0.14, mid.Z), Vector3.new(endP.X, 0.14, endP.Z))
			Util.part({ Name = "SewageStream", Size = Vector3.new(rng:NextNumber(2.4, 4), 0.14, len + 2), Color = C(72, 66, 38), Material = Enum.Material.Glass, Transparency = 0.15, Reflectance = 0.1, CanCollide = false, CFrame = cf }, folder)
			Util.part({ Name = "StreamScum", Size = Vector3.new(1.4, 0.05, len * 0.6), Color = C(205, 205, 190), Material = Enum.Material.SmoothPlastic, Transparency = 0.4, CanCollide = false, CFrame = cf * CFrame.new(rng:NextNumber(-0.6, 0.6), 0.1, 0) }, folder)
			-- the stream drops down the bank into the river, with a little foam where it meets the water
			local lipP = start
			local waterP = p + side * 16.5
			local rcf = CFrame.lookAt(Vector3.new((lipP.X + waterP.X) / 2, -1.7, (lipP.Z + waterP.Z) / 2), Vector3.new(waterP.X, -3.0, waterP.Z))
			Util.part({ Name = "StreamDrop", Size = Vector3.new(2.6, 0.14, (lipP - waterP).Magnitude + 1), Color = C(72, 66, 38), Material = Enum.Material.Glass, Transparency = 0.15, CanCollide = false, CFrame = rcf }, folder)
			local splash = Util.part({ Name = "StreamSplash", Size = Vector3.new(3, 0.2, 3), Color = C(235, 238, 230), Material = Enum.Material.SmoothPlastic, Transparency = 0.35, CanCollide = false, CFrame = CFrame.new(waterP.X, -2.95, waterP.Z) }, folder)
			local sp = Instance.new("ParticleEmitter")
			sp.Texture = "rbxasset://textures/particles/smoke_main.dds"
			sp.Color = ColorSequence.new(C(240, 242, 236))
			sp.Size = NumberSequence.new(1, 2.4)
			sp.Lifetime = NumberRange.new(1.5, 2.5)
			sp.Rate = 6
			sp.Speed = NumberRange.new(0.5, 1.5)
			sp.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
			sp.Parent = splash
			-- the outlet: a pipe poking out of the last building/lane edge, dripping
			local pipe = Util.part({ Name = "OutletPipe", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 1.6, 1.6), Color = C(100, 98, 92), Material = Enum.Material.Concrete, CFrame = CFrame.new(endP.X, 1.4, endP.Z) * CFrame.Angles(0, math.atan2(-side.Z, side.X), 0) }, folder)
			local em = Instance.new("ParticleEmitter")
			em.Color = ColorSequence.new(C(90, 80, 40))
			em.Size = NumberSequence.new(0.5, 0.2)
			em.Lifetime = NumberRange.new(0.6, 1)
			em.Rate = 14
			em.Speed = NumberRange.new(2, 4)
			em.Acceleration = Vector3.new(0, -26, 0)
			em.SpreadAngle = Vector2.new(8, 8)
			em.EmissionDirection = Enum.NormalId.Bottom
			em.Parent = pipe
			made += 1
			if made % 3 == 0 then
				task.wait()
			end
		end
	end
end

-- people washing and swimming in the river
local function bathers(map, folder)
	local rng = Random.new(7373)
	local pts, total, pathAt = pathData()
	local LINES = { "Bath time!", "The water is warm. Don't ask why.", "Cleanest I've been all week!", "Pass the soap!", "That was somebody's bag.", "Best swimming pool in Mumbai!" }
	local swimmers = {}
	for n = 1, 18 do
		local s = rng:NextNumber(10, total - 10)
		local pos, tan = pathAt(s)
		local side = Vector3.new(-tan.Z, 0, tan.X)
		local off = n <= 12 and (rng:NextNumber() < 0.5 and -1 or 1) * rng:NextNumber(14.5, 15.8) or rng:NextNumber(-9, 9)
		local wp = pos + side * off
		local ok, err = pcall(function()
			if n <= 12 then
				local face = Vector3.new(wp.X, -4.8, wp.Z)
				local m = Util.person(CFrame.lookAt(face, face + tan), { name = "Bather", role = "citizen" })
				Util.setActivity(m, ({ "bathe", "wash", "scrub" })[n % 3 + 1])
				m:SetAttribute("Phase", rng:NextNumber(0, 6))
				if rng:NextNumber() < 0.4 then
					Util.say(m, LINES[rng:NextInteger(1, #LINES)], 4)
				end
			else
				local m = Util.person(CFrame.new(wp.X, -2.6, wp.Z), { name = "Swimmer", role = "citizen" })
				table.insert(swimmers, { m = m, s = s, off = off, v = rng:NextNumber(1.2, 2) })
			end
		end)
		if not ok then
			warn("[RiverLife] bather: " .. tostring(err))
		end
		task.wait(0.15)
	end
	task.spawn(function()
		while #swimmers > 0 do
			task.wait(0.2)
			for _, f in swimmers do
				if f.m.Parent then
					f.s += f.v * 0.2
					if f.s > total - 5 then
						f.s = 5
					end
					local pos, tan = pathAt(f.s)
					local side = Vector3.new(-tan.Z, 0, tan.X)
					local wp = pos + side * f.off
					f.m:PivotTo(CFrame.new(wp.X, -2.6, wp.Z) * CFrame.Angles(0, math.atan2(tan.X, tan.Z) + math.pi, 0) * CFrame.Angles(math.rad(-80), 0, 0))
				end
			end
		end
	end)
end

function RiverLife.init(map)
	local folder = Instance.new("Folder")
	folder.Name = "RiverLife"
	folder.Parent = map.world
	for name, fn in { carve = carve, current = current, foam = foam, streams = streams, bathers = bathers } do
		task.spawn(function()
			local ok, err = pcall(fn, map, folder)
			if not ok then
				warn("[RiverLife] " .. name .. ": " .. tostring(err))
			end
		end)
	end
end

return RiverLife
