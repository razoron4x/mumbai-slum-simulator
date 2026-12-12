-- Landmarks placed before the neighbourhood so the rest of the district leaves room for them:
-- temples (1 large, 3 small shrines; respectful: no figures, just architecture, lamps and bells),
-- statues of FICTIONAL politicians (garlanded, pigeons) in the plaza, and a few extra call-centre towers.
local CollectionService = game:GetService("CollectionService")
local Util = require(script.Parent.Util)
local Extras = require(script.Parent.Extras)
local Neighborhood = require(script.Parent.Neighborhood)
local Districts = require(script.Parent.Districts)

local Landmarks = {}
Landmarks.temples = {} -- { pos, size = "large"|"small", model } so gameplay code can attach monks/luck zones
local C = Color3.fromRGB

local function inBounds(b, x, z, m)
	return b and x > b.x1 - m and x < b.x2 + m and z > b.z1 - m and z < b.z2 + m
end

local function spotFree(x, z, half)
	for _, o in { { 0, 0 }, { half, half }, { -half, half }, { half, -half }, { -half, -half } } do
		local px, pz = x + o[1], z + o[2]
		if Extras.riverDist(px, pz) < 26 + half or Neighborhood.onRoad(px, pz, 4) or Neighborhood.inRect(px, pz) or inBounds(Districts.maze, px, pz, 4) or inBounds(Districts.callCenter, px, pz, 4) or ((px - 175) ^ 2 + (pz - 150) ^ 2) < 62 ^ 2 or (px * px + pz * pz) < 66 * 66 then
			return false
		end
	end
	return true
end

local function findSpot(rng, half, rmin, rmax, tries)
	for _ = 1, tries or 120 do
		local ang = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(rmin, rmax)
		local x, z = math.cos(ang) * r, math.sin(ang) * r - 20
		if spotFree(x, z, half) then
			return x, z
		end
	end
	return nil
end

-- ===== temples =====
local STONE = C(214, 190, 150)
local OCHRE = C(222, 150, 70)
local WHITE = C(235, 226, 205)
local GOLD = C(230, 180, 60)
local SAFFRON = C(235, 110, 25)

local function temple(parent, rng, x, z, large)
	local model = Instance.new("Model")
	model.Name = large and "GrandMandir" or "SmallMandir"
	model.Parent = parent
	local yaw = math.floor(rng:NextNumber(0, 4)) * math.pi / 2
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
	local function P(props, ox, oy, oz, ry)
		props.CFrame = base * CFrame.new(ox, oy, oz) * CFrame.Angles(0, ry or 0, 0)
		return Util.part(props, model)
	end
	local W = large and 30 or 12 -- footprint
	local hallW, hallD, hallH = large and 18 or 7, large and 14 or 6, large and 10 or 6.5
	-- stepped plinth
	for i = 1, 3 do
		local s = W - (i - 1) * (large and 3 or 1.4)
		P({ Name = "Plinth", Size = Vector3.new(s, 0.7, s), Color = i % 2 == 0 and STONE or WHITE, Material = Enum.Material.Marble }, 0, 0.35 + (i - 1) * 0.7, 0)
	end
	local floorY = 2.1
	-- hall: back + side walls, open front (-z side faces the courtyard) so you can walk in
	local wt = 0.8
	P({ Size = Vector3.new(hallW, hallH, wt), Color = OCHRE, Material = Enum.Material.Concrete }, 0, floorY + hallH / 2, hallD / 2)
	for _, s in { -1, 1 } do
		P({ Size = Vector3.new(wt, hallH, hallD), Color = OCHRE, Material = Enum.Material.Concrete }, s * (hallW / 2 - wt / 2), floorY + hallH / 2, 0)
	end
	P({ Size = Vector3.new(hallW + 1.2, 0.8, hallD + 1.2), Color = STONE, Material = Enum.Material.Marble }, 0, floorY + hallH + 0.4, 0)
	-- front columns
	for i = -1, 1 do
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(hallH, 1.1, 1.1), Color = WHITE, Material = Enum.Material.Marble }, i * (hallW / 2 - 0.8), floorY + hallH / 2, -hallD / 2, 0).CFrame = base * CFrame.new(i * (hallW / 2 - 0.8), floorY + hallH / 2, -hallD / 2) * CFrame.Angles(0, 0, math.rad(90))
	end
	-- the shikhara tower: tapering stacked tiers, gold finial, saffron flag
	local tiers = large and 7 or 5
	local th = large and 3.2 or 2.4
	for i = 1, tiers do
		local k = 1 - (i - 1) / (tiers + 1)
		P({ Name = "Shikhara", Size = Vector3.new(hallW * 0.62 * k, th, hallD * 0.62 * k), Color = i % 2 == 0 and OCHRE or STONE, Material = Enum.Material.Concrete }, 0, floorY + hallH + 0.8 + (i - 1) * th + th / 2, hallD * 0.08)
		P({ Size = Vector3.new(hallW * 0.62 * k + 0.5, 0.4, hallD * 0.62 * k + 0.5), Color = GOLD, Material = Enum.Material.Metal }, 0, floorY + hallH + 0.8 + i * th, hallD * 0.08)
	end
	local topY = floorY + hallH + 0.8 + tiers * th
	P({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Color = GOLD, Material = Enum.Material.Metal }, 0, topY + 1, hallD * 0.08)
	P({ Size = Vector3.new(0.25, large and 6 or 4, 0.25), Color = C(90, 70, 40) }, 0, topY + 3.5, hallD * 0.08)
	P({ Name = "Flag", Size = Vector3.new(0.1, 1.8, 3), Color = SAFFRON, Material = Enum.Material.Fabric, CanCollide = false }, 0, topY + (large and 5.4 or 4.2), hallD * 0.08 - 1.6)
	-- interior: a plain marble altar platform, marigold garlands, rows of lit lamps (no idols)
	P({ Name = "Altar", Size = Vector3.new(hallW * 0.5, 1.2, 3), Color = WHITE, Material = Enum.Material.Marble }, 0, floorY + 0.6, hallD / 2 - 3)
	for i = -3, 3 do
		P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.8, 0.8), Color = i % 2 == 0 and C(240, 150, 30) or C(250, 200, 40), Material = Enum.Material.Fabric, CanCollide = false }, i * 0.9, floorY + 1.5, hallD / 2 - 2)
	end
	local glow = P({ Name = "TempleLight", Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.9, 0.9), Color = C(255, 190, 80), Material = Enum.Material.Neon, CanCollide = false }, 0, floorY + 4.5, 0)
	local pl = Instance.new("PointLight")
	pl.Color = C(255, 190, 100)
	pl.Range = large and 40 or 22
	pl.Brightness = 1.4
	pl.Parent = glow
	-- brass bell hanging in the doorway
	P({ Name = "Bell", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), Color = C(210, 160, 50), Material = Enum.Material.Metal, CanCollide = false }, 0, floorY + hallH - 1.6, -hallD / 2 + 0.2)
	-- diyas along the steps
	for i = -4, 4 do
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 0.7, 0.7), Color = C(200, 120, 60), Material = Enum.Material.Concrete, CanCollide = false }, i * (W / 10), 2.2, -W / 2 + 1.2).CFrame = base * CFrame.new(i * (W / 10), 2.3, -W / 2 + 1.2) * CFrame.Angles(0, 0, math.rad(90))
		P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.35, 0.5, 0.35), Color = C(255, 170, 40), Material = Enum.Material.Neon, CanCollide = false }, i * (W / 10), 2.7, -W / 2 + 1.2)
	end
	local sign = P({ Size = Vector3.new(large and 11 or 8, large and 2.2 or 1.6, 0.3), Color = C(60, 30, 20), Material = Enum.Material.Wood }, 0, floorY + hallH + (large and 1.8 or 0.9), -hallD / 2 - 0.8)
	Util.billboard(sign, large and "MAHA MANDIR" or "Mandir", { y = 0, w = large and 330 or 200, h = large and 55 or 36, color = C(255, 225, 150), maxDist = large and 160 or 70 })
	if large then
		-- courtyard wall with a gate
		for _, s in { -1, 1 } do
			P({ Size = Vector3.new(W + 4, 2.4, 0.8), Color = STONE, Material = Enum.Material.Concrete }, 0, 1.2, s * (W / 2 + 2))
		end
		P({ Size = Vector3.new(0.8, 2.4, W + 4), Color = STONE, Material = Enum.Material.Concrete }, W / 2 + 2, 1.2, 0)
		P({ Size = Vector3.new(0.8, 2.4, W + 4), Color = STONE, Material = Enum.Material.Concrete }, -W / 2 - 2, 1.2, 0)
	end
	local pad = (large and 36 or 16)
	Neighborhood.addRect(x, z, pad, pad)
	table.insert(Landmarks.temples, { pos = Vector3.new(x, 0, z), size = large and "large" or "small", model = model })
	model:SetAttribute("TempleSize", large and "large" or "small")
	model.WorldPivot = CFrame.new(x, 0, z)
