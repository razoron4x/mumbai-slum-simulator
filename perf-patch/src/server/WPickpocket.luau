-- Pickpocket skill tree (pick 7) and crowds that react to your aura (pick 71).
-- Press Z (or the Pickpocket button) next to a street walker to lift their wallet. Skill points come from successful lifts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local WR = require(ReplicatedStorage.Shared.WorldRemotes)
local WorldCfg = require(ReplicatedStorage.Shared.WorldCfg)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local WLib = require(script.Parent.WLib)

local WPickpocket = {}
local C = WLib.C
local lastTry = {}
local victimUntil = {} -- [npc] = os.clock()
local skillDefs = {}
for _, s in WorldCfg.Skills do
	skillDefs[s.id] = s
end

local VICTIM_LINES = { "Hey! My wallet!", "Chor! Chor!", "Arre, who touched me?!", "Meri jeb! My pocket!" }
local FOOL_LINES = { "Is that my... never mind.", "Did I just feel a breeze?", "Hmm, wallet feels lighter." }

local function level(player, id)
	local w = WLib.data(player)
	return w and w.skills[id] or 0
end
WPickpocket.level = level

local function nearestWalker(root, reach)
	local best, bd = nil, reach
	for npc in Util.npcs do
		if npc.Parent and npc.Name == "Walker" and not npc:GetAttribute("Fightable") then
			local p = npc:GetPivot().Position
			local d = (Vector3.new(p.X, root.Position.Y, p.Z) - root.Position).Magnitude
			if d < bd then
				best, bd = npc, d
			end
		end
	end
	return best, bd
end

local function attempt(player)
	if not WLib.cooldown(lastTry, player, math.max(1.2, 2.6 - 0.2 * level(player, "light"))) then
		return
	end
	local root = WLib.rootOf(player)
	local w = WLib.data(player)
	if not root or not w then
		return
	end
	local npc, dist = nearestWalker(root, 7.5)
	if not npc then
		WLib.note(player, "Stand right behind someone in the crowd to pickpocket (Z).", C(255, 210, 140))
		return
	end
	if victimUntil[npc] and victimUntil[npc] > os.clock() then
		WLib.note(player, "Their pockets are empty. Try someone else!", C(255, 210, 140))
		return
	end
	victimUntil[npc] = os.clock() + 45
	local toMe = (root.Position - npc:GetPivot().Position) * Vector3.new(1, 0, 1)
	local behind = toMe.Magnitude > 0.1 and npc:GetPivot().LookVector:Dot(toMe.Unit) < -0.2
	local chance = 0.46 + 0.08 * level(player, "light") + (behind and (0.14 + 0.1 * level(player, "stealth")) or 0) - (dist > 5 and 0.1 or 0)
	chance = math.clamp(chance, 0.1, 0.95)
	if math.random() < chance then
		local cash = math.floor(math.random(18, 70) * (1 + 0.12 * level(player, "light")))
		State.pay(player, cash, "Wallet lifted!")
		if math.random() < 0.12 then
			local Loot = require(script.Parent.Loot)
			WLib.give(player, Loot.roll(1, player), 1, "found in the wallet")
		end
		w.picked += 1
		if w.picked % 3 == 0 then
			w.skillPts += 1
			WLib.note(player, "+1 Pickpocket skill point! Spend it in the Hustle Book (J).", C(190, 150, 255))
		end
		State.addXp(player, 4)
		WR.Bubble:FireAllClients(npc:FindFirstChild("Head") or npc.PrimaryPart, FOOL_LINES[math.random(#FOOL_LINES)], "...")
		WR.Pose:FireClient(player, npc) -- tiny sparkle on the victim
		pcall(function()
			require(script.Parent.Story).event(player, "pickpocket")
		end)
	else
		Util.say(npc, VICTIM_LINES[math.random(#VICTIM_LINES)], 3, true)
		WR.Bubble:FireAllClients(npc:FindFirstChild("Head") or npc.PrimaryPart, "CHOR!", "!!")
		local alarm = 0.7 - 0.2 * level(player, "distract")
		if math.random() < alarm then
			pcall(function()
				local Combat = require(script.Parent.Combat)
				if Combat.onCrime then
					Combat.onCrime(player, nil, "stealing")
				end
			end)
			WLib.note(player, "Caught! The street is shouting. Watch for cops.", C(255, 130, 110))
		else
			WLib.note(player, "Smooth. They blamed the pigeon.", C(190, 255, 190))
		end
	end
	WLib.pushBook(player)
end

local function buySkill(player, id)
	local w = WLib.data(player)
	local def = skillDefs[id]
	if not w or not def then
		return
	end
	local lv = w.skills[id] or 0
	if lv >= def.max then
		WLib.note(player, def.name .. " is already maxed.")
		return
	end
	if w.skillPts < 1 then
		WLib.note(player, "No skill points. Lift 3 wallets (Z) for one.", C(255, 190, 120))
		return
	end
	w.skillPts -= 1
	w.skills[id] = lv + 1
	WLib.note(player, ("%s level %d!"):format(def.name, lv + 1), C(190, 150, 255))
	WLib.pushBook(player)
end

-- ===== crowds react to your aura (71) =====
local REACT = {
	[1] = { "Ooh, you glow!", "Nice vibe, bhaiya.", "Who is that?" },
	[2] = { "Wow, that aura!", "Is that... a green glow?", "He's somebody." },
	[3] = { "Wah wah wah!", "Arre, a star!", "Bhai, autograph?" },
	[4] = { "Maharaj!", "Bow down, everyone!", "I'm telling my kids!" },
	[5] = { "RUN! He is too powerful!", "Legend alert!", "Take my wallet, take everything!" },
}

local function reactLoop()
	while true do
		task.wait(2.2)
		for _, pl in Players:GetPlayers() do
			local tier = pl:GetAttribute("AuraTier") or 0
			local root = WLib.rootOf(pl)
			if tier > 0 and root then
				local n = 0
				for npc in Util.npcs do
					if n >= 2 then
						break
					end
					if npc.Parent and npc.Name == "Walker" and not npc:GetAttribute("Frozen") and not npc:GetAttribute("Fightable") then
						local p = npc:GetPivot().Position
						if (p - root.Position).Magnitude < 20 and math.random() < 0.35 then
							n += 1
							local lines = REACT[tier]
							local head = npc:FindFirstChild("Head")
							if head then
								-- (ambient aura-reaction bubble removed)
							end
							npc:SetAttribute("Frozen", true)
							if tier >= 3 then
								Util.setActivity(npc, "dance")
							end
							task.delay(2.8, function()
								if npc.Parent then
									npc:SetAttribute("Frozen", nil)
									if tier >= 3 then
										npc:SetAttribute("Activity", nil)
										game:GetService("CollectionService"):RemoveTag(npc, "ActNpc")
									end
								end
							end)
						end
					end
				end
			end
		end
	end
end

function WPickpocket.init()
	WR.Pickpocket.OnServerEvent:Connect(attempt)
	WR.SkillBuy.OnServerEvent:Connect(function(player, id)
		if type(id) == "string" then
			buySkill(player, id)
		end
	end)
	-- Lock Wizard: fewer padlock picks for you when you snatch from others (applied by WLib's Plots hook)
	WLib.lockLevel = function(player)
		return level(player, "lock")
	end
	task.spawn(reactLoop)
end

function WPickpocket.demo(player)
	local w = WLib.data(player)
	if w then
		w.skillPts += 3
	end
	WLib.pushBook(player)
	WR.Book:FireClient(player, "open", "skills")
end

return WPickpocket
