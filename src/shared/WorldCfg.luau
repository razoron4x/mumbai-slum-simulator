-- Shared tuning + content for the world/story/humor features. Config.luau calls WorldCfg.apply(Config) at its end.
local WorldCfg = {}

WorldCfg.Items = {
	-- absurd Indian-inspired gear (81)
	jalebi_sword = { name = "Giant Jalebi Sword", emoji = "🍥", rarity = "Epic", value = 700, knife = true, eventOnly = true },
	tiffin_shield = { name = "Tiffin Shield", emoji = "🍱", rarity = "Epic", value = 650, eventOnly = true, shield = 0.22 },
	chai_gun = { name = "Chai Gun", emoji = "☕", rarity = "Epic", value = 560, use = "Use", aoe = { radius = 16, stun = 2.5 }, eventOnly = true },
	-- monsoon
	paper_boat = { name = "Paper Boat", emoji = "⛵", rarity = "Common", value = 16, eventOnly = true },
	monsoon_umbrella = { name = "Monsoon Umbrella", emoji = "☂️", rarity = "Uncommon", value = 55, use = "Use", buff = { jump = 1.7, secs = 12 }, eventOnly = true },
	rubber_duck = { name = "Giant Rubber Duck", emoji = "🦆", rarity = "Rare", value = 210, eventOnly = true },
	golden_umbrella = { name = "Golden Umbrella", emoji = "🌂", rarity = "Epic", value = 640, use = "Use", buff = { jump = 2.4, speed = 1.4, secs = 15 }, eventOnly = true },
	-- fishing (12)
	river_boot = { name = "Soggy Boot", emoji = "🥾", rarity = "Common", value = 6, scrap = true, eventOnly = true },
	tin_can = { name = "Rusty Tin Can", emoji = "🥫", rarity = "Common", value = 8, scrap = true, eventOnly = true },
	river_pomfret = { name = "River Pomfret", emoji = "🐟", rarity = "Uncommon", value = 48, eventOnly = true },
	bombil_fish = { name = "Wiggly Bombil", emoji = "🐠", rarity = "Uncommon", value = 62, eventOnly = true },
	shades_fish = { name = "Sunglasses Fish", emoji = "😎", rarity = "Legendary", value = 3200, eventOnly = true },
	-- Chowpatty (68)
	bhel_puri = { name = "Bhel Puri", emoji = "🥗", rarity = "Common", value = 14, use = "Eat", buff = { speed = 1.4, secs = 8 }, eventOnly = true },
	kulfi_stick = { name = "Kulfi Stick", emoji = "🍡", rarity = "Uncommon", value = 34, use = "Eat", buff = { jump = 1.6, secs = 10 }, eventOnly = true },
	sea_shell = { name = "Pretty Shell", emoji = "🐚", rarity = "Common", value = 22, eventOnly = true },
	-- artisan lanes (66)
	clay_pot = { name = "Clay Pot", emoji = "🏺", rarity = "Common", value = 26, eventOnly = true },
	leather_wallet = { name = "Leather Wallet", emoji = "👛", rarity = "Uncommon", value = 70, eventOnly = true },
	leather_satchel = { name = "Hand-Stitched Satchel", emoji = "👜", rarity = "Rare", value = 190, eventOnly = true },
	-- secret alleys (69)
	graffiti_stash = { name = "Graffiti Stash", emoji = "🎨", rarity = "Rare", value = 260, eventOnly = true },
	-- story (74)
	gala_invite = { name = "Gala Invitation", emoji = "💌", rarity = "Epic", value = 400, eventOnly = true },
	billionaire_cufflink = { name = "Billionaire's Cufflink", emoji = "💎", rarity = "Legendary", value = 4200, eventOnly = true },
}

-- shared by server + client so the Items table always matches
function WorldCfg.apply(Config)
	for id, def in WorldCfg.Items do
		Config.Items[id] = def
	end
	Config.WeaponMult.jalebi_sword = 2.1
	if Config.WeaponPool then
		table.insert(Config.WeaponPool, { kind = "item", key = "jalebi_sword", weight = 4, rare = true })
	end
	if Config.ArmsPool then
		table.insert(Config.ArmsPool, { kind = "item", key = "chai_gun", weight = 6 })
		table.insert(Config.ArmsPool, { kind = "item", key = "tiffin_shield", weight = 5 })
	end
end

-- 82: brainrot-adjacent catchphrases shown on loot reveals
WorldCfg.Catch = {
	Common = { "Mid. But it's yours.", "Ok.", "Certified bag moment.", "Touch grass? No, touch garbage.", "Bro found... something." },
	Uncommon = { "Cooking!", "Aura +100", "W find, no cap.", "Sigma garbage collector", "That's kinda fire." },
	Rare = { "Aura +1000", "Chat, is this real?", "Absolute cinema.", "Main character loot.", "Huge W, bhai." },
	Epic = { "AURA +5000", "Skibidi... wealth?!", "That is so goated.", "Rizz level: billionaire.", "He's cooking, call the fire brigade." },
	Legendary = { "AURA +9999", "NO WAY. NO WAY.", "Mumbai Blocks approved.", "Bro just ended the game.", "Sigma. Pure sigma." },
}

