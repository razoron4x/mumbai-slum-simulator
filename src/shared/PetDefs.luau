-- Pet catalog: 8 rarities from Common up to Impossible. Designs get wilder with rarity.
-- Shared by the server (rolls, perks) and client (models, UI).
local PetDefs = {}
local C = Color3.fromRGB

PetDefs.Rarities = {
	{ id = "Common", color = C(235, 235, 235), weight = 46, scale = 1, word = "Common" },
	{ id = "Uncommon", color = C(90, 225, 120), weight = 24, scale = 1.6, word = "Uncommon" },
	{ id = "Rare", color = C(70, 150, 255), weight = 14, scale = 2.4, word = "Rare" },
	{ id = "Epic", color = C(190, 90, 255), weight = 8, scale = 3.6, word = "Epic" },
	{ id = "Legendary", color = C(255, 205, 40), weight = 4.5, scale = 5.5, word = "Legendary", announce = true },
	{ id = "Mythic", color = C(255, 70, 90), weight = 2.2, scale = 8, word = "Mythic", announce = true },
	{ id = "Supreme", color = C(60, 240, 230), weight = 0.7, scale = 12, word = "Supreme", announce = true },
	{ id = "Impossible", color = C(255, 90, 220), weight = 0.08, scale = 20, word = "IMPOSSIBLE", announce = true },
}
PetDefs.RarityIndex = {}
for i, r in PetDefs.Rarities do
	PetDefs.RarityIndex[r.id] = i
end

-- perk base values at Common (percent); multiplied by the rarity scale
PetDefs.Perks = {
	cash = { name = "Rupees", base = 2, cap = 400, text = "+%d%% rupees" },
	luck = { name = "Luck", base = 3, cap = 500, text = "+%d%% rare luck" },
	speed = { name = "Speed", base = 1.5, cap = 60, text = "+%d%% speed" },
	xp = { name = "XP", base = 2, cap = 400, text = "+%d%% XP" },
	power = { name = "Power", base = 2, cap = 300, text = "+%d%% damage" },
}

PetDefs.Wheels = {
	{ id = 1, name = "Street Wheel", cost = 1500, boost = 1, color = "green" },
	{ id = 2, name = "Bazaar Wheel", cost = 20000, boost = 1.8, color = "blue" },
	{ id = 3, name = "Billionaire Wheel", cost = 400000, boost = 3.2, color = "purple" },
}
PetDefs.PITY_EPIC = 12 -- every 12th spin is at least Epic
PetDefs.PITY_LEGENDARY = 60 -- every 60th is at least Legendary
PetDefs.FREE_SLOTS = 3
PetDefs.PASS_SLOTS = 6
PetDefs.MAX_PETS = 150

-- species: body plan used by PetRig. fx: extra effect kind (fire, rainbow, honey, gold, ice, cosmic, glitch, sparkle, storm, diamond)
local list = {}
local function P(id, name, rarity, species, emoji, c1, c2, perk, perk2, extra)
	local d = { id = id, name = name, rarity = rarity, species = species, emoji = emoji, c1 = c1, c2 = c2, perk = perk, perk2 = perk2 }
	if extra then
		for k, v in extra do
			d[k] = v
		end
	end
	table.insert(list, d)
end