end

-- ===== statues of fictional politicians =====
local NAMES = {
	"Shri Bhaskar 'Bhai' Deshmukh-Patil (fictional)",
	"Smt. Lata Pawar-Mangeshkar (fictional)",
	"Sardar Pratap 'Chacha' Thakkar (fictional)",
	"Dr. Raman Pillai-Banerjee (fictional)",
	"Kaka Sahib Joglekar, 5x MLA (fictional)",
	"Netaji Vikram 'Vicky' Rane (fictional)",
	"Bapu Girish Nanavati, Pride of the Basti (fictional)",
}
local KURTA = { C(240, 238, 230), C(230, 228, 215), C(245, 235, 205) }

local function statue(parent, rng, x, z, name, scale)
	local model = Instance.new("Model")
	model.Name = "Statue"
	model.Parent = parent
	local s = scale or 1
	local yaw = math.atan2(-x, -z) -- face the plaza centre
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
	local function P(props, ox, oy, oz)
		props.CFrame = base * CFrame.new(ox * s, oy * s, oz * s) * (props.rot or CFrame.new())
		props.rot = nil
		props.Size = props.Size * s
		return Util.part(props, model)
	end
	local stone = C(150, 148, 142)
	P({ Name = "PedestalBase", Size = Vector3.new(5.6, 1, 5.6), Color = C(120, 118, 112), Material = Enum.Material.Granite }, 0, 0.5, 0)
	P({ Name = "Pedestal", Size = Vector3.new(4.2, 3.6, 4.2), Color = stone, Material = Enum.Material.Granite }, 0, 2.8, 0)
	local kurta = KURTA[rng:NextInteger(1, #KURTA)]
	P({ Name = "Legs", Size = Vector3.new(2, 3.2, 1.3), Color = C(210, 205, 195), Material = Enum.Material.Marble }, 0, 6.2, 0)
	P({ Name = "Torso", Size = Vector3.new(2.6, 3.4, 1.5), Color = kurta, Material = Enum.Material.Marble }, 0, 9.5, 0)
	P({ Name = "Head", Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.8, 1.6), Color = C(190, 160, 130), Material = Enum.Material.Marble }, 0, 12.1, 0)
	-- raised waving arm and a folded-hands arm
	P({ Size = Vector3.new(0.8, 3, 0.8), Color = kurta, Material = Enum.Material.Marble, rot = CFrame.Angles(0, 0, math.rad(-155)) }, 1.7, 11.2, 0)
	P({ Size = Vector3.new(0.8, 2.4, 0.8), Color = kurta, Material = Enum.Material.Marble, rot = CFrame.Angles(math.rad(35), 0, 0) }, -1.6, 9.8, -0.5)
	-- thick marigold garland around the neck and another over the pedestal
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.8, 0.8), Color = i % 2 == 0 and C(245, 150, 20) or C(250, 200, 30), Material = Enum.Material.Fabric, CanCollide = false }, math.cos(a) * 1.3, 10.9 - math.max(0, math.sin(a)) * 0.0, math.sin(a) * 0.9)
		P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7), Color = i % 2 == 0 and C(250, 200, 30) or C(240, 120, 40), Material = Enum.Material.Fabric, CanCollide = false }, math.cos(a) * 2.2, 3.5, math.sin(a) * 2.2)
	end
	-- pigeons: one on the head, a couple on the pedestal
	local function pigeon(ox, oy, oz)
		P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.55, 0.9), Color = C(130, 134, 142), Material = Enum.Material.SmoothPlastic, CanCollide = false }, ox, oy, oz)
		P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.4, 0.4, 0.4), Color = C(110, 115, 125), Material = Enum.Material.SmoothPlastic, CanCollide = false }, ox, oy + 0.3, oz - 0.5)
	end
	pigeon(0.2, 13.2, 0)
	pigeon(1.4, 4.9, 1)
	pigeon(-1.6, 4.9, -0.8)
	-- bird droppings, because of course
	P({ Size = Vector3.new(0.9, 0.05, 0.6), Color = C(240, 240, 235), Material = Enum.Material.SmoothPlastic, CanCollide = false }, 0.4, 4.62, -2.15)
	local plaque = P({ Name = "Plaque", Size = Vector3.new(3.2, 1, 0.2), Color = C(40, 40, 40), Material = Enum.Material.Metal }, 0, 2.2, -2.16)
	Util.billboard(plaque, "🗿 " .. name, { y = 1.4, w = 360, h = 44, color = C(255, 235, 170), maxDist = 55 })
	Neighborhood.addRect(x, z, 7 * s, 7 * s)
end

