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
	Epic = { order = 4, weight = 3.5, color = Color3.fromRGB(190, 90, 255), reveal = "EPIC! DHOL TIME!" },
	Legendary = { order = 5, weight = 0.5, color = Color3.fromRGB(255, 205, 40), reveal = "LEGENDARY!" },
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
	gag: string?, weapon: string?, eventOnly: boolean?, scrap: boolean?, ticket: boolean?, tummy: number?, pouch: { number }?, mystery: boolean?, food: boolean?, dung: boolean?, glove: boolean?, knife: boolean?,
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
	-- Gameplay round items
	smartphone = { name = "Smartphone", emoji = "📲", rarity = "Epic", value = 800, passive = 12 },
	golden_glove = { name = "Golden Boxing Glove", emoji = "🥊", rarity = "Epic", value = 900, glove = true },
	knife = { name = "Rusty Knife", emoji = "🔪", rarity = "Rare", value = 140, knife = true },
	dung_patty = { name = "Cow Dung Patty", emoji = "🟤", rarity = "Common", value = 5, dung = true },
	stale_roti = { name = "Stale Roti", emoji = "🫓", rarity = "Common", value = 4, food = true },
	bruised_banana = { name = "Bruised Banana", emoji = "🍌", rarity = "Common", value = 5, food = true },
	dayold_samosa = { name = "Day-Old Samosa", emoji = "🥟", rarity = "Common", value = 7, food = true },
	spilled_biryani = { name = "Rescued Biryani", emoji = "🍚", rarity = "Uncommon", value = 18, food = true },
	brass_knuckles = { name = "Brass Knuckles", emoji = "🥊", rarity = "Uncommon", value = 90, knife = true },
	lathi = { name = "Police-Style Lathi", emoji = "🏑", rarity = "Rare", value = 160, knife = true },
	kukri = { name = "Curved Kukri", emoji = "🗡️", rarity = "Epic", value = 520, knife = true },
	golden_kukri = { name = "Golden Kukri", emoji = "⚔️", rarity = "Legendary", value = 2600, knife = true },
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
Config.DailyQuests = {
	{ id = "bags", text = "Bag Goblin: open 6 garbage bags", ev = "bag", need = 6, rupees = 150, xp = 80 },
	{ id = "sell", text = "Certified Scammer (legal): sell 4 times", ev = "sold", need = 4, rupees = 140, xp = 70 },
	{ id = "bins", text = "Bin Diver: search 5 bins", ev = "bin", need = 5, rupees = 120, xp = 60 },
	{ id = "ko", text = "Chappal Therapy: knock out 2 thugs", ev = "ko", need = 2, rupees = 220, xp = 110 },
	{ id = "serve", text = "Uncle Hydration: serve 8 customers", ev = "served", need = 8, rupees = 130, xp = 60 },
	{ id = "dig", text = "Trust Me Bro: dig 6 junk piles", ev = "dig", need = 6, rupees = 150, xp = 70 },
	{ id = "dung", text = "Stinky Business: sell 4 patties", ev = "dungsold", need = 4, rupees = 130, xp = 60 },
	{ id = "temple", text = "Aura Recharge: visit a temple", ev = "temple", need = 1, rupees = 100, xp = 50 },
}
Config.REBIRTH_COST = 20000 -- x (rebirths + 1), requires the top tier
Config.REBIRTH_BONUS = 0.25 -- permanent income multiplier per rebirth
Config.STAT_NAMES = { str = "Power", hp = "Health", def = "Defense", ability = "Ability", luck = "Karma", med = "Meditation", aura = "Aura Time" }
Config.STAT_ORDER = { "str", "hp", "def", "ability", "luck", "med", "aura" }
Config.STAT_MAX = { aura = 5 } -- everything else caps at 30
Config.STAT_BLURB = {
	str = "+4% damage per point",
	hp = "+5 max health per point",
	def = "-3% damage taken per point",
	ability = "-3% cooldown on your special per point",
	luck = "Rarer loot from everything you open",
	med = "Heal faster while meditating (P)",
	aura = "+10s of aura per level (X to switch it on)",
}
Config.ARENA_REWARD = 150 -- base rupees for an arena win (scales with arena rank)
Config.WeaponMult = { knife = 1.5, brass_knuckles = 1.3, lathi = 1.4, kukri = 1.8, golden_kukri = 2.5 } -- best weapon in your stash boosts melee
Config.POISON_SECS = { hazardous = 1200, dangerous = 2100 } -- seconds of continuous exposure to die (5x slower, Aaron)
Config.ZONE_NAMES = { hazardous = "☣ HAZARDOUS AIR: poison + rare loot", dangerous = "⚠ Dangerous air: slow poison", normal = "Air OK" }
-- Aura tier (0 none, 1 Common .. 5 Legendary) vs polluted air. Every aura slows the poison; stronger ones stop it.
-- Damage multipliers by air tier. 0 = fully protected. Green (2) clears dangerous air, Rare (3) and up clear hazardous air.
Config.AURA_RESIST = {
	dangerous = { [0] = 1, 0.6, 0, 0, 0, 0 },
	hazardous = { [0] = 1, 0.7, 0.4, 0, 0, 0 },
}
Config.AURA_NAMES = { [0] = "no aura", "a Common aura", "an Uncommon (green) aura", "a Rare aura", "an Epic aura", "a Legendary aura" }
-- need = the aura tier that fully protects you in that air
Config.AURA_NEED = { dangerous = 2, hazardous = 3 }
Config.AURA_LEGEND_REGEN = 0.004 -- Legendary heals this fraction of max health per second in toxic air
Config.RUPEE_SPIN = { weapons = 350, fashion = 500, ability = 600 }
Config.CREW_COST = 400 -- x (crew size + 1)
Config.CREW_MAX = 3
-- Flip-phone delivery: order a vendor who walks to you after DELIVERY_WAIT seconds, stays DELIVERY_STAY
-- seconds, then leaves. fee is paid on ordering on top of the normal price. cd = per-service cooldown (secs).
-- Fees are high and cooldowns long on purpose, so the Spin Bazaar stays the better deal.
Config.DELIVERY_WAIT = 60
Config.DELIVERY_STAY = 45
Config.DELIVERY = {
	{ id = "arms", kind = "spin", emoji = "🎯", name = "Arms Dealer", fee = 250, cd = 300, desc = "Bazaar Ticket spin on the spot (no free spin)" },
	{ id = "guru", kind = "spin", emoji = "🥋", name = "Martial-Arts Guru", fee = 300, cd = 300, desc = "Fighting-style spin on the spot" },
	{ id = "weapons", kind = "spin", emoji = "🗡️", name = "Weapon Walla", fee = 500, cd = 300, desc = "Weapon spin on the spot" },
	{ id = "fashion", kind = "spin", emoji = "💎", name = "Boutique Begum", fee = 700, cd = 300, desc = "Ultra-rare fashion spin" },
	{ id = "ability", kind = "spin", emoji = "⚡", name = "Swami of Special Powers", fee = 800, cd = 300, desc = "Special ability spin" },
	{ id = "crew", kind = "crew", emoji = "🤝", name = "Gangster for Hire", fee = 200, cd = 240, desc = "A recruiter brings a new crew member (crew price extra)" },
	{ id = "tailor", kind = "tailor", emoji = "🧵", name = "Fashion Tailor", fee = 150, cd = 120, desc = "The clothes shop comes to you" },
}
Config.FOOD_BONUS = 3 -- bazaar owners pay x3 for scavenged food
Config.DUNG_BONUS = 3.5 -- dung-cake seller multiplier
Config.ZAP_DAMAGE = 7 -- electric wire zap (never lethal)
Config.AUTOS_ENABLED = false -- auto-rickshaw traffic + potholes, off for now
Config.SPIN_COST = 1 -- Bazaar Tickets. Tickets are earned in game only, never sold for Robux.
Config.THUG_HP = 40
Config.GANGLEADER_HP = 80

