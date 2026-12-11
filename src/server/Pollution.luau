-- Air pollution zones. Hazardous air slowly poisons (about 20 minutes to die), dangerous air is slower
-- (about 7 minutes), normal air is safe, and you heal when you leave. Hazardous zones also give
-- rarer loot (see Loot.roll). Zones come from CollectionService tags / attributes set by the visuals
-- thread ("AQIHazardous", "AQIDangerous" on parts) plus built-in defaults for the districts.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)

local Pollution = {}
Pollution.zone = {} -- [Player] = "normal" | "dangerous" | "hazardous"
local tracked = {} -- [Player] = health we expect while poisoned

local function inRect(pos, b, pad)
	return pos.X > b.x1 - pad and pos.X < b.x2 + pad and pos.Z > b.z1 - pad and pos.Z < b.z2 + pad
end

local function inPart(pos, part)
	local rel = part.CFrame:PointToObjectSpace(pos)
	local h = part.Size / 2
	return math.abs(rel.X) <= h.X and math.abs(rel.Z) <= h.Z and rel.Y > -h.Y - 30 and rel.Y < h.Y + 120
end

function Pollution.tierAt(pos)
	local Districts = require(script.Parent.Districts) -- lazy: avoids a require cycle through Loot
	local tier = "normal"
	for _, part in CollectionService:GetTagged("AQIHazardous") do
		if part:IsA("BasePart") and inPart(pos, part) then
			return "hazardous"
		end
	end
	for _, part in CollectionService:GetTagged("AQIDangerous") do
		if part:IsA("BasePart") and inPart(pos, part) then
			tier = "dangerous"
		end
	end
	if tier == "dangerous" then
		return tier
	end
	if inRect(pos, Districts.callCenter, 0) then
		return "hazardous"
	end
	if inRect(pos, Districts.maze, 0) then
		return "dangerous"
	end
	return "normal"
end

function Pollution.tierOf(player)
	return Pollution.zone[player] or "normal"
end

function Pollution.init()
	task.spawn(function()
		while true do
			task.wait(1)
			for _, pl in Players:GetPlayers() do
				local char = pl.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hrp and hum and hum.Health > 0 then
					local tier = Pollution.tierAt(hrp.Position)
					if Pollution.zone[pl] ~= tier then
						Pollution.zone[pl] = tier
						R.Zone:FireClient(pl, tier, Config.ZONE_NAMES[tier])
					end
					local secs = Config.POISON_SECS[tier]
					if secs then
						-- lock health to a falling line so natural regen cannot cancel the poison
						local cur = math.min(tracked[pl] or hum.Health, hum.Health)
						cur -= hum.MaxHealth / secs
						tracked[pl] = cur
						hum.Health = math.max(cur, 0)
					else
						tracked[pl] = nil
					end
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		Pollution.zone[p], tracked[p] = nil, nil
	end)
end

return Pollution
