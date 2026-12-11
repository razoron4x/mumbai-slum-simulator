-- Corner encounters. The visuals thread tags spawn points CornerBeggar / CornerThug / CornerCop
-- (CollectionService tags, or Instances with those names). We bring them to life:
--   beggar: sits and asks for coins (₹10 = luck buff)
--   thug: ambushes passers-by and tries to stab them with a knife (dodge by moving away!)
--   cop: stops you and shakes you down (or take the bribe route)
-- If nothing is tagged yet, a few fallback corners are placed so the feature always works.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Loot = require(script.Parent.Loot)
local Police = require(script.Parent.Police)

local Corners = {}
local C = Color3.fromRGB
local CombatRef
local used = {}

local function posOf(inst)
	if inst:IsA("BasePart") then
		return Vector3.new(inst.Position.X, 0, inst.Position.Z)
	elseif inst:IsA("Attachment") then
		local w = inst.WorldPosition
		return Vector3.new(w.X, 0, w.Z)
	elseif inst:IsA("Model") then
		local p = inst:GetPivot().Position
		return Vector3.new(p.X, 0, p.Z)
	end
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function nearestPlayer(pos, r)
	local best, bd = nil, r
	for _, pl in Players:GetPlayers() do
		local h = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
		if h then
			local d = (flat(h.Position) - flat(pos)).Magnitude
			if d < bd then
				best, bd = pl, d
			end
		end
	end
	return best, bd
end

-- ===== sitting beggar =====
local function beggar(pos)
	local npc = Util.person(CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)), { name = "Corner Beggar", role = "beggar" })
	local hum = npc:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Sit = true
	end
	npc:PivotTo(npc:GetPivot() * CFrame.new(0, -1.3, 0))
	Util.billboard(npc.Head, "Please sir, spare some rupees?", { y = 2, w = 230, h = 24, color = C(255, 255, 255), maxDist = 40 })
	local asked = {}
	local cd = {}
	Util.prompt(npc.HumanoidRootPart, "Give ₹10", "A little kindness brings luck", { hold = 0.3, dist = 9 }).Triggered:Connect(function(player)
		if cd[player] and os.clock() - cd[player] < 20 then
			Util.say(npc, "You are so kind already, sir. God bless.", 3, true)
			return
		end
		if not State.spend(player, 10) then
			State.notify(player, "You don't have ₹10 to spare right now.", C(255, 200, 120))
			return
		end
		cd[player] = os.clock()
		Loot.lucky[player] = os.clock() + 90
		Util.say(npc, "Thank you, sir! Good luck follows you!", 4, true)
		State.notify(player, "🍀 Good luck! Better loot odds for 90 seconds.", C(150, 255, 160))
	end)
	task.spawn(function()
		while npc.Parent do
			task.wait(2)
			local pl, d = nearestPlayer(pos, 16)
			if pl and os.clock() - (asked[pl] or 0) > 25 then
				asked[pl] = os.clock()
				Util.say(npc, ({ "Please sir, spare some rupees?", "Please sir, anything for chai?", "Sir, please... a little help?" })[math.random(3)], 3, true)
			end
		end
	end)
end

