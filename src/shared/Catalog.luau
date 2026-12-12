-- Real Roblox catalog asset IDs used to dress NPCs (looked up on the live catalog, Dec 2026).
-- All are public avatar items. Anything that fails to load is skipped, so a dead ID never breaks the game.
-- To swap a look, find the item on roblox.com/catalog and paste its number from the URL.
local Catalog = {}

-- Hair (Roblox-made, free). Black only so it reads as Indian hair.
Catalog.HairShort = { 9243992729, 7193401217, 9244021842, 6993754725, 7193405096 } -- Short and Sleek, Short Fringe, Side Part, Straight Bangs, Curly Fade
Catalog.HairLong = { 9244111257, 7193442167, 7193454569, 376527350 } -- Wavy Middle Part, Pony Tail, Braided, Black Ponytail
Catalog.HairBun = { 5314006793, 9365089652 } -- messy buns
Catalog.HairDreads = { 9174355709, 7193450455 } -- Sideswept Dreads, Curly Afro
Catalog.HairOldBlack = { 7611023035, 14720386664 } -- balding old man
Catalog.HairOldGray = { 7611015444 }
Catalog.HairOldWhite = { 7611004838 }

-- Face accessories: beards and mustaches
Catalog.BeardStubble = { 13895617178, 5231324178, 12051129773 }
Catalog.Mustache = { 4786863817, 5197016342, 4786872560, 13597777419 }
Catalog.BeardFull = { 6351051364, 7177948497 }
Catalog.BeardBig = { 6351051364, 6199647081 }
Catalog.BeardLong = { 461493477, 4524480406 } -- wizard / long white
Catalog.Goatee = { 5231327743, 12967498993 }

-- Headwear
Catalog.Turbans = { 15353154260, 15353145240, 15353156845, 21802246, 11453545, 12106885372, 12106893291 }
Catalog.Caps = { 607702162, 417457461, 48474313, 3210191970 }
Catalog.Glasses = { 11884330, 62690529 }
Catalog.Sunglasses = { 8852604778, 5644766312, 13477972106 }

-- Clothes. Classic Pants textures with a traditional look (previewed on the live catalog)
Catalog.Pants = { 6310040994, 73503872, 9457258847 } -- embroidered kurta set, gold robe-dhoti, blue lungi
Catalog.Dhoti = { 9457258847, 73503872 } -- lungi / dhoti style
Catalog.Sari = { 13389197569, 13389222864, 8168539939 } -- black, maroon-gold and pink saris (classic pants textures)
-- Roblox-made layered T-shirts (free) for men in plain tops
Catalog.Tees = { 7178736794, 9112474888, 7178737816, 9119670803, 9112483644 }
Catalog.Shirts = {}

-- Creator Store models (free, no scripts needed; AssetLib strips scripts anyway). h = target height in studs.
Catalog.Props = {
	dumpster = { id = 96257169, h = 5 }, -- green dumpster
	trashpile = { id = 8561543679, h = 3 }, -- paper/litter heap
	garbagebags = { id = 157738133, h = 3 }, -- black bag cluster
	streetlamp = { id = 15472204631, h = 24 },
	foodstand = { id = 14232203404, h = 9 }, -- striped-awning street food cart
	tinhouse = { id = 3110584608, h = 14 }, -- corrugated roof house
	apartment = { id = 7963873283, h = 85 }, -- colourful high-rise block
	tallbuilding = { id = 11060633677, h = 150 },
}

return Catalog
