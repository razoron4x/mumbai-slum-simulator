-- Monetization, season, shop and challenge data. All Roblox ids default to 0 = "not created yet".
-- Aaron: create the game passes / developer products in Creator Hub and paste the ids here (see docs/LIVE_SETUP.md).
local LC = {}
local C = Color3.fromRGB

LC.Passes = {
	double_cash = { id = 2121200611, name = "2x Rupees", desc = "Double every rupee you earn, forever.", price = 399, color = "yellow" },
	vip_cart = { id = 2120924627, name = "VIP Chai Cart", desc = "VIP status: +15% on every rupee you earn.", price = 249, color = "orange" },
	auto_collect = { id = 2120300657, name = "Auto-Collect", desc = "Offline earnings always pay double, and gadgets earn +25%.", price = 299, color = "green" },
	lucky_spin = { id = 2120516605, name = "Extra Lucky Spin", desc = "Free pet spin every 10 minutes (not 30) and +10% pet luck.", price = 199, color = "purple" },
	pet_slots = { id = 2120978573, name = "6 Pet Slots", desc = "Equip 6 pets at once instead of 3.", price = 299, color = "teal" },
	season_pass = { id = 2121872542, name = "Mumbai Season 1 Pass", desc = "Unlocks the paid reward track of Season 1.", price = 499, color = "pink" },
}

LC.Products = {
	rupees_s = { id = 3743533031, name = "Rupee Pile", price = 49, rupees = 8000 },
	rupees_m = { id = 3743533207, name = "Rupee Sack", price = 149, rupees = 40000 },
	rupees_l = { id = 3743533446, name = "Rupee Vault", price = 499, rupees = 220000 },
	spins_5 = { id = 3743533619, name = "5 Pet Spins", price = 79, spins = 5 },
	spins_25 = { id = 3743533737, name = "25 Pet Spins", price = 299, spins = 25 },
	revive = { id = 3743533870, name = "Instant Revive", price = 19 },
	aura_boost = { id = 3743534006, name = "Aura Boost (10 min)", price = 39 },
	luck_potion = { id = 3743534128, name = "Luck Potion (10 min)", price = 59 },
	starter_pack = { id = 3743534214, name = "Starter Pack", price = 99 },
	diwali_bundle = { id = 3743534324, name = "Diwali Dhamaka Bundle", price = 199 },
	offline_x2 = { id = 3743534433, name = "Collect 2x", price = 25 },
	gift_spin = { id = 3743535183, name = "Gift 3 Pet Spins", price = 99 },
	season_tier = { id = 3743535341, name = "Skip 1 Season Tier", price = 49 },
	premium_a = { id = 3743535476, name = "Cosmetic (small)", price = 49 },
	premium_b = { id = 3743535588, name = "Cosmetic (medium)", price = 99 },
	premium_c = { id = 3743535697, name = "Cosmetic (big)", price = 199 },
}

LC.LUCK_POTION_SECS = 600
LC.AURA_BOOST_SECS = 600
LC.STARTER = { rupees = 10000, spins = 5, luck = 1, pet = "honey_monkey" }
LC.DIWALI = { rupees = 150000, spins = 30, luck = 3, pet = "fiery_cow", cycleHours = 72 }
LC.GIFT_SPINS = 3

-- cosmetics. price = { rupees = n } or { tier = "A"/"B"/"C" } (Robux through the generic premium products)
LC.Cosmetics = {
	{ id = "trail_steam", kind = "trail", name = "Chai Steam Trail", price = { rupees = 12000 }, c1 = C(255, 255, 255), c2 = C(255, 190, 120) },
	{ id = "trail_rupee", kind = "trail", name = "Rupee Sparkle Trail", price = { rupees = 40000 }, c1 = C(255, 220, 60), c2 = C(120, 255, 140) },
	{ id = "trail_pink", kind = "trail", name = "Neon Pink Trail", price = { tier = "A" }, c1 = C(255, 60, 200), c2 = C(120, 60, 255) },
	{ id = "trail_fire", kind = "trail", name = "Fire Trail", price = { tier = "B" }, c1 = C(255, 200, 40), c2 = C(255, 40, 20) },
	{ id = "trail_rainbow", kind = "trail", name = "Rainbow Trail", price = { tier = "C" }, rainbow = true },
	{ id = "trail_monsoon", kind = "trail", name = "Monsoon Trail", price = { season = true }, c1 = C(120, 190, 255), c2 = C(40, 90, 200) },
	{ id = "name_saffron", kind = "color", name = "Saffron Name", price = { rupees = 8000 }, c1 = C(255, 150, 40) },
	{ id = "name_green", kind = "color", name = "Green Name", price = { rupees = 8000 }, c1 = C(70, 220, 110) },
	{ id = "name_blue", kind = "color", name = "Royal Blue Name", price = { rupees = 15000 }, c1 = C(80, 140, 255) },
	{ id = "name_pink", kind = "color", name = "Hot Pink Name", price = { tier = "A" }, c1 = C(255, 90, 200) },
	{ id = "name_gold", kind = "color", name = "Gold Name", price = { tier = "B" }, c1 = C(255, 210, 50) },
	{ id = "name_rainbow", kind = "color", name = "Rainbow Name", price = { tier = "C" }, rainbow = true },
	{ id = "hat_chai", kind = "hat", name = "Chai Cup Hat", price = { rupees = 20000 }, c1 = C(255, 255, 255), c2 = C(150, 90, 40) },
	{ id = "hat_tiffin", kind = "hat", name = "Tiffin Tower Hat", price = { rupees = 30000 }, c1 = C(190, 200, 210), c2 = C(220, 60, 60) },
	{ id = "hat_vada", kind = "hat", name = "Giant Vada Pav Hat", price = { tier = "A" }, c1 = C(230, 170, 90), c2 = C(90, 180, 80) },
	{ id = "hat_crown", kind = "hat", name = "Billionaire Crown", price = { tier = "C" }, c1 = C(255, 210, 50), c2 = C(255, 60, 90) },
	{ id = "hat_season", kind = "hat", name = "Season 1 Halo", price = { season = true }, c1 = C(255, 240, 150), c2 = C(255, 170, 60) },
	{ id = "emote_desi", kind = "emotes", name = "Desi Emote Pack", price = { rupees = 25000 }, lines = { "WAH WAH!", "ARRE YAAR!", "CHAI BREAK", "JUGAAD!", "ZABARDAST", "KYA BAAT" } },
	{ id = "emote_rot", kind = "emotes", name = "Aura Emote Pack", price = { tier = "A" }, lines = { "AURA +9999", "SKIBIDI CHAI", "NO CAP", "RIZZ LEVEL: CHAI", "SIGMA CART", "COOKED" } },
}
LC.CosmeticById = {}
for _, c in LC.Cosmetics do
	LC.CosmeticById[c.id] = c
