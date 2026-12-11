-- Varied DIY slum homes with furnished interiors and residents: pallet huts, corrugated-tin houses,
-- stilt houses with stairs, tall lashed-plank towers with bamboo scaffolding, shipping-container homes and
-- homeless tents. Each is walkable inside; residents are cooking, watching TV, sleeping or sitting, and
-- complain when you walk in on them. Neighborhood hands us its footprint reserver via Shacks.addRect.
local Players = game:GetService("Players")
local Util = require(script.Parent.Util)

local CollectionService = game:GetService("CollectionService")
local Shacks = {}
local cornerCounts = { CornerBeggar = 0, CornerThug = 0, CornerCop = 0 }
Shacks.addRect = function() end
local C = Color3.fromRGB

local PLANKS = { C(100, 76, 52), C(84, 64, 44), C(118, 92, 62), C(70, 60, 50), C(92, 80, 66), C(130, 100, 70) }
local TINS = { C(150, 80, 50), C(110, 120, 130), C(70, 110, 150), C(90, 130, 100), C(170, 150, 120), C(120, 70, 50), C(160, 60, 55) }
local TARPS = { C(40, 80, 150), C(160, 90, 40), C(40, 100, 70), C(140, 50, 55), C(30, 30, 34), C(200, 200, 205) }
local BRANCH = { C(86, 62, 42), C(70, 52, 36), C(104, 78, 52) }
local CONTAINERS = { C(150, 50, 40), C(40, 90, 120), C(70, 110, 70), C(190, 150, 50) }

local PAINTS = { C(230, 90, 120), C(70, 170, 200), C(240, 190, 60), C(110, 190, 110), C(235, 130, 50), C(150, 100, 200), C(60, 120, 200), C(240, 240, 230), C(210, 60, 60), C(60, 190, 160) }
local PLASTERS = { C(205, 190, 155), C(190, 160, 130), C(165, 190, 180), C(215, 170, 150), C(165, 165, 158), C(225, 205, 120) }
local curLedges = {} -- balcony / rooftop standing spots (local space) collected while a building is built
local ledgeQ = {} -- world-space spots queued for upper-floor residents

local function pick(rng, t)
	return t[rng:NextInteger(1, #t)]
end

local residents = {} -- { model, pos, w, d, lastSay, lines }
local queue = {}

local COMPLAINTS = {
	"Man, our place is not looking so good...",
	"The roof is leaking again. Third time this week.",
	"Why does the river smell worse every day?",
	"The landlord wants more rent. For THIS?",
	"Somebody stole our wire. Again.",
	"I used to want a bigger house. Now I just want a dry one.",
}
local LEDGE_LINES = { "Fresh air up here. Sort of.", "I can see my cousin's roof from here!", "The view is great. The smell is not.", "Bring chai up if you're coming!", "Mind the ladder, it wobbles." }
local THROW_LINES = { "Watch out below!", "Heads up!", "Incoming!", "Sorry, sorry! Bag coming down!", "Nobody is under there, right?" }
local INTRUDER = {
	"HEY! What are you doing in my home?!",
	"Excuse me?! This is a private home!",
	"Out! Get out of my house!",
	"Do you have an appointment? NO. Out.",
	"I am eating! Why are you in my kitchen?!",
}

-- ===== wall builders =====
local function styleParts(rng, style, len, h, color)
	-- returns list of { size, color, material, lx, ly, tilt }
	local out = {}
	if style == "plank" then
		local n = math.max(3, math.floor(len / 1.2))
		local bw = len / n
		for i = 1, n do
			local ph = h * rng:NextNumber(0.8, 1)
			table.insert(out, { size = Vector3.new(bw + 0.05, ph, 0.3), color = pick(rng, PLANKS), mat = Enum.Material.WoodPlanks, variant = "RottenWood", lx = -len / 2 + (i - 0.5) * bw, ly = ph / 2, tilt = rng:NextNumber(-0.04, 0.04) })
		end
	elseif style == "tin" then
		local n = math.max(2, math.floor(len / 2.2))
		local bw = len / n
		for i = 1, n do
			local ph = h * rng:NextNumber(0.85, 1.02)
			table.insert(out, { size = Vector3.new(bw + 0.05, ph, 0.25), color = rng:NextNumber() < 0.5 and color or pick(rng, TINS), mat = Enum.Material.CorrodedMetal, variant = "RustMetal", lx = -len / 2 + (i - 0.5) * bw, ly = ph / 2, tilt = rng:NextNumber(-0.03, 0.03) })
		end
	elseif style == "pallet" then
		local rows = math.max(3, math.floor(h / 0.9))
		for r = 1, rows do
			table.insert(out, { size = Vector3.new(len, 0.55, 0.3), color = pick(rng, PLANKS), mat = Enum.Material.WoodPlanks, variant = "RottenWood", lx = 0, ly = (r - 0.5) * (h / rows), tilt = rng:NextNumber(-0.01, 0.01) })
		end
		for k = 0, math.floor(len / 2.4) do
			table.insert(out, { size = Vector3.new(0.4, h, 0.45), color = pick(rng, BRANCH), mat = Enum.Material.Wood, lx = -len / 2 + k * 2.4, ly = h / 2, tilt = 0 })
		end
	elseif style == "brick" or style == "plaster" then
		table.insert(out, { size = Vector3.new(len, h, 0.5), color = color, mat = style == "brick" and Enum.Material.Brick or Enum.Material.Concrete, lx = 0, ly = h / 2, tilt = 0 })
	else -- container
		table.insert(out, { size = Vector3.new(len, h, 0.3), color = color, mat = Enum.Material.CorrodedMetal, variant = "RustMetal", lx = 0, ly = h / 2, tilt = 0 })
		for k = 0, math.floor(len / 1.8) do
			table.insert(out, { size = Vector3.new(0.15, h, 0.4), color = color, mat = Enum.Material.Metal, lx = -len / 2 + k * 1.8, ly = h / 2, tilt = 0 })
		end
	end
	return out
end

-- builds a rectangular room in local space; door gap centred at doorX on the front (-z) wall
local function room(P, rng, w, d, h, style, tint, doorX, doorW)
	local function wall(len, center, rotY, gap)
		if gap then
			local left = (gap - doorW / 2) + len / 2
			local right = len / 2 - (gap + doorW / 2)
			local function seg(a, b) -- a,b in wall-local x
				if b - a > 0.3 then
					for _, sp in styleParts(rng, style, b - a, h, tint) do
						P({ Size = sp.size, Color = sp.color, Material = sp.mat, variant = sp.variant }, CFrame.new(center) * CFrame.Angles(0, rotY, 0) * CFrame.new((a + b) / 2 + sp.lx, sp.ly, 0) * CFrame.Angles(0, 0, sp.tilt))
					end
				end
			end
			seg(-len / 2, gap - doorW / 2)
			seg(gap + doorW / 2, len / 2)
			-- lintel over the door
			P({ Size = Vector3.new(doorW + 0.6, 0.5, 0.4), Color = pick(rng, PLANKS), Material = Enum.Material.Wood }, CFrame.new(center) * CFrame.Angles(0, rotY, 0) * CFrame.new(gap, math.min(h - 0.4, 6.6), 0))
		else
			for _, sp in styleParts(rng, style, len, h, tint) do
				P({ Size = sp.size, Color = sp.color, Material = sp.mat, variant = sp.variant }, CFrame.new(center) * CFrame.Angles(0, rotY, 0) * CFrame.new(sp.lx, sp.ly, 0) * CFrame.Angles(0, 0, sp.tilt))
			end
		end
	end
	wall(w, Vector3.new(0, 0, d / 2), 0, nil)
	wall(d, Vector3.new(-w / 2, 0, 0), math.rad(90), nil)
	wall(d, Vector3.new(w / 2, 0, 0), math.rad(90), nil)
	wall(w, Vector3.new(0, 0, -d / 2), 0, doorX)
	-- a window opening shown as a dark patch + shutter
	if rng:NextNumber() < 0.7 then
		P({ Size = Vector3.new(1.8, 1.6, 0.1), Color = C(30, 28, 26), Material = Enum.Material.SmoothPlastic, CanCollide = false }, CFrame.new(-w / 2 - 0.2, h * 0.6, rng:NextNumber(-d / 4, d / 4)) * CFrame.Angles(0, math.rad(90), 0))
	end
end

local function roof(P, rng, w, d, y, kind)
	local mat = kind == "tarp" and Enum.Material.Fabric or Enum.Material.CorrodedMetal
	local col = kind == "tarp" and pick(rng, TARPS) or pick(rng, TINS)
	local slope = rng:NextNumber(0.05, 0.16) * (rng:NextNumber() < 0.5 and -1 or 1)
	P({ Name = "Roof", Size = Vector3.new(w + 1.4, 0.3, d + 1.4), Color = col, Material = mat, variant = kind ~= "tarp" and "RustMetal" or nil }, CFrame.new(0, y + 0.3, 0) * CFrame.Angles(slope, 0, rng:NextNumber(-0.05, 0.05)))
	if rng:NextNumber() < 0.6 then
		P({ Size = Vector3.new(w * 0.6, 0.15, d * 0.6), Color = pick(rng, TARPS), Material = Enum.Material.Fabric, CanCollide = false }, CFrame.new(rng:NextNumber(-1, 1), y + 0.6, rng:NextNumber(-1, 1)) * CFrame.Angles(rng:NextNumber(-0.1, 0.1), rng:NextNumber(0, 3), 0))
	end
	for _ = 1, rng:NextInteger(0, 3) do -- tyres and bricks weighing the roof down
		if rng:NextNumber() < 0.6 then
			P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 2.6, 2.6), Color = C(26, 26, 28), Material = Enum.Material.Rubber, CanCollide = false }, CFrame.new(rng:NextNumber(-w / 2, w / 2), y + 1, rng:NextNumber(-d / 2, d / 2)) * CFrame.Angles(0, 0, math.rad(90)))
		else
			P({ Size = Vector3.new(1.6, 0.8, 1), Color = C(130, 70, 55), Material = Enum.Material.Brick, CanCollide = false }, CFrame.new(rng:NextNumber(-w / 2, w / 2), y + 0.8, rng:NextNumber(-d / 2, d / 2)))
		end
	end
