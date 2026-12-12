-- Points of interest for the minimap / waypoint system. Modules register places; clients get the list.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local R = require(ReplicatedStorage.Shared.Remotes)

local Pois = {}
Pois.list = {} -- { name, emoji, pos, kind }
Pois.plots = nil

function Pois.add(name, emoji, pos, kind)
	table.insert(Pois.list, { name = name, emoji = emoji, pos = pos, kind = kind or "place" })
end

local function send(player)
	local home
	local slot = Pois.plots and Pois.plots.byPlayer[player]
	if slot then
		home = slot.cf.Position
	end
	local river = {}
	local ok, Extras = pcall(require, script.Parent.Extras)
	if ok and Extras.riverPath then
		for i, pt in Extras.riverPath() do
			if i % 2 == 1 then
				table.insert(river, { math.floor(pt.X), math.floor(pt.Z) })
			end
		end
	end
	R.MapData:FireClient(player, Pois.list, home, river)
end

local STORY_POIS = {
	mentor = { "Dhoom Dada (mentor)", "❗" }, trader = { "Pappu the Trader", "💰" }, foodbuyer = { "Chaat Wala (food buyer)", "🥟" },
	dungseller = { "Dung-Cake Wala", "🟤" }, temple = { "Temple", "🛕" }, inspector = { "Inspector Meena", "🕵️" },
	callcenter = { "Call Center Row", "🏢" }, gang = { "Gang turf", "🥊" }, bin = { "Street bins", "🥫" }, bag = { "Garbage bags", "🗑️" },
}
local function fromStory()
	local ok, Story = pcall(require, script.Parent.Story)
	if not ok then
		return
	end
	local have = {}
	for _, e in Pois.list do
		have[e.name] = true
	end
	for key, def in STORY_POIS do
		local pos = Story.targets[key]
		if pos and not have[def[1]] then
			Pois.add(def[1], def[2], pos, "story")
		end
	end
end

function Pois.init(Plots)
	Pois.plots = Plots
	task.delay(5, fromStory)
	Players.PlayerAdded:Connect(function(pl)
		task.delay(8, function()
			if pl.Parent then
				send(pl)
			end
		end)
	end)
	for _, pl in Players:GetPlayers() do
		task.delay(8, function()
			if pl.Parent then
				send(pl)
			end
		end)
	end
	-- re-send once everything has registered (late additions)
	task.delay(25, function()
		for _, pl in Players:GetPlayers() do
			send(pl)
		end
	end)
end

return Pois