-- ===== extra call-centre towers (looks only) =====
local function callTower(parent, rng, x, z)
	local model = Instance.new("Model")
	model.Name = "CallTower"
	model.Parent = parent
	local w, d = rng:NextInteger(14, 20), rng:NextInteger(14, 20)
	local wall = ({ C(110, 112, 120), C(130, 118, 105), C(95, 105, 115) })[rng:NextInteger(1, 3)]
	local y = 0
	for s = 1, rng:NextInteger(3, 5) do
		local sh = s == 1 and 9 or rng:NextInteger(16, 26)
		local sw, sd = w - (s - 1) * rng:NextNumber(0, 1.2), d - (s - 1) * rng:NextNumber(0, 1.2)
		local cf = CFrame.new(x + rng:NextNumber(-1.2, 1.2), y, z + rng:NextNumber(-1.2, 1.2)) * CFrame.Angles(0, 0, rng:NextNumber(-0.03, 0.03))
		Util.part({ Size = Vector3.new(sw, sh, sd), Color = wall, Material = Enum.Material.Concrete, variant = "MoldyConcrete", CFrame = cf * CFrame.new(0, sh / 2, 0) }, model)
		for band = 1, math.floor(sh / 6) do
			local gc = ({ C(255, 205, 120), C(150, 210, 255), C(40, 44, 52), C(255, 240, 200) })[rng:NextInteger(1, 4)]
			Util.part({ Size = Vector3.new(sw - 1.5, 2, 0.2), Color = gc, Material = Enum.Material.Neon, CanCollide = false, CFrame = cf * CFrame.new(0, band * 6 - 1, -sd / 2 - 0.05) }, model)
			Util.part({ Size = Vector3.new(0.2, 2, sd - 1.5), Color = gc, Material = Enum.Material.Neon, CanCollide = false, CFrame = cf * CFrame.new(sw / 2 + 0.05, band * 6 - 1, 0) }, model)
		end
		y += sh
	end
	Util.part({ Size = Vector3.new(0.3, 9, 0.3), Color = C(40, 40, 44), CFrame = CFrame.new(x, y + 4.5, z) }, model)
	local sign = Util.part({ Size = Vector3.new(w, 3, 0.4), Color = C(30, 30, 36), Material = Enum.Material.SmoothPlastic, CFrame = CFrame.new(x, 13, z - d / 2 - 0.6) }, model)
	local names = { "SIR SUPPORT SOLUTIONS", "PLEASE REDEEM CORP", "KINDLY HOLD BPO", "DO NOT REVERT LTD", "WINDOWS VIRUS DEPT." }
	Util.billboard(sign, "☎️ " .. names[rng:NextInteger(1, #names)], { y = 0, w = 280, h = 40, color = C(255, 220, 120), maxDist = 120 })
	Neighborhood.addRect(x, z, w + 2, d + 2)
end


-- ===== the spawn Haveli: a rundown, tallish Mumbai building wrapped around the spawn courtyard =====
local PAINTS = { C(176, 150, 120), C(150, 120, 96), C(160, 140, 112), C(130, 112, 96), C(150, 106, 86), C(120, 126, 118) }

local function haveli(parent, rng)
	local model = Instance.new("Model")
	model.Name = "ChowkHaveli"
	model.Parent = parent
	local IN, OUT = 12, 22 -- courtyard half-size and building outer half-size
	local floors, fh = 4, 6.2
	local function P(props, cf)
		props.CFrame = cf
		return Util.part(props, model)
	end
	-- four wings, each defined in a local frame facing the courtyard (local -Z points at the centre)
	for w = 0, 3 do
		local base = CFrame.Angles(0, w * math.pi / 2, 0) * CFrame.new(0, 0, OUT - (OUT - IN) / 2) -- wing centre (south = +Z at w=0)
		local len = (w % 2 == 0) and OUT * 2 or IN * 2 -- N/S wings full width; E/W wings fit between them
		local depth = OUT - IN
		local function L(x, y, z) return base * CFrame.new(x, y, z) end
		local paint = PAINTS[rng:NextInteger(1, #PAINTS)]
		-- ground floor: open arcade (columns), so everyone can walk straight through to the plaza
		local cols = math.floor(len / 5)
		for ci = 0, cols do
			for _, cz in { -depth / 2 + 0.7, depth / 2 - 0.7 } do
				P({ Name = "Column", Size = Vector3.new(1.4, fh, 1.4), Color = C(150, 140, 125), Material = Enum.Material.Concrete, variant = "MoldyConcrete" }, L(-len / 2 + ci * (len / cols), fh / 2, cz))
			end
		end
		-- back wall of the arcade with doorways cut by gaps (solid segments only)
		for k = 0, 3 do
			if rng:NextNumber() < 0.6 then
				P({ Size = Vector3.new(len / 5, fh - 1.4, 0.8), Color = paint, Material = Enum.Material.Concrete }, L(-len / 2 + (k + 0.5) * (len / 4), (fh - 1.4) / 2, depth / 2 - 0.4))
			end
		end
		P({ Size = Vector3.new(len, 0.7, depth), Color = C(96, 90, 82), Material = Enum.Material.Concrete }, L(0, fh + 0.35, 0)) -- ceiling slab
		-- upper storeys: solid, each jutting 1.2 studs further into the courtyard (overhang) and out to the street
		for f = 2, floors do
			local y = fh * (f - 1) + 0.7
			local jut = (f - 1) * 0.9
			local sd = depth + jut * 1.3
			local col = (f % 2 == 0) and paint or PAINTS[rng:NextInteger(1, #PAINTS)]
			P({ Name = "Storey", Size = Vector3.new(len - rng:NextNumber(0, 1), fh - 0.7, sd), Color = col, Material = Enum.Material.Concrete, variant = "MoldyConcrete" }, L(0, y + (fh - 0.7) / 2, -jut * 0.65 + 0))
			-- inward balcony slab with railing, some missing chunks
			local bx = -len / 2
			while bx < len / 2 - 4 do
				local bw = rng:NextNumber(3.5, 6)
				if rng:NextNumber() < 0.78 then
					P({ Size = Vector3.new(bw, 0.35, 2.4), Color = C(110, 104, 96), Material = Enum.Material.Concrete }, L(bx + bw / 2, y + 0.2, -depth / 2 - jut * 1.3 - 1.2))
					P({ Size = Vector3.new(bw, 1.4, 0.15), Color = C(60, 56, 52), Material = Enum.Material.Metal, Transparency = 0.2, CanCollide = false }, L(bx + bw / 2, y + 1, -depth / 2 - jut * 1.3 - 2.3))
				end
				-- windows: dark, boarded or lit
				local wc = rng:NextNumber()
				P({ Size = Vector3.new(1.8, 2.4, 0.2), Color = wc < 0.55 and C(26, 28, 32) or wc < 0.8 and C(140, 104, 66) or C(255, 205, 120), Material = wc < 0.8 and Enum.Material.Glass or Enum.Material.Neon, CanCollide = false }, L(bx + bw / 2, y + 3.4, -depth / 2 - jut * 1.3 - 0.15))
				if rng:NextNumber() < 0.25 then
					P({ Size = Vector3.new(1.6, 1.2, 1.1), Color = C(205, 205, 198), Material = Enum.Material.SmoothPlastic, CanCollide = false }, L(bx + bw / 2 + 1.6, y + 2, -depth / 2 - jut * 1.3 - 0.7)) -- window AC box
				end
				bx += bw + 0.6
			end
			-- grime streaks under every storey
			P({ Size = Vector3.new(len, 0.8, 0.1), Color = C(46, 42, 38), Material = Enum.Material.SmoothPlastic, Transparency = 0.45, CanCollide = false }, L(0, y + 0.5, -depth / 2 - jut * 1.3 - 0.06))
		end
		-- roofs: only some wings are covered, and those with holes (the rest is open sky, tanks and tarps)
		local top = fh * floors + 0.7
		local covered = (w == 0 or w == 3)
		for k = 0, 5 do
			if covered and rng:NextNumber() < 0.7 or (not covered and rng:NextNumber() < 0.2) then
				P({ Name = "Roof", Size = Vector3.new(len / 6 - 0.2, 0.4, depth + 1.8), Color = (k % 2 == 0) and C(120, 74, 56) or C(88, 94, 102), Material = Enum.Material.CorrodedMetal, variant = "RustMetal" }, L(-len / 2 + (k + 0.5) * (len / 6), top + 0.3, -0.6) * CFrame.Angles(rng:NextNumber(-0.04, 0.1), 0, rng:NextNumber(-0.03, 0.03)))
			end
		end
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.4, 3.6, 3.6), Color = C(50, 78, 112), Material = Enum.Material.Metal }, L(rng:NextNumber(-len / 3, len / 3), top + 2.3, depth * 0.2) * CFrame.Angles(0, 0, math.rad(90)))
	end
	-- faded sign over the north gate side and bunting-ish laundry cables across the courtyard
	local sign = P({ Size = Vector3.new(26, 3.2, 0.5), Color = C(60, 44, 36), Material = Enum.Material.WoodPlanks }, CFrame.new(0, 14.5, -IN - 4.4) * CFrame.Angles(0, math.pi, 0))
	Util.billboard(sign, "CHAI CHOWK HAVELI", { y = 0, w = 420, h = 54, color = C(255, 226, 160), maxDist = 140 })
	for i = 1, 7 do
		local y = 17 + rng:NextNumber(-2, 4)
		local x0 = -IN - 3
		local z = rng:NextNumber(-IN + 3, IN - 3)
		local sag = rng:NextNumber(0.8, 1.8)
		local mid = Vector3.new(0, y - sag, z)
		for _, e in { { Vector3.new(x0, y, z), mid }, { mid, Vector3.new(-x0, y, z) } } do
			local len = (e[2] - e[1]).Magnitude
			P({ Name = "Cable", Size = Vector3.new(0.12, 0.12, len), Color = C(16, 16, 18), Material = Enum.Material.SmoothPlastic, CanCollide = false }, CFrame.lookAt((e[1] + e[2]) / 2, e[2]))
		end
		if i % 2 == 0 then
			for k = -4, 4 do
				if rng:NextNumber() < 0.7 then
					local cols = { C(220, 90, 130), C(240, 200, 60), C(80, 160, 220), C(235, 235, 230), C(80, 180, 120) }
					P({ Size = Vector3.new(rng:NextNumber(1, 1.6), rng:NextNumber(2, 3.2), 0.1), Color = cols[rng:NextInteger(1, #cols)], Material = Enum.Material.Fabric, CanCollide = false }, CFrame.new(k * 2.2, y - sag - 1.3, z))
				end
			end
		end
	end
	-- patchy tin and tarp canopy hanging over parts of the courtyard (not a full roof)
	for _ = 1, 5 do
		P({ Name = "Canopy", Size = Vector3.new(rng:NextNumber(6, 10), 0.25, rng:NextNumber(5, 8)), Color = rng:NextNumber() < 0.5 and C(140, 84, 60) or C(48, 84, 150), Material = rng:NextNumber() < 0.5 and Enum.Material.CorrodedMetal or Enum.Material.Fabric, CanCollide = false }, CFrame.new(rng:NextNumber(-IN + 3, IN - 3), 25 + rng:NextNumber(-1, 1.5), rng:NextNumber(-IN + 3, IN - 3)) * CFrame.Angles(rng:NextNumber(-0.15, 0.15), rng:NextNumber(0, 3), rng:NextNumber(-0.15, 0.15)))
	end
	Neighborhood.addRect(0, 0, OUT * 2 + 4, OUT * 2 + 4)
	return model
end

-- ===== the polluting factory: dumps sewage into the river and belches smoke, workers inside =====
Landmarks.factory = nil
local function factory(parent, rng, lo, hi, name)
	local pts = Extras.riverPath()
	local W = Extras.RIVER_W
	-- find open ground on a riverbank 40-60 studs from the water, north reach
	local fx, fz, nx, nz
	for _ = 1, 200 do
		local i = rng:NextInteger(lo or (#pts - 50), hi or (#pts - 8))
		local p, q = pts[i], pts[i + 1]
		local tan = (q - p).Unit
		local sd = rng:NextNumber() < 0.5 and -1 or 1
		local norm = Vector3.new(-tan.Z, 0, tan.X) * sd
		local c = p + norm * (W / 2 + rng:NextNumber(32, 44))
		local ok = true
		for _, o in { { 0, 0 }, { 20, 14 }, { -20, 14 }, { 20, -14 }, { -20, -14 } } do
			local px, pz = c.X + o[1], c.Z + o[2]
			if Neighborhood.inRect(px, pz) or Neighborhood.onRoad(px, pz, 4) or inBounds(Districts.maze, px, pz, 4) or inBounds(Districts.callCenter, px, pz, 4) or Extras.riverDist(px, pz) < W / 2 + 6 then
				ok = false
			end
		end
		if ok then
			fx, fz, nx, nz = c.X, c.Z, norm.X, norm.Z
			break
		end
	end
	if not fx then
		return
	end
	local model = Instance.new("Model")
	model.Name = name or "RajuChemicalWorks"
	-- face the river: local -Z (front) points toward the water
	local cf = CFrame.lookAt(Vector3.new(fx, 0, fz), Vector3.new(fx - nx, 0, fz - nz))
	local function P(props, lcf)
		props.CFrame = cf * lcf
		return Util.part(props, model)
	end
	local w, d, h = 34, 22, 12
	P({ Name = "Floor", Size = Vector3.new(w, 0.5, d), Color = C(70, 68, 66), Material = Enum.Material.Concrete }, CFrame.new(0, 0.25, 0))
	local wallCol = C(122, 112, 98)
	P({ Name = "BackWall", Size = Vector3.new(w, h, 0.8), Color = wallCol, Material = Enum.Material.CorrodedMetal }, CFrame.new(0, h / 2, d / 2))
	P({ Name = "SideWall", Size = Vector3.new(0.8, h, d), Color = wallCol, Material = Enum.Material.CorrodedMetal }, CFrame.new(-w / 2, h / 2, 0))
	P({ Name = "SideWall", Size = Vector3.new(0.8, h, d), Color = wallCol, Material = Enum.Material.CorrodedMetal }, CFrame.new(w / 2, h / 2, 0))
	P({ Name = "FrontWall", Size = Vector3.new(12, h, 0.8), Color = wallCol, Material = Enum.Material.CorrodedMetal }, CFrame.new(-11, h / 2, -d / 2))
	P({ Name = "FrontWall", Size = Vector3.new(12, h, 0.8), Color = wallCol, Material = Enum.Material.CorrodedMetal }, CFrame.new(11, h / 2, -d / 2))
	P({ Name = "FrontLintel", Size = Vector3.new(10, 4, 0.8), Color = wallCol, Material = Enum.Material.CorrodedMetal }, CFrame.new(0, h - 2, -d / 2))
	for k = -1, 1 do -- sawtooth roof
		P({ Name = "Roof", Size = Vector3.new(w / 3 + 0.4, 0.5, d + 1.2), Color = C(96, 100, 104), Material = Enum.Material.CorrodedMetal }, CFrame.new(k * w / 3, h + 1.2, 0) * CFrame.Angles(0, 0, math.rad(k == 0 and 8 or -8)))
	end
	-- three chimneys with heavy dark smoke
	for k = -1, 1 do
		local ch = P({ Name = "Chimney", Shape = Enum.PartType.Cylinder, Size = Vector3.new(34, 3, 3), Color = C(110, 70, 55), Material = Enum.Material.Brick }, CFrame.new(k * 11, h + 16, d / 2 - 3) * CFrame.Angles(0, 0, math.rad(90)))
		P({ Size = Vector3.new(0.9, 3.4, 3.4), Color = C(210, 200, 190), Material = Enum.Material.Concrete, CanCollide = false, Shape = Enum.PartType.Cylinder }, CFrame.new(k * 11, h + 24, d / 2 - 3) * CFrame.Angles(0, 0, math.rad(90)))
		local top = P({ Name = "SmokeTop", Size = Vector3.new(1, 1, 1), Transparency = 1, CanCollide = false }, CFrame.new(k * 11, h + 33.5, d / 2 - 3))
		local sm = Util.smoke(top, 14, 0.7, C(38, 36, 34))
		sm.RiseVelocity = 9
		local em = Instance.new("ParticleEmitter")
		em.Color = ColorSequence.new(C(45, 42, 40), C(110, 100, 90))
		em.Size = NumberSequence.new(5, 14)
		em.Lifetime = NumberRange.new(5, 8)
		em.Rate = 5
		em.Speed = NumberRange.new(5, 8)
		em.SpreadAngle = Vector2.new(12, 12)
		em.Transparency = NumberSequence.new(0.35, 1)
		em.Parent = top
	end
	-- machines, tanks, conveyor and drums inside
	local tankCols = { C(40, 120, 70), C(170, 150, 40), C(150, 60, 50) }
	for k = 1, 3 do
		P({ Name = "VatTank", Shape = Enum.PartType.Cylinder, Size = Vector3.new(7, 6, 6), Color = tankCols[k], Material = Enum.Material.Metal }, CFrame.new(-w / 2 + 5 + (k - 1) * 8, 3.5, d / 2 - 5) * CFrame.Angles(0, 0, math.rad(90)))
		P({ Name = "VatGoo", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 5.2, 5.2), Color = C(110, 200, 50), Material = Enum.Material.Neon, CanCollide = false }, CFrame.new(-w / 2 + 5 + (k - 1) * 8, 7.1, d / 2 - 5) * CFrame.Angles(0, 0, math.rad(90)))
	end
	P({ Name = "Conveyor", Size = Vector3.new(14, 1.2, 2.6), Color = C(50, 50, 54), Material = Enum.Material.Metal }, CFrame.new(8, 1.1, 2))
	for k = 0, 5 do
		P({ Size = Vector3.new(1.6, 1.6, 1.6), Color = C(150, 100, 60), Material = Enum.Material.WoodPlanks, CanCollide = false }, CFrame.new(2 + k * 2.2, 2.5, 2))
	end
	for k = 1, 7 do -- leaking barrels
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 2.2, 2.2), Color = k % 2 == 0 and C(200, 60, 40) or C(50, 100, 170), Material = Enum.Material.Metal }, CFrame.new(w / 2 - 3, 1.5, -d / 2 + 3 + k * 2.2) * CFrame.Angles(0, 0, math.rad(90)))
	end
	for _, sx in { -1, 1 } do
		local lamp = P({ Size = Vector3.new(1.5, 0.4, 1.5), Color = C(255, 235, 170), Material = Enum.Material.Neon, CanCollide = false }, CFrame.new(sx * 9, h - 0.8, 0))
		local l = Instance.new("PointLight")
		l.Range = 26
		l.Brightness = 1.2
		l.Color = C(255, 225, 150)
		l.Parent = lamp
	end
	-- sign over the door
	local sign = P({ Name = "Sign", Size = Vector3.new(22, 3.2, 0.5), Color = C(30, 34, 40), Material = Enum.Material.SmoothPlastic }, CFrame.new(0, h + 3.5, -d / 2 - 1))
	Util.billboard(sign, name and "SHETTY DYEING MILLS - Fully Certified" or "RAJU CHEMICAL WORKS - Fully Certified", { y = 0, w = 380, h = 50, color = C(255, 230, 120), maxDist = 190 })
	-- outflow: a big raised pipe runs from the wall over the channel wall and spews sewage into the water
	local dist = Extras.riverDist(fx, fz)
	local run = math.max(dist - W / 2 + 0.5 - (d / 2 + 0.7), 6)
	local PY = 4.6
	P({ Name = "OutflowPipe", Shape = Enum.PartType.Cylinder, Size = Vector3.new(run, 3.4, 3.4), Color = C(96, 94, 90), Material = Enum.Material.Concrete }, CFrame.new(0, PY, -d / 2 - run / 2 - 0.5) * CFrame.Angles(0, math.rad(90), 0))
	for k = 1, math.floor(run / 12) do
		P({ Size = Vector3.new(1.2, PY - 1.5, 1.2), Color = C(70, 68, 66), Material = Enum.Material.Concrete }, CFrame.new(0, (PY - 1.5) / 2, -d / 2 - k * 12))
	end
	local mouth = P({ Name = "OutflowMouth", Size = Vector3.new(1, 1, 1), Transparency = 1, CanCollide = false }, CFrame.new(0, PY, -d / 2 - run - 0.6))
	local gush = Instance.new("ParticleEmitter")
	gush.Color = ColorSequence.new(C(120, 150, 40), C(70, 60, 30))
	gush.Size = NumberSequence.new(1.8, 1.2)
	gush.Lifetime = NumberRange.new(0.9, 1.4)
	gush.Rate = 50
	gush.Speed = NumberRange.new(6, 10)
	gush.Acceleration = Vector3.new(0, -30, 0)
	gush.SpreadAngle = Vector2.new(10, 10)
	gush.EmissionDirection = Enum.NormalId.Front
	gush.Parent = mouth
	P({ Name = "ToxicPatch", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, 20, 20), Color = C(120, 150, 40), Material = Enum.Material.Glass, Transparency = 0.45, CanCollide = false }, CFrame.new(0, 0.35, -d / 2 - run - 4) * CFrame.Angles(0, 0, math.rad(90)))
	-- workers inside
	local LINES = { "Is this stuff supposed to glow?", "Safety inspection is next year. Or never.", "My shift is 16 hours. Normal.", "Don't touch the green barrel.", "Boss says the river likes it.", "Cough. Cough. Air is fine!" }
	for k = 1, 6 do
		local ok, err = pcall(function()
			local pos = (cf * CFrame.new(-10 + k * 3.6, 0.3, k % 2 == 0 and -4 or 5)).Position
			local m = Util.person(CFrame.lookAt(pos, pos + cf.LookVector * (k % 2 == 0 and -1 or 1)), { name = "Factory Worker", role = "citizen" })
			if k <= 3 then
				Util.say(m, LINES[rng:NextInteger(1, #LINES)], 4)
			end
		end)
		if not ok then
			warn("[Landmarks] factory worker: " .. tostring(err))
		end
	end
	model.Parent = parent
	Neighborhood.addRect(fx, fz, w + 6, d + 6)
		Landmarks.factory = Landmarks.factory or { pos = Vector3.new(fx, 0, fz) }
	Landmarks.factories = Landmarks.factories or {}
	table.insert(Landmarks.factories, { pos = Vector3.new(fx, 0, fz) })
end

-- Clear spot for gameplay buildings that other modules place after the neighbourhood exists. Reserves the footprint.
local placeRng = Random.new(2026)
function Landmarks.place(half, rmin, rmax, fallback)
	local x, z = findSpot(placeRng, half, rmin or 70, rmax or 150, 300)
	if not x then
		x, z = findSpot(placeRng, half, 70, 260, 600)
	end
	if not x then
		return fallback
	end
	Neighborhood.addRect(x, z, half * 2, half * 2)
	return Vector3.new(x, 0, z)
end

-- ===== the Grand Mandir: Nagara-style sandstone temple in the spirit of the new Ayodhya mandir (architecture only) =====
local PINK, PINK2, CREAM = C(224, 168, 148), C(206, 150, 132), C(238, 216, 188)
local function grandMandir(parent, rng, x, z)
	local model = Instance.new("Model")
	model.Name = "GrandMandir"
	model.Parent = parent
	local base = CFrame.lookAt(Vector3.new(x, 0, z), Vector3.new(0, 0, 0)) -- front (-z local) faces the plaza
	local function P(props, ox, oy, oz)
		props.CFrame = base * CFrame.new(ox, oy, oz)
		return Util.part(props, model)
	end
	local function pillar(ox, oy, oz, h)
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 1.3, 1.3), Color = PINK, Material = Enum.Material.Sandstone }, ox, oy + h / 2, oz).CFrame = base * CFrame.new(ox, oy + h / 2, oz) * CFrame.Angles(0, 0, math.rad(90))
		P({ Size = Vector3.new(2.2, 0.7, 2.2), Color = CREAM, Material = Enum.Material.Marble }, ox, oy + 0.35, oz)
		P({ Size = Vector3.new(2.4, 0.9, 2.4), Color = PINK2, Material = Enum.Material.Sandstone }, ox, oy + h + 0.45, oz)
	end
	-- three-tier plinth and a wide front stair
	local sizes = { { 52, 88 }, { 48, 84 }, { 44, 80 } }
	for i, sz in sizes do
		P({ Name = "Plinth", Size = Vector3.new(sz[1], 2, sz[2]), Color = i == 2 and CREAM or PINK, Material = Enum.Material.Sandstone }, 0, 1 + (i - 1) * 2, 0)
	end
	for k = 1, 10 do
		P({ Name = "Step", Size = Vector3.new(24, 0.6 * k, 1.7), Color = CREAM, Material = Enum.Material.Marble }, 0, 0.3 * k, -40 - (11 - k) * 1.7 + 0.8)
	end
	local fy = 6
	-- five mandapas front to back, each with a rising pyramid roof, then the sanctum
	local zc = { -30, -14, 2, 18 }
	for i, mz in zc do
		local ph = 9 + i * 1.5
		for _, sx in { -9, -3, 3, 9 } do
			pillar(sx, fy, mz - 5, ph)
			pillar(sx, fy, mz + 5, ph)
		end
		P({ Name = "MandapRoof", Size = Vector3.new(24, 1, 13.5), Color = PINK2, Material = Enum.Material.Sandstone }, 0, fy + ph + 1.4, mz)
		local ty = fy + ph + 1.9
		local tiers = 2 + i
		for t = 1, tiers do
			local k = 1 - (t - 1) / (tiers + 1)
			P({ Name = "Samvarana", Size = Vector3.new(21 * k, 1.8, 11 * k), Color = t % 2 == 0 and CREAM or PINK, Material = Enum.Material.Sandstone }, 0, ty + (t - 0.5) * 1.8, mz)
			P({ Size = Vector3.new(21 * k + 0.6, 0.3, 11 * k + 0.6), Color = C(225, 180, 70), Material = Enum.Material.Metal }, 0, ty + t * 1.8, mz)
		end
		local top = ty + tiers * 1.8
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 2.6, 2.6), Color = CREAM, Material = Enum.Material.Marble }, 0, top + 0.5, mz).CFrame = base * CFrame.new(0, top + 0.5, mz) * CFrame.Angles(0, 0, math.rad(90))
		P({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.8, 1.4), Color = C(235, 190, 60), Material = Enum.Material.Metal }, 0, top + 1.8, mz)
	end
	-- sanctum block with a doorway and the great shikhara
	local sz0, sh = 34, 24
	local sw, sd = 22, 20
	P({ Name = "SanctumBack", Size = Vector3.new(sw, sh, 1), Color = PINK, Material = Enum.Material.Sandstone }, 0, fy + sh / 2, sz0 + sd / 2)
	for _, sx in { -1, 1 } do
		P({ Name = "SanctumSide", Size = Vector3.new(1, sh, sd), Color = PINK, Material = Enum.Material.Sandstone }, sx * sw / 2, fy + sh / 2, sz0)
		P({ Name = "SanctumFront", Size = Vector3.new(7.5, sh, 1), Color = PINK, Material = Enum.Material.Sandstone }, sx * 7.25, fy + sh / 2, sz0 - sd / 2)
	end
	P({ Size = Vector3.new(7, sh - 12, 1), Color = PINK2, Material = Enum.Material.Sandstone }, 0, fy + 12 + (sh - 12) / 2, sz0 - sd / 2)
	P({ Name = "SanctumFloor", Size = Vector3.new(sw - 1, 0.4, sd - 1), Color = CREAM, Material = Enum.Material.Marble }, 0, fy + 0.2, sz0)
	P({ Name = "Altar", Size = Vector3.new(8, 1.2, 4), Color = CREAM, Material = Enum.Material.Marble }, 0, fy + 0.8, sz0 + sd / 2 - 3.5)
	local glow = P({ Name = "TempleLight", Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), Color = C(255, 190, 80), Material = Enum.Material.Neon, CanCollide = false }, 0, fy + 7, sz0)
	local pl = Instance.new("PointLight")
	pl.Color = C(255, 190, 110)
	pl.Range = 36
	pl.Brightness = 1.3
	pl.Parent = glow
	-- tall curved shikhara: tapering tiers, side spires climbing it, amalaka, kalasha and a saffron flag
	local tiers = 15
	local ty = fy + sh
	for t = 1, tiers do
		local k = 1 - (t / (tiers + 1)) ^ 1.35
		local w = (sw + 2) * k
		P({ Name = "Shikhara", Size = Vector3.new(w, 3.4, (sd + 2) * k), Color = t % 3 == 0 and CREAM or PINK, Material = Enum.Material.Sandstone }, 0, ty + (t - 0.5) * 3.4, sz0)
		P({ Size = Vector3.new(w + 0.5, 0.3, (sd + 2) * k + 0.5), Color = C(225, 180, 70), Material = Enum.Material.Metal }, 0, ty + t * 3.4, sz0)
		if t % 3 == 1 and t < 11 then -- urushringa: little spires hugging the main tower
			for _, sx in { -1, 1 } do
				for m = 1, 3 do
					local mk = 1 - (m - 1) / 4
					P({ Size = Vector3.new(4.4 * mk, 2.4, 4.4 * mk), Color = m % 2 == 0 and CREAM or PINK2, Material = Enum.Material.Sandstone }, sx * (w / 2 + 1.5), ty + (t - 0.5) * 3.4 + (m - 1) * 2.2 - 2, sz0)
				end
			end
		end
	end
	local topY = ty + tiers * 3.4
	P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 7, 7), Color = CREAM, Material = Enum.Material.Marble }, 0, topY + 0.7, sz0).CFrame = base * CFrame.new(0, topY + 0.7, sz0) * CFrame.Angles(0, 0, math.rad(90))
	P({ Shape = Enum.PartType.Ball, Size = Vector3.new(2.4, 3.2, 2.4), Color = C(235, 190, 60), Material = Enum.Material.Metal }, 0, topY + 3, sz0)
	P({ Size = Vector3.new(0.3, 9, 0.3), Color = C(225, 180, 70), Material = Enum.Material.Metal }, 0, topY + 7, sz0)
	P({ Name = "Dhwaja", Size = Vector3.new(0.1, 2.6, 5.5), Color = SAFFRON, Material = Enum.Material.Fabric, CanCollide = false }, 0, topY + 10, sz0 - 3)
	-- four corner shikharas on pedestals
	for _, cx in { -17, 17 } do
		for _, cz in { -34, 34 } do
			P({ Size = Vector3.new(7, 12, 7), Color = PINK, Material = Enum.Material.Sandstone }, cx, fy + 6, cz)
			for t = 1, 7 do
				local k = 1 - (t - 1) / 8
				P({ Size = Vector3.new(7 * k, 2.2, 7 * k), Color = t % 2 == 0 and CREAM or PINK2, Material = Enum.Material.Sandstone }, cx, fy + 12 + (t - 0.5) * 2.2, cz)
			end
			P({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 2, 1.6), Color = C(235, 190, 60), Material = Enum.Material.Metal }, cx, fy + 12 + 7 * 2.2 + 1, cz)
		end
	end
	-- marigold torana over the main entrance and bells
	for k = -3, 3 do
		P({ Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), Color = k % 2 == 0 and C(240, 150, 30) or C(250, 200, 40), Material = Enum.Material.Fabric, CanCollide = false }, k * 1.1, fy + 10.5 - math.abs(k) * 0.2, -35)
	end
	P({ Name = "Bell", Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), Color = C(210, 160, 50), Material = Enum.Material.Metal, CanCollide = false }, 0, fy + 8, -35.5)
	-- parkota: low sandstone boundary wall with a front gate
	for _, e in { { 0, 56, 70, 1 }, { -35, 0, 1, 112 }, { 35, 0, 1, 112 } } do
		P({ Name = "Parkota", Size = Vector3.new(e[3], 3.2, e[4]), Color = PINK2, Material = Enum.Material.Sandstone }, e[1], 1.6, e[2])
	end
	for _, sx in { -1, 1 } do
		P({ Name = "Parkota", Size = Vector3.new(29, 3.2, 1), Color = PINK2, Material = Enum.Material.Sandstone }, sx * 20.5, 1.6, -56)
		P({ Size = Vector3.new(2.2, 8, 2.2), Color = PINK, Material = Enum.Material.Sandstone }, sx * 6.5, 4, -56)
	end
	P({ Size = Vector3.new(15, 1.2, 2.2), Color = PINK, Material = Enum.Material.Sandstone }, 0, 8.4, -56)
	-- the name board sits clear in front of and above the gate beam, on two posts, so no pillar or wall hides part of the text
	for _, sx in { -1, 1 } do
		P({ Name = "SignPost", Size = Vector3.new(0.4, 3.2, 0.4), Color = C(70, 34, 22), Material = Enum.Material.Wood }, sx * 5, 10.2, -57.5)
	end
	local sign = P({ Size = Vector3.new(12, 2.2, 0.3), Color = C(70, 34, 22), Material = Enum.Material.Wood }, 0, 12, -57.8)
	Util.billboard(sign, "MAHA MANDIR", { y = 1.8, w = 360, h = 60, color = C(255, 225, 150), maxDist = 220 })
	-- the akhada: a traditional wrestling ground beside the temple grounds
	local ax = 66
	local ringPos = (base * CFrame.new(ax, 0.45, 0)).Position
	local ring = Util.part({ Name = "AkhadaRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 30, 30), Color = C(204, 164, 112), Material = Enum.Material.Sand, CFrame = base * CFrame.new(ax, 0.4, 0) * CFrame.Angles(0, 0, math.rad(90)) }, model)
	CollectionService:AddTag(ring, "ArenaRing")
	for a = 0, 23 do
		local ang = a / 24 * math.pi * 2
		P({ Name = "AkhadaEdge", Size = Vector3.new(4, 1.2, 1.2), Color = PINK2, Material = Enum.Material.Sandstone }, ax + math.cos(ang) * 15.4, 0.6, math.sin(ang) * 15.4).CFrame = base * CFrame.new(ax + math.cos(ang) * 15.4, 0.6, math.sin(ang) * 15.4) * CFrame.Angles(0, -ang + math.pi / 2, 0)
	end
	for tier = 1, 2 do -- spectator steps all round except the temple-side entrance
		for a = 0, 23 do
			local ang = a / 24 * math.pi * 2
			if math.abs(math.cos(ang) + 1) > 0.35 then
				local r = 17.2 + tier * 2.6
				P({ Name = "Seat", Size = Vector3.new(4.6, 1.2 * tier + 0.4, 2.6), Color = CREAM, Material = Enum.Material.Marble }, ax + math.cos(ang) * r, 0.6 * tier + 0.2, math.sin(ang) * r).CFrame = base * CFrame.new(ax + math.cos(ang) * r, 0.6 * tier + 0.2, math.sin(ang) * r) * CFrame.Angles(0, -ang + math.pi / 2, 0)
			end
		end
	end
	for _, sz in { -11, 11 } do -- mallakhamb poles and weight racks
		P({ Name = "Mallakhamb", Shape = Enum.PartType.Cylinder, Size = Vector3.new(9, 0.9, 0.9), Color = C(150, 100, 56), Material = Enum.Material.Wood }, ax + 22, 4.5, sz).CFrame = base * CFrame.new(ax + 22, 4.5, sz) * CFrame.Angles(0, 0, math.rad(90))
	end
	P({ Size = Vector3.new(0.5, 3.4, 6), Color = C(90, 62, 40), Material = Enum.Material.Wood }, ax - 21, 1.7, 14)
	for k = 0, 3 do
		P({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), Color = C(70, 66, 62), Material = Enum.Material.Metal }, ax - 20.4, 3.7, 12 + k * 1.4)
	end
	P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.2, 2, 2), Color = C(170, 96, 60), Material = Enum.Material.Concrete }, ax - 20, 1.1, -13).CFrame = base * CFrame.new(ax - 20, 1.1, -13) * CFrame.Angles(0, 0, math.rad(90))
	local entry = Util.part({ Name = "AkhadaEntry", Size = Vector3.new(6, 0.5, 6), Color = C(235, 130, 40), Material = Enum.Material.Fabric, CFrame = base * CFrame.new(ax - 24, 0.3, 0) }, model)
	CollectionService:AddTag(entry, "ArenaEntry")
	local exit = Util.part({ Name = "AkhadaExit", Size = Vector3.new(4, 0.4, 4), Transparency = 1, CanCollide = false, CFrame = base * CFrame.new(ax - 28, 0.3, -9) }, model)
	CollectionService:AddTag(exit, "ArenaExit")
	local asign = P({ Size = Vector3.new(8, 1.4, 0.3), Color = C(70, 34, 22), Material = Enum.Material.Wood }, ax - 27, 5, 0)
	Util.billboard(asign, "AKHADA", { y = 1.6, w = 200, h = 34, color = C(255, 225, 150), maxDist = 140 })
	P({ Size = Vector3.new(0.5, 5, 0.5), Color = C(90, 62, 40), Material = Enum.Material.Wood }, ax - 27, 2.5, -4)
	P({ Size = Vector3.new(0.5, 5, 0.5), Color = C(90, 62, 40), Material = Enum.Material.Wood }, ax - 27, 2.5, 4)
	-- register: footprint covers the temple grounds and the akhada
	local cx, cz = (base * CFrame.new(33, 0, 0)).Position.X, (base * CFrame.new(33, 0, 0)).Position.Z
	Neighborhood.addRect(cx, cz, 160, 160)
	table.insert(Landmarks.temples, { pos = Vector3.new(x, 0, z), size = "large", model = model })
	model:SetAttribute("TempleSize", "large")
	model:SetAttribute("AkhadaPos", ringPos)
	model.WorldPivot = CFrame.new(x, 0, z)
