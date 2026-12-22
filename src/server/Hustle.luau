-- Reasons to stay and come back: Dada's tiffin boxes (playtime gifts) and the data behind the "Today" card.
-- Saved under profile.hustle. Owner / Studio: /demo tiffin (next box is ready now), /demo today (opens the card).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HustleCfg = require(ReplicatedStorage.Shared.HustleCfg)
local Net = require(ReplicatedStorage.Shared.Net)
local ChatCmd = require(script.Parent.ChatCmd)
local State = require(script.Parent.State)
local LD = require(script.Parent.LiveData)
local Story = require(script.Parent.Story)

local Hustle = {}
local TICK = 5

local function data(player)
	local p = State.get(player)
	if not p then
		return nil
	end
	local day = os.time() // 86400
	local h = p.hustle
	if type(h) ~= "table" or h.day ~= day then
		h = { day = day, secs = 0, claimed = 0 }
		p.hustle = h
	end
	return h, p
end

local function send(player, open)
	local h, p = data(player)
	if not h then
		return
	end
	Net.push(player, "hustle", {
		secs = h.secs, claimed = h.claimed, streak = p.streak or 0,
		returning = (p.lastSeen or 0) > 0, open = open or nil,
	})
end

local function claim(player)
	local h = data(player)
	if not h or not LD.get(player) then
		return
	end
	local box = HustleCfg.TIFFINS[h.claimed + 1]
	if not box or h.secs + TICK < box.min * 60 then
		send(player)
		return
	end
	h.claimed += 1
	for _, r in box.rewards do
		LD.grant(player, r)
	end
	State.notify(player, "Dada's tiffin: " .. box.label .. "!", Color3.fromRGB(255, 220, 90))
	send(player)
end

function Hustle.init()
	Net.on("tiffin", claim)
	Net.on("today", function(player)
		Story.describe(player) -- the client may have missed the join-time objective; the card shows it
		send(player)
	end)
	local function hook(player)
		ChatCmd.hook(player, function(msg)
			if not (RunService:IsStudio() or player.UserId == game.CreatorId) then
				return
			end
			local msgl = string.lower(msg)
			local h = data(player)
			if h and string.match(msgl, "^/demo%s+tiffin") then
				local box = HustleCfg.TIFFINS[h.claimed + 1]
				if not box then
					h.claimed, box = 0, HustleCfg.TIFFINS[1]
				end
				h.secs = math.max(h.secs, box.min * 60)
				send(player)
			elseif string.match(msgl, "^/demo%s+today") then
				send(player, true)
			end
		end)
	end
	Players.PlayerAdded:Connect(hook)
	for _, p in Players:GetPlayers() do
		hook(p)
	end
	task.spawn(function()
		while true do
			task.wait(TICK)
			for _, player in Players:GetPlayers() do
				local h = data(player)
				if h then
					h.secs += TICK
				end
			end
		end
	end)
end

return Hustle
