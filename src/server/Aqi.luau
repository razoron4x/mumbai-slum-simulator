-- Air-quality zones for the pollution system. Gameplay reads them two ways:
--   Aqi.at(position) -> { tier = 1|2|3, level = "moderate"|"dangerous"|"hazardous", aqi = number, lootBonus, thugBonus }
--   or the invisible tagged parts: CollectionService:GetTagged("AqiZone") with attributes Tier, Level, AQI, LootBonus, ThugBonus
-- Intended use (build thread): hazardous = rarer loot, more thugs, poisonous air that drains health fastest.
local CollectionService = game:GetService("CollectionService")
local Districts = require(script.Parent.Districts)
local Landmarks = require(script.Parent.Landmarks)
local Extras = require(script.Parent.Extras)

local Aqi = {}
Aqi.zones = {} -- { name, tier, level, aqi, x1, x2, z1, z2 }

local LEVELS = {
	[1] = { level = "moderate", lootBonus = 0, thugBonus = 0 },
	[2] = { level = "dangerous", lootBonus = 1, thugBonus = 1 },
	[3] = { level = "hazardous", lootBonus = 2, thugBonus = 2 },
}
Aqi.default = { tier = 1, level = "moderate", aqi = 120, lootBonus = 0, thugBonus = 0 }

local function add(name, tier, aqi, x1, x2, z1, z2)
	table.insert(Aqi.zones, { name = name, tier = tier, aqi = aqi, x1 = x1, x2 = x2, z1 = z1, z2 = z2 })
end

-- highest tier wins where zones overlap
function Aqi.at(pos)
	local best = Aqi.default
	for _, z in Aqi.zones do
		if pos.X >= z.x1 and pos.X <= z.x2 and pos.Z >= z.z1 and pos.Z <= z.z2 and z.tier >= best.tier then
			local L = LEVELS[z.tier]
			best = { tier = z.tier, level = L.level, aqi = z.aqi, lootBonus = L.lootBonus, thugBonus = L.thugBonus, name = z.name }
		end
	end
	return best
end

function Aqi.init(map)
	-- moderate: the plaza, spawn and the bazaar lanes
	add("Plaza", 1, 130, -75, 75, -75, 75)
	add("BazaarLane", 1, 150, -110, 110, -330, -60)
	-- dangerous: the packed west/north slum core, the south outer district and the river banks
	add("WestSlum", 2, 260, -330, -110, -330, 138)
	add("SouthSlum", 2, 280, -110, 330, 75, 288)
	add("NorthSlum", 2, 290, -110, 150, -440, -330)
	add("EastSlum", 2, 270, 110, 150, -330, 75)
	-- hazardous: Call Center Row, the maze district and the factory belt
	local cc = Districts.callCenter
	if cc then
		add("CallCenterRow", 3, 380, cc.x1, cc.x2, cc.z1, cc.z2)
	end
	local mz = Districts.maze
	if mz then
		add("MazeDistrict", 2, 300, mz.x1, mz.x2, mz.z1, mz.z2)
	end
	for i, f in Landmarks.factories or {} do
		add("FactoryBelt" .. i, 3, 450, f.pos.X - 85, f.pos.X + 85, f.pos.Z - 85, f.pos.Z + 85)
	end
	local folder = Instance.new("Folder")
	folder.Name = "AqiZones"
	folder.Parent = map.world
	for _, z in Aqi.zones do
		local L = LEVELS[z.tier]
		local p = Instance.new("Part")
		p.Name = "Aqi_" .. z.name
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Transparency = 1
		p.Size = Vector3.new(z.x2 - z.x1, 40, z.z2 - z.z1)
		p.Position = Vector3.new((z.x1 + z.x2) / 2, 20, (z.z1 + z.z2) / 2)
		p:SetAttribute("Tier", z.tier)
		p:SetAttribute("Level", L.level)
		p:SetAttribute("AQI", z.aqi)
		p:SetAttribute("LootBonus", L.lootBonus)
		p:SetAttribute("ThugBonus", L.thugBonus)
		p.Parent = folder
		CollectionService:AddTag(p, "AqiZone")
		-- the pollution system (Pollution.luau) reads these tags
		if z.tier == 3 then
			CollectionService:AddTag(p, "AQIHazardous")
		elseif z.tier == 2 then
			CollectionService:AddTag(p, "AQIDangerous")
		end
	end
end

return Aqi
