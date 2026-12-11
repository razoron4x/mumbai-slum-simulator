-- Visible litter and debris: tiny scattered bits plus varied junk piles (scenery or diggable).
local Util = require(script.Parent.Util)

local Litter = {}

local function lerpV(a, b, t)
	return Vector3.new(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t, a.Z + (b.Z - a.Z) * t)
end

local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local TAN = { C(190, 150, 100), C(170, 130, 85), C(205, 170, 120), C(150, 115, 75) }
local KINDS = {
	cardboard = { n = 9, min = Vector3.new(1.5, 0.6, 1.5), max = Vector3.new(3, 1.6, 2.8), cols = TAN, mat = Enum.Material.Fabric, spread = 2.4 },
	bricks = { n = 16, min = Vector3.new(0.8, 0.5, 1.5), max = Vector3.new(1.2, 0.8, 2.3), cols = { C(150, 70, 55), C(170, 85, 60), C(120, 110, 105), C(135, 130, 125) }, mat = Enum.Material.Brick, spread = 2.6 },
	scrap = { n = 11, min = Vector3.new(1, 0.4, 2), max = Vector3.new(3, 1.2, 4), cols = { C(130, 80, 55), C(110, 110, 115), C(150, 100, 60), C(90, 95, 100) }, mat = Enum.Material.CorrodedMetal, spread = 2.4 },
	crates = { n = 7, min = Vector3.new(1.8, 1.6, 1.8), max = Vector3.new(2.6, 2.2, 2.6), cols = { C(150, 105, 60), C(130, 90, 55), C(165, 120, 70) }, mat = Enum.Material.WoodPlanks, spread = 2.2 },
	sacks = { n = 9, min = Vector3.new(1.8, 1.2, 2.4), max = Vector3.new(2.6, 1.8, 3.2), cols = { C(200, 175, 130), C(180, 160, 120), C(215, 200, 170), C(170, 120, 100) }, mat = Enum.Material.Fabric, spread = 2.4 },
	plastic = { n = 13, min = Vector3.new(1.1, 0.9, 1.1), max = Vector3.new(2.2, 1.6, 2.2), cols = { C(235, 235, 230), C(80, 160, 230), C(235, 90, 80), C(240, 200, 70), C(110, 200, 130), C(200, 120, 220) }, mat = Enum.Material.SmoothPlastic, spread = 2.5, ball = true },
	furniture = { n = 7, min = Vector3.new(0.3, 0.3, 2.5), max = Vector3.new(1.6, 1.6, 4.5), cols = { C(120, 85, 55), C(90, 65, 45), C(160, 110, 60), C(70, 100, 130) }, mat = Enum.Material.Wood, spread = 2.4 },
	tires = { tires = true },
}
Litter.kinds = { "cardboard", "bricks", "scrap", "crates", "sacks", "plastic", "furniture", "tires" }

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
	function(rng) return { Size = Vector3.new(rng:NextNumber(0.8, 1.6), 0.06, rng:NextNumber(0.8, 2)), Color = C(235, 230, 215), Material = Enum.Material.Fabric } end,
	function(rng) return { Size = Vector3.new(0.9, 0.05, 1.2), Color = C(230, 120, 140), Material = Enum.Material.Fabric } end,
	function(rng) return { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.3, 0.5, 0.5), Color = C(110, 190, 150), Material = Enum.Material.Glass, Transparency = 0.3, y = 0.25 } end,
	function(rng) return { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 0.55, 0.55), Color = C(200, 200, 205), Material = Enum.Material.Metal, y = 0.28 } end,
	function(rng) return { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 0.55, 0.55), Color = C(210, 60, 55), Material = Enum.Material.Metal, y = 0.28 } end,
	function(rng) return { Size = Vector3.new(1.8, 0.25, 1.5), Color = C(240, 240, 238), Material = Enum.Material.Fabric, Transparency = 0.25 } end,
	function(rng) return { Size = Vector3.new(1.4, 0.2, 1.2), Color = C(70, 150, 220), Material = Enum.Material.Fabric, Transparency = 0.15 } end,
	function(rng) return { Size = Vector3.new(2, 1, 1.6), Color = C(180, 140, 95), Material = Enum.Material.Fabric, y = 0.5 } end,
	function(rng) return { Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.4, 0.7), Color = C(210, 190, 60), Material = Enum.Material.SmoothPlastic, y = 0.2 } end,
	function(rng) return { Size = Vector3.new(0.7, 0.25, 1.4), Color = C(60, 90, 160), Material = Enum.Material.SmoothPlastic, y = 0.13 } end,
}

function Litter.scatter(parent, rng, count, reject)
	local folder = Instance.new("Folder")
	folder.Name = "Litter"
	folder.Parent = parent
	local made = 0
	local tries = 0
	while made < count and tries < count * 4 do
		tries += 1
		local x, z = rng:NextNumber(-250, 78), rng:NextNumber(-330, 60)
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