end

-- ===== furnishing =====
local function furnish(P, rng, w, d, floorY, activity)
	local spots = {}
	local pos = {} -- named places inside
	-- bed (charpai) along the back wall
	local bedX = rng:NextNumber(-w / 4, w / 4)
	local function bed()
		P({ Name = "Charpai", Size = Vector3.new(2.6, 0.3, 5), Color = C(150, 110, 70), Material = Enum.Material.Wood }, CFrame.new(bedX, floorY + 1.4, d / 2 - 3.2))
		for _, lx in { -1.1, 1.1 } do
			for _, lz in { -2.2, 2.2 } do
				P({ Size = Vector3.new(0.3, 1.2, 0.3), Color = C(110, 80, 50), Material = Enum.Material.Wood }, CFrame.new(bedX + lx, floorY + 0.7, d / 2 - 3.2 + lz))
			end
		end
		P({ Size = Vector3.new(2.2, 0.35, 4.6), Color = pick(rng, TARPS), Material = Enum.Material.Fabric, CanCollide = false }, CFrame.new(bedX, floorY + 1.7, d / 2 - 3.2)) -- blanket
		pos.bed = Vector3.new(bedX, floorY + 2.1, d / 2 - 3.2)
	end
	local function stove()
		local sx = (w / 2 - 1.8) * (rng:NextNumber() < 0.5 and 1 or -1)
		P({ Size = Vector3.new(2.2, 1.6, 1.6), Color = C(80, 74, 68), Material = Enum.Material.Concrete }, CFrame.new(sx, floorY + 0.8, d / 2 - 1.4))
		P({ Name = "Pot", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.1, 1.4, 1.4), Color = C(170, 170, 180), Material = Enum.Material.Metal, CanCollide = false }, CFrame.new(sx, floorY + 2.1, d / 2 - 1.4) * CFrame.Angles(0, 0, math.rad(90)))
		local ember = P({ Size = Vector3.new(1.4, 0.2, 1.1), Color = C(255, 120, 30), Material = Enum.Material.Neon, CanCollide = false }, CFrame.new(sx, floorY + 1.65, d / 2 - 1.4))
		Util.smoke(ember, 1.2, 0.25, C(150, 146, 140))
		local l = Instance.new("PointLight")
		l.Color = C(255, 150, 60)
		l.Range = 10
		l.Brightness = 0.9
		l.Parent = ember
		pos.stove = Vector3.new(sx, floorY, d / 2 - 3)
		pos.stoveFace = Vector3.new(sx, floorY, d / 2 - 1.4)
	end
	local function tv()
		local tx = (w / 2 - 1.5) * (rng:NextNumber() < 0.5 and 1 or -1)
		P({ Size = Vector3.new(2.2, 0.9, 1.6), Color = C(110, 80, 50), Material = Enum.Material.Wood }, CFrame.new(tx, floorY + 0.45, 0.6))
		local scr = P({ Name = "TV", Size = Vector3.new(1.8, 1.3, 0.3), Color = C(90, 170, 255), Material = Enum.Material.Neon, CanCollide = false }, CFrame.new(tx, floorY + 1.55, 0.6))
		local l = Instance.new("PointLight")
		l.Color = C(150, 190, 255)
		l.Range = 9
		l.Brightness = 0.7
		l.Parent = scr
		pos.tv = Vector3.new(tx, floorY, 0.6)
		pos.tvSeat = Vector3.new(tx, floorY, -1.8)
	end
	local function extras()
		for _ = 1, 2 do
			P({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.3, 1.2), Color = C(150, 90, 60), Material = Enum.Material.Concrete, CanCollide = false }, CFrame.new(rng:NextNumber(-w / 2 + 1, w / 2 - 1), floorY + 0.65, d / 2 - 0.9)) -- water pots
		end
		P({ Size = Vector3.new(1.6, 2.2, 0.5), Color = C(100, 76, 52), Material = Enum.Material.Wood }, CFrame.new(-w / 2 + 1, floorY + 1.1, -d / 4)) -- shelf
		P({ Size = Vector3.new(0.9, 1.2, 0.1), Color = C(220, 190, 90), Material = Enum.Material.Neon, CanCollide = false }, CFrame.new(rng:NextNumber(-w / 4, w / 4), floorY + 4, d / 2 - 0.5)) -- a framed calendar picture
		P({ Size = Vector3.new(w * 0.45, 0.08, 0.08), Color = C(220, 220, 215), Material = Enum.Material.Fabric, CanCollide = false }, CFrame.new(0, floorY + 4.8, -d / 4)) -- washing line inside
		P({ Size = Vector3.new(0.1, 1.6, 1), Color = pick(rng, TARPS), Material = Enum.Material.Fabric, CanCollide = false }, CFrame.new(rng:NextNumber(-w / 5, w / 5), floorY + 3.9, -d / 4))
		P({ Size = Vector3.new(2.6, 0.1, 2.6), Color = C(150, 60, 55), Material = Enum.Material.Fabric, CanCollide = false }, CFrame.new(0, floorY + 0.1, -0.5)) -- mat
	end
	bed()
	if activity == "cook" then
		stove()
	elseif activity == "tv" then
		tv()
	elseif rng:NextNumber() < 0.5 then
		stove()
	end
	if rng:NextNumber() < 0.5 and not pos.tv then
		tv()
	end
	extras()
	return pos
