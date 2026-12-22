-- Boots the world/story/humor features (trains, weather, scooters, pickpocket, stalls, zones, gala story).
-- A separate Script so it never conflicts with Main.server.luau. Every module starts in its own protected thread:
-- if one fails, the rest of the game and the other features keep running.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WR = require(ReplicatedStorage.Shared.WorldRemotes)
local State = require(script.Parent.State)
local WLib = require(script.Parent.WLib)
local Demo = require(script.Parent.WorldDemo)

-- let Main.server finish building the map first
for _ = 1, 90 do
	if workspace:FindFirstChild("World") and workspace.World:FindFirstChild("GoodsRiver") then
		break
	end
	task.wait(1)
end
task.wait(4)

local Plots = require(script.Parent.Plots)
WLib.installPlotHooks(Plots)

local function start(name, fn)
	task.spawn(function()
		local ok, err = pcall(fn)
		if not ok then
			warn(("[World:%s] failed to start: %s"):format(name, tostring(err)))
		end
	end)
end

local mods = {}
Demo.mods = mods

-- shield: owning a Tiffin Shield lowers damage taken
local origDamage = State.damageTaken
State.damageTaken = function(player)
	local d = origDamage(player)
	if State.count(player, "tiffin_shield") > 0 then
		d = math.max(0.3, d * 0.78)
	end
	return d
end

start("zones", function()
	mods.zones = require(script.Parent.WZones)
	mods.zones.init()
end)
start("train", function()
	mods.train = require(script.Parent.WTrain)
	mods.train.init()
end)
start("vehicles", function()
	mods.vehicles = require(script.Parent.WVehicles)
	mods.vehicles.init()
end)
start("pickpocket", function()
	mods.pickpocket = require(script.Parent.WPickpocket)
	mods.pickpocket.init()
end)
start("stalls", function()
	mods.stalls = require(script.Parent.WStalls)
	mods.stalls.init(Plots)
end)
start("story", function()
	mods.story = require(script.Parent.WStory)
	mods.story.init()
end)
start("memes", function()
	mods.memes = require(script.Parent.WMemes)
	mods.memes.init()
end)
start("events", function()
	mods.events = require(script.Parent.WEvents)
	mods.events.init()
end)
start("hustle", function()
	require(script.Parent.Hustle).init()
end)
start("riverspin", function()
	mods.riverspin = require(script.Parent.RiverSpin)
	mods.riverspin.init()
end)
start("weather", function()
	mods.weather = require(script.Parent.WWeather)
	mods.weather.init()
end)

WR.BookOpen.OnServerEvent:Connect(function(player)
	WLib.pushBook(player)
end)
Players.PlayerAdded:Connect(function(player)
	task.wait(6)
	WLib.pushBook(player)
end)
for _, p in Players:GetPlayers() do
	task.delay(6, WLib.pushBook, p)
end

-- perf: once the new zones/trains/scooters exist, run the light clean-up pass over the world (small-part shadows,
-- decor out of spatial queries, light shadows off, thinner particles). Runs in the background, yields as it goes.
task.delay(25, function()
	local ok, err = pcall(function()
		require(script.Parent.Perf).tune(workspace.World)
	end)
	if not ok then
		warn("[Perf] late tune failed: " .. tostring(err))
	end
end)
