-- Dense, rundown, overcrowded neighborhood: shack blocks with alleys to hide in, hazy air,
-- and junk piles you can dig through for loot. Gritty environment art for gameplay.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Extras = require(script.Parent.Extras)

local Neighborhood = {}

local WALLS = {
	Color3.fromRGB(196, 150, 110), Color3.fromRGB(170, 120, 90), Color3.fromRGB(200, 190, 160),
	Color3.fromRGB(130, 150, 140), Color3.fromRGB(190, 110, 90), Color3.fromRGB(150, 140, 170),
	Color3.fromRGB(210, 170, 90), Color3.fromRGB(110, 140, 170),
}
local ROOFS = { Color3.fromRGB(120, 80, 60), Color3.fromRGB(90, 90, 95), Color3.fromRGB(140, 70, 50), Color3.fromRGB(100, 110, 100) }
local TARPS = { Color3.fromRGB(50, 110, 200), Color3.fromRGB(230, 120, 40), Color3.fromRGB(60, 150, 90), Color3.fromRGB(200, 60, 70) }

local rects = {} -- footprints of buildings, used to place piles in the gaps

local function shack(folder, rng, x, z, w, d)
	local h = rng:NextInteger(6, 10)
	local wall = WALLS[rng:NextInteger(1, #WALLS)]
	local yaw = math.rad(rng:NextNumber(-4, 4))
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
	Util.part({ Size = Vector3.new(w, h, d), Color = wall, Material = Enum.Material.Concrete, CFrame = cf * CFrame.new(0, h / 2, 0) }, folder)
	-- slanted corrugated roof
	Util.part({ Size = Vector3.new(w + 1.2, 0.4, d + 1.2), Color = ROOFS[rng:NextInteger(1, #ROOFS)], Material = Enum.Material.CorrodedMetal, CFrame = cf * CFrame.new(0, h + 0.4, 0) * CFrame.Angles(math.rad(rng:NextNumber(-7, 7)), 0, 0) }, folder)
	-- dark doorway + window on the +Z face
	Util.part({ Size = Vector3.new(2.2, 4, 0.3), Color = Color3.fromRGB(35, 28, 25), CanCollide = false, CFrame = cf * CFrame.new(rng:NextNumber(-w / 3, w / 3), 2, d / 2 + 0.05) }, folder)
	Util.part({ Size = Vector3.new(1.8, 1.6, 0.3), Color = Color3.fromRGB(255, 220, 140), Material = Enum.Material.Neon, CanCollide = false, CFrame = cf * CFrame.new(rng:NextNumber(-w / 3, w / 3), h - 2.2, -d / 2 - 0.05) }, folder)
	-- second storey stacked on top (makes the skyline crowded)
	if rng:NextNumber() < 0.4 then
		local h2 = rng:NextInteger(4, 6)
		Util.part({ Size = Vector3.new(w - 2, h2, d - 2), Color = WALLS[rng:NextInteger(1, #WALLS)], Material = Enum.Material.Brick, CFrame = cf * CFrame.new(rng:NextNumber(-1, 1), h + 0.6 + h2 / 2, 0) }, folder)
		Util.part({ Size = Vector3.new(w, 0.4, d), Color = ROOFS[rng:NextInteger(1, #ROOFS)], Material = Enum.Material.CorrodedMetal, CFrame = cf * CFrame.new(0, h + h2 + 1, 0) }, folder)
	end
	-- tarp draped over the roof / laundry line
	if rng:NextNumber() < 0.5 then
		Util.part({ Size = Vector3.new(w * 0.7, 0.2, d * 0.8), Color = TARPS[rng:NextInteger(1, #TARPS)], Material = Enum.Material.Fabric, CFrame = cf * CFrame.new(0, h + 1, 0) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-12, 12))) }, folder)
	end
	if rng:NextNumber() < 0.3 then
		for i = -2, 2 do
			Util.part({ Size = Vector3.new(1, 1.6, 0.1), Color = TARPS[rng:NextInteger(1, #TARPS)], Material = Enum.Material.Fabric, CanCollide = false, CFrame = cf * CFrame.new(i * 1.6, h - 1, d / 2 + 1.2) }, folder)
		end
	end
	table.insert(rects, { x1 = x - w / 2 - 1, x2 = x + w / 2 + 1, z1 = z - d / 2 - 1, z2 = z + d / 2 + 1 })
end

local function inRect(x, z)
	for _, r in rects do
		if x > r.x1 and x < r.x2 and z > r.z1 and z < r.z2 then
			return true
		end
	end
	return false
end

-- A block of shacks on a loose grid; the gaps are the alleys and hiding corners.
local function block(folder, rng, x1, x2, z1, z2, skip)
	local x = x1
	while x < x2 do
		local z = z1
		while z < z2 do
			local w, d = rng:NextInteger(7, 12), rng:NextInteger(7, 12)
			local px, pz = x + rng:NextNumber(-1.5, 1.5), z + rng:NextNumber(-1.5, 1.5)
			if rng:NextNumber() < 0.88 and not (skip and skip(px, pz)) then
				shack(folder, rng, px, pz, w, d)
			end
			z += 15 + rng:NextInteger(0, 3)
		end
		x += 15 + rng:NextInteger(0, 3)
	end
end

-- ===== Interactive junk piles =====
local function junkPile(folder, rng, pos)
	local pile = Instance.new("Model")
	pile.Name = "JunkPile"
	local base = CFrame.new(pos)
	local cols = { Color3.fromRGB(120, 105, 90), Color3.fromRGB(160, 130, 100), Color3.fromRGB(90, 100, 110), Color3.fromRGB(150, 90, 70), Color3.fromRGB(80, 110, 80) }
	local parts = {}
	for _ = 1, 9 do
		local s = Vector3.new(rng:NextNumber(1, 3.2), rng:NextNumber(0.8, 2.4), rng:NextNumber(1, 3.2))
		local p = Util.part({ Size = s, Color = cols[rng:NextInteger(1, #cols)], Material = Enum.Material.Metal, CFrame = base * CFrame.new(rng:NextNumber(-2.2, 2.2), s.Y / 2 + rng:NextNumber(0, 2.2), rng:NextNumber(-2.2, 2.2)) * CFrame.Angles(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 6), rng:NextNumber(-0.5, 0.5)) }, pile)
		table.insert(parts, p)
	end
	local hub = Util.part({ Name = "Hub", Size = Vector3.new(5, 4, 5), Transparency = 1, CanCollide = false, CFrame = base * CFrame.new(0, 2, 0) }, pile)
	pile.Parent = folder

	local lastDig = {}
	local cooldownUntil = 0
	local pp = Util.prompt(hub, "Dig through junk", "Might be something good in here", { hold = 1.2, dist = 10 })
	pp.Triggered:Connect(function(player)
		local now = os.clock()
		if now < cooldownUntil then
			State.notify(player, "This pile was just picked over. Try another one!", Color3.fromRGB(255, 200, 120))
			return
		end
		if lastDig[player] and now - lastDig[player] < Config.DIG_COOLDOWN then
			return
		end
		lastDig[player] = now
		cooldownUntil = now + 20
		pp.Enabled = false
		for _, p in parts do
			p.Transparency = 0.7
		end
		task.delay(20, function()
			if pile.Parent then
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
			Extras.giveLoot(player, 3) -- jackpot: Rare or better
		end
	end)
end

function Neighborhood.init(map)
	local rng = Random.new(77)
	local folder = Instance.new("Folder")
	folder.Name = "Neighborhood"
	folder.Parent = map.world

	-- west and east shack blocks along Bazaar Lane
	block(folder, rng, -150, -46, -205, -70)
	block(folder, rng, 42, 78, -205, -70, function(x, z)
		return x > 48 and z < -145 and z > -190 -- keep the scrapyard clear
	end)
	-- shacks hemming in the plaza (not across the lane or the river)
	for i = 0, 45 do
		local ang = i / 46 * math.pi * 2
		local r = rng:NextNumber(82, 110)
		local x, z = math.cos(ang) * r, math.sin(ang) * r
		local inLane = z < 0 and math.abs(x) < 28
		local nearRiver = x > 70 and z < -20
		if not inLane and not nearRiver then
			shack(folder, rng, x, z, rng:NextInteger(8, 13), rng:NextInteger(8, 13))
		end
	end

	-- junk piles scattered in alleys and corners
	local piles = folder:FindFirstChild("Piles") or Instance.new("Folder")
	piles.Name = "Piles"
	piles.Parent = folder
	local placed, tries = 0, 0
	while placed < 20 and tries < 600 do
		tries += 1
		local x, z
		if rng:NextNumber() < 0.5 then
			x, z = rng:NextNumber(-148, -46), rng:NextNumber(-205, -70)
		elseif rng:NextNumber() < 0.5 then
			x, z = rng:NextNumber(44, 76), rng:NextNumber(-205, -70)
		else
			local ang = rng:NextNumber(0, math.pi * 2)
			local r = rng:NextNumber(75, 100)
			x, z = math.cos(ang) * r, math.sin(ang) * r
		end
		local inLane = z < -60 and math.abs(x) < 20
		local nearScrap = (x - 62) ^ 2 + (z + 165) ^ 2 < 400
		if not inLane and not nearScrap and not inRect(x, z) and not (x > 80 and z < -20) then
			junkPile(piles, rng, Vector3.new(x, 0, z))
			placed += 1
		end
	end

	-- warm, hazy, smoggy atmosphere
	Lighting.ClockTime = 16.2
	Lighting.Brightness = 2.2
	Lighting.Ambient = Color3.fromRGB(125, 105, 90)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 125, 100)
	Lighting.FogColor = Color3.fromRGB(190, 160, 120)
	Lighting.FogStart = 60
	Lighting.FogEnd = 520
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmo.Density = 0.42
	atmo.Offset = 0.2
	atmo.Color = Color3.fromRGB(215, 185, 140)
	atmo.Decay = Color3.fromRGB(150, 110, 80)
	atmo.Glare = 0
	atmo.Haze = 2.6
	atmo.Parent = Lighting
	local cc = Lighting:FindFirstChild("HazeTint") or Instance.new("ColorCorrectionEffect")
	cc.Name = "HazeTint"
	cc.TintColor = Color3.fromRGB(255, 235, 200)
	cc.Saturation = -0.05
	cc.Contrast = 0.05
	cc.Parent = Lighting
end

return Neighborhood