end

-- ===== Spin Bazaar: all spin dealers together in one market square =====
local SPIN_STALLS = {
	{ kind = "arms", label = "ARMS", col = C(190, 60, 50), dx = -17, dz = -14 },
	{ kind = "guru", label = "GURU JI", col = C(235, 150, 40), dx = 0, dz = -14 },
	{ kind = "weapons", label = "WEAPONS", col = C(70, 90, 150), dx = 17, dz = -14 },
	{ kind = "fashion", label = "FASHION", col = C(200, 70, 140), dx = -17, dz = 12 },
	{ kind = "ability", label = "POWERS", col = C(110, 70, 170), dx = 0, dz = 12 },
	{ kind = "market", label = "TRADE", col = C(50, 140, 100), dx = 17, dz = 12 },
}
local function spinBazaar(parent, rng, x, z)
	local model = Instance.new("Model")
	model.Name = "SpinBazaar"
	model.Parent = parent
	local function P(props, ox, oy, oz)
		props.CFrame = CFrame.new(x + ox, oy, z + oz)
		return Util.part(props, model)
	end
	P({ Name = "BazaarFloor", Size = Vector3.new(56, 0.37, 54), Color = C(168, 124, 92), Material = Enum.Material.Cobblestone }, 0, 0.185, 0)
	for _, st in SPIN_STALLS do
		-- the dealer stands at the SpinSpot; counter behind (-z), awning above, banner on top
		P({ Name = "Counter", Size = Vector3.new(8, 3, 2.4), Color = C(120, 84, 56), Material = Enum.Material.WoodPlanks }, st.dx, 1.6, st.dz - 2.4)
		for _, sx in { -3.8, 3.8 } do
			P({ Size = Vector3.new(0.4, 8, 0.4), Color = C(80, 60, 44), Material = Enum.Material.Wood }, st.dx + sx, 4, st.dz - 2.4)
		end
		P({ Name = "Awning", Size = Vector3.new(9.4, 0.3, 6), Color = st.col, Material = Enum.Material.Fabric }, st.dx, 8.2, st.dz - 1)
		local banner = P({ Name = "Banner", Size = Vector3.new(7.5, 1.8, 0.2), Color = C(30, 24, 22), Material = Enum.Material.SmoothPlastic }, st.dx, 9.6, st.dz - 4)
		Util.billboard(banner, st.label, { y = 0, w = 200, h = 44, color = C(255, 225, 150), maxDist = 110 })
		local spot = P({ Name = "SpinSpot_" .. st.kind, Size = Vector3.new(2, 1, 2), Transparency = 1, CanCollide = false, CanQuery = false }, st.dx, 0.5, st.dz)
		spot:SetAttribute("SpinKind", st.kind)
		CollectionService:AddTag(spot, "SpinSpot")
	end
	-- entrance gate facing the plaza, string lights, a central lantern pole
	local gx, gz = x, z + (z > 0 and -1 or 1) * 0
	local toPlaza = Vector3.new(-x, 0, -z).Unit
	local gate = Vector3.new(x, 0, z) + toPlaza * 28
	for _, sd in { -6, 6 } do
		Util.part({ Size = Vector3.new(1, 9, 1), Color = C(150, 60, 50), Material = Enum.Material.Wood, CFrame = CFrame.new(gate + Vector3.new(sd * -toPlaza.Z, 4.5, sd * toPlaza.X)) }, model)
	end
	local bar = Util.part({ Size = Vector3.new(14, 2.2, 0.6), Color = C(230, 160, 40), Material = Enum.Material.Wood, CFrame = CFrame.lookAt(gate + Vector3.new(0, 9.4, 0), gate + Vector3.new(0, 9.4, 0) + toPlaza) }, model)
	Util.billboard(bar, "SPIN BAZAAR", { y = 0, w = 320, h = 60, color = C(40, 20, 10), maxDist = 200 })
	for k = -2, 2 do
		local bulb = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7), Color = C(255, 220, 130), Material = Enum.Material.Neon, CanCollide = false }, k * 11, 11, -1)
	end
	P({ Size = Vector3.new(0.5, 11, 0.5), Color = C(60, 56, 52), Material = Enum.Material.Metal }, 0, 5.5, -1)
	P({ Size = Vector3.new(56, 0.08, 0.08), Color = C(30, 30, 30), CanCollide = false }, 0, 11, -1)
	Neighborhood.addRect(x, z, 62, 62)
	Landmarks.spinBazaar = { pos = Vector3.new(x, 0, z) }