end

local function queueResident(world, kind, activity, role, pos)
	table.insert(queue, { cf = world, kind = kind, activity = activity, role = role, pos = pos })
end

-- ===== the builders =====
-- each returns the footprint it needs, builds in local space via P, and registers a resident
local KINDS = {}

KINDS.pallet = function(P, rng)
	local w, d, h = rng:NextNumber(7, 11), rng:NextNumber(6, 9.5), rng:NextNumber(5.8, 7.5)
	local doorX = rng:NextNumber(-w / 4, w / 4)
	P({ Size = Vector3.new(w, 0.4, d), Color = C(70, 60, 50), Material = Enum.Material.WoodPlanks, variant = "RottenWood" }, CFrame.new(0, 0.2, 0))
	room(P, rng, w, d, h, "pallet", nil, doorX, 3)
	roof(P, rng, w, d, h, "tarp")
	return w, d, h, 0.4
end
KINDS.tin = function(P, rng)
	local w, d, h = rng:NextNumber(6, 12), rng:NextNumber(6, 11), rng:NextNumber(6, 8.5)
	local doorX = rng:NextNumber(-w / 4, w / 4)
	P({ Size = Vector3.new(w, 0.4, d), Color = C(76, 70, 64), Material = Enum.Material.Concrete }, CFrame.new(0, 0.2, 0))
	room(P, rng, w, d, h, "tin", pick(rng, TINS), doorX, 3.2)
	roof(P, rng, w, d, h, "tin")
	if rng:NextNumber() < 0.45 then -- an upper tin loft
		local h2 = rng:NextNumber(4.5, 6)
		P({ Size = Vector3.new(w - 2, h2, d - 2), Color = pick(rng, TINS), Material = Enum.Material.CorrodedMetal, variant = "RustMetal" }, CFrame.new(rng:NextNumber(-1, 1), h + 0.6 + h2 / 2, 0))
		roof(P, rng, w - 2, d - 2, h + 0.6 + h2, "tin")
		return w, d, h + h2, 0.4
	end
	return w, d, h, 0.4
end
KINDS.stilt = function(P, rng)
	local w, d, h = rng:NextNumber(7, 11), rng:NextNumber(7, 10), rng:NextNumber(5.5, 7)
	local lift = rng:NextNumber(3.2, 4.6)
	-- stilts and floor deck
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 0, 1 } do
			P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(lift, 0.6, 0.6), Color = pick(rng, BRANCH), Material = Enum.Material.Wood }, CFrame.new(sx * (w / 2 - 0.5), lift / 2, sz * (d / 2 - 0.5)) * CFrame.Angles(0, 0, math.rad(90)))
		end
	end
	P({ Size = Vector3.new(w + 0.6, 0.5, d + 0.6), Color = C(110, 84, 56), Material = Enum.Material.WoodPlanks, variant = "RottenWood" }, CFrame.new(0, lift, 0))
	local function lift_P(props, cf)
		return P(props, CFrame.new(0, lift + 0.25, 0) * cf)
	end
	local doorX = rng:NextNumber(-w / 4, w / 4)
	room(lift_P, rng, w, d, h, "plank", nil, doorX, 3)
	roof(lift_P, rng, w, d, h, "tin")
	-- stairs: a ramp down the front, lined with side rails
	local rise = lift + 0.25
	local run = rise / math.tan(math.rad(28))
	local ramp = P({ Name = "Stairs", Size = Vector3.new(3.4, 0.5, math.sqrt(run ^ 2 + rise ^ 2)), Color = C(120, 92, 60), Material = Enum.Material.WoodPlanks }, CFrame.new(doorX, rise / 2, -d / 2 - run / 2 - 0.3) * CFrame.Angles(math.rad(-28), 0, 0))
	for k = 1, 6 do -- cosmetic rungs
		P({ Size = Vector3.new(3.4, 0.12, 0.25), Color = C(80, 60, 40), Material = Enum.Material.Wood, CanCollide = false }, CFrame.new(doorX, rise * (1 - k / 7) + 0.4, -d / 2 - run * k / 7 - 0.3 + 0.1))
	end
	-- stuff stored underneath
	P({ Size = Vector3.new(2.4, 1.6, 2.4), Color = pick(rng, PLANKS), Material = Enum.Material.WoodPlanks }, CFrame.new(rng:NextNumber(-w / 3, w / 3), 0.8, rng:NextNumber(-d / 4, d / 4)))
	return w, d + run + 1, h + lift, lift + 0.25, -run / 2