-- Common
P("stray_dog", "Stray Dog", "Common", "dog", "DOG", C(176, 132, 84), C(120, 84, 52), "speed")
P("chai_crow", "Chai Crow", "Common", "bird", "CROW", C(40, 40, 52), C(90, 90, 110), "cash")
P("pigeon", "Rooftop Pigeon", "Common", "bird", "PGN", C(150, 160, 180), C(110, 120, 140), "xp")
P("mooshak", "Mumbai Mooshak", "Common", "rat", "RAT", C(130, 120, 118), C(210, 170, 170), "power")
P("poop_emoji", "Poop Emoji", "Common", "poop", "POOP", C(120, 74, 38), C(160, 104, 56), "luck", nil, { face = true })
-- Uncommon
P("stray_cat", "Chai Cat", "Uncommon", "cat", "CAT", C(236, 168, 90), C(250, 214, 160), "luck")
P("goat", "Eid Goat", "Uncommon", "goat", "GOAT", C(240, 236, 224), C(200, 190, 170), "speed")
P("monkey", "Bazaar Monkey", "Uncommon", "monkey", "MNK", C(170, 112, 70), C(236, 196, 150), "cash")
P("parrot", "Gossip Parrot", "Uncommon", "bird", "PRT", C(70, 200, 90), C(250, 70, 70), "xp")
P("cow", "Street Cow", "Uncommon", "cow", "COW", C(250, 250, 244), C(40, 40, 44), "cash", nil, { spots = true })
-- Rare
P("honey_monkey", "Honey Monkey", "Rare", "monkey", "MNK", C(255, 176, 30), C(255, 226, 120), "cash", "xp", { fx = "honey" })
P("marigold_cow", "Marigold Cow", "Rare", "cow", "COW", C(255, 186, 40), C(255, 120, 20), "luck", nil, { fx = "petals", spots = true })
P("masala_mongoose", "Masala Mongoose", "Rare", "rat", "MGS", C(214, 80, 40), C(250, 190, 90), "power", "speed", { fx = "spice" })
P("tiffin_turtle", "Tiffin Turtle", "Rare", "goat", "TTL", C(180, 190, 200), C(90, 160, 90), "xp")
P("pani_pup", "Pani Puri Pup", "Rare", "dog", "DOG", C(210, 150, 70), C(110, 200, 140), "speed", "luck", { fx = "bubbles" })
-- Epic
P("fiery_cow", "Fiery Cow", "Epic", "cow", "COW", C(255, 90, 20), C(255, 200, 40), "power", "cash", { fx = "fire", horns = true })
P("disco_crow", "Disco Crow", "Epic", "bird", "CROW", C(60, 40, 110), C(255, 90, 230), "luck", "xp", { fx = "disco" })
P("auto_goat", "Auto-Rickshaw Goat", "Epic", "goat", "GOAT", C(255, 214, 40), C(30, 30, 30), "speed", "cash", { fx = "sparkle" })
P("neon_mooshak", "Neon Mooshak", "Epic", "rat", "RAT", C(30, 255, 200), C(255, 40, 160), "cash", "luck", { fx = "neon" })
P("blue_poop", "Cool Poop", "Epic", "poop", "POOP", C(70, 150, 255), C(150, 210, 255), "xp", "luck", { face = true, fx = "ice", shades = true })
-- Legendary
P("rainbow_cow", "Rainbow Cow", "Legendary", "cow", "COW", C(255, 255, 255), C(255, 255, 255), "cash", "luck", { fx = "rainbow", horns = true })
P("golden_monkey", "Golden Monkey", "Legendary", "monkey", "MNK", C(255, 200, 30), C(255, 240, 150), "cash", "xp", { fx = "gold" })
P("bengal_tiger", "Bengal Tiger", "Legendary", "tiger", "TGR", C(255, 150, 30), C(40, 30, 20), "power", "speed", { fx = "sparkle", stripes = true })
P("thunder_peacock", "Thunder Peacock", "Legendary", "peacock", "PCK", C(30, 120, 220), C(40, 220, 160), "luck", "power", { fx = "storm" })
P("gold_poop", "Golden Poop", "Legendary", "poop", "POOP", C(255, 200, 30), C(255, 236, 140), "cash", "luck", { face = true, fx = "gold" })
-- Mythic
P("galaxy_cow", "Galaxy Cow", "Mythic", "cow", "COW", C(30, 20, 90), C(180, 90, 255), "cash", "luck", { fx = "cosmic", horns = true, spots = true })
P("lava_dog", "Lava Hound", "Mythic", "dog", "DOG", C(60, 20, 20), C(255, 100, 20), "power", "speed", { fx = "fire" })
P("samosa_dragon", "Samosa Dragon", "Mythic", "dragon", "DRG", C(230, 160, 50), C(255, 220, 120), "power", "cash", { fx = "fire", wings = true })
P("chai_cat_nado", "Chai-nado Cat", "Mythic", "cat", "CAT", C(150, 90, 50), C(255, 240, 220), "speed", "xp", { fx = "storm" })
P("frost_monkey", "Frost Monkey", "Mythic", "monkey", "MNK", C(150, 220, 255), C(240, 250, 255), "luck", "xp", { fx = "ice" })
-- Supreme
P("diamond_cow", "Diamond Cow", "Supreme", "cow", "COW", C(160, 245, 255), C(255, 255, 255), "cash", "luck", { fx = "diamond", horns = true })
P("dhoom_dragon", "Dhoom Dragon", "Supreme", "dragon", "DRG", C(40, 20, 90), C(255, 70, 110), "power", "cash", { fx = "cosmic", wings = true })
P("billionaire_peacock", "Billionaire Peacock", "Supreme", "peacock", "PCK", C(255, 210, 60), C(30, 200, 140), "cash", "xp", { fx = "gold" })
P("phoenix", "Mumbai Phoenix", "Supreme", "bird", "PHX", C(255, 100, 30), C(255, 230, 80), "power", "luck", { fx = "fire", wings = true })
P("cosmic_crow", "Cosmic Crow", "Supreme", "bird", "CROW", C(20, 14, 50), C(120, 230, 255), "luck", "speed", { fx = "cosmic" })
-- Impossible
P("diamond_poop_king", "Diamond Poop King", "Impossible", "poop", "POOP", C(160, 245, 255), C(255, 255, 255), "cash", "luck", { face = true, fx = "diamond", crown = true })
P("infinity_cow", "Infinity Cow", "Impossible", "cow", "COW", C(255, 255, 255), C(255, 255, 255), "cash", "xp", { fx = "rainbow", horns = true, crown = true, wings = true })
P("glitch_hound", "Glitch Hound", "Impossible", "dog", "DOG", C(20, 20, 20), C(40, 255, 120), "luck", "power", { fx = "glitch", crown = true })

