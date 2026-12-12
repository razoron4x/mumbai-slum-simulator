-- Visible litter and debris: tiny scattered bits plus varied junk piles (scenery or diggable).
local Util = require(script.Parent.Util)

local Litter = {}

local function lerpV(a, b, t)
	return Vector3.new(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t, a.Z + (b.Z - a.Z) * t)
end

local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local TAN = { C(120, 90, 62), C(100, 74, 50), C(140, 108, 74), C(86, 62, 42) }
local BLACKS = { C(22, 22, 25), C(30, 28, 28), C(18, 18, 20), C(38, 36, 36) }
local KINDS = {
	cardboard = { n = 9, min = Vector3.new(1.5, 0.6, 1.5), max = Vector3.new(3, 1.6, 2.8), cols = TAN, mat = Enum.Material.Fabric, spread = 2.4 },
	bricks = { n = 16, min = Vector3.new(0.8, 0.5, 1.5), max = Vector3.new(1.2, 0.8, 2.3), cols = { C(110, 58, 46), C(92, 50, 40), C(80, 78, 74), C(60, 58, 56) }, mat = Enum.Material.Brick, spread = 2.6 },
	scrap = { n = 11, min = Vector3.new(1, 0.4, 2), max = Vector3.new(3, 1.2, 4), cols = { C(96, 58, 40), C(70, 70, 72), C(110, 72, 44), C(48, 50, 52) }, mat = Enum.Material.CorrodedMetal, spread = 2.4, variant = "RustMetal" },
	crates = { n = 7, min = Vector3.new(1.8, 1.6, 1.8), max = Vector3.new(2.6, 2.2, 2.6), cols = { C(92, 64, 40), C(74, 52, 34), C(110, 78, 48) }, mat = Enum.Material.WoodPlanks, spread = 2.2, variant = "RottenWood" },
	sacks = { n = 9, min = Vector3.new(1.8, 1.2, 2.4), max = Vector3.new(2.6, 1.8, 3.2), cols = { C(120, 98, 70), C(100, 82, 60), C(134, 112, 84), C(88, 66, 54) }, mat = Enum.Material.Fabric, spread = 2.4 },
	bags = { n = 14, min = Vector3.new(1.4, 1.1, 1.4), max = Vector3.new(2.6, 1.9, 2.4), cols = { C(22, 22, 25), C(22, 22, 25), C(30, 28, 28), C(18, 18, 20), C(40, 38, 38), C(200, 200, 195), C(60, 100, 170) }, mat = Enum.Material.SmoothPlastic, spread = 2.5, ball = true, variant = "GarbageBag", shiny = 0.08 },
	furniture = { n = 7, min = Vector3.new(0.3, 0.3, 2.5), max = Vector3.new(1.6, 1.6, 4.5), cols = { C(76, 54, 38), C(58, 42, 30), C(100, 70, 42), C(40, 44, 52) }, mat = Enum.Material.Wood, spread = 2.4, variant = "RottenWood" },
	tires = { tires = true },
}
Litter.kinds = { "bags", "bags", "bags", "cardboard", "bricks", "scrap", "crates", "sacks", "furniture", "tires" }