end
KINDS.tall = function(P, rng)
	local w, d = rng:NextNumber(6.5, 8.5), rng:NextNumber(6, 8)
	local floors = rng:NextInteger(3, 4)
	local fh = rng:NextNumber(5.5, 6.5)
	local doorX = rng:NextNumber(-w / 4, w / 4)
	P({ Size = Vector3.new(w, 0.4, d), Color = C(70, 62, 54), Material = Enum.Material.WoodPlanks }, CFrame.new(0, 0.2, 0))
	room(P, rng, w, d, fh, "plank", nil, doorX, 3)
	-- solid, leaning upper storeys of mismatched planks
	local y = fh
	for f = 2, floors do
		local sw, sd = w + rng:NextNumber(-0.6, 1.4), d + rng:NextNumber(-0.4, 1.2)
		P({ Size = Vector3.new(sw, fh, sd), Color = pick(rng, PLANKS), Material = Enum.Material.WoodPlanks, variant = "RottenWood" }, CFrame.new(rng:NextNumber(-0.8, 0.8), y + fh / 2, rng:NextNumber(-0.5, 0.5)) * CFrame.Angles(0, 0, rng:NextNumber(-0.04, 0.04)))
		P({ Size = Vector3.new(2, 2, 0.15), Color = C(255, 200, 110), Material = Enum.Material.Neon, CanCollide = false }, CFrame.new(rng:NextNumber(-sw / 4, sw / 4), y + fh * 0.55, -sd / 2 - 0.1))
		P({ Size = Vector3.new(sw + 1.2, 0.3, 2), Color = pick(rng, PLANKS), Material = Enum.Material.WoodPlanks }, CFrame.new(0, y + 0.2, -sd / 2 - 1)) -- balcony
		table.insert(curLedges, Vector3.new(rng:NextNumber(-sw / 4, sw / 4), y + 0.35, -sd / 2 - 1))
		y += fh
	end
	roof(P, rng, w, d, y, "tin")
	-- bamboo scaffold poles lashed up one side
	for k = 0, 3 do
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(y + 2, 0.35, 0.35), Color = C(150, 140, 80), Material = Enum.Material.Wood, CanCollide = false }, CFrame.new(w / 2 + 0.8, (y + 2) / 2, -d / 2 + k * (d / 3)) * CFrame.Angles(0, 0, math.rad(90)))
	end
	for k = 1, floors do
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(d + 0.6, 0.3, 0.3), Color = C(150, 140, 80), Material = Enum.Material.Wood, CanCollide = false }, CFrame.new(w / 2 + 0.8, k * fh, 0) * CFrame.Angles(0, math.rad(90), 0))
	end
	return w, d, y, 0.4, nil, -w / 2 - 1.3
end
KINDS.container = function(P, rng)
	local w, d, h = rng:NextNumber(12, 14), rng:NextNumber(5.5, 6.5), 7
	local doorX = rng:NextNumber(-w / 4, w / 4)
	local col = pick(rng, CONTAINERS)
	P({ Size = Vector3.new(w, 0.4, d), Color = C(70, 66, 62), Material = Enum.Material.Metal }, CFrame.new(0, 0.2, 0))
	room(P, rng, w, d, h, "container", col, doorX, 3.4)
	P({ Name = "Roof", Size = Vector3.new(w + 0.4, 0.4, d + 0.4), Color = col, Material = Enum.Material.CorrodedMetal, variant = "RustMetal" }, CFrame.new(0, h + 0.2, 0))
	for k = 1, 2 do -- cut-out windows with scrap shutters
		P({ Size = Vector3.new(2, 1.6, 0.1), Color = C(30, 28, 26), Material = Enum.Material.SmoothPlastic, CanCollide = false }, CFrame.new(-w / 2 + k * w / 3, h * 0.6, -d / 2 - 0.25))
	end
	if rng:NextNumber() < 0.5 then -- second container on top
		local col2 = pick(rng, CONTAINERS)
		P({ Size = Vector3.new(w - 2, h - 0.5, d - 0.3), Color = col2, Material = Enum.Material.CorrodedMetal, variant = "RustMetal" }, CFrame.new(rng:NextNumber(-1, 1), h + 0.4 + (h - 0.5) / 2, 0))
		return w, d, h * 2, 0.4
	end
	return w, d, h, 0.4
end

