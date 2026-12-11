-- DataStore saving. Safe to run in Studio even if API access is off (it just won't save).
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local STORE_NAME = "MumbaiHustle_v1"
local store = DataStoreService:GetDataStore(STORE_NAME)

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
	}
end

function Data.load(player)
	local profile = defaults()
	local ok, saved = pcall(function()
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
	if type(profile.items) ~= "table" then
		profile.items = {}
	end
	for id in profile.items do
		if not Config.Items[id] then
			profile.items[id] = nil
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
