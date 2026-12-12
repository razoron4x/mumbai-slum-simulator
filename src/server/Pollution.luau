-- Air pollution zones. Hazardous air slowly poisons (about 20 minutes to die), dangerous air is slower
-- (about 7 minutes), normal air is safe, and you heal when you leave. Hazardous zones also give
-- rarer loot (see Loot.roll). Zones come from CollectionService tags / attributes set by the visuals
-- thread ("AQIHazardous", "AQIDangerous" on parts) plus built-in defaults for the districts.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)

local Pollution = {}
Pollution.zone = {} -- [Player] = "normal" | "dangerous" | "hazardous"
local tracked = {} -- [Player] = health we expect while poisoned
local tipAt = {} -- [Player] = os.clock() of the last "get a rarer aura" hint

local function auraTier(player)
	if player:GetAttribute("AuraOn") ~= true then
		return 0 -- the aura only protects while it is switched on (X)
	end
	return math.clamp(player:GetAttribute("AuraTier") or 0, 0, 5)
end

-- damage multiplier from your aura: 1 = full poison, 0 = fully protected
function Pollution.resist(player, tier)
	local row = Config.AURA_RESIST[tier]
	return row and row[auraTier(player)] or 1
end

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

-- Indoors = a part tagged "Indoor" contains you, or you are under a roof within 30 studs with solid
-- cover on at least 3 of 4 sides within 12 studs (rooms, shacks, Kowloon-style enclosed hallways).
local DIRS = { Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) }
local function isIndoors(char, hrp)
	local pos = hrp.Position
	for _, part in CollectionService:GetTagged("Indoor") do
		if part:IsA("BasePart") then
			local rel = part.CFrame:PointToObjectSpace(pos)
			local h = part.Size / 2
			if math.abs(rel.X) <= h.X and math.abs(rel.Y) <= h.Y and math.abs(rel.Z) <= h.Z then
				return true
			end
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local from = pos + Vector3.new(0, 1.5, 0)
	local roof = workspace:Raycast(from, Vector3.new(0, 30, 0), params)
	if not roof or roof.Instance.Transparency >= 0.9 then
		return false
	end
	local walls = 0
	for _, d in DIRS do
		if workspace:Raycast(from, d * 12, params) then
			walls += 1
		end
	end
	return walls >= 3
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
					local prof = State.get(pl)
					if prof and pl:GetAttribute("AuraTier") ~= (prof.auraTier or 0) then
						pl:SetAttribute("AuraTier", prof.auraTier or 0)
					end
					local tier = Pollution.tierAt(hrp.Position)
					local indoors = tier ~= "normal" and isIndoors(char, hrp)
					if pl:GetAttribute("Indoors") ~= indoors then
						pl:SetAttribute("Indoors", indoors) -- the AQI meter reads this
					end
					if Pollution.zone[pl] ~= tier or pl:GetAttribute("ZoneIn") ~= indoors then
						pl:SetAttribute("ZoneIn", indoors)
						Pollution.zone[pl] = tier -- raw tier still drives rarer loot
						if indoors then
							R.Zone:FireClient(pl, "normal", "🏠 Indoors: filtered air, safe to rest")
						else
							R.Zone:FireClient(pl, tier, Config.ZONE_NAMES[tier])
						end
					end
					local secs = not indoors and Config.POISON_SECS[tier] or nil
					local mult = secs and Pollution.resist(pl, tier) or 1
					local protected = secs ~= nil and mult <= 0
					if pl:GetAttribute("AuraSafe") ~= protected then
						pl:SetAttribute("AuraSafe", protected) -- the AQI meter shows "aura protects you"
					end
					if secs and not protected then
						-- lock health to a falling line so natural regen cannot cancel the poison (aura slows the line)
						local cur = math.min(tracked[pl] or hum.Health, hum.Health)
						cur -= hum.MaxHealth / secs * mult
						tracked[pl] = cur
						hum.Health = math.max(cur, 0)
						-- hint: how to get in safely
						if os.clock() - (tipAt[pl] or 0) > 45 then
							tipAt[pl] = os.clock()
							local need = Config.AURA_NEED[tier]
							State.notify(pl, ("Poison air! Spin for a rarer aura: %s protects you here. You have %s."):format(Config.AURA_NAMES[need], Config.AURA_NAMES[auraTier(pl)]), Color3.fromRGB(255, 170, 120))
						end
					else
						tracked[pl] = nil
						if protected and auraTier(pl) >= 5 and tier == "hazardous" and hum.Health < hum.MaxHealth then
							hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * Config.AURA_LEGEND_REGEN) -- Legendary thrives in toxic air
						end
					end
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		Pollution.zone[p], tracked[p], tipAt[p] = nil, nil, nil
	end)
end

return Pollution
