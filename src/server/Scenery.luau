-- Real modeled props (Creator Store models via AssetLib) layered on top of the procedural neighbourhood:
-- street lamps along the lanes, dumpsters, food stands, trash heaps and a ring of tall apartment blocks on
-- the horizon. If a model can't load it is simply skipped.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local AssetLib = require(script.Parent.AssetLib)
local Neighborhood = require(script.Parent.Neighborhood)

local Scenery = {}

local function place(key, parent, x, z, yaw, scale)
	local def = Catalog.Props[key]
	if not def then
		return nil
	end
	return AssetLib.place(def.id, parent, Vector3.new(x, 0, z), yaw, def.h * (scale or 1), key)
end

function Scenery.init(map)
	task.spawn(function()
		local rng = Random.new(2026)
		local folder = Instance.new("Folder")
		folder.Name = "Scenery"
		folder.Parent = map.world
		local function free(x, z, margin)
			return not Neighborhood.inRect(x, z) and not Neighborhood.nearRiver(x, z, 18) and not Neighborhood.onRoad(x, z, margin or 0) and (x * x + z * z) > 60 * 60
		end

		-- lamps, dumpsters, food stands and trash heaps hugging the lanes
		for _, r in Neighborhood.roads do
			local horizontal = (r.x2 - r.x1) > (r.z2 - r.z1)
			local len = horizontal and (r.x2 - r.x1) or (r.z2 - r.z1)
			local count = math.floor(len / 45)
			for i = 1, count do
				local t = (i - 0.5) / count
				local side = (i % 2 == 0) and 1 or -1
				local x, z, yaw
				if horizontal then
					x = r.x1 + len * t
					z = (side > 0 and r.z2 or r.z1) + side * 3.5
					yaw = side > 0 and math.pi or 0
				else
					z = r.z1 + len * t
					x = (side > 0 and r.x2 or r.x1) + side * 3.5
					yaw = side > 0 and -math.pi / 2 or math.pi / 2
				end
				if not Neighborhood.inRect(x, z) then
					place("streetlamp", folder, x, z, yaw)
				end
				-- occasional roadside clutter between lamps
				local roll = rng:NextNumber()
				local cx = horizontal and (x + 20) or (x + side * 2)
				local cz = horizontal and (z + side * 2) or (z + 20)
				if not Neighborhood.inRect(cx, cz) then
					if roll < 0.25 then
						place("dumpster", folder, cx, cz, yaw + rng:NextNumber(-0.2, 0.2))
					elseif roll < 0.5 then
						place("foodstand", folder, cx, cz, yaw)
					elseif roll < 0.8 then
						place("trashpile", folder, cx, cz, rng:NextNumber(0, 6), rng:NextNumber(0.8, 1.5))
					else
						place("garbagebags", folder, cx, cz, rng:NextNumber(0, 6), rng:NextNumber(0.9, 1.6))
					end
				end
				if i % 6 == 0 then
					task.wait()
				end
			end
		end

		-- heaps of trash scattered through open ground
		local placed, tries = 0, 0
		while placed < 40 and tries < 400 do
			tries += 1
			local x, z = rng:NextNumber(-300, 300), rng:NextNumber(-400, 260)
			if free(x, z, 6) then
				place(rng:NextNumber() < 0.5 and "trashpile" or "garbagebags", folder, x, z, rng:NextNumber(0, 6), rng:NextNumber(0.9, 1.8))
				placed += 1
				if placed % 8 == 0 then
					task.wait()
				end
			end
		end

		-- skyline: tall apartment blocks around the edges (the tall tower model is heavy: max 2)
		local talls = 0
		for i = 0, 17 do
			local ang = i / 18 * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
			local r = rng:NextNumber(395, 430)
			local x, z = math.cos(ang) * r, math.sin(ang) * r - 60
			local tall = rng:NextNumber() >= 0.85 and talls < 2
			if tall then
				talls += 1
			end
			place(tall and "tallbuilding" or "apartment", folder, x, z, ang + math.pi / 2 + math.pi, rng:NextNumber(0.8, 1.3))
			task.wait()
		end
	end)
end

return Scenery