KINDS.stack = function(P, rng)
	-- multi-storey cramped stack: every upper floor juts out over the alley, with posts, ladder and balconies
	local w, d = rng:NextNumber(7, 10), rng:NextNumber(7, 9.5)
	local floors = rng:NextInteger(3, 5)
	local fh = rng:NextNumber(5.4, 6.2)
	local doorX = rng:NextNumber(-w / 4, w / 4)
	P({ Size = Vector3.new(w, 0.4, d), Color = C(70, 62, 54), Material = Enum.Material.WoodPlanks }, CFrame.new(0, 0.2, 0))
	room(P, rng, w, d, fh, rng:NextNumber() < 0.5 and "plank" or "tin", pick(rng, TINS), doorX, 3)
	local y = fh
	local jutTotal = 0
	for f = 2, floors do
		local jut = rng:NextNumber(0.9, 2.2)
		jutTotal += jut
		local sw, sd = w + rng:NextNumber(0, 1.6), d + jut
		local col = rng:NextNumber() < 0.5 and pick(rng, PLANKS) or pick(rng, TINS)
		local mat = col == nil and Enum.Material.WoodPlanks or (rng:NextNumber() < 0.5 and Enum.Material.WoodPlanks or Enum.Material.CorrodedMetal)
		P({ Name = "Storey", Size = Vector3.new(sw, fh, sd), Color = col, Material = mat, variant = mat == Enum.Material.WoodPlanks and "RottenWood" or "RustMetal" }, CFrame.new(rng:NextNumber(-0.6, 0.6), y + fh / 2, -jut / 2) * CFrame.Angles(0, 0, rng:NextNumber(-0.035, 0.035)))
		-- balcony plank with a rope rail, window glow, hanging laundry
		P({ Size = Vector3.new(sw * 0.7, 0.3, 1.8), Color = pick(rng, PLANKS), Material = Enum.Material.WoodPlanks }, CFrame.new(rng:NextNumber(-1, 1), y + 0.15, -d / 2 - jut - 0.9))
		P({ Size = Vector3.new(sw * 0.7, 0.08, 0.08), Color = C(200, 190, 160), Material = Enum.Material.Fabric, CanCollide = false }, CFrame.new(0, y + 1.3, -d / 2 - jut - 1.7))
		P({ Size = Vector3.new(1.7, 2, 0.15), Color = rng:NextNumber() < 0.6 and C(255, 200, 110) or C(26, 28, 32), Material = Enum.Material.Neon, CanCollide = false }, CFrame.new(rng:NextNumber(-sw / 4, sw / 4), y + fh * 0.55, -d / 2 - jut - 0.05))
		if rng:NextNumber() < 0.6 then
			P({ Size = Vector3.new(1.3, 2.6, 0.1), Color = pick(rng, TARPS), Material = Enum.Material.Fabric, CanCollide = false }, CFrame.new(rng:NextNumber(-sw / 3, sw / 3), y + 2, -d / 2 - jut - 1.6))
		end
		table.insert(curLedges, Vector3.new(rng:NextNumber(-sw / 4, sw / 4), y + 0.3, -d / 2 - jut - 0.9))
		-- raking brace under the overhang
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.2, 0.35, 0.35), Color = pick(rng, BRANCH), Material = Enum.Material.Wood, CanCollide = false }, CFrame.new(sw / 3, y - 0.9, -d / 2 - jut / 2) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, 0, math.rad(-35)))
		y += fh
	end
	-- stilt posts holding up the leaning front
	for _, sx in { -1, 1 } do
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(fh + 0.4, 0.5, 0.5), Color = pick(rng, BRANCH), Material = Enum.Material.Wood }, CFrame.new(sx * (w / 2 - 0.4), (fh + 0.4) / 2, -d / 2 - 0.9) * CFrame.Angles(0, 0, math.rad(90)))
	end
	roof(P, rng, w, d + jutTotal, y, "tin")
	-- (a climbable ladder up the side wall is added by build())
	return w, d + jutTotal, y, 0.4, nil, w / 2 + 1.3
end

-- colourful painted-plywood tower: mismatched bright panels, blue-tarp lean-to, laundry, a roof deck to sit on
KINDS.ply = function(P, rng)
	local w, d = rng:NextNumber(5.8, 8), rng:NextNumber(6, 8)
	local floors = rng:NextInteger(2, 4)
	local fh = rng:NextNumber(5.2, 6)
	local doorX = rng:NextNumber(-w / 4, w / 4)
	local base = pick(rng, PAINTS)
	P({ Size = Vector3.new(w, 0.4, d), Color = C(76, 68, 60), Material = Enum.Material.WoodPlanks }, CFrame.new(0, 0.2, 0))
	room(P, rng, w, d, fh, "plank", nil, doorX, 3)
	P({ Size = Vector3.new(w + 0.1, 1.4, 0.2), Color = base, Material = Enum.Material.WoodPlanks, CanCollide = false }, CFrame.new(0, 3.4, -d / 2 - 0.25)) -- painted band on the ground floor
	local y, maxJut = fh, 0
	for f = 2, floors do
		local jut = rng:NextNumber(0.3, 1.7)
		maxJut = math.max(maxJut, jut)
		local sw, sd = w + rng:NextNumber(-0.4, 1), d + jut
		local col = rng:NextNumber() < 0.55 and pick(rng, PAINTS) or base
		P({ Name = "Storey", Size = Vector3.new(sw, fh, sd), Color = col, Material = Enum.Material.WoodPlanks, variant = "RottenWood" }, CFrame.new(rng:NextNumber(-0.5, 0.5), y + fh / 2, -jut / 2) * CFrame.Angles(0, 0, rng:NextNumber(-0.03, 0.03)))
		for _ = 1, rng:NextInteger(2, 4) do -- patched-in panels that do not match
			local pc = rng:NextNumber() < 0.3 and pick(rng, TARPS) or pick(rng, PAINTS)
			P({ Size = Vector3.new(rng:NextNumber(1.4, 3), rng:NextNumber(1.2, 2.6), 0.14), Color = pc, Material = Enum.Material.WoodPlanks, CanCollide = false }, CFrame.new(rng:NextNumber(-sw / 2 + 1, sw / 2 - 1), y + rng:NextNumber(1.2, fh - 1.2), -d / 2 - jut - 0.07))
		end
		P({ Size = Vector3.new(1.6, 1.9, 0.15), Color = rng:NextNumber() < 0.6 and C(255, 200, 110) or C(26, 28, 32), Material = Enum.Material.Neon, CanCollide = false }, CFrame.new(rng:NextNumber(-sw / 4, sw / 4), y + fh * 0.55, -d / 2 - jut - 0.1))
		P({ Size = Vector3.new(sw * 0.75, 0.3, 1.8), Color = pick(rng, PLANKS), Material = Enum.Material.WoodPlanks }, CFrame.new(rng:NextNumber(-0.8, 0.8), y + 0.15, -d / 2 - jut - 0.9))
		P({ Size = Vector3.new(sw * 0.75, 0.1, 0.1), Color = C(200, 190, 160), Material = Enum.Material.Fabric, CanCollide = false }, CFrame.new(0, y + 1.3, -d / 2 - jut - 1.7))
		if rng:NextNumber() < 0.7 then -- laundry
			P({ Size = Vector3.new(1.2, 2.2, 0.1), Color = pick(rng, PAINTS), Material = Enum.Material.Fabric, CanCollide = false }, CFrame.new(rng:NextNumber(-sw / 3, sw / 3), y + 2.1, -d / 2 - jut - 1.7))
		end
		table.insert(curLedges, Vector3.new(rng:NextNumber(-sw / 4, sw / 4), y + 0.3, -d / 2 - jut - 0.9))
		y += fh
	end
	-- flat roof deck with a blue tarp lean-to, a tank and an aerial
	P({ Name = "Roof", Size = Vector3.new(w + 0.8, 0.4, d + maxJut + 0.6), Color = C(98, 90, 80), Material = Enum.Material.Concrete }, CFrame.new(0, y + 0.2, -maxJut / 2))
	P({ Size = Vector3.new(w * 0.6, 0.12, d * 0.5), Color = pick(rng, TARPS), Material = Enum.Material.Fabric }, CFrame.new(rng:NextNumber(-1, 1), y + 3.6, d / 4) * CFrame.Angles(0.35, 0, 0))
	for _, sx in { -1, 1 } do
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.4, 0.3, 0.3), Color = pick(rng, BRANCH), Material = Enum.Material.Wood, CanCollide = false }, CFrame.new(sx * w * 0.28, y + 1.9, d / 2 - 0.2) * CFrame.Angles(0, 0, math.rad(90)))
	end
	if rng:NextNumber() < 0.7 then
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.2, 2, 2), Color = C(40, 90, 170), Material = Enum.Material.Plastic }, CFrame.new(-w / 4, y + 1.5, -d / 4) * CFrame.Angles(0, 0, math.rad(90)))
	end
	P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(5, 0.2, 0.2), Color = C(150, 150, 155), Material = Enum.Material.Metal, CanCollide = false }, CFrame.new(w / 3, y + 2.9, 0) * CFrame.Angles(0, 0, math.rad(90)))
	table.insert(curLedges, Vector3.new(rng:NextNumber(-w / 4, w / 4), y + 0.45, -d / 4))
	return w, d + maxJut, y, 0.4, nil, w / 2 + 1.3
