-- Every custom image in the game (effect textures, item art, UI patterns) by name.
-- Uploaded ids live in AssetIds (generated). In Studio, anything not uploaded yet is read from the
-- local content folder (rbxasset://msb/<name>.png) so new art can be tested before it is uploaded.
local RunService = game:GetService("RunService")
local Data = require(script.Parent.AssetIds)

local Assets = {}
local studio = RunService:IsStudio()

function Assets.has(name: string): boolean
	if not name or not Data.names[name] then
		return false
	end
	return Data.ids[name] ~= nil or studio
end

function Assets.get(name: string): string
	local id = Data.ids[name]
	if id then
		return "rbxassetid://" .. id
	end
	if studio and Data.names[name] then
		return "rbxasset://msb/" .. name .. ".png"
	end
	return ""
end

local ALIAS = { ["style:brawl"] = "ui:fist", ["item:rusty_knife"] = "item:knife" }

-- icon keys look like "style:kalari" or "item:golden_mango"; files are icon_style_kalari.png
function Assets.iconName(key: string?): string?
	if not key then
		return nil
	end
	key = ALIAS[key] or key
	local name = "icon_" .. string.gsub(key, "[^%w]", "_")
	return Assets.has(name) and name or nil
end

function Assets.icon(key: string?): string?
	local name = Assets.iconName(key)
	return name and Assets.get(name) or nil
end

return Assets
