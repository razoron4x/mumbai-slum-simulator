-- Modern materials: turns on Roblox's 2022 PBR materials and builds optional MaterialVariants
-- from uploaded CC0 textures listed in Config.Textures (see TEXTURES.md).
local MaterialService = game:GetService("MaterialService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Textures = {}
local active = {} -- [key] = Enum.Material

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
end

function Textures.apply(part, key)
	local base = active[key]
	if base then
		part.Material = base
		part.MaterialVariant = key
	end
end

return Textures