end

-- ===== dirt main roads from the plaza to the important places, with a plank bridge where one crosses the river =====
local function mainPaths(parent, rng, dests)
	local folder = Instance.new("Folder")
	folder.Name = "MainPaths"
	folder.Parent = parent
	local function strip(a, b)
		local mid = (a + b) / 2
		Util.part({ Name = "DirtPath", Size = Vector3.new(8, 0.16, (b - a).Magnitude + 0.6), Color = C(178, 150, 112), Material = Enum.Material.Sand, CFrame = CFrame.lookAt(Vector3.new(mid.X, 0.08, mid.Z), Vector3.new(b.X, 0.08, b.Z)) }, folder)
	end
	local function bridge(a, b)
		local mid = (a + b) / 2
		local len = (b - a).Magnitude
		local cf = CFrame.lookAt(Vector3.new(mid.X, 0.15, mid.Z), Vector3.new(b.X, 0.15, b.Z))
		Util.part({ Name = "PlankBridge", Size = Vector3.new(9, 0.6, len), Color = C(130, 96, 62), Material = Enum.Material.WoodPlanks, CFrame = cf }, folder)
		for _, sx in { -4.4, 4.4 } do
			Util.part({ Name = "BridgeRail", Size = Vector3.new(0.3, 1.2, len), Color = C(90, 66, 44), Material = Enum.Material.Wood, CFrame = cf * CFrame.new(sx, 1, 0) }, folder)
		end
		for k = 0, math.floor(len / 10) do
			for _, sx in { -4, 4 } do
				Util.part({ Name = "BridgePost", Size = Vector3.new(0.8, 9, 0.8), Color = C(80, 60, 44), Material = Enum.Material.Wood, CFrame = cf * CFrame.new(sx, -3.6, -len / 2 + k * 10 + 1) }, folder)
			end
		end
	end
	for _, to in dests do
		local from = Vector3.new(to.X, 0, to.Z).Unit * 64
		local dir = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
		local len = dir.Magnitude - 28
		if len > 20 then
			dir = dir.Unit
			local step, bs, be = 14, nil, nil
			for i = 0, math.floor(len / step) do
				local a = from + dir * (i * step)
				local b = from + dir * math.min((i + 1) * step, len)
				local mid = (a + b) / 2
				if Extras.riverDist(mid.X, mid.Z) < 24 then
					bs = bs or a
					be = b
				else
					if bs then
						bridge(bs, be)
						Neighborhood.addRect((bs.X + be.X) / 2, (bs.Z + be.Z) / 2, 14, 14)
						bs, be = nil, nil
					end
					if not Neighborhood.inRect(mid.X, mid.Z) and not Neighborhood.inRect(a.X, a.Z) then
						strip(a, b)
						Neighborhood.addRect(mid.X, mid.Z, 13, 13)
					end
				end
			end
		end
	end
