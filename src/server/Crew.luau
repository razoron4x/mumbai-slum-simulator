-- Hire a gangster crew (up to 3) from the Recruiter at the top of Call Center Row.
-- Crew members follow you and brawl for you (slapstick damage only). Saved as p.crew.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Pois = require(script.Parent.Pois)
local Story = require(script.Parent.Story)

local Crew = {}
local C = Color3.fromRGB
local Combat
local members = {} -- [Player] = { model, ... }
local NAMES = { "Bhola", "Guddu", "Chhotu Bhai", "Pintu", "Raka", "Tiger" }
local LINES = { "Boss, say the word!", "Who we hitting today?", "Chai first, fighting later.", "DHISHOOM!", "Boss ki jai!" }

local function spawnMember(player, i)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return nil
	end
	local m = Util.person(hrp.CFrame * CFrame.new((i - 2) * 4, 0, 5), { name = NAMES[math.random(#NAMES)], role = "thug" })
	m:SetAttribute("Frozen", true)
	m:SetAttribute("CrewOf", player.UserId)
	Util.billboard(m.Head, "🤝 " .. m.Name .. " (crew)", { y = 2.6, w = 200, h = 26, color = C(150, 255, 160), maxDist = 50 })
	return m
end

local function reconcile(player)
	local p = State.get(player)
	if not p then
		return
	end
	local list = members[player] or {}
	members[player] = list
	for i = #list, 1, -1 do
		if not list[i].Parent then
			table.remove(list, i)
		end
	end
	while #list > (p.crew or 0) do
		table.remove(list):Destroy()
	end
	while #list < (p.crew or 0) do
		local m = spawnMember(player, #list + 1)
		if not m then
			return
		end
		table.insert(list, m)
	end
end

local function moveTo(m, pos, secs)
	local hrp = m:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local cur = hrp.Position
	local goal = Vector3.new(pos.X, cur.Y, pos.Z)
	if (goal - cur).Magnitude < 0.5 then
		return
	end
	TweenService:Create(hrp, TweenInfo.new(secs, Enum.EasingStyle.Linear), { CFrame = CFrame.lookAt(goal, goal + (goal - cur).Unit) }):Play()
end

local function tick(player)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local list = members[player]
	if not hrp or not list then
		return
	end
	for i, m in list do
		local mh = m:FindFirstChild("HumanoidRootPart")
		if mh then
			local tgt = Combat.nearestTarget(player, 16, mh.Position)
			if tgt and tgt.kind == "player" then
				tgt = nil -- crews never start fights with other players
			end
			if tgt and math.random() < 0.7 then
				local dir = (tgt.pos - mh.Position) * Vector3.new(1, 0, 1)
				moveTo(m, tgt.pos - (dir.Magnitude > 3 and dir.Unit * 3 or Vector3.zero), 0.4)
				task.delay(0.4, function()
					if m.Parent then
						Combat.strike(player, tgt.pos, 6, 12, { stun = 0.8, fling = 25, dir = dir.Magnitude > 0 and dir.Unit or Vector3.new(0, 0, 1), text = "👊", noKnife = true })
					end
				end)
			else
				local back = hrp.CFrame * CFrame.new((i - (#list + 1) / 2) * 4.5, 0, 5)
				if (mh.Position - back.Position).Magnitude > 6 then
					if (mh.Position - hrp.Position).Magnitude > 60 then
						mh.CFrame = back
					else
						moveTo(m, back.Position, 0.8)
					end
				end
				if math.random() < 0.03 then
					Util.say(m, LINES[math.random(#LINES)], 2)
				end
			end
		end
	end
end

function Crew.cost(player)
	local p = State.get(player)
	return p and Config.CREW_COST * ((p.crew or 0) + 1) or 0
end

-- Shared by the Recruiter and flip-phone delivery. Returns true when a member was hired.
function Crew.hire(player, npc)
	local p = State.get(player)
	if not p then
		return false
	end
	if (p.crew or 0) >= Config.CREW_MAX then
		Util.say(npc, "Your crew is full, boss. Three is plenty!", 3, true)
		return false
	end
	local cost = Config.CREW_COST * ((p.crew or 0) + 1)
	if not State.spend(player, cost) then
		State.notify(player, "A new crew member costs ₹" .. cost, C(255, 200, 120))
		return false
	end
	p.crew = (p.crew or 0) + 1
	State.push(player)
	reconcile(player)
	Util.say(npc, "Sharp lad! He will follow you anywhere.", 3, true)
	R.Announce:FireAllClients("🤝 " .. player.DisplayName .. " now leads a crew of " .. p.crew .. "!", "funny")
	return true
end

function Crew.init(combat)
	Combat = combat
	local pos = require(script.Parent.Landmarks).place(6, 80, 160, Vector3.new(200, 0, -72))
	Story.targets.recruiter = pos
	local npc = Util.person(CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)), { name = "Recruiter", role = "gangleader" })
	Util.billboard(npc.Head, "🤝 Crew Recruiter 'Sher Singh'", { y = 2.6, w = 260, h = 28, color = C(255, 230, 140), maxDist = 70 })
	Pois.add("Crew Recruiter", "🤝", pos, "crew")
	Util.prompt(npc.HumanoidRootPart, "Hire crew", "Recruiter", { hold = 0.4, dist = 10 }).Triggered:Connect(function(player)
		Crew.hire(player, npc)
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			for _, pl in Players:GetPlayers() do
				reconcile(pl)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1.4)
			for _, pl in Players:GetPlayers() do
				tick(pl)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(pl)
		for _, m in members[pl] or {} do
			m:Destroy()
		end
		members[pl] = nil
	end)
end

return Crew
