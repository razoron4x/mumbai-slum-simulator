-- District rectangles for the minimap and big map (world studs). Drawn in order, big ones first.
-- kind "road" draws as a street with its name; everything else is a tinted district with a label.
local C = Color3.fromRGB
local MapAreas = {}

MapAreas.areas = {
	{ name = "Tin-Roof Colony", x1 = -330, x2 = -90, z1 = -330, z2 = 60, color = C(150, 112, 84) },
	{ name = "Riverside Basti", x1 = 60, x2 = 200, z1 = -70, z2 = 110, color = C(104, 126, 142) },
	{ name = "Kabadi Flats", x1 = -110, x2 = 200, z1 = 130, z2 = 330, color = C(132, 128, 96) },
	{ name = "Bazaar Lane", x1 = -30, x2 = 30, z1 = -190, z2 = -62, color = C(214, 150, 70) },
	{ name = "Scrap Row North", x1 = -14, x2 = 14, z1 = -330, z2 = -190, color = C(172, 138, 88) },
	{ name = "Kabadi Scrapyard", x1 = 35, x2 = 75, z1 = -195, z2 = -155, color = C(120, 120, 124) },
	{ name = "Call Center Row", x1 = 150, x2 = 338, z1 = -330, z2 = -70, color = C(96, 116, 188) },
	{ name = "Gully Maze", x1 = -330, x2 = -110, z1 = 138, z2 = 288, color = C(130, 88, 112) },
	{ name = "Chai Chowk", x1 = -60, x2 = 60, z1 = -60, z2 = 60, color = C(232, 188, 84) },
	{ name = "Spice Lane", kind = "road", x1 = -81, x2 = -69, z1 = -330, z2 = -60 },
	{ name = "Chor Bazaar", kind = "road", x1 = -250, x2 = 60, z1 = -242, z2 = -228 },
	{ name = "Dabba Lane", kind = "road", x1 = -250, x2 = -62, z1 = -36, z2 = -24 },
	{ name = "Kabadi Road", kind = "road", x1 = -330, x2 = 330, z1 = 118, z2 = 130 },
}

-- which district a world point is in (smallest match wins), or nil
function MapAreas.at(x, z)
	local best, bestArea
	for _, a in MapAreas.areas do
		if x >= a.x1 and x <= a.x2 and z >= a.z1 and z <= a.z2 then
			local area = (a.x2 - a.x1) * (a.z2 - a.z1)
			if not best or area < best then
				best, bestArea = area, a
			end
		end
	end
	return bestArea
end

return MapAreas