end

-- brick-and-plaster block: flat roof with rebar sticking out, parapet, water tank, grilled windows
KINDS.brick = function(P, rng)
	local w, d = rng:NextNumber(7, 9.5), rng:NextNumber(7, 9)
	local floors = rng:NextInteger(2, 4)
	local fh = rng:NextNumber(5.6, 6.4)
	local doorX = rng:NextNumber(-w / 4, w / 4)
	local plaster = pick(rng, PLASTERS)
	local brickCol = C(rng:NextInteger(140, 170), rng:NextInteger(70, 90), rng:NextInteger(55, 70))
	P({ Size = Vector3.new(w, 0.4, d), Color = C(110, 106, 100), Material = Enum.Material.Concrete }, CFrame.new(0, 0.2, 0))
	room(P, rng, w, d, fh, rng:NextNumber() < 0.5 and "brick" or "plaster", rng:NextNumber() < 0.5 and brickCol or plaster, doorX, 3)
	local y = fh
	for f = 2, floors do
		local col = (f % 2 == 0) and plaster or (rng:NextNumber() < 0.5 and brickCol or pick(rng, PLASTERS))
		local mat = col == brickCol and Enum.Material.Brick or Enum.Material.Concrete
		local jut = rng:NextNumber(0, 0.8)
		P({ Name = "Storey", Size = Vector3.new(w + 0.3, fh, d + jut), Color = col, Material = mat }, CFrame.new(0, y + fh / 2, -jut / 2))
		if mat == Enum.Material.Concrete then -- peeling plaster showing brick
			P({ Size = Vector3.new(rng:NextNumber(1.5, 3.2), rng:NextNumber(1.5, 3), 0.1), Color = brickCol, Material = Enum.Material.Brick, CanCollide = false }, CFrame.new(rng:NextNumber(-w / 3, w / 3), y + rng:NextNumber(1.5, fh - 1.5), -d / 2 - jut - 0.06))
		end
		local wx = rng:NextNumber(-w / 4, w / 4)
		P({ Size = Vector3.new(1.8, 2.2, 0.15), Color = C(26, 28, 32), Material = Enum.Material.SmoothPlastic, CanCollide = false }, CFrame.new(wx, y + fh * 0.55, -d / 2 - jut - 0.08))
		for k = -1, 1 do -- window grille bars
			P({ Size = Vector3.new(0.1, 2.2, 0.1), Color = C(30, 30, 32), Material = Enum.Material.Metal, CanCollide = false }, CFrame.new(wx + k * 0.6, y + fh * 0.55, -d / 2 - jut - 0.2))
		end
		P({ Size = Vector3.new(w * 0.8, 0.35, 1.7), Color = C(130, 126, 120), Material = Enum.Material.Concrete }, CFrame.new(0, y + 0.17, -d / 2 - jut - 0.85)) -- balcony slab
		P({ Size = Vector3.new(w * 0.8, 0.9, 0.12), Color = C(60, 60, 64), Material = Enum.Material.Metal, CanCollide = false }, CFrame.new(0, y + 0.8, -d / 2 - jut - 1.65))
		if rng:NextNumber() < 0.5 then
			P({ Size = Vector3.new(2, 1.4, 1.2), Color = C(225, 225, 230), Material = Enum.Material.Plastic, CanCollide = false }, CFrame.new(rng:NextNumber(-w / 3, w / 3), y + 3.6, -d / 2 - jut - 0.7)) -- AC box
		end
		table.insert(curLedges, Vector3.new(rng:NextNumber(-w / 4, w / 4), y + 0.35, -d / 2 - jut - 0.85))
		y += fh
	end
	P({ Name = "Roof", Size = Vector3.new(w + 0.8, 0.4, d + 0.8), Color = C(105, 102, 98), Material = Enum.Material.Concrete }, CFrame.new(0, y + 0.2, 0))
	for _, e in { { 0, -(d + 0.8) / 2, w + 0.8, 0.3 }, { 0, (d + 0.8) / 2, w + 0.8, 0.3 }, { -(w + 0.8) / 2, 0, 0.3, d + 0.8 }, { (w + 0.8) / 2, 0, 0.3, d + 0.8 } } do
		P({ Size = Vector3.new(e[3], 1, e[4]), Color = plaster, Material = Enum.Material.Concrete }, CFrame.new(e[1], y + 0.9, e[2]))
	end
	for _ = 1, rng:NextInteger(3, 6) do -- rebar for a floor that never got built
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(rng:NextNumber(2.5, 5), 0.18, 0.18), Color = C(120, 70, 45), Material = Enum.Material.CorrodedMetal, CanCollide = false }, CFrame.new(rng:NextNumber(-w / 2, w / 2), y + 2.6, rng:NextNumber(-d / 2, d / 2)) * CFrame.Angles(0, 0, math.rad(90)))
	end
	if rng:NextNumber() < 0.8 then
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 2.6, 2.6), Color = C(30, 30, 34), Material = Enum.Material.Plastic }, CFrame.new(w / 4, y + 2.2, d / 4) * CFrame.Angles(0, 0, math.rad(90)))
	end
	table.insert(curLedges, Vector3.new(rng:NextNumber(-w / 4, w / 4), y + 0.45, -d / 4))
	table.insert(curLedges, Vector3.new(rng:NextNumber(-w / 4, w / 4), y + 0.45, d / 6))
	return w, d, y, 0.4, nil, -w / 2 - 1.3
