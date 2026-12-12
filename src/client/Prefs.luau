-- Client copy of the player's saved settings, seen tips, starred items and collection. The server saves it.
--   Prefs.get("music") / Prefs.set("music", 0.5) / Prefs.define("shake", true)
--   Prefs.onChange("shake", function(v) ... end)   (also fires once the saved value arrives)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local R = require(ReplicatedStorage.Shared.Remotes)

local Prefs = { values = {}, defaults = {}, tips = {}, collected = {}, claimed = {}, favs = {}, sets = {}, ready = false }
local listeners = {} -- key -> { fn }
local metaListeners = {}

function Prefs.define(key, default)
	Prefs.defaults[key] = default
end

function Prefs.get(key)
	local v = Prefs.values[key]
	if v == nil then
		return Prefs.defaults[key]
	end
	return v
end

local function fire(key)
	for _, fn in listeners[key] or {} do
		task.spawn(fn, Prefs.get(key))
	end
end

function Prefs.set(key, value)
	if Prefs.values[key] == value then
		return
	end
	Prefs.values[key] = value
	R.SetPref:FireServer(key, value)
	fire(key)
end

function Prefs.onChange(key, fn)
	listeners[key] = listeners[key] or {}
	table.insert(listeners[key], fn)
	task.spawn(fn, Prefs.get(key))
end

-- fires whenever any synced table (tips, favourites, collection) changes
function Prefs.onMeta(fn)
	table.insert(metaListeners, fn)
end

function Prefs.markTip(id)
	if not Prefs.tips[id] then
		Prefs.tips[id] = true
		R.TipSeen:FireServer(id)
	end
end

function Prefs.resetTips()
	for id in Prefs.tips do
		Prefs.tips[id] = nil
	end
end

R.MetaSync.OnClientEvent:Connect(function(d)
	if type(d) ~= "table" then
		return
	end
	local old = Prefs.values
	Prefs.values = d.prefs or {}
	Prefs.tips = d.tips or {}
	Prefs.collected = d.collected or {}
	Prefs.claimed = d.claimed or {}
	Prefs.favs = d.favs or {}
	if d.sets then
		Prefs.sets = d.sets
	end
	local first = not Prefs.ready
	Prefs.ready = true
	if first then
		for key in listeners do
			fire(key)
		end
	else
		for key in listeners do
			if old[key] ~= Prefs.values[key] then
				fire(key)
			end
		end
	end
	for _, fn in metaListeners do
		task.spawn(fn, first)
	end
end)

return Prefs