end

function Landmarks.init(map)
	local rng = Random.new(909)
	local folder = Instance.new("Folder")
	folder.Name = "Landmarks"
	folder.Parent = map.world

	local function guarded(fn, ...)
		local ok, err = pcall(fn, ...)
		if not ok then
			warn("[Landmarks] " .. tostring(err))
		end
	end

	-- (the spawn haveli was removed: the plaza centre is open ground now)
	guarded(factory, folder, rng)
	guarded(factory, folder, rng, 12, #Extras.riverPath() - 52, "ShettyDyeingMills")

	-- 1 grand temple, 3 small shrines
	local x, z = findSpot(rng, 62, 90, 230, 400)
	if x then
		guarded(grandMandir, folder, rng, x, z)
	else
		x, z = findSpot(rng, 24, 90, 220)
		if x then
			guarded(temple, folder, rng, x, z, true)
		end
	end
	local bx, bz = findSpot(rng, 36, 75, 170, 400)
	if bx then
		guarded(spinBazaar, folder, rng, bx, bz)
	end
	for _ = 1, 3 do
		local sx, sz = findSpot(rng, 10, 75, 230)
		if sx then
			guarded(temple, folder, rng, sx, sz, false)
		end
	end

	-- statues ring the plaza (inside the 60-stud plaza so they never fight the shacks)
	local order = {}
	for i = 1, #NAMES do
		order[i] = i
	end
	for i, ni in order do
		local ang = (i / #NAMES) * math.pi * 2 + 0.4
		local sx, sz = math.cos(ang) * 46, math.sin(ang) * 46
		guarded(statue, folder, rng, sx, sz, NAMES[ni], 1 + (i == 1 and 0.4 or 0))
	end
	-- a couple more at crossroads
	for _ = 1, 3 do
		local sx, sz = findSpot(rng, 4, 70, 200)
		if sx then
			guarded(statue, folder, rng, sx, sz, NAMES[rng:NextInteger(1, #NAMES)], 1)
		end
	end

	-- main dirt roads from the plaza to the important places
	local dests = {}
	local cc = Districts.callCenter
	if cc then
		table.insert(dests, Vector3.new((cc.x1 + cc.x2) / 2, 0, cc.z2 - 10))
	end
	if Landmarks.spinBazaar then
		table.insert(dests, Landmarks.spinBazaar.pos)
	end
	for _, t in Landmarks.temples do
		if t.size == "large" then
			table.insert(dests, t.pos)
		end
	end
	if Districts.maze then
		table.insert(dests, Vector3.new((Districts.maze.x1 + Districts.maze.x2) / 2, 0, Districts.maze.z1 + 10))
	end
	for _, f in Landmarks.factories or {} do
		table.insert(dests, f.pos)
	end
	local gz = Landmarks.gullyZone or (pcall(function() return require(script.Parent.Gully).zone end) and require(script.Parent.Gully).zone)
	if gz and gz.x1 then
		table.insert(dests, Vector3.new((gz.x1 + gz.x2) / 2, 0, (gz.z1 + gz.z2) / 2))
	end
	table.insert(dests, Vector3.new(55, 0, -175)) -- kabadi scrapyard
	table.insert(dests, Vector3.new(175, 0, 150)) -- the run-down tower
	for _, t in Landmarks.temples do
		if t.size ~= "large" and t.pos then
			table.insert(dests, t.pos)
		end
	end
	guarded(mainPaths, folder, rng, dests)

	-- extra call-centre towers
	for _ = 1, 4 do
		local tx, tz = findSpot(rng, 12, 100, 240)
		if tx then
			guarded(callTower, folder, rng, tx, tz)
		end
	end
end

return Landmarks