end

-- ===== Season 1: 30 tiers, 120 season XP each
LC.SEASON_ID = 1
LC.SEASON_NAME = "Mumbai Season 1"
LC.SEASON_TIERS = 30
LC.SEASON_XP = 120

-- track "free" / "paid"; returns { kind = rupees|spins|luck|pet|cosmetic, amount/id, label }
function LC.seasonReward(track, tier)
	if track == "free" then
		if tier == 15 then
			return { kind = "pet", id = "local_pup", label = "Local Train Pup" }
		elseif tier == 30 then
			return { kind = "pet", id = "season_cow", label = "Season 1 Cow (Legendary)" }
		elseif tier % 5 == 0 then
			return { kind = "luck", amount = 1, label = "Luck Potion" }
		elseif tier % 3 == 0 then
			return { kind = "spins", amount = 2, label = "2 Pet Spins" }
		end
		return { kind = "rupees", amount = 600 + tier * 250, label = "Rupees" }
	end
	if tier == 10 then
		return { kind = "cosmetic", id = "trail_monsoon", label = "Monsoon Trail" }
	elseif tier == 20 then
		return { kind = "cosmetic", id = "hat_season", label = "Season 1 Halo" }
	elseif tier == 30 then
		return { kind = "pet", id = "season_supreme", label = "Monsoon Dragon (Supreme)" }
	elseif tier % 5 == 0 then
		return { kind = "luck", amount = 2, label = "2 Luck Potions" }
	elseif tier % 2 == 0 then
		return { kind = "spins", amount = 3, label = "3 Pet Spins" }
	end
	return { kind = "rupees", amount = 1500 + tier * 700, label = "Rupees" }
end

-- ===== daily wheel (8 slots). Day 7 of a streak is the jackpot (an Epic+ pet).
LC.DailyWheel = {
	{ kind = "rupees", amount = 800, label = "800" },
	{ kind = "spins", amount = 1, label = "1 Spin" },
	{ kind = "rupees", amount = 2500, label = "2,500" },
	{ kind = "luck", amount = 1, label = "Luck" },
	{ kind = "rupees", amount = 1500, label = "1,500" },
	{ kind = "spins", amount = 2, label = "2 Spins" },
	{ kind = "rupees", amount = 6000, label = "6,000" },
	{ kind = "season", amount = 80, label = "Season XP" },
}

-- ===== weekly challenges: ev = event name fired by the server
LC.WeeklyPool = {
	{ id = "earn", ev = "earn", need = 60000, text = "Earn %s rupees", reward = { rupees = 8000, sxp = 120 } },
	{ id = "spins", ev = "spin", need = 15, text = "Do %s pet spins", reward = { spins = 3, sxp = 100 } },
	{ id = "xp", ev = "xp", need = 1500, text = "Gain %s XP", reward = { luck = 1, sxp = 100 } },
	{ id = "cows", ev = "cow", need = 25, text = "Pet %s cows", reward = { rupees = 5000, sxp = 80 } },
	{ id = "throws", ev = "throw", need = 40, text = "Throw rupees %s times", reward = { rupees = 6000, sxp = 80 } },
	{ id = "trades", ev = "trade", need = 3, text = "Finish %s trades", reward = { spins = 2, sxp = 100 } },
	{ id = "stolen", ev = "steal", need = 5, text = "Snatch %s items", reward = { rupees = 7000, sxp = 100 } },
}

LC.THROW_AMOUNTS = { 10, 50, 250, 1000 }
LC.BOUNTY_MIN = 500
LC.BOUNTY_MAX = 1000000
LC.GANG_COST = 10000
LC.GANG_MAX = 12

-- fun phone notes: starter jokes the Notes app shows once
LC.NOTE_STARTERS = { "TODO: become billionaire", "Chai budget: infinite" }

return LC
