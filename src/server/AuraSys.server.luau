-- Aura on/off. The aura is no longer always on: press X (or the Aura button) to switch it on. It drains an Aura bar
-- while on, refills while off, and switches itself off at zero. The server owns the state (attributes AuraOn,
-- AuraEnergy, AuraMax); the aura's gameplay effect (poison-air protection, see Pollution) only counts while it is on.
-- Duration is an upgrade: skill stat "aura" (levels 0..5, +10s per level on top of a 20s base).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Shared.Net)
local State = require(script.Parent.State)

local MAX = 100
local BASE_SECS, PER_LEVEL = 20, 10
local REGEN_SECS = 25 -- empty to full while off
local MIN_TO_START = 10
local TICK = 0.25

local AuraSys = {}
local energy = {} -- [Player] = number

local function level(player)
	local p = State.get(player)
	return math.clamp((p and p.stats and p.stats.aura) or 0, 0, 5)
end

function AuraSys.duration(player)
	return BASE_SECS + PER_LEVEL * level(player)
end

local function publish(player, force)
	local e = energy[player] or MAX
	local shown = math.floor(e * 10 + 0.5) / 10
	if force or player:GetAttribute("AuraEnergy") ~= shown then
		player:SetAttribute("AuraEnergy", shown)
	end
end

function AuraSys.set(player, on, quiet)
	on = on == true
	if (player:GetAttribute("AuraOn") == true) == on then
		return
	end
	player:SetAttribute("AuraOn", on)
	if not quiet then
		State.notify(player, on and "Aura on" or "Aura off", on and Color3.fromRGB(190, 150, 255) or Color3.fromRGB(190, 190, 210))
	end
end

local function toggle(player, want)
	if (player:GetAttribute("AuraTier") or 0) < 1 then
		State.notify(player, "You have no aura yet. Spin for one!", Color3.fromRGB(255, 200, 120))
		return
	end
	local on = player:GetAttribute("AuraOn") == true
	if want == nil then
		want = not on
	end
	if want and not on then
		if (energy[player] or MAX) < MIN_TO_START then
			State.notify(player, "Aura is recharging...", Color3.fromRGB(255, 200, 120))
			return
		end
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then
			return
		end
	end
	AuraSys.set(player, want == true)
end

local function setup(player)
	energy[player] = MAX
	player:SetAttribute("AuraMax", MAX)
	player:SetAttribute("AuraDur", AuraSys.duration(player))
	player:SetAttribute("AuraOn", false)
	publish(player, true)
	player.CharacterAdded:Connect(function()
		AuraSys.set(player, false, true)
	end)
end

Net.on("auratoggle", function(player, want)
	toggle(player, type(want) == "boolean" and want or nil)
end)

Players.PlayerAdded:Connect(setup)
for _, pl in Players:GetPlayers() do
	setup(pl)
end
Players.PlayerRemoving:Connect(function(pl)
	energy[pl] = nil
end)

-- demo helper: /demo auratoggle fills the bar and gives a tier if the player has none
function AuraSys.fill(player)
	energy[player] = MAX
	publish(player, true)
end

task.spawn(function()
	while true do
		task.wait(TICK)
		for _, pl in Players:GetPlayers() do
			local e = energy[pl]
			if e then
				local dur = AuraSys.duration(pl)
				if pl:GetAttribute("AuraDur") ~= dur then
					pl:SetAttribute("AuraDur", dur)
				end
				if pl:GetAttribute("AuraOn") == true then
					e -= MAX / dur * TICK
					if e <= 0 or (pl:GetAttribute("AuraTier") or 0) < 1 then
						e = math.max(e, 0)
						AuraSys.set(pl, false, true)
						State.notify(pl, "Aura faded. It will recharge.", Color3.fromRGB(190, 190, 210))
					end
				else
					e = math.min(MAX, e + MAX / REGEN_SECS * TICK)
				end
				energy[pl] = e
				publish(pl)
			end
		end
	end
end)

_G.AuraSys = AuraSys -- so the demo script can reach it without a require cycle
