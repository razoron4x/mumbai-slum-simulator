-- Modern materials: turns on Roblox's 2022 PBR materials and builds optional MaterialVariants
-- from uploaded CC0 textures listed in Config.Textures (see TEXTURES.md).
local MaterialService = game:GetService("MaterialService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Assets = require(ReplicatedStorage.Shared.Assets)

local Textures = {}
local active = {} -- [key] = Enum.Material

-- World surfaces (Higgsfield art, 512px seamless colour maps). One shared MaterialVariant per base material,
-- set as that material's global override, so nothing is textured per part and mobile memory stays small.
local SURFACES = {
	{ "Concrete", "tex_wall_lime_mold", 10 },
	{ "Brick", "tex_wall_brick_plaster", 8 },
	{ "Sandstone", "tex_wall_mustard_stain", 10 },
	{ "CorrodedMetal", "tex_roof_tin_rust", 6 },
	{ "WoodPlanks", "tex_roof_wood_planks", 6 },
	{ "Slate", "tex_roof_clay_tile", 6 },
	{ "Cobblestone", "tex_ground_cobble", 8 },
	{ "Asphalt", "tex_road_asphalt", 10 },
	{ "Ground", "tex_ground_dirt", 10 },
}
-- extra looks for Textures.apply(part, key): the blue tarp roof, turquoise peeling wall and wet concrete
local EXTRA = {
	TarpBlue = { "Fabric", "tex_roof_tarp_blue", 6 },
	TurquoisePeel = { "Concrete", "tex_wall_turquoise_peel", 10 },
	WetConcrete = { "Concrete", "tex_ground_wet_concrete", 8 },
	Burlap = { "Fabric", "tex_cloth_burlap", 4 },
	Paisley = { "Fabric", "tex_cloth_paisley", 4 },
	Cardboard = { "Plastic", "tex_prop_cardboard", 4 },
	RustTeal = { "Metal", "tex_metal_rust_teal", 6 },
}

local function makeVariant(name, matName, asset, tile)
	local url = Assets.get(asset)
	if url == "" then
		return false
	end
	-- BaseMaterial is plugin-only at runtime, so these variants are saved in the place (MaterialService)
	-- by tools/make_material_variants.luau; reuse one if it exists.
	local have = MaterialService:FindFirstChild(name)
	if have and have:IsA("MaterialVariant") then
		return true
	end
	local mv = Instance.new("MaterialVariant")
	mv.Name = name
	mv.BaseMaterial = Enum.Material[matName]
	mv.StudsPerTile = tile
	mv.ColorMap = url
	mv.Parent = MaterialService
	return true
end

function Textures.init()
	pcall(function()
		MaterialService.Use2022Materials = true -- the newer, nicer built-in textures
	end)
	for key, def in Config.Textures do
		if def.ColorMap ~= "" then
			local ok, err = pcall(function()
				local mv = Instance.new("MaterialVariant")
				mv.Name = key
				mv.BaseMaterial = Enum.Material[def.base]
				mv.StudsPerTile = def.tile or 6
				for _, map in { "ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap" } do
					if def[map] ~= "" then
						mv[map] = def[map]
					end
				end
				mv.Parent = MaterialService
				active[key] = Enum.Material[def.base]
			end)
			if not ok then
				warn("[Textures] " .. key .. ": " .. tostring(err))
			end
		end
	end
	Textures.surfaces()
end

function Textures.surfaces()
	for _, d in SURFACES do
		local ok, err = pcall(function()
			if makeVariant("MSB_" .. d[1], d[1], d[2], d[3]) then
				MaterialService:SetBaseMaterialOverride(Enum.Material[d[1]], "MSB_" .. d[1])
			end
		end)
		if not ok then
			warn("[Textures] " .. d[1] .. ": " .. tostring(err))
		end
	end
	for key, d in EXTRA do
		pcall(function()
			if makeVariant(key, d[1], d[2], d[3]) then
				active[key] = Enum.Material[d[1]]
			end
		end)
	end
end

function Textures.apply(part, key)
	local base = active[key]
	if base then
		part.Material = base
		part.MaterialVariant = key
	end
end

return Textures