end

local FACE_KINDS = { "pallet", "tin", "stilt", "tall", "stack", "stack", "stack", "ply", "ply", "ply", "ply", "brick", "brick", "brick", "container" }
local ACTIVITIES = { "cook", "tv", "sleep", "sit", "cook", "tv" }

function Shacks.tent(folder, rng, x, z)
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	local function P(props, lcf)
		props.CFrame = cf * lcf
		return Util.part(props, folder)
	end
	local w, d, h = rng:NextNumber(4.5, 6.5), rng:NextNumber(5, 7), rng:NextNumber(3.6, 4.6)
	local tarp = pick(rng, TARPS)
	for _, s in { -1, 1 } do
		P({ Name = "TarpSide", Size = Vector3.new(0.15, math.sqrt((h) ^ 2 + (w / 2) ^ 2), d), Color = tarp, Material = Enum.Material.Fabric }, CFrame.new(s * w / 4, h / 2, 0) * CFrame.Angles(0, 0, s * math.atan2(h, w / 2) * -1 + math.rad(0)) * CFrame.Angles(0, 0, 0))
	end
	P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(d + 1, 0.35, 0.35), Color = pick(rng, BRANCH), Material = Enum.Material.Wood, CanCollide = false }, CFrame.new(0, h + 0.2, 0) * CFrame.Angles(0, math.rad(90), 0))
	P({ Size = Vector3.new(w - 1, 0.1, d - 1), Color = C(90, 80, 70), Material = Enum.Material.Fabric, CanCollide = false }, CFrame.new(0, 0.15, 0))
	P({ Size = Vector3.new(1.8, 0.35, 3.6), Color = pick(rng, TARPS), Material = Enum.Material.Fabric, CanCollide = false }, CFrame.new(0.4, 0.35, 0.4)) -- bedroll
	-- cooking pot over a tiny fire and a plastic bag of belongings
	local fire = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.5, 0.8), Color = C(255, 120, 30), Material = Enum.Material.Neon, CanCollide = false }, CFrame.new(w / 2 + 1.6, 0.3, -d / 4))
	Util.smoke(fire, 1.4, 0.3, C(140, 136, 130))
	local l = Instance.new("PointLight")
	l.Color = C(255, 150, 60)
	l.Range = 12
	l.Brightness = 0.8
	l.Parent = fire
	P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 1.1, 1.1), Color = C(150, 150, 158), Material = Enum.Material.Metal, CanCollide = false }, CFrame.new(w / 2 + 1.6, 0.9, -d / 4) * CFrame.Angles(0, 0, math.rad(90)))
	P({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.8, 1.4, 1.6), Color = C(30, 30, 33), Material = Enum.Material.SmoothPlastic, CanCollide = false }, CFrame.new(-w / 2 - 1, 0.7, d / 4))
	Shacks.addRect(x, z, w + 6, d + 4)
	table.insert(queue, { cf = cf * CFrame.new(0.4, 0, 0.4), kind = "tent", activity = "tent", role = "beggar", pos = {} })
end