-- Fighting styles (unlocked by the guru's spin)
Config.Styles = {
	brawl = { name = "Street Brawl", emoji = "👊", range = 6.5, damage = 9, cooldown = 0.7, stun = 1.2, fling = 40, blurb = "Basic scrapping, 3-hit combo" },
	kalari = { name = "Kalaripayattu", emoji = "🦵", range = 7.5, damage = 12, cooldown = 0.45, stun = 1.4, fling = 55, blurb = "Fast kicks, leaping finisher" },
	gatka = { name = "Gatka (stick)", emoji = "🪵", range = 10, damage = 16, cooldown = 0.85, stun = 2.2, fling = 45, blurb = "Long reach, heavy stick hits" },
	pehlwani = { name = "Pehlwani Wrestling", emoji = "🤼", range = 6, damage = 22, cooldown = 1.1, stun = 2.6, fling = 70, blurb = "Slow, huge slams" },
	mallakhamb = { name = "Mallakhamb Spin", emoji = "🌀", range = 9, damage = 14, cooldown = 0.7, stun = 1.6, fling = 60, blurb = "Whirling pole spin hits everyone around you", special = "spin" },
	kabaddi = { name = "Kabaddi Dash", emoji = "🏃", range = 14, damage = 15, cooldown = 1.0, stun = 1.8, fling = 50, blurb = "Chant and dash through enemies", special = "dash" },
	vfx_editor = { name = "VFX Editor", emoji = "🎬", range = 60, damage = 24, cooldown = 1.2, stun = 2, fling = 60, rare = true, blurb = "Cheesy edited fireballs. Every 3rd cast summons a DRAGON", special = "vfx" },
	guardian = { name = "Guardian Spirit", emoji = "👻", range = 12, damage = 6, cooldown = 2.2, stun = 1.2, fling = 35, rare = true, blurb = "A spirit pal unleashes a DHISHOOM flurry", special = "guardian" },
	gas_attack = { name = "Gas Attack", emoji = "💨", range = 70, damage = 8, cooldown = 1.4, stun = 1.6, fling = 30, rare = true, blurb = "Homing fart missiles. Slapstick, never lethal", special = "gas" },
}
-- Move timing (shared by server damage and client animation). windup = seconds before the hit lands,
-- total = animation length, hitstop = freeze-frame on impact, lunge = forward step speed, limb = trail part.
Config.Moves = {
	jab = { windup = 0.09, total = 0.34, hitstop = 0.05, lunge = 12, limb = { "RightHand" } },
	hook = { windup = 0.1, total = 0.38, hitstop = 0.06, lunge = 12, limb = { "LeftHand" } },
	haymaker = { windup = 0.22, total = 0.64, hitstop = 0.12, lunge = 28, limb = { "RightHand" }, shake = true },
	roundhouse = { windup = 0.1, total = 0.42, hitstop = 0.06, lunge = 10, limb = { "RightFoot" } },
	sidekick = { windup = 0.09, total = 0.38, hitstop = 0.06, lunge = 14, limb = { "LeftFoot" } },
	flipkick = { windup = 0.2, total = 0.7, hitstop = 0.12, lunge = 32, limb = { "RightFoot", "LeftFoot" }, shake = true },
	stick1 = { windup = 0.16, total = 0.5, hitstop = 0.07, lunge = 10, limb = { "RightHand" } },
	stick2 = { windup = 0.14, total = 0.46, hitstop = 0.07, lunge = 10, limb = { "RightHand" } },
	stick3 = { windup = 0.28, total = 0.82, hitstop = 0.14, lunge = 22, limb = { "RightHand", "LeftHand" }, shake = true },
	shove = { windup = 0.2, total = 0.55, hitstop = 0.08, lunge = 14, limb = { "RightHand", "LeftHand" } },
	grapple = { windup = 0.2, total = 0.58, hitstop = 0.09, lunge = 14, limb = { "RightHand", "LeftHand" } },
	bodyslam = { windup = 0.34, total = 0.92, hitstop = 0.18, lunge = 26, limb = { "RightHand", "LeftHand" }, shake = true },
	-- specials (no wind-up delay, the animation plays alongside the effect)
	spin = { windup = 0, total = 0.7 },
	dash = { windup = 0, total = 0.5 },
	cast = { windup = 0, total = 0.6 },
	summon = { windup = 0, total = 0.8 },
}
Config.Styles.brawl.anims = { "jab", "hook", "haymaker" }
Config.Styles.kalari.anims = { "roundhouse", "sidekick", "flipkick" }
Config.Styles.gatka.anims = { "stick1", "stick2", "stick3" }
Config.Styles.pehlwani.anims = { "shove", "grapple", "bodyslam" }
Config.Styles.mallakhamb.anim = "spin"
Config.Styles.kabaddi.anim = "dash"
Config.Styles.vfx_editor.anim = "cast"
Config.Styles.guardian.anim = "summon"
Config.Styles.gas_attack.anim = "cast"
Config.BLOCK_MAX = 4 -- seconds you can hold a block (R)
Config.BLOCK_DAMAGE = 0.25 -- damage multiplier while blocking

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
	{ kind = "style", key = "kalari", weight = 24 },
	{ kind = "style", key = "gatka", weight = 22 },
	{ kind = "style", key = "pehlwani", weight = 15 },
	{ kind = "style", key = "mallakhamb", weight = 13 },
	{ kind = "style", key = "kabaddi", weight = 12 },
	{ kind = "xp", key = "300", amount = 300, weight = 10 },
	{ kind = "style", key = "guardian", weight = 2.5, rare = true },
	{ kind = "style", key = "gas_attack", weight = 1.2, rare = true },
	{ kind = "style", key = "vfx_editor", weight = 0.3, rare = true },
}
Config.GURU_RUPEES = 400
Config.GLOVE_ROLLS = 3 -- free boosted rolls per Golden Boxing Glove
Config.GLOVE_RARE_BOOST = 6 -- multiplies the weight of rare styles for glove rolls
Config.TEMPLE_LUCK_SECS = 300
Config.TEMPLE_RARE_BOOST = 2.5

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
	-- spin-only (never sold in the Tailor)
	{ id = "maharaja_top", slot = "top", label = "Maharaja Robe", price = 0, spinOnly = true, cfg = { top = "kurta", topColor = Color3.fromRGB(150, 20, 60) } },
	{ id = "neon_kurta", slot = "top", label = "Neon Kurta", price = 0, spinOnly = true, cfg = { top = "kurta", topColor = Color3.fromRGB(30, 255, 180) } },
	{ id = "billionaire_suit", slot = "top", label = "Billionaire Gold Suit", price = 0, spinOnly = true, cfg = { top = "shirt", topColor = Color3.fromRGB(255, 205, 40), chain = true } },
	{ id = "sparkle_sari", slot = "top", label = "Midnight Sparkle Sari", price = 0, spinOnly = true, cfg = { top = "sari", topColor = Color3.fromRGB(30, 30, 110), blouse = Color3.fromRGB(240, 220, 130), bottom = "sari" } },
	{ id = "royal_turban", slot = "head", label = "Royal Ruby Turban", price = 0, spinOnly = true, cfg = { head = "turban", headColor = Color3.fromRGB(200, 20, 60) } },
	{ id = "gold_turban", slot = "head", label = "Solid Gold Turban", price = 0, spinOnly = true, cfg = { head = "turban", headColor = Color3.fromRGB(255, 205, 40) } },
	{ id = "diamond_chain", slot = "extra", label = "Diamond Chain", price = 0, spinOnly = true, cfg = { chain = true, beads = true } },
	{ id = "bling_shades", slot = "extra", label = "Bling Shades", price = 0, spinOnly = true, cfg = { sunglasses = true, glasses = false } },
	-- Cloud Island exclusives (only spun at the Sky Boutique)
	{ id = "cloud_kurta", slot = "top", label = "Cloud Silk Kurta", price = 0, spinOnly = true, skyOnly = true, cfg = { top = "kurta", topColor = Color3.fromRGB(214, 232, 255) } },
	{ id = "peacock_sari", slot = "top", label = "Peacock Silk Sari", price = 0, spinOnly = true, skyOnly = true, cfg = { top = "sari", topColor = Color3.fromRGB(0, 150, 150), blouse = Color3.fromRGB(30, 60, 170), bottom = "sari" } },
	{ id = "marigold_sherwani", slot = "top", label = "Marigold Sherwani", price = 0, spinOnly = true, skyOnly = true, cfg = { top = "kurta", topColor = Color3.fromRGB(255, 150, 20), chain = true } },
	{ id = "sunrise_turban", slot = "head", label = "Sunrise Turban", price = 0, spinOnly = true, skyOnly = true, cfg = { head = "turban", headColor = Color3.fromRGB(255, 120, 60) } },
	{ id = "jaipur_turban", slot = "head", label = "Jaipur Pink Pagri", price = 0, spinOnly = true, skyOnly = true, cfg = { head = "turban", headColor = Color3.fromRGB(240, 90, 150) } },
	{ id = "raja_haar", slot = "extra", label = "Sky Raja Haar", price = 0, spinOnly = true, skyOnly = true, cfg = { chain = true, beads = true } },
	{ id = "gold_aviators", slot = "extra", label = "Gold Aviators", price = 0, spinOnly = true, skyOnly = true, cfg = { sunglasses = true } },
}
Config.FashionPool = {
	{ kind = "fashion", key = "neon_kurta", weight = 30 },
	{ kind = "fashion", key = "sparkle_sari", weight = 22 },
	{ kind = "fashion", key = "bling_shades", weight = 22 },
	{ kind = "fashion", key = "royal_turban", weight = 12, rare = true },
	{ kind = "fashion", key = "diamond_chain", weight = 8, rare = true },
	{ kind = "fashion", key = "maharaja_top", weight = 4, rare = true },
	{ kind = "fashion", key = "gold_turban", weight = 1.4, rare = true },
	{ kind = "fashion", key = "billionaire_suit", weight = 0.6, rare = true },
}
-- Cloud Island (parkour reward): rare odds multiplier at the sky dealers, exclusive outfits
Config.SKY_RARE_BOOST = 2.5
Config.SkyFashionPool = {
	{ kind = "fashion", key = "cloud_kurta", weight = 24 },
	{ kind = "fashion", key = "peacock_sari", weight = 20 },
	{ kind = "fashion", key = "sunrise_turban", weight = 18 },
	{ kind = "fashion", key = "gold_aviators", weight = 16 },
	{ kind = "fashion", key = "jaipur_turban", weight = 12, rare = true },
	{ kind = "fashion", key = "marigold_sherwani", weight = 8, rare = true },
	{ kind = "fashion", key = "raja_haar", weight = 4, rare = true },
	{ kind = "fashion", key = "gold_turban", weight = 1.5, rare = true },
	{ kind = "fashion", key = "billionaire_suit", weight = 1, rare = true },
}
Config.WeaponPool = {
	{ kind = "item", key = "brass_knuckles", weight = 38 },
	{ kind = "item", key = "knife", weight = 28 },
	{ kind = "item", key = "lathi", weight = 18 },
	{ kind = "item", key = "kukri", weight = 8, rare = true },
	{ kind = "item", key = "butter_launcher", weight = 5, rare = true },
	{ kind = "item", key = "golden_kukri", weight = 0.8, rare = true },
}
-- Special abilities (max 1 equipped, used with key 1 / the ⚡ button)
Config.Abilities = {
	fart_bomb = { name = "Fart Bomb", emoji = "💨", cooldown = 14, blurb = "Drops a stinky cloud: stun + tummy trouble" },
	fireball = { name = "Fireball", emoji = "🔥", cooldown = 8, blurb = "Hurl a flaming ball" },
	street_chef = { name = "Street Food Maker", emoji = "🍳", cooldown = 45, blurb = "Cooks 3 street foods and heals you" },
	zoom_dash = { name = "Zoom Dash", emoji = "⚡", cooldown = 18, blurb = "Burst of speed through traffic" },
	lucky_chai = { name = "Lucky Chai", emoji = "🍵", cooldown = 60, blurb = "Loot luck for 60 seconds" },
	tiger = { name = "VFX Tiger", emoji = "🐯", cooldown = 40, blurb = "Summons a glowing tiger that mauls (comically) everyone in its path", rare = true },
}
Config.AbilityPool = {
	{ kind = "ability", key = "fart_bomb", weight = 30 },
	{ kind = "ability", key = "fireball", weight = 26 },
	{ kind = "ability", key = "zoom_dash", weight = 20 },
	{ kind = "ability", key = "street_chef", weight = 16 },
	{ kind = "ability", key = "lucky_chai", weight = 6, rare = true },
	{ kind = "ability", key = "tiger", weight = 2, rare = true },
}

-- Timed world boss: River Raja rises from the Goods River
Config.EVENT_FIRST_DELAY = 180 -- seconds after server start before the first countdown
Config.EVENT_COUNTDOWN = 60
Config.EVENT_WALK_SECONDS = 300 -- he roams this long (or until beaten), then drops the pearl
Config.EVENT_INTERVAL = 900 -- seconds between events
Config.EVENT_FOLLOW_TIP = 40 -- rupees tipped every 15s to players near him

-- Wandering cows
Config.COW_COUNT = 4
Config.WALKERS = 260 -- street crowd size (was 520; total NPCs were ~1500, so this is about -7% of everyone) (animations only run near players, so this stays cheap)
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

require(script.Parent.WorldCfg).apply(Config)

return Config
