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
	buff: { speed: number?, jump: number?, power: number?, secs: number }?,
	aoe: { radius: number, stun: number }?,
	opens: boolean?,
	passive: number?, -- rupees per minute while you own it (also earns offline)
	gag: string?, weapon: string?, eventOnly: boolean?,
}

-- buff.speed = walk speed multiplier, buff.jump = jump multiplier, buff.power = chappal/puri/blast strength
Config.Items = {
	-- Common
	samosa = { name = "Samosa", emoji = "🥟", rarity = "Common", value = 10, use = "Eat", buff = { speed = 1.3, secs = 5 } },
	chai_glass = { name = "Hot Chai", emoji = "🍵", rarity = "Common", value = 8, use = "Eat", buff = { speed = 1.2, jump = 1.2, secs = 6 } },
	cricket_ball = { name = "Cricket Ball", emoji = "🏏", rarity = "Common", value = 12, use = "Use", buff = { power = 1.3, secs = 10 } },
	old_newspaper = { name = "Old Newspaper", emoji = "📰", rarity = "Common", value = 5 },
	-- Uncommon
	vada_pav = { name = "Vada Pav", emoji = "🍔", rarity = "Uncommon", value = 30, use = "Eat", buff = { speed = 1.5, secs = 6 } },
	masala_soda = { name = "Masala Soda", emoji = "🥤", rarity = "Uncommon", value = 35, use = "Eat", buff = { jump = 1.8, secs = 10 } },
	kite = { name = "Rooftop Kite", emoji = "🪁", rarity = "Uncommon", value = 40, use = "Use", buff = { jump = 3, secs = 8 } },
	whoopee_cushion = { name = "Whoopee Cushion", emoji = "💨", rarity = "Uncommon", value = 45, use = "Use", gag = "whoopee" },
	red_chili = { name = "Fiery Chili Powder", emoji = "🌶️", rarity = "Uncommon", value = 45, use = "Eat", buff = { power = 1.6, jump = 1.3, secs = 15 } },
	-- Rare
	butter_chicken = { name = "Butter Chicken", emoji = "🍗", rarity = "Rare", value = 150, use = "Eat", buff = { speed = 3, secs = 12 } }, -- eat it and ZOOM
	jalebi_tower = { name = "Jalebi Tower", emoji = "🍯", rarity = "Rare", value = 120, use = "Eat", buff = { speed = 1.8, jump = 1.5, secs = 8 } },
	tiffin_box = { name = "Dabbawala Tiffin", emoji = "🍱", rarity = "Rare", value = 100, use = "Use", opens = true },
	masala_bomb = { name = "Masala Bomb", emoji = "💥", rarity = "Rare", value = 140, use = "Use", aoe = { radius = 12, stun = 2 } },
	-- Epic
	golden_mango = { name = "Golden Mango", emoji = "🥭", rarity = "Epic", value = 500, use = "Eat", buff = { speed = 2, jump = 2, power = 2, secs = 20 } },
	vintage_bat = { name = "Vintage Cricket Bat", emoji = "🏏", rarity = "Epic", value = 450, use = "Use", buff = { power = 2.2, secs = 30 } },
	dhol = { name = "Festival Dhol", emoji = "🥁", rarity = "Epic", value = 400, use = "Use", aoe = { radius = 28, stun = 1.5 } },
	pani_puri_blaster = { name = "Spicy Pani Puri Blaster", emoji = "🔫", rarity = "Epic", value = 600, weapon = "puri" },
	-- Legendary
	nokia_3310 = { name = "Old Nokia 3310", emoji = "📱", rarity = "Legendary", value = 2000, passive = 30 },
	raja_pearl = { name = "River Raja's Golden Pearl", emoji = "🦪", rarity = "Legendary", value = 10000, eventOnly = true },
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

-- Timed world boss: River Raja rises from the Goods River
Config.EVENT_FIRST_DELAY = 180 -- seconds after server start before the first countdown
Config.EVENT_COUNTDOWN = 60
Config.EVENT_WALK_SECONDS = 300 -- he roams this long (or until beaten), then drops the pearl
Config.EVENT_INTERVAL = 900 -- seconds between events
Config.EVENT_FOLLOW_TIP = 40 -- rupees tipped every 15s to players near him

-- Wandering cows
Config.COW_COUNT = 4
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