-- Builds a pile at pos. Returns the list of parts and an approximate radius.
function Litter.buildPile(parent, rng, pos, kind)
	local def = KINDS[kind]
	local parts = {}
	local model = Instance.new("Model")
	model.Name = "Pile_" .. kind
	if def.tires then
		for i = 1, rng:NextInteger(4, 8) do
			local layer = (i - 1) // 3
			local p = Util.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 3.2, 3.2), Color = C(28, 28, 30), Material = Enum.Material.Rubber, CFrame = CFrame.new(pos + Vector3.new(rng:NextNumber(-1.6, 1.6), 0.5 + layer * 1, rng:NextNumber(-1.6, 1.6))) * CFrame.Angles(0, rng:NextNumber(0, 6), math.rad(90)) }, model)
			table.insert(parts, p)
		end
	else
		for i = 1, def.n do
			local size = lerpV(def.min, def.max, rng:NextNumber())
			local layer = (i - 1) // 4
			local p = Util.part({
				Shape = def.ball and Enum.PartType.Ball or Enum.PartType.Block,
				Size = size,
				Color = def.cols[rng:NextInteger(1, #def.cols)],
				Material = def.mat,
				Reflectance = def.shiny or 0,
				variant = def.variant,
				CFrame = CFrame.new(pos + Vector3.new(rng:NextNumber(-def.spread, def.spread), size.Y / 2 + layer * 0.9, rng:NextNumber(-def.spread, def.spread))) * CFrame.Angles(rng:NextNumber(-0.25, 0.25), rng:NextNumber(0, 6), rng:NextNumber(-0.25, 0.25)),
			}, model)
			table.insert(parts, p)
		end
	end
	model.Parent = parent
	return parts, model
end

-- Small litter: paper, bottles, cans, bags, boxes, fruit scraps, sandals
local LIT = {
	function(rng) return { Size = Vector3.new(rng:NextNumber(0.8, 1.6), 0.06, rng:NextNumber(0.8, 2)), Color = C(170, 160, 140), Material = Enum.Material.Fabric } end,
	function(rng) return { Size = Vector3.new(0.9, 0.05, 1.2), Color = C(120, 110, 96), Material = Enum.Material.Fabric } end,
	function(rng) return { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.3, 0.5, 0.5), Color = C(95, 62, 30), Material = Enum.Material.Glass, Transparency = 0.25, y = 0.25 } end,
	function(rng) return { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 0.55, 0.55), Color = C(70, 72, 76), Material = Enum.Material.Metal, y = 0.28 } end,
	function(rng) return { Size = Vector3.new(1.8, 0.25, 1.5), Color = C(24, 24, 27), Material = Enum.Material.SmoothPlastic, Reflectance = 0.08 } end,
	function(rng) return { Size = Vector3.new(1.4, 0.2, 1.2), Color = C(20, 20, 22), Material = Enum.Material.SmoothPlastic, Reflectance = 0.08 } end,
	function(rng) return { Size = Vector3.new(2, 1, 1.6), Color = C(110, 80, 52), Material = Enum.Material.Fabric, y = 0.5 } end,
	function(rng) return { Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.5, 0.9), Color = C(70, 58, 38), Material = Enum.Material.SmoothPlastic, y = 0.2 } end,
	function(rng) return { Size = Vector3.new(0.7, 0.25, 1.4), Color = C(38, 34, 30), Material = Enum.Material.SmoothPlastic, y = 0.13 } end,
	function(rng) return { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 0.55, 0.55), Color = C(150, 40, 36), Material = Enum.Material.Metal, y = 0.28 } end, -- rare red accent
	function(rng) return { Size = Vector3.new(1.4, 0.2, 1.2), Color = C(60, 100, 170), Material = Enum.Material.Fabric } end, -- rare blue accent
}

function Litter.scatter(parent, rng, count, reject, bounds)
	bounds = bounds or { x1 = -330, x2 = 330, z1 = -420, z2 = 280 }
	local folder = Instance.new("Folder")
	folder.Name = "Litter"
	folder.Parent = parent
	local made = 0
	local tries = 0
	while made < count and tries < count * 4 do
		tries += 1
		local x, z = rng:NextNumber(bounds.x1, bounds.x2), rng:NextNumber(bounds.z1, bounds.z2)
		if not reject(x, z) then
			local props = LIT[rng:NextInteger(1, #LIT)](rng)
			local y = props.y or props.Size.Y / 2 + 0.02
			props.y = nil
			props.CanCollide = false
			props.CastShadow = false
			props.CFrame = CFrame.new(x, y + 0.15, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
			Util.part(props, folder)
			made += 1
		end
	end
end

return Litter