function Shacks.build(folder, rng, x, z, kind)
	kind = kind or pick(rng, FACE_KINDS)
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(rng:NextNumber(-8, 8)), 0)
	local function P(props, lcf)
		props.CFrame = cf * lcf
		return Util.part(props, folder)
	end
	table.clear(curLedges)
	local w, d, h, floorY, shift, ladderX = KINDS[kind](P, rng)
	for _, v in curLedges do
		if #ledgeQ < 400 then
			table.insert(ledgeQ, { pos = (cf * CFrame.new(v)).Position, look = cf.LookVector, roof = v.Y >= h })
		end
	end
	if ladderX then
		local ladder = Instance.new("TrussPart")
		ladder.Name = "Ladder"
		ladder.Anchored = true
		ladder.Size = Vector3.new(2, h, 2)
		ladder.Color = C(120, 92, 60)
		ladder.Material = Enum.Material.Wood
		ladder.CFrame = cf * CFrame.new(ladderX, h / 2, 0)
		ladder.Parent = folder
	end
	-- interior (skip containers' second storey etc: furnishing is ground floor of the main room)
	local activity = ACTIVITIES[rng:NextInteger(1, #ACTIVITIES)]
	local lifted = floorY > 1
	local function fp(props, lcf)
		return P(props, CFrame.new(0, lifted and floorY or 0, 0) * lcf)
	end
	local rw, rd = math.min(w, 9), math.min(d, 8)
	local pos = furnish(fp, rng, rw, rd, 0.3, activity)
	local roomCenter = cf * CFrame.new(0, lifted and floorY or 0, 0)
	table.insert(queue, { cf = roomCenter, kind = kind, activity = activity, role = "citizen", pos = pos, w = rw, d = rd })
	Shacks.addRect(x, z + (shift or 0), w + 1, d + 1)
	-- corner encounter marker (invisible, tagged) at the front-left corner of some buildings
	local roll = rng:NextNumber()
	if roll < 0.2 then
		local tag
		local r2 = rng:NextNumber()
		if r2 < 0.55 and cornerCounts.CornerBeggar < 45 then
			tag = "CornerBeggar"
		elseif r2 < 0.8 and cornerCounts.CornerThug < 16 then
			tag = "CornerThug"
		elseif cornerCounts.CornerCop < 12 then
			tag = "CornerCop"
		end
		if tag then
			cornerCounts[tag] += 1
			local marker = Instance.new("Part")
			marker.Name = tag
			marker.Size = Vector3.new(1, 1, 1)
			marker.Transparency = 1
			marker.CanCollide = false
			marker.CanQuery = false
			marker.Anchored = true
			marker.CFrame = cf * CFrame.new(-w / 2 - 1.2, 0.5, -d / 2 - 1.6) * CFrame.Angles(0, math.rad(rng:NextNumber(-30, 30)), 0)
			marker:SetAttribute("Facing", (cf * CFrame.new(0, 0, -20)).Position) -- look out into the alley
			marker.Parent = folder
			CollectionService:AddTag(marker, tag)
		end
	end
	return w, d
end

-- residents are spawned a few at a time so the server stays smooth
function Shacks.spawnResidents()
	task.spawn(function()
		-- cap the resident count (and mix it up): shuffle then keep the first 240
		for i = #queue, 2, -1 do
			local j = math.random(i)
			queue[i], queue[j] = queue[j], queue[i]
		end
		for i = #queue, 241, -1 do
			queue[i] = nil
		end
		for _, q in queue do
			local ok, err = pcall(function()
				local function at(v)
					return (q.cf * CFrame.new(v)).Position
				end
				local look = q.cf.LookVector
				local standPos = q.pos.stove and at(q.pos.stove) or q.pos.tvSeat and at(q.pos.tvSeat) or (q.cf * CFrame.new(0, 0.3, 0.5)).Position
				local faceAt = q.pos.stoveFace and at(q.pos.stoveFace) or q.pos.tv and at(q.pos.tv) or standPos + look
				local fy = standPos.Y - 0.2
				local npcCF = CFrame.lookAt(Vector3.new(standPos.X, fy, standPos.Z), Vector3.new(faceAt.X, fy, faceAt.Z))
				if q.activity == "tent" then
					npcCF = q.cf * CFrame.new(-1.6, 0, -0.5)
				end
				local m = Util.person(npcCF, { name = "Resident", role = q.role })
				if q.activity == "sleep" and q.pos.bed then
					local b = at(q.pos.bed)
					m:PivotTo(CFrame.new(b.X, b.Y + 1.1, b.Z) * (q.cf - q.cf.Position) * CFrame.Angles(math.rad(-90), 0, 0))
					Util.say(m, "Zzzzz...", 4, true)
				end
				table.insert(residents, { model = m, pos = q.cf.Position, w = q.w or 6, d = q.d or 6, say = 0, entered = {}, sleeping = q.activity == "sleep", tent = q.activity == "tent" })
			end)
			if not ok then
				warn("[Shacks] resident: " .. tostring(err))
			end
			task.wait(0.12)
		end
		table.clear(queue)
		-- upper-floor and rooftop people: some watching the street, some tossing trash down into it
		for i = #ledgeQ, 2, -1 do
			local j = math.random(i)
			ledgeQ[i], ledgeQ[j] = ledgeQ[j], ledgeQ[i]
		end
		local throwers, placed = {}, 0
		for _, l in ledgeQ do
			if placed >= 110 then
				break
			end
			local ok, err = pcall(function()
				local out = Vector3.new(l.look.X, 0, l.look.Z)
				local cf = CFrame.lookAt(l.pos, l.pos + out)
				local m = Util.person(cf, { name = "Upstairs", role = "citizen" })
				placed += 1
				local r = math.random()
				if r < 0.4 then
					table.insert(throwers, { m = m, out = out, pos = l.pos })
				elseif r < 0.55 then
					Util.say(m, LEDGE_LINES[math.random(#LEDGE_LINES)], 4)
				end
			end)
			if not ok then
				warn("[Shacks] ledge: " .. tostring(err))
			end
			task.wait(0.1)
		end
		table.clear(ledgeQ)
		while #throwers > 0 do
			task.wait(3)
			for _, t in throwers do
				if t.m.Parent and math.random() < 0.3 then
					local near = false
					for _, pl in Players:GetPlayers() do
						local hrp = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
						if hrp and (hrp.Position - t.pos).Magnitude < 70 then
							near = true
						end
					end
					if near then
						Util.say(t.m, THROW_LINES[math.random(#THROW_LINES)], 2.5)
						local bag = Instance.new("Part")
						bag.Name = "TossedTrash"
						bag.Shape = Enum.PartType.Ball
						bag.Size = Vector3.new(1, 0.9, 1)
						bag.Color = math.random() < 0.5 and C(25, 25, 28) or C(120, 110, 90)
						bag.Material = Enum.Material.SmoothPlastic
						bag.CanCollide = false
						bag.CanTouch = false
						bag.CFrame = CFrame.new(t.pos + Vector3.new(0, 3.2, 0) + t.out * 1.2)
						bag.AssemblyLinearVelocity = t.out * math.random(7, 12) + Vector3.new(0, math.random(6, 11), 0)
						bag.Parent = workspace
						game:GetService("Debris"):AddItem(bag, 6)
					end
				end
			end
		end
	end)
	-- intruders and complaints (one shared loop for every home)
	task.spawn(function()
		while true do
			task.wait(0.7)
			for _, pl in Players:GetPlayers() do
				local hrp = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
				if hrp then
					for _, r in residents do
						if r.model.Parent then
							local dd = hrp.Position - r.pos
							local flat = Vector3.new(dd.X, 0, dd.Z).Magnitude
							if flat < math.min(r.w, r.d) / 2 + 0.5 and math.abs(dd.Y) < 8 and (r.entered[pl] or 0) < os.clock() then
								r.entered[pl] = os.clock() + 25
								Util.say(r.model, r.tent and "Please, I have nothing to steal, sir..." or INTRUDER[math.random(#INTRUDER)], 3, true)
							elseif flat < 22 and not r.sleeping and r.say < os.clock() and math.random() < 0.05 then
								r.say = os.clock() + 40
								Util.say(r.model, COMPLAINTS[math.random(#COMPLAINTS)], 3)
							end
						end
					end
				end
			end
		end
	end)
end

return Shacks