-- 77: funny voice lines. Chat-bubble + sticker + pitched blip; real audio ids can be dropped into `sound` later.
WorldCfg.Voice = {
	vendor = { "Chai le lo, chai! Garam garam chai!", "Sab kuch milega! Dil ke alawa!", "Aao aao, sasta sasta!" },
	cheer = { "Arre wah!", "Kya baat hai!", "Bhai, bhai, bhai!", "Zabardast!" },
	shock = { "Arre baap re!", "Ye kya ho gaya?!", "Hey bhagwan... I mean, hey wow!" },
	oops = { "Arre yaar!", "Kya kar diya tune!", "Mera chai!" },
	boss = { "Chalo chalo, jaldi karo!", "Dhoom macha dengey!", "Apun hi hai boss!" },
	influencer = { "Guys, smash that like button!", "No filter, no filter, okay a little filter.", "Hey Mumbai Blocks fam!", "This is so aesthetic, na?" },
	meme = { "Aura +9999, bhai.", "Sigma, but make it chai.", "No thoughts, only vibes.", "Skibidi... samosa?" },
	train = { "Aage badho, aage badho!", "Chai chai chai, train wali chai!", "Seat milegi? Sapna hai!", "Dekh ke chalo, platform ke bahar!" },
}
WorldCfg.Stickers = { cheer = "WOW!", shock = "!!", oops = "OOPS", boss = "BOSS", influencer = "LIVE", vendor = "CHAI", train = "ALL ABOARD", meme = "SKIBIDI" }

-- 10: vehicles
WorldCfg.Vehicles = {
	{ id = "moped", name = "Rickety Moped", cost = 600, speed = 38, accel = 1.0, color = Color3.fromRGB(150, 120, 80), blurb = "Old, loud, still moving." },
	{ id = "dabba", name = "Dabbawala Scooter", cost = 1600, speed = 48, accel = 1.1, color = Color3.fromRGB(60, 120, 200), blurb = "Delivers lunch on time. Always." },
	{ id = "zippy", name = "Zippy Moped", cost = 3200, speed = 58, accel = 1.25, color = Color3.fromRGB(230, 70, 110), blurb = "Small engine, huge attitude." },
	{ id = "turbo", name = "Turbo Scooter", cost = 7000, speed = 70, accel = 1.4, color = Color3.fromRGB(240, 170, 30), blurb = "Honk loudly and hold on." },
	{ id = "royal", name = "Maharaja Scooter", cost = 16000, speed = 84, accel = 1.6, color = Color3.fromRGB(255, 205, 60), blurb = "Gold paint, gold horn, no brakes." },
}

-- 7: pickpocket skill tree. Each level costs `cost` skill points (earned by lifting wallets).
WorldCfg.Skills = {
	{ id = "light", name = "Light Fingers", max = 5, desc = "Higher success, bigger wallets, faster cooldown.", per = "+8% success, +12% cash per level" },
	{ id = "stealth", name = "Soft Steps", max = 3, desc = "Lifting from behind a target works better.", per = "+10% extra when behind them, per level" },
	{ id = "distract", name = "Chai Distraction", max = 3, desc = "Failed lifts rarely call the cops.", per = "-20% alarm chance per level" },
	{ id = "lock", name = "Lock Wizard", max = 3, desc = "Padlocks on other carts need fewer picks.", per = "-1 pick per level (min 1)" },
}

-- 12: fishing loot (weights). Rare one is the Sunglasses Fish.
WorldCfg.Fish = {
	{ id = "river_boot", w = 24 }, { id = "tin_can", w = 24 }, { id = "river_pomfret", w = 20 }, { id = "bombil_fish", w = 14 },
	{ id = "rusty_knife", w = 6 }, { id = "gold_coin", w = 4 }, { id = "rubber_duck", w = 1.4 }, { id = "shades_fish", w = 0.6 },
}

-- 15: lottery
WorldCfg.Lottery = {
	price = 40,
	prizes = { { amount = 20000, w = 0.4 }, { amount = 2000, w = 3 }, { amount = 300, w = 12 }, { amount = 80, w = 25 } },
	lose = {
		"Better luck next time, bhaiya!", "So close! (It was not close.)", "The number was 7. You picked 'chai'.",
		"The stall owner is crying. Of laughter.", "Your ticket is now a bookmark.", "Maybe pray to the lottery ticket?",
		"Loser? No. Learner!", "Winner of nothing, champion of hope!",
	},
}

-- 8: guesses of where to go in the world. Everything new lives in extension slabs outside the original ground.
WorldCfg.South = { z1 = 320, z2 = 700, x1 = -420, x2 = 760 } -- railway yard + artisan lanes + Chowpatty beach
WorldCfg.North = { z1 = -760, z2 = -440, x1 = -200, x2 = 200 } -- gala gardens

return WorldCfg
