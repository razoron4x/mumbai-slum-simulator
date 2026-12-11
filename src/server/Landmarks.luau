-- Landmarks placed before the neighbourhood so the rest of the district leaves room for them:
-- temples (1 large, 3 small shrines; respectful: no figures, just architecture, lamps and bells),
-- statues of FICTIONAL politicians (garlanded, pigeons) in the plaza, and a few extra call-centre towers.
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
	local sign = P({ Size = Vector3.new(8, 1.6, 0.3), Color = C(60, 30, 20), Material = Enum.Material.Wood }, 0, floorY + hallH + 0.8, -hallD / 2 - 0.2)
	Util.billboard(sign, large and "🛕 MAHA MANDIR" or "🛕 Mandir", { y = 2.2, w = 200, h = 36, color = C(255, 225, 150), maxDist = large and 160 or 70 })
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
	Util.billboard(sign, "CHAI CHOWK HAVELI  (est. 1951, roof pending)", { y = 0, w = 420, h = 54, color = C(255, 226, 160), maxDist = 140 })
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
local function factory(parent, rng)
	local pts = Extras.riverPath()
	local W = Extras.RIVER_W
	-- find open ground on a riverbank 40-60 studs from the water, north reach
	local fx, fz, nx, nz
	for _ = 1, 200 do
		local i = rng:NextInteger(#pts - 50, #pts - 8)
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
	model.Name = "RajuChemicalWorks"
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
	Util.billboard(sign, "RAJU CHEMICAL WORKS ✅ Totally Compliant", { y = 0, w = 380, h = 50, color = C(255, 230, 120), maxDist = 190 })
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
		Landmarks.factory = { pos = Vector3.new(fx, 0, fz) }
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

	guarded(haveli, folder, rng)
	guarded(factory, folder, rng)

	-- 1 grand temple, 3 small shrines
	local x, z = findSpot(rng, 24, 90, 220)
	if x then
		guarded(temple, folder, rng, x, z, true)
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

	-- extra call-centre towers
	for _ = 1, 4 do
		local tx, tz = findSpot(rng, 12, 100, 240)
		if tx then
			guarded(callTower, folder, rng, tx, tz)
		end
	end
end

return Landmarks
