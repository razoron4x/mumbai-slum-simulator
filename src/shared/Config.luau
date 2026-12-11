-- All the game's tuning numbers and content live here. Tweak freely!

local Config = {}

Config.GAME_TITLE = "MUMBAI HUSTLE TO BILLIONAIRE" -- in-game wording stays moderation-safe
Config.START_RUPEES = 50
Config.BAG_COOLDOWN = 10 -- seconds between garbage bags per player
Config.MAX_OFFLINE_SECONDS = 12 * 3600
Config.BAZAAR_TAX = 0.05

-- Cart / stall / shop upgrade ladder (tier index = player's tier)
Config.Tiers = {
	{ name = "Chai Cart Kid", cost = 0, serve = 10 },
	{ name = "Street Stall Boss", cost = 500, serve = 25 },
	{ name = "Market Mogul", cost = 5000, serve = 70 },
}

-- Defenses
Config.LOCK_COST = 200
Config.LOCK_PICKS = 3 -- snatch attempts needed to pick a padlock
Config.LOCK_PICK_RESET = 20 -- seconds before pick progress resets
Config.GUARD_COST = 400
Config.GUARD_BLOCK_CHANCE = 0.7

-- Combat (cartoon slapstick only)
Config.SNATCH_COOLDOWN = 4
Config.CHAPPAL_COOLDOWN = 3
Config.CHAPPAL_SPEED = 90
Config.STUN_SECONDS = 3
Config.HOME_SAFE_RADIUS = 28 -- no item drops from stuns near your own cart
Config.CHOR_MARK_SECONDS = 10

-- Rarity tiers. weight = chance a garbage bag rolls this tier.
Config.Rarities = {
	Common = { order = 1, weight = 62, color = Color3.fromRGB(240, 240, 240), reveal = "Nice." },
	Uncommon = { order = 2, weight = 25, color = Color3.fromRGB(80, 220, 110), reveal = "Ooh, shiny!" },
	Rare = { order = 3, weight = 9, color = Color3.fromRGB(70, 150, 255), reveal = "RARE FIND!" },
	Epic = { order = 4, weight = 3.5, color = Color3.fromRGB(190, 90, 255), reveal = "EPIC!! DHOL TIME!" },
	Legendary = { order = 5, weight = 0.5, color = Color3.fromRGB(255, 205, 40), reveal = "LEGENDARY!!!" },
}

export type ItemDef = {
	name: string,
	emoji: string,
	rarity: string,
	value: number,
	use: string?, -- "Eat" or "Use": shows a button in the stash
	buff: { speed: number?, jump: number?, power: number?, luck: boolean?, secs: number }?,
	aoe: { radius: number, stun: number }?,
	opens: boolean?,
	passive: number?, -- rupees per minute while you own it (also earns offline)
	gag: string?, weapon: string?, eventOnly: boolean?, scrap: boolean?, ticket: boolean?, tummy: number?, pouch: { number }?, mystery: boolean?,
}

-- buff.speed = walk speed multiplier, buff.jump = jump multiplier, buff.power = chappal/puri/blast strength
Config.Items = {
	-- Common
	samosa = { name = "Samosa", emoji = "🥟", rarity = "Common", value = 10, use = "Eat", buff = { speed = 1.3, secs = 5 } },
	chai_glass = { name = "Hot Chai", emoji = "🍵", rarity = "Common", value = 8, use = "Eat", buff = { speed = 1.2, jump = 1.2, secs = 6 } },
	cricket_ball = { name = "Cricket Ball", emoji = "🏏", rarity = "Common", value = 12, use = "Use", buff = { power = 1.3, secs = 10 } },
	old_newspaper = { name = "Old Newspaper", emoji = "📰", rarity = "Common", value = 5, scrap = true },
	scrap_metal = { name = "Scrap Metal", emoji = "🔩", rarity = "Common", value = 14, scrap = true },
	bottle_bundle = { name = "Bottle Bundle", emoji = "🍾", rarity = "Common", value = 12, scrap = true },
	cardboard_bundle = { name = "Cardboard Bundle", emoji = "📦", rarity = "Common", value = 9, scrap = true },
	marigold_garland = { name = "Marigold Garland", emoji = "💐", rarity = "Common", value = 18, use = "Use", buff = { luck = true, secs = 30 } },
	rupee_pouch = { name = "Rupee Pouch", emoji = "👛", rarity = "Common", value = 20, use = "Use", pouch = { 30, 90 } },
	turmeric = { name = "Turmeric Pinch", emoji = "🟡", rarity = "Common", value = 20, use = "Use", buff = { power = 1.2, speed = 1.1, secs = 8 } },
	black_pepper = { name = "Black Pepper", emoji = "⚫", rarity = "Common", value = 16, use = "Use", buff = { power = 1.3, secs = 8 }, tummy = 0.05 },
	day_old_curry = { name = "Day-Old Curry", emoji = "🥣", rarity = "Common", value = 6, use = "Eat", buff = { secs = 1 }, tummy = 1 },
	rusty_knife = { name = "Rusty Knife", emoji = "🔪", rarity = "Uncommon", value = 60, use = "Use", buff = { power = 1.4, secs = 20 } }, -- fished out of the river clogs
	-- Uncommon
	cardamom = { name = "Cardamom Pods", emoji = "🫛", rarity = "Uncommon", value = 50, use = "Use", buff = { jump = 1.5, speed = 1.2, secs = 10 } },
	paneer_curry = { name = "Paneer Curry", emoji = "🍛", rarity = "Uncommon", value = 60, use = "Eat", buff = { speed = 1.6, secs = 12 }, tummy = 0.1 },
	dal_curry = { name = "Dal Curry", emoji = "🍲", rarity = "Uncommon", value = 45, use = "Eat", buff = { jump = 2, secs = 12 }, tummy = 0.1 },
	copper_wire = { name = "Copper Wire", emoji = "🧵", rarity = "Uncommon", value = 55, scrap = true },
	bazaar_ticket = { name = "Bazaar Ticket", emoji = "🎟️", rarity = "Uncommon", value = 25, ticket = true },
	vada_pav = { name = "Vada Pav", emoji = "🍔", rarity = "Uncommon", value = 30, use = "Eat", buff = { speed = 1.5, secs = 6 } },
	masala_soda = { name = "Masala Soda", emoji = "🥤", rarity = "Uncommon", value = 35, use = "Eat", buff = { jump = 1.8, secs = 10 } },
	kite = { name = "Rooftop Kite", emoji = "🪁", rarity = "Uncommon", value = 40, use = "Use", buff = { jump = 3, secs = 8 } },
	whoopee_cushion = { name = "Whoopee Cushion", emoji = "💨", rarity = "Uncommon", value = 45, use = "Use", gag = "whoopee" },
	red_chili = { name = "Fiery Chili Powder", emoji = "🌶️", rarity = "Uncommon", value = 45, use = "Eat", buff = { power = 1.6, jump = 1.3, secs = 15 } },
	-- Rare
	gold_coin = { name = "Gold Coin", emoji = "🪙", rarity = "Rare", value = 300 },
	us_dollar = { name = "US Dollar", emoji = "💵", rarity = "Rare", value = 450 },
	saffron = { name = "Saffron Threads", emoji = "🧡", rarity = "Rare", value = 220, use = "Use", buff = { power = 1.6, speed = 1.3, jump = 1.3, secs = 12 } },
	chicken_curry = { name = "Chicken Curry", emoji = "🍗", rarity = "Rare", value = 110, use = "Eat", buff = { speed = 1.4, power = 1.4, secs = 12 }, tummy = 0.1 },
	fish_curry = { name = "Coconut Fish Curry", emoji = "🐟", rarity = "Rare", value = 120, use = "Eat", buff = { speed = 1.5, jump = 1.5, secs = 10 }, tummy = 0.1 },
	vindaloo = { name = "Fiery Vindaloo", emoji = "🔥", rarity = "Rare", value = 130, use = "Eat", buff = { power = 2.2, secs = 12 }, tummy = 0.25 },
	butter_chicken = { name = "Butter Chicken", emoji = "🍗", rarity = "Rare", value = 150, use = "Eat", buff = { speed = 3, secs = 12 } }, -- eat it and ZOOM
	jalebi_tower = { name = "Jalebi Tower", emoji = "🍯", rarity = "Rare", value = 120, use = "Eat", buff = { speed = 1.8, jump = 1.5, secs = 8 } },
	tiffin_box = { name = "Dabbawala Tiffin", emoji = "🍱", rarity = "Rare", value = 100, use = "Use", opens = true },
	masala_bomb = { name = "Masala Bomb", emoji = "💥", rarity = "Rare", value = 140, use = "Use", aoe = { radius = 12, stun = 2 } },
	-- Epic
	gold_bar = { name = "Gold Bar", emoji = "🥇", rarity = "Epic", value = 1200 },
	dollar_stack = { name = "Stack of US Dollars", emoji = "💸", rarity = "Epic", value = 1500 },
	mystery_curry = { name = "Mystery Curry", emoji = "❓", rarity = "Epic", value = 300, use = "Eat", mystery = true },
	golden_mango = { name = "Golden Mango", emoji = "🥭", rarity = "Epic", value = 500, use = "Eat", buff = { speed = 2, jump = 2, power = 2, secs = 20 } },
	vintage_bat = { name = "Vintage Cricket Bat", emoji = "🏏", rarity = "Epic", value = 450, use = "Use", buff = { power = 2.2, secs = 30 } },
	dhol = { name = "Festival Dhol", emoji = "🥁", rarity = "Epic", value = 400, use = "Use", aoe = { radius = 28, stun = 1.5 } },
	pani_puri_blaster = { name = "Spicy Pani Puri Blaster", emoji = "🔫", rarity = "Epic", value = 600, weapon = "puri" },
	-- Legendary
	nokia_3310 = { name = "Old Nokia 3310", emoji = "📱", rarity = "Legendary", value = 2000, passive = 30 },
	raja_pearl = { name = "River Raja's Golden Pearl", emoji = "🦪", rarity = "Legendary", value = 10000, eventOnly = true },
	butter_launcher = { name = "Butter Chicken Launcher", emoji = "🍗", rarity = "Legendary", value = 3000, weapon = "butter" },
	golden_rickshaw = { name = "Golden Rickshaw", emoji = "🛺", rarity = "Legendary", value = 5000, passive = 15 },
}

-- Optional PBR textures. Leave empty to use Roblox's built-in 2022 materials. When you upload CC0 images
-- (see TEXTURES.md), paste their asset IDs here and the game builds MaterialVariants from them.
Config.Textures = {
	GarbageBag = { base = "SmoothPlastic", tile = 4, ColorMap = "", NormalMap = "", RoughnessMap = "", MetalnessMap = "" },
	RustMetal = { base = "CorrodedMetal", tile = 6, ColorMap = "", NormalMap = "", RoughnessMap = "", MetalnessMap = "" },
	RottenWood = { base = "WoodPlanks", tile = 6, ColorMap = "", NormalMap = "", RoughnessMap = "", MetalnessMap = "" },
	MoldyConcrete = { base = "Concrete", tile = 8, ColorMap = "", NormalMap = "", RoughnessMap = "", MetalnessMap = "" },
	CrackedGlass = { base = "Glass", tile = 6, ColorMap = "", NormalMap = "", RoughnessMap = "", MetalnessMap = "" },
}

-- ===== Progression =====
Config.RAGPICKER_BONUS = 1.5 -- rag-pickers pay 50% more for scrap
function Config.xpForLevel(level)
	return math.floor(40 * level ^ 1.6)
end
Config.MAX_LEVEL = 50
Config.LEVEL_REWARD = 60 -- rupees per level reached x level
Config.DEATH_DROP_CAP = 25 -- max pickups spawned when you die
Config.VAULT_RADIUS = 30
Config.CALLCENTER_LEVEL = 8 -- level needed to enter Call Center Row
Config.ZAP_DAMAGE = 7 -- electric wire zap (never lethal)
Config.AUTOS_ENABLED = false -- auto-rickshaw traffic + potholes, off for now
Config.SPIN_COST = 1 -- Bazaar Tickets. Tickets are earned in game only, never sold for Robux.
Config.THUG_HP = 40
Config.GANGLEADER_HP = 80

-- Fighting styles (unlocked by the guru's spin)
Config.Styles = {
	brawl = { name = "Street Brawl", emoji = "👊", range = 6.5, damage = 9, cooldown = 0.7, stun = 1.2, fling = 40, blurb = "Basic scrapping" },
	kalari = { name = "Kalaripayattu", emoji = "🦵", range = 7.5, damage = 12, cooldown = 0.45, stun = 1.4, fling = 55, blurb = "Fast kicks, leaping finisher" },
	gatka = { name = "Gatka (stick)", emoji = "🪵", range = 10, damage = 16, cooldown = 0.85, stun = 2.2, fling = 45, blurb = "Long reach, heavy stick hits" },
}
-- Spin prizes. weight = relative chance. kind: item or style or xp
Config.ArmsPool = {
	{ kind = "item", key = "masala_bomb", weight = 30 },
	{ kind = "item", key = "red_chili", weight = 24 },
	{ kind = "item", key = "pani_puri_blaster", weight = 9 },
	{ kind = "item", key = "dhol", weight = 8 },
	{ kind = "item", key = "vintage_bat", weight = 9 },
	{ kind = "item", key = "golden_mango", weight = 4 },
	{ kind = "item", key = "butter_launcher", weight = 3 },
	{ kind = "item", key = "cricket_ball", weight = 13 },
}
Config.GuruPool = {
	{ kind = "style", key = "kalari", weight = 40 },
	{ kind = "style", key = "gatka", weight = 35 },
	{ kind = "xp", key = "300", amount = 300, weight = 25 },
}

-- Curry dealer: pay rupees to roll. Odds are shown in the UI. Curries are limited consumables.
Config.CURRY_COST = 100
Config.CurryOdds = {
	{ group = "Good", weight = 55, text = "A buff curry (speed, jump, damage)" },
	{ group = "Bad", weight = 25, text = "Day-Old Curry: Tummy Trouble guaranteed" },
	{ group = "Mystery", weight = 20, text = "Mystery Curry: may give SUPER powers or nasty effects" },
}
Config.CurryGood = { paneer_curry = 15, dal_curry = 12, chicken_curry = 12, fish_curry = 8, vindaloo = 8 }
Config.MysteryOdds = "Mystery outcome when eaten: 40% SUPER (speed/jump/power x3), 30% mild buff, 30% Tummy Trouble"
Config.CURRY_STOCK = 6
Config.CURRY_RESTOCK = 30 -- seconds per +1 stock

-- Tummy Trouble: slow + small damage over time + comic puffs (never lethal)
Config.TUMMY = { speed = 0.55, secs = 9, ticks = 5, damage = 3 }

-- Character creation presets
Config.FirstNames = { "Aarav", "Vihaan", "Aditya", "Arjun", "Rohan", "Kabir", "Ishaan", "Rahul", "Vikram", "Karan", "Priya", "Ananya", "Diya", "Meera", "Kavya", "Sneha", "Isha", "Pooja", "Riya", "Neha" }
Config.LastNames = { "Sharma", "Patil", "Deshmukh", "Iyer", "Nair", "Reddy", "Khan", "Singh", "Gupta", "Joshi", "Kulkarni", "Mehta", "Shah", "Das", "Banerjee", "Chavan", "Pawar", "Bhatt", "Kapoor", "Malhotra" }
Config.SkinTones = {
	Color3.fromRGB(92, 58, 32), Color3.fromRGB(110, 70, 40), Color3.fromRGB(141, 85, 36), Color3.fromRGB(165, 105, 58),
	Color3.fromRGB(190, 128, 72), Color3.fromRGB(214, 160, 100), Color3.fromRGB(235, 185, 125),
}
Config.Builds = { "thin", "average", "heavy", "veryheavy" }
Config.Hairs = { "short", "long", "bun", "dreads", "bald" }
Config.Beards = { "none", "stubble", "mustache", "full", "big", "long" }
Config.Faces = { "plain", "glasses", "sunglasses", "gap-tooth grin" }

-- Clothing shop (a rupee sink). slot = top / bottom / head / extra
Config.Wardrobe = {
	{ id = "kurta_white", slot = "top", label = "White Kurta", price = 80, cfg = { top = "kurta", topColor = Color3.fromRGB(240, 238, 230) } },
	{ id = "kurta_red", slot = "top", label = "Red Kurta", price = 120, cfg = { top = "kurta", topColor = Color3.fromRGB(190, 40, 50) } },
	{ id = "kurta_blue", slot = "top", label = "Indigo Kurta", price = 120, cfg = { top = "kurta", topColor = Color3.fromRGB(40, 70, 150) } },
	{ id = "vest_white", slot = "top", label = "Cotton Vest", price = 40, cfg = { top = "vest", topColor = Color3.fromRGB(240, 240, 235) } },
	{ id = "sari_green", slot = "top", label = "Green Sari", price = 220, cfg = { top = "sari", topColor = Color3.fromRGB(40, 140, 100), blouse = Color3.fromRGB(230, 190, 60), bottom = "sari" } },
	{ id = "sari_magenta", slot = "top", label = "Magenta Sari", price = 240, cfg = { top = "sari", topColor = Color3.fromRGB(200, 40, 120), blouse = Color3.fromRGB(240, 220, 130), bottom = "sari" } },
	{ id = "sari_gold", slot = "top", label = "Festival Gold Sari", price = 600, cfg = { top = "sari", topColor = Color3.fromRGB(235, 190, 50), blouse = Color3.fromRGB(150, 30, 60), bottom = "sari" } },
	{ id = "dhoti_white", slot = "bottom", label = "White Dhoti", price = 70, cfg = { bottom = "dhoti", bottomColor = Color3.fromRGB(240, 238, 230) } },
	{ id = "trousers_dark", slot = "bottom", label = "Dark Trousers", price = 60, cfg = { bottom = "trousers", bottomColor = Color3.fromRGB(40, 40, 50) } },
	{ id = "shorts_khaki", slot = "bottom", label = "Khaki Shorts", price = 35, cfg = { bottom = "shorts", bottomColor = Color3.fromRGB(150, 130, 90) } },
	{ id = "turban_orange", slot = "head", label = "Orange Turban", price = 150, cfg = { head = "turban", headColor = Color3.fromRGB(230, 120, 30) } },
	{ id = "turban_blue", slot = "head", label = "Blue Turban", price = 150, cfg = { head = "turban", headColor = Color3.fromRGB(40, 90, 170) } },
	{ id = "turban_white", slot = "head", label = "White Turban", price = 150, cfg = { head = "turban", headColor = Color3.fromRGB(240, 240, 235) } },
	{ id = "cap_black", slot = "head", label = "Black Cap", price = 50, cfg = { head = "cap", headColor = Color3.fromRGB(30, 30, 34) } },
	{ id = "bandana_red", slot = "head", label = "Red Bandana", price = 45, cfg = { head = "bandana", headColor = Color3.fromRGB(200, 30, 40) } },
	{ id = "chain_gold", slot = "extra", label = "Gold Chain", price = 300, cfg = { chain = true } },
	{ id = "shades", slot = "extra", label = "Sunglasses", price = 90, cfg = { sunglasses = true } },
}

-- Timed world boss: River Raja rises from the Goods River
Config.EVENT_FIRST_DELAY = 180 -- seconds after server start before the first countdown
Config.EVENT_COUNTDOWN = 60
Config.EVENT_WALK_SECONDS = 300 -- he roams this long (or until beaten), then drops the pearl
Config.EVENT_INTERVAL = 900 -- seconds between events
Config.EVENT_FOLLOW_TIP = 40 -- rupees tipped every 15s to players near him

-- Wandering cows
Config.COW_COUNT = 4
Config.WALKERS = 520 -- street crowd size (animations only run near players, so this stays cheap)
Config.BEGGARS = 30
Config.GOLDEN_COW_INTERVAL = 240
Config.GOLDEN_COW_LIFETIME = 100

-- Scrapyard digging: every Nth dig rolls a Rare-or-better item
Config.DIG_COOLDOWN = 3
Config.DIG_JACKPOT_EVERY = 5

-- Funny lines
Config.CustomerLines = {
	"One cutting chai, bhaiya! Make it dramatic.",
	"Is this chai or lava? Perfect, give me two.",
	"Cricket match is on! I need chai and an excuse.",
	"Strong chai please. My boss is a pigeon today.",
	"Extra ginger! I have a very important nap soon.",
	"Chai fast! The auto driver is circling me.",
	"I came for chai, I stayed for the drama.",
	"My cow wants chai too. She is waiting outside.",
	"Chai, no sugar. I am sweet enough, bhaiya.",
}

Config.TraderLines = {
	good = {
		"Arre wah! You just won the haggle of the century!",
		"HAGGLE WIN! My uncle will never believe this!",
		"Take it all! I am too emotional to bargain!",
	},
	normal = {
		"Fair price, fair chai. Done deal!",
		"Hmm... this is good stuff. Take your rupees!",
		"Deal! But I am telling my wife I lost money.",
	},
	bad = {
		"Pappu drives a hard bargain today, my friend!",
		"The market is slow, bhaiya. Take it or leave it!",
	},
}

Config.SnatcherLines = { "Cricket ball boy strikes!", "Catch me if you can!", "Sorry bhaiya, ball practice!" }

-- Built-in Roblox sounds so it works with zero setup. Swap in Creator Store IDs
-- (e.g. "rbxassetid://1234567") for a real dhol beat, coin shower, cow moo, etc.
Config.Sounds = {
	coin = "rbxasset://sounds/electronicpingshort.wav",
	reveal = "rbxasset://sounds/victory.wav",
	epic = "rbxasset://sounds/bass.wav",
	oof = "rbxasset://sounds/uuhhh.mp3",
	alarm = "rbxasset://sounds/impact_water.mp3",
	fart = "rbxasset://sounds/bass.wav", -- placeholder: swap for a cartoon whoopee sound ID
}

return Config