PetDefs.List = list
PetDefs.ById = {}
for _, d in list do
	PetDefs.ById[d.id] = d
end

-- Season exclusives (never from the wheel)
PetDefs.ById.local_pup = { id = "local_pup", name = "Local Train Pup", rarity = "Rare", species = "dog", emoji = "DOG", c1 = C(230, 60, 60), c2 = C(250, 250, 250), perk = "speed", perk2 = "cash", fx = "sparkle", exclusive = true }
PetDefs.ById.season_cow = { id = "season_cow", name = "Season 1 Cow", rarity = "Legendary", species = "cow", emoji = "COW", c1 = C(255, 120, 30), c2 = C(255, 230, 120), perk = "cash", perk2 = "xp", fx = "rainbow", horns = true, exclusive = true }
PetDefs.ById.season_supreme = { id = "season_supreme", name = "Mumbai Monsoon Dragon", rarity = "Supreme", species = "dragon", emoji = "DRG", c1 = C(40, 90, 200), c2 = C(140, 230, 255), perk = "cash", perk2 = "luck", fx = "storm", wings = true, exclusive = true }

function PetDefs.rarity(id)
	return PetDefs.Rarities[PetDefs.RarityIndex[id] or 1]
end

-- value of one perk of a pet, in percent
function PetDefs.perkValue(def, which)
	local kind = which == 2 and def.perk2 or def.perk
	if not kind then
		return nil, 0
	end
	local pd = PetDefs.Perks[kind]
	local v = pd.base * PetDefs.rarity(def.rarity).scale * (which == 2 and 0.6 or 1)
	return kind, math.min(v, pd.cap)
end

function PetDefs.perkLines(def)
	local out = {}
	local seen = {}
	for w = 1, 2 do
		local kind, v = PetDefs.perkValue(def, w)
		if kind and not seen[kind] then
			seen[kind] = true
			table.insert(out, string.format(PetDefs.Perks[kind].text, math.floor(v + 0.5)))
		end
	end
	return out
end

-- rough rupee worth, used for release and trade warnings
function PetDefs.worth(def)
	local r = PetDefs.rarity(def.rarity)
	return math.floor(200 * r.scale ^ 2)
end

return PetDefs
