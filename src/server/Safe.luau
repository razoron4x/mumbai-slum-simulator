-- Safe zones: no player damage, stealing, shakedowns or knife ambushes inside.
-- The visuals thread tags parts "SafeZone" (any shape, box test). With no tagged part, a radius around the
-- spawn location (or the world origin) is used.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local R = require(ReplicatedStorage.Shared.Remotes)

local Safe = {}
Safe.FALLBACK_RADIUS = 70
local fallbackCenter

local function center()
	if fallbackCenter then
		return fallbackCenter
	end
	local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	fallbackCenter = spawn and Vector3.new(spawn.Position.X, 0, spawn.Position.Z) or Vector3.zero
	return fallbackCenter
end

function Safe.at(pos)
	local tagged = CollectionService:GetTagged("SafeZone")
	if #tagged > 0 then
		for _, part in tagged do
			if part:IsA("BasePart") then
				local rel = part.CFrame:PointToObjectSpace(pos)
				local h = part.Size / 2
				if math.abs(rel.X) <= h.X and math.abs(rel.Z) <= h.Z and math.abs(rel.Y) <= math.max(h.Y, 60) then
					return true
				end
			end
		end
		return false
	end
	local c = center()
	return Vector3.new(pos.X - c.X, 0, pos.Z - c.Z).Magnitude < Safe.FALLBACK_RADIUS
end

function Safe.player(pl)
	local hrp = pl and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
	return hrp ~= nil and Safe.at(hrp.Position)
end

-- true when a hit between these two players must be ignored
function Safe.blocked(attacker, victim)
	return Safe.player(attacker) or Safe.player(victim)
end

function Safe.init()
	local last = {}
	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, pl in Players:GetPlayers() do
				local inside = Safe.player(pl)
				if last[pl] ~= inside then
					last[pl] = inside
					R.Safe:FireClient(pl, inside)
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(pl)
		last[pl] = nil
	end)
end

return Safe