-- ===== ambushing thug with a knife =====
local function thug(pos)
	local npc = Util.person(CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)), { name = "Corner Thug", role = "thug" })
	npc:SetAttribute("Fightable", true)
	npc:SetAttribute("MaxHP", Config.THUG_HP)
	npc:SetAttribute("HP", Config.THUG_HP)
	npc:SetAttribute("Role", "thug")
	Util.billboard(npc.Head, "🔪 Thug", { y = 2.6, w = 120, h = 24, color = C(255, 120, 100), maxDist = 40 })
	local cool = {}
	task.spawn(function()
		while npc.Parent do
			task.wait(1.5)
			if npc:GetAttribute("Fightable") and not npc:GetAttribute("Frozen") then
				local pl, d = nearestPlayer(npc:GetPivot().Position, 17)
				local p = pl and State.get(pl)
				local hrp = pl and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
				local hum = pl and pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
				if pl and p and hrp and hum and hum.Health > 0 and not require(script.Parent.Safe).player(pl) and os.clock() - (cool[pl] or 0) > 25 then
					cool[pl] = os.clock()
					Util.say(npc, "Nice jacket. Give me your wallet or I cut you!", 3, true)
					local home = npc:GetPivot().Position
					local to = flat(hrp.Position) - flat(npc:GetPivot().Position)
					local stand = flat(hrp.Position) - (to.Magnitude > 1 and to.Unit or Vector3.new(0, 0, 1)) * 3
					Util.tweenModel(npc, CFrame.lookAt(stand, flat(hrp.Position)), math.max(0.8, (stand - flat(npc:GetPivot().Position)).Magnitude / 12)).Completed:Wait()
					if npc.Parent and npc:GetAttribute("Fightable") then
						-- the stab: a wind-up, then it only lands if you stay close
						local bg = Util.billboard(npc.Head, "🔪 STAB!", { y = 3.2, w = 140, h = 36, color = C(255, 80, 80), onTop = true })
						Debris:AddItem(bg, 0.9)
						task.wait(0.7)
						local h2 = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
						local hm2 = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
						if npc.Parent and h2 and hm2 and (flat(h2.Position) - flat(npc:GetPivot().Position)).Magnitude < 6.5 then
							local dmg = 14
							if hm2.Health > dmg + 20 then
								hm2:TakeDamage(dmg * State.damageTaken(pl))
							end
							h2.AssemblyLinearVelocity = (flat(h2.Position) - flat(npc:GetPivot().Position)).Unit * 30 + Vector3.new(0, 25, 0)
							local lost = math.min(math.floor(p.rupees * 0.08), 60)
							if lost > 0 and State.spend(pl, lost) then
								State.notify(pl, "🔪 You got shanked and lost ₹" .. lost .. "! Hit him back (Q)!", C(255, 120, 120))
							else
								State.notify(pl, "🔪 He shanked you! Hit him back (Q)!", C(255, 120, 120))
							end
							if CombatRef then
								CombatRef.stun(pl, 0.8)
							end
						else
							Util.say(npc, "Hey, hold still!", 2, true)
						end
						task.wait(1)
						if npc.Parent and npc:GetAttribute("Fightable") then
							Util.tweenModel(npc, CFrame.new(home), 3).Completed:Wait()
						end
					end
				end
			end
		end
	end)
end

local handlers = {
	CornerBeggar = beggar,
	CornerThug = thug,
	CornerCop = function(pos)
		Police.spawnCorner(pos)
	end,
}

local function handle(tag, inst)
	if used[inst] then
		return
	end
	local pos = posOf(inst)
	if pos then
		used[inst] = true
		task.spawn(handlers[tag], pos)
	end
end

function Corners.init(Combat)
	CombatRef = Combat
	local any = false
	for tag in handlers do
		for _, inst in CollectionService:GetTagged(tag) do
			any = true
			handle(tag, inst)
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(inst)
			handle(tag, inst)
		end)
	end
	-- also accept instances simply named like the tags
	for _, d in workspace:GetDescendants() do
		if handlers[d.Name] and (d:IsA("BasePart") or d:IsA("Attachment") or d:IsA("Model")) then
			any = true
			handle(d.Name, d)
		end
	end
	workspace.DescendantAdded:Connect(function(d)
		if handlers[d.Name] and (d:IsA("BasePart") or d:IsA("Attachment") or d:IsA("Model")) then
			handle(d.Name, d)
		end
	end)
	-- fallback corners until the visuals thread's spawn points exist
	task.delay(15, function()
		if next(used) == nil then
			for _, p in { Vector3.new(-205, 0, 170), Vector3.new(-120, 0, 196), Vector3.new(-262, 0, 232) } do
				task.spawn(beggar, p)
			end
			for _, p in { Vector3.new(-235, 0, 186), Vector3.new(-150, 0, 252) } do
				task.spawn(thug, p)
			end
			task.spawn(Police.spawnCorner, Vector3.new(-180, 0, 150))
		end
	end)
end

return Corners
