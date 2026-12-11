-- River: raised embankment walls so it reads as a sunk channel, a downstream current that shoves players (client applies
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

-- walls on both banks, with gaps so you can still walk down into the water
local function embankment(map, folder)
	local pts = Extras.riverPath()
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local len = (b - a).Magnitude
		local cf = CFrame.lookAt((a + b) / 2, b)
		for _, side in { -1, 1 } do
			if (i + (side == 1 and 2 or 0)) % 5 ~= 0 then
				local col = (i % 3 == 0) and C(96, 88, 76) or C(112, 104, 92)
				Util.part({ Name = "ChannelWall", Size = Vector3.new(3.2, 3, len + 1.2), Color = col, Material = Enum.Material.Concrete, CFrame = cf * CFrame.new(side * (W / 2 + 1.2), 1.5, 0) }, folder)
				Util.part({ Name = "WallLip", Size = Vector3.new(0.9, 0.35, len + 1.2), Color = C(70, 66, 60), Material = Enum.Material.Concrete, CFrame = cf * CFrame.new(side * (W / 2 + 0.2), 3.1, 0) }, folder)
				if i % 2 == 0 then -- green slime streak on the inner face
					Util.part({ Name = "Slime", Size = Vector3.new(0.12, 1.6, len * 0.4), Color = C(60, 84, 40), Material = Enum.Material.Slate, CanCollide = false, CFrame = cf * CFrame.new(side * (W / 2 - 0.45), 1.1, 0) }, folder)
				end
			end
		end
		if i % 12 == 0 then
			task.wait()
		end
	end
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
					if math.sqrt(best) < W / 2 - 0.5 and pos.Y < 2.8 then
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
	for n = 1, 16 do
		local m = Instance.new("Model")
		m.Name = "SoapFoam"
		local base = Util.part({ Name = "FoamBase", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, rng:NextNumber(5, 9), rng:NextNumber(4, 8)), Color = C(235, 240, 235), Material = Enum.Material.SmoothPlastic, Transparency = 0.3, CanCollide = false, CastShadow = false, CFrame = CFrame.new(0, 0.35, 0) * CFrame.Angles(0, 0, math.rad(90)) }, m)
		for _ = 1, rng:NextInteger(7, 12) do
			local sz = rng:NextNumber(0.8, 2)
			Util.part({ Name = "Bubble", Shape = Enum.PartType.Ball, Size = Vector3.new(sz, sz * 0.8, sz), Color = C(250, 252, 250), Material = Enum.Material.SmoothPlastic, Transparency = rng:NextNumber(0.1, 0.4), CanCollide = false, CastShadow = false, CFrame = CFrame.new(rng:NextNumber(-3, 3), 0.5 + sz * 0.3, rng:NextNumber(-2.5, 2.5)) }, m)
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
				f.m:PivotTo(CFrame.new(wp.X, 0, wp.Z) * CFrame.Angles(0, math.atan2(tan.X, tan.Z), 0))
			end
		end
	end)
end

-- small murky sewage streams that run from the slums into the river
local function streams(map, folder)
	local rng = Random.new(6262)
	local pts = Extras.riverPath()
	local made, tries = 0, 0
	while made < 12 and tries < 200 do
		tries += 1
		local i = rng:NextInteger(3, #pts - 3)
		local p = pts[i]
		local tan = (pts[i + 1] - pts[i - 1]).Unit
		local side = Vector3.new(-tan.Z, 0, tan.X) * (rng:NextNumber() < 0.5 and -1 or 1)
		-- walk outward until we hit a building (or run 70 studs)
		local start = p + side * (W / 2 + 2)
		local len = 0
		for step = 6, 70, 4 do
			local q = start + side * step
			if Neighborhood.inRect(q.X, q.Z) or Neighborhood.onRoad(q.X, q.Z, 2) then
				break
			end
			len = step
		end
		if len >= 26 then
			local endP = start + side * len
			local mid = (start + endP) / 2
			local cf = CFrame.lookAt(Vector3.new(mid.X, 0.14, mid.Z), Vector3.new(endP.X, 0.14, endP.Z))
			Util.part({ Name = "SewageStream", Size = Vector3.new(rng:NextNumber(2.4, 4), 0.14, len + 2), Color = C(72, 66, 38), Material = Enum.Material.Glass, Transparency = 0.15, Reflectance = 0.1, CanCollide = false, CFrame = cf }, folder)
			Util.part({ Name = "StreamScum", Size = Vector3.new(1.4, 0.05, len * 0.6), Color = C(205, 205, 190), Material = Enum.Material.SmoothPlastic, Transparency = 0.4, CanCollide = false, CFrame = cf * CFrame.new(rng:NextNumber(-0.6, 0.6), 0.1, 0) }, folder)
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
	local LINES = { "Bath time!", "The water is warm. Don't ask why.", "Cleanest I've been all week!", "Pass the soap!", "Somebody's bag just floated by.", "Best swimming pool in Mumbai!" }
	local swimmers = {}
	for n = 1, 18 do
		local s = rng:NextNumber(10, total - 10)
		local pos, tan = pathAt(s)
		local side = Vector3.new(-tan.Z, 0, tan.X)
		local off = rng:NextNumber(-11, 11)
		local wp = pos + side * off
		local ok, err = pcall(function()
			if n <= 12 then
				local m = Util.person(CFrame.lookAt(Vector3.new(wp.X, -0.2, wp.Z), Vector3.new(wp.X, -0.2, wp.Z) + tan), { name = "Bather", role = "citizen" })
				if rng:NextNumber() < 0.5 then
					Util.say(m, LINES[rng:NextInteger(1, #LINES)], 4)
				end
			else
				local m = Util.person(CFrame.new(wp.X, 0.5, wp.Z), { name = "Swimmer", role = "citizen" })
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
					f.m:PivotTo(CFrame.new(wp.X, 0.55, wp.Z) * CFrame.Angles(0, math.atan2(tan.X, tan.Z) + math.pi, 0) * CFrame.Angles(math.rad(-80), 0, 0))
				end
			end
		end
	end)
end

function RiverLife.init(map)
	local folder = Instance.new("Folder")
	folder.Name = "RiverLife"
	folder.Parent = map.world
	for name, fn in { embankment = embankment, current = current, foam = foam, streams = streams, bathers = bathers } do
		task.spawn(function()
			local ok, err = pcall(fn, map, folder)
			if not ok then
				warn("[RiverLife] " .. name .. ": " .. tostring(err))
			end
		end)
	end
end

return RiverLife
