-- Entry point: wires every system together and manages player join/leave.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local Data = require(script.Parent.Data)
local State = require(script.Parent.State)
local Map = require(script.Parent.Map)
local Plots = require(script.Parent.Plots)
local Loot = require(script.Parent.Loot)
local Combat = require(script.Parent.Combat)
local Trade = require(script.Parent.Trade)
local Tutorial = require(script.Parent.Tutorial)
local Story = require(script.Parent.Story)
local Textures = require(script.Parent.Textures)
local Extras = require(script.Parent.Extras)
local Neighborhood = require(script.Parent.Neighborhood)
local Crowds = require(script.Parent.Crowds)
local Police = require(script.Parent.Police)
local Spinners = require(script.Parent.Spinners)
local Creator = require(script.Parent.Creator)
local Autos = require(script.Parent.Autos)
local Visuals = require(script.Parent.Visuals)
local Scenery = require(script.Parent.Scenery)
local Gully = require(script.Parent.Gully)
local Landmarks = require(script.Parent.Landmarks)
local WorldPass = require(script.Parent.WorldPass)
local Districts = require(script.Parent.Districts)
local Temples = require(script.Parent.Temples)
local Economy = require(script.Parent.Economy)
local Life = require(script.Parent.Life)
local Meta = require(script.Parent.Meta)
local Corners = require(script.Parent.Corners)
local Pollution = require(script.Parent.Pollution)
local Live = require(script.Parent.Live)

Players.CharacterAutoLoads = false
require(script.Parent.Prefs).init()

Textures.init()
local map = Map.build()
Plots.init(map)
Loot.init(map)
Combat.init()
Trade.init()
Extras.init(map, Combat)
pcall(Gully.init, map)
pcall(Landmarks.init, map) -- before Neighborhood so the gully footprint is reserved
Neighborhood.init(map)
require(script.Parent.Perf).init()
Crowds.init(map, Combat, Plots)
Police.init(map, Combat, Plots)
Spinners.init()
Creator.init()
Autos.Combat = Combat
Autos.init()
for _, step in { function() Visuals.init() end, function() Scenery.init(map) end, function() WorldPass.init(map) end } do
	local ok, err = pcall(step)
	if not ok then
		warn("[Visuals] " .. tostring(err))
	end
end
Districts.init(Combat)
Story.init(map)
Temples.init()
Economy.init(map, Combat)
Life.init(Combat)
Meta.init(Plots)
Corners.init(Combat)
Pollution.init()
local skyOk, skyErr = pcall(function()
	require(script.Parent.Sky).init()
end)
if not skyOk then
	warn("[Sky] " .. tostring(skyErr))
end
require(script.Parent.Abilities).init(Combat, Combat.styles)
require(script.Parent.Crew).init(Combat)
require(script.Parent.Delivery).init()
require(script.Parent.Arena).init(Combat)
require(script.Parent.Sprint).init(Combat)
require(script.Parent.Safe).init()
require(script.Parent.Meditate).init(Combat)
require(script.Parent.Jobs).init(Combat)
require(script.Parent.Market).init()
require(script.Parent.Pois).init(Plots)
require(script.Parent.Pickups).init()

Live.init()

Plots.onSnatch = Combat.snatch
Plots.onServed = function(player)
	State.addXp(player, 5)
	Tutorial.event(player, "served")
	Story.event(player, "served")
end
Plots.onGuardHired = function(player)
	Tutorial.event(player, "guard")
end


local function passivePerMinute(profile)
	local total = 0
	for _, box in { profile.items, profile.vault } do
		for id, count in box do
			local def = Config.Items[id]
			if def and def.passive then
				total += def.passive * count * (State.livePassive and State.livePassive(profile) or 1)
			end
		end
	end
	return total
end

local function setupLeaderstats(player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local r = Instance.new("IntValue")
	r.Name = "Rupees"
	r.Parent = ls
	local t = Instance.new("StringValue")
	t.Name = "Title"
	t.Parent = ls
	local lv = Instance.new("IntValue")
	lv.Name = "Level"
	lv.Value = 1
	lv.Parent = ls
	ls.Parent = player
end

local function onPlayerAdded(player)
	setupLeaderstats(player)
	local profile = Data.load(player)
	if not player.Parent then
		return
	end

	-- Offline earnings (Nokia 3310 & friends)
	local pendingOffline
	if profile.lastSeen and profile.lastSeen > 0 then
		local away = math.clamp(os.time() - profile.lastSeen, 0, Config.MAX_OFFLINE_SECONDS)
		local perMin = passivePerMinute(profile)
		local earned = math.floor(away / 60 * perMin)
		if earned > 0 or away >= 3 * 86400 then
			-- pending: the client shows a Collect / Collect 2x popup (see Live / Shop)
			profile.live = type(profile.live) == "table" and profile.live or {}
			pendingOffline = { earned = earned, away = away }
		end
	end

	Live.onJoin(player)
	if pendingOffline then
		Live.offline(player, pendingOffline.earned, pendingOffline.away)
	end
	local slot = Plots.claim(player)
	if slot then
		player.RespawnLocation = slot.spawn
	end
	player.CharacterAdded:Connect(function(char)
		Combat.onCharacter(player, char)
		Creator.onCharacter(player, char)
	end)
	State.push(player)
	player:LoadCharacter()
	task.delay(2, function()
		if player.Parent then
			State.push(player)
			Tutorial.resume(player)
			Story.resume(player)
		end
	end)
end

local function onPlayerRemoving(player)
	Data.save(player)
	Plots.release(player)
	Data.profiles[player] = nil
	Data.loadedFromStore[player] = nil
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayerAdded, p)
end

-- Passive income tick (every 10s) + autosave (every 60s)
task.spawn(function()
	local ticks = 0
	while true do
		task.wait(10)
		ticks += 1
		for player, profile in Data.profiles do
			local perMin = passivePerMinute(profile)
			if perMin > 0 then
				State.addRupees(player, math.floor(perMin / 6 + 0.5))
			end
			if ticks % 6 == 0 then
				task.spawn(Data.save, player)
			end
		end
	end
end)

game:BindToClose(function()
	if RunService:IsStudio() then
		task.wait(1)
	end
	for _, player in Players:GetPlayers() do
		task.spawn(Data.save, player)
	end
	task.wait(2)
end)
