-- One palette for the five rarity tiers, shared by effects and UI so they always agree.
local C = Color3.fromRGB
local Tiers = {}

Tiers.names = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }
Tiers.words = { "COMMON", "UNCOMMON", "RARE", "EPIC", "LEGENDARY" }
-- main = the tier colour, hot = near-white core, dark = panel shade, deep = darkest shade
Tiers.main = { C(214, 222, 240), C(92, 232, 110), C(64, 170, 255), C(196, 92, 255), C(255, 196, 44) }
Tiers.hot = { C(255, 255, 255), C(214, 255, 210), C(206, 236, 255), C(240, 210, 255), C(255, 246, 196) }
Tiers.dark = { C(92, 98, 128), C(26, 138, 62), C(26, 84, 196), C(104, 38, 178), C(206, 118, 8) }
Tiers.deep = { C(38, 40, 58), C(10, 58, 30), C(12, 34, 92), C(46, 14, 84), C(96, 48, 4) }
-- second hue each tier's aura drifts toward, so no aura is a single flat colour
Tiers.accent = { C(160, 190, 255), C(190, 255, 90), C(90, 255, 240), C(255, 90, 200), C(255, 120, 30) }

function Tiers.clamp(t: number?): number
	return math.clamp(math.floor(t or 1), 1, 5)
end

return Tiers
