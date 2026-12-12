-- DataStore saving. Safe to run in Studio even if API access is off (it just won't save).
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local STORE_NAME = "MumbaiHustle_v1"
-- GetDataStore throws in an unpublished place; fall back to no-save mode instead of crashing.
local okStore, store = pcall(function()
	return DataStoreService:GetDataStore(STORE_NAME)
end)
if not okStore then
	warn("[Data] DataStore unavailable (publish the place to enable saving). Running without saving.")
	store = nil
end

local Data = {}
Data.profiles = {} -- [Player] = profile table
Data.loadedFromStore = {} -- [Player] = true if loaded OK (otherwise we don't overwrite saves)

local function defaults()
	return {
		rupees = Config.START_RUPEES,
		items = {},
		tier = 1,
		lock = false,
		guard = false,
		tutorial = 1,
		bags = 0,
		lastSeen = 0,
		xp = 0,
		level = 1,
		vault = {},
		created = false,
		name = "",
		storyStep = 1,
		storyProg = 0,
		side = { idx = 0, prog = 0, done = 0 },
		gloveRolls = 0,
		luckUntil = 0,
		auraTier = 0,
		rebirths = 0,
		stats = { str = 0, hp = 0, def = 0, ability = 0, luck = 0, med = 0, aura = 0 },
		arenaWins = 0,
		arenaXp = 0,
		points = 0,
		daily = { day = 0, prog = {}, claimed = {} },
		freeSpinAt = 0,
		abilities = {},
		ability = "",
		crew = 0,
		look = nil,
		wardrobe = {},
		outfit = {},
		styles = { brawl = true },
		style = "brawl",
		streak = 0,
		lastDay = 0,
		live = {},
	}
end

function Data.load(player)
	local profile = defaults()
	local ok, saved = pcall(function()
		if not store then
			error("no DataStore")
		end
		return store:GetAsync("p_" .. player.UserId)
	end)
	if ok then
		Data.loadedFromStore[player] = true
		if type(saved) == "table" then
			for k, v in saved do
				profile[k] = v
			end
		end
	else
		warn("[Data] Could not load (is Studio API access enabled?): " .. tostring(saved))
	end
	-- sanitize
	local base = defaults()
	for _, k in { "side", "stats", "daily", "styles", "wardrobe", "outfit", "abilities", "live" } do
		if type(profile[k]) ~= "table" then
			profile[k] = base[k]
		end
	end
	for k, v in base.stats do
		if type(profile.stats[k]) ~= "number" then
			profile.stats[k] = v
		end
	end
	if type(profile.ability) ~= "string" then
		profile.ability = ""
	end
	for id in profile.abilities do
		if not Config.Abilities[id] then
			profile.abilities[id] = nil
		end
	end
	if type(profile.daily.prog) ~= "table" then
		profile.daily.prog = {}
	end
	if type(profile.daily.claimed) ~= "table" then
		profile.daily.claimed = {}
	end
	if type(profile.items) ~= "table" then
		profile.items = {}
	end
	for id in profile.items do
		if not Config.Items[id] then
			profile.items[id] = nil
		end
	end
	if type(profile.vault) ~= "table" then
		profile.vault = {}
	end
	for id in profile.vault do
		if not Config.Items[id] then
			profile.vault[id] = nil
		end
	end
	profile.tier = math.clamp(math.floor(tonumber(profile.tier) or 1), 1, #Config.Tiers)
	Data.profiles[player] = profile
	return profile
end

function Data.save(player)
	local profile = Data.profiles[player]
	if not profile or not Data.loadedFromStore[player] then
		return
	end
	profile.lastSeen = os.time()
	local ok, err = pcall(function()
		store:SetAsync("p_" .. player.UserId, profile)
	end)
	if not ok then
		warn("[Data] Save failed: " .. tostring(err))
	end
end

return Data
