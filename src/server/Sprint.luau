-- Sprint with stamina. The client only asks; speed and stamina live here.
-- Stamina drains twice as fast in polluted air (hazardous / dangerous zones).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local R = require(ReplicatedStorage.Shared.Remotes)
local Pollution = require(script.Parent.Pollution)

local Sprint = {}
local MAX = 100
local DRAIN, REGEN = 16, 12 -- per second
local st = {} -- [Player] = { stamina, want, on, last }

local function get(pl)
	if not st[pl] then
		st[pl] = { stamina = MAX, want = false, on = false, sent = -1 }
	end
	return st[pl]
end

function Sprint.init(Combat)
	R.Sprint.OnServerEvent:Connect(function(pl, on)
		get(pl).want = on == true
	end)
	Players.PlayerRemoving:Connect(function(pl)
		st[pl] = nil
	end)
	task.spawn(function()
		local dt = 0.2
		while true do
			task.wait(dt)
			for _, pl in Players:GetPlayers() do
				local s = get(pl)
				local hum = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
				local moving = hum and hum.MoveDirection.Magnitude > 0.1
				local should = s.want and hum ~= nil and hum.Health > 0 and s.stamina > (s.on and 0 or 15) and moving
				if should then
					local zone = Pollution.tierOf(pl)
					s.stamina = math.max(0, s.stamina - DRAIN * (zone == "normal" and 1 or 2) * dt)
				else
					s.stamina = math.min(MAX, s.stamina + REGEN * dt * (s.want and 0.3 or 1))
				end
				if should ~= s.on then
					s.on = should
					Combat.setSprint(pl, should)
				end
				local shown = math.floor(s.stamina)
				if shown ~= s.sent or s.on ~= s.sentOn then
					s.sent, s.sentOn = shown, s.on
					R.Stamina:FireClient(pl, shown, s.on)
				end
			end
		end
	end)
end

return Sprint
