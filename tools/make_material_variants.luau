-- Run once in Studio's command bar / MCP execute_luau (Edit mode, plugin context), then save the place.
-- Creates the MaterialVariants that server/Textures.luau expects (a script cannot set BaseMaterial at runtime).
local MaterialService = game:GetService("MaterialService")
local Assets = require(game.ReplicatedStorage.Shared.Assets)

local V = {
	{ "MSB_Concrete", "Concrete", "tex_wall_lime_mold", 10 },
	{ "MSB_Brick", "Brick", "tex_wall_brick_plaster", 8 },
	{ "MSB_Sandstone", "Sandstone", "tex_wall_mustard_stain", 10 },
	{ "MSB_CorrodedMetal", "CorrodedMetal", "tex_roof_tin_rust", 6 },
	{ "MSB_WoodPlanks", "WoodPlanks", "tex_roof_wood_planks", 6 },
	{ "MSB_Slate", "Slate", "tex_roof_clay_tile", 6 },
	{ "MSB_Cobblestone", "Cobblestone", "tex_ground_cobble", 8 },
	{ "MSB_Asphalt", "Asphalt", "tex_road_asphalt", 10 },
	{ "MSB_Ground", "Ground", "tex_ground_dirt", 10 },
	{ "TarpBlue", "Fabric", "tex_roof_tarp_blue", 6 },
	{ "TurquoisePeel", "Concrete", "tex_wall_turquoise_peel", 10 },
	{ "WetConcrete", "Concrete", "tex_ground_wet_concrete", 8 },
	{ "Burlap", "Fabric", "tex_cloth_burlap", 4 },
	{ "Paisley", "Fabric", "tex_cloth_paisley", 4 },
	{ "Cardboard", "Plastic", "tex_prop_cardboard", 4 },
	{ "RustTeal", "Metal", "tex_metal_rust_teal", 6 },
}
for _, d in V do
	local mv = MaterialService:FindFirstChild(d[1]) or Instance.new("MaterialVariant")
	mv.Name = d[1]
	mv.BaseMaterial = Enum.Material[d[2]]
	mv.StudsPerTile = d[4]
	mv.ColorMap = Assets.get(d[3])
	mv.Parent = MaterialService
end
