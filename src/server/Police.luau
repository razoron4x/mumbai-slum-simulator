-- Comic corrupt-cop slapstick (think cartoon "wanted level"): portly patrol cops with batons who
-- shake you down for a "tea fee", can be bribed to look the other way, slap on silly fake charges,
-- and radio in a swarm if you run. Everything is a harmless timeout: a fine and a short stint in the
-- Chai Cell. Pure caricature of cartoon cops, never about real people.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Story = require(script.Parent.Story)

local Police = {}
local PATROL_COPS = 11
local SWARM_COPS = 4
local CHASE_SECONDS = 60
local BLIND_EYE_SECONDS = 90
local BRIBE_COST = 150
local JAIL_SECONDS = 12
local JAIL_POS = Vector3.new(0, 420, 0)

Police.wanted = {} -- [Player] = os.clock() expiry of the chase
Police.blind = {} -- [Player] = os.clock() expiry of the blind eye
local jailed = {}
local busy = {} -- [Player] = true while a cop is shaking them down / chasing / jailed
local patrols = {}
local PlotsRef

local TIPS = {
	"Nice bag. Tea fee required.", "Routine check. Routine fee.", "Speeding on foot! ₹ fine!",
	"Your shadow looks suspicious.", "Walking too confidently. That's a fine.", "Receipt? No receipt, no walking.",
}
local CHARGES = {
	"Suspicious whistling", "Unlicensed jogging", "Overly fast chappal", "Walking in a walking style", "Owning a shadow without permit",
	"Illegally wearing sandals on a Tuesday", "Looking at a cop's samosa",
}

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function atHome(player, hrp)
	local slot = PlotsRef and PlotsRef.byPlayer[player]
	return (slot and hrp and (hrp.Position - slot.cf.Position).Magnitude < Config.HOME_SAFE_RADIUS) or (hrp ~= nil and require(script.Parent.Safe).at(hrp.Position))
end

local function isBlind(player)
	return (Police.blind[player] or 0) > os.clock()
end

local function makeCop(pos, swarm)
	local m = Util.person(CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)), { name = "Constable", role = "police" })
	m:SetAttribute("Cop", true)
	-- baton welded to the right hand
	local hand = m:FindFirstChild("RightHand")
	if hand then
		local b = Instance.new("Part")
		b.Name = "Baton"
		b.Size = Vector3.new(0.35, 0.35, 2.4)
		b.Color = Color3.fromRGB(110, 70, 40)
		b.Material = Enum.Material.Wood
		b.CanCollide = false
		b.Massless = true
		b.CFrame = hand.CFrame * CFrame.new(0, -0.3, -1)
		local w = Instance.new("WeldConstraint")
		w.Part0 = hand
		w.Part1 = b
		w.Parent = b
		b.Parent = m
	end
	if m:FindFirstChild("Head") then
		Util.billboard(m.Head, swarm and "🚨 CONSTABLE" or "👮 CONSTABLE", { y = 2.6, w = 180, h = 26, color = Color3.fromRGB(120, 170, 255), maxDist = 70 })
	end
	return m
end

-- ===== reporting crimes =====
local function nearestCop(pos, maxDist)
	local best, bd = nil, maxDist
	for _, c in patrols do
		if c.Parent then
			local d = (flat(c:GetPivot().Position) - flat(pos)).Magnitude
			if d < bd then
				best, bd = c, d
			end
		end
	end
	return best
end

local jail

local function bust(player, cop)
	busy[player] = true
	jailed[player] = true
	Police.wanted[player] = nil
	local p = State.get(player)
	local fine = p and math.min(math.floor(p.rupees * 0.25), 400) or 0
	local charge = CHARGES[math.random(#CHARGES)]
	if fine > 0 then
		State.spend(player, fine)
	end
	R.Announce:FireAllClients("🚔 " .. player.DisplayName .. " got BUSTED for \"" .. charge .. "\"! Fine ₹" .. fine .. " + " .. JAIL_SECONDS .. "s in the Chai Cell!", "funny")
	Util.say(cop, "You're under arrest for... " .. charge .. "!", 3, true)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if hrp then
		hrp.CFrame = CFrame.new(JAIL_POS + Vector3.new(0, 4, 0))
		hrp.AssemblyLinearVelocity = Vector3.zero
	end
	State.notify(player, "🔒 Chai Cell! Free in " .. JAIL_SECONDS .. "s. Think about your life choices.", Color3.fromRGB(255, 200, 120))
	task.delay(JAIL_SECONDS, function()
		busy[player] = nil
		jailed[player] = nil
		if not player.Parent then
			return
		end
		local slot = PlotsRef and PlotsRef.byPlayer[player]
		local h = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if h then
			local spot = slot and slot.spawn and slot.spawn.Position or Vector3.new(0, 5, 0)
			h.CFrame = CFrame.new(spot + Vector3.new(0, 4, 0))
		end
		Police.blind[player] = os.clock() + 20 -- grace period after release
	end)
end

local function swarm(player)
	if Police.wanted[player] and Police.wanted[player] > os.clock() then
		return
	end
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	Police.wanted[player] = os.clock() + CHASE_SECONDS
	busy[player] = true
	R.Announce:FireAllClients("📻 \"Sab units! Sab units! " .. player.DisplayName .. " is running! Chor hai!\" 🚨🚨", "funny")
	R.Alarm:FireClient(player, "WANTED! Cops are swarming you for " .. CHASE_SECONDS .. "s. Run home (cops can't enter) or bribe one!")
	local cops = {}
	for i = 1, SWARM_COPS do
		local ang = (i / SWARM_COPS) * math.pi * 2 + math.random()
		local c = makeCop(flat(hrp.Position) + Vector3.new(math.cos(ang), 0, math.sin(ang)) * math.random(55, 85), true)
		cops[i] = c
		task.spawn(function()
			local t0 = os.clock()
			while c.Parent and Police.wanted[player] and Police.wanted[player] > os.clock() and player.Parent do
				local ph = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if not ph then
					break
				end
				if atHome(player, ph) or isBlind(player) then
					break
				end
				local from = flat(c:GetPivot().Position)
				local to = flat(ph.Position)
				local d = (to - from).Magnitude
				if d < 5 then
					Police.wanted[player] = nil
					bust(player, c)
					break
				end
				local step = math.min(d, 9)
				local nxt = from + (to - from).Unit * step
				if d < 12 and math.random() < 0.3 then
					Util.say(c, ({ "Stop right there!", "Halt, chor!", "Baton time!", "Panipuri break later!" })[math.random(4)], 2, true)
				end
				Util.tweenModel(c, CFrame.lookAt(nxt, nxt + (to - from)), 1).Completed:Wait()
			end
			if c.Parent then
				Util.say(c, "Lost him... tea time.", 3, true)
				task.wait(3)
				c:Destroy()
			end
		end)
	end
	task.delay(CHASE_SECONDS + 1, function()
		if not jailed[player] then
			busy[player] = nil
		end
		for _, c in cops do
			if c.Parent then
				Util.say(c, "Case closed. Chai?", 2, true)
				Debris:AddItem(c, 3)
			end
		end
	end)
end

function Police.report(criminal, victim, crime)
	if isBlind(criminal) or busy[criminal] then
		return
	end
	local hrp = criminal.Character and criminal.Character:FindFirstChild("HumanoidRootPart")
	if not hrp or atHome(criminal, hrp) then
		return
	end
	local cop = nearestCop(hrp.Position, 70)
	if not cop then
		return
	end
	-- someone shouts for the police (NPC or the victim)
	local who = "A bystander"
	for npc in Util.npcs do
		if npc.Parent and not npc:GetAttribute("Cop") and (flat(npc:GetPivot().Position) - flat(hrp.Position)).Magnitude < 25 then
			Util.say(npc, "POLICE! POLICE! That one did it!", 3, true)
			break
		end
	end
	if victim and victim ~= criminal then
		who = victim.DisplayName
	end
	State.notify(criminal, "👮 " .. who .. " called the police on you for " .. crime .. "! A cop is coming...", Color3.fromRGB(255, 150, 120))
	task.delay(3 + math.random() * 2, function()
		if criminal.Parent and not isBlind(criminal) and not busy[criminal] then
			local ph = criminal.Character and criminal.Character:FindFirstChild("HumanoidRootPart")
			if ph and not atHome(criminal, ph) then
				swarm(criminal)
			end
		end
	end)
end

-- ===== shakedown: cop demands a "tea fee" =====
local function shakedown(cop, player)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local p = State.get(player)
	if not hrp or not p or busy[player] then
		return
	end
	busy[player] = true
	local demand = math.clamp(math.floor(p.rupees * 0.12), 25, 120)
	local from = flat(cop:GetPivot().Position)
	local to = flat(hrp.Position)
	local dir = (to - from).Magnitude > 1 and (to - from).Unit or Vector3.new(0, 0, 1)
	Util.tweenModel(cop, CFrame.lookAt(to - dir * 4, to), math.max(1.5, ((to - dir * 4) - from).Magnitude / 9)).Completed:Wait()
	if not cop.Parent then
		busy[player] = nil
		return
	end
	cop:SetAttribute("Demand", demand)
	Util.say(cop, TIPS[math.random(#TIPS)] .. " ₹" .. demand .. " and we forget this.", 4, true)
	R.Alarm:FireClient(player, ("COP SHAKEDOWN! Pay ₹%d (E) or he invents charges. Running = radio swarm!"):format(demand))
	local resolved
	local pp = Util.prompt(cop.HumanoidRootPart, "Pay ₹" .. demand, "Tea fee", { hold = 0.4, dist = 10, role = "Owner", ownerId = player.UserId })
	pp.Triggered:Connect(function(who)
		if resolved or who ~= player then
			return
		end
		if State.spend(player, demand) then
			resolved = "paid"
		else
			State.notify(player, "You can't afford the tea fee!", Color3.fromRGB(255, 120, 120))
		end
	end)
	local t0 = os.clock()
	while not resolved and os.clock() - t0 < 9 and cop.Parent do
		local h = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not h then
			resolved = "gone"
		elseif (flat(h.Position) - flat(cop:GetPivot().Position)).Magnitude > 22 then
			resolved = "ran"
		end
		task.wait(0.2)
	end
	pp:Destroy()
	cop:SetAttribute("Demand", nil)
	busy[player] = nil
	if not cop.Parent then
		return
	end
	if resolved == "paid" then
		Police.blind[player] = os.clock() + 25
		Util.say(cop, "Good citizen. Enjoy your day. I saw nothing.", 3, true)
	elseif resolved == "ran" then
		Util.say(cop, "He's running! Radio! RADIO!", 3, true)
		swarm(player)
	elseif resolved == "gone" then
		return
	else
		-- ignored: fake charges
		local charge = CHARGES[math.random(#CHARGES)]
		local fine = math.min(demand * 2, p.rupees)
		if fine > 0 then
			State.spend(player, fine)
		end
		Util.say(cop, "Fake charges? Never! You're charged with: " .. charge .. "!", 4, true)
		R.Announce:FireAllClients("📝 " .. player.DisplayName .. " was fined ₹" .. fine .. " for \"" .. charge .. "\"! 🤣", "funny")
		State.notify(player, "📝 Fine ₹" .. fine .. " for \"" .. charge .. "\".", Color3.fromRGB(255, 160, 120))
	end
end

local function patrol(cop, idx)
	local base = cop:GetPivot().Position
	local cd = 0
	while cop.Parent do
		if not cop:GetAttribute("Demand") then
			local nxt = base + Vector3.new(math.random(-60, 60), 0, math.random(-45, 45))
			local cur = flat(cop:GetPivot().Position)
			Util.tweenModel(cop, CFrame.lookAt(flat(nxt), flat(nxt) + (flat(nxt) - cur)), (flat(nxt) - cur).Magnitude / 5).Completed:Wait()
			if math.random() < 0.15 then
				Util.say(cop, ({ "Move along, move along.", "Everything is under control. Mostly.", "Anyone seen my samosa?", "Law and order! And tea." })[math.random(4)], 3)
			end
			-- look for someone to shake down
			cd -= 1
			if cd <= 0 then
				for _, pl in Players:GetPlayers() do
					local h = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
					local p = State.get(pl)
					if h and p and p.rupees >= 80 and not busy[pl] and not isBlind(pl) and not atHome(pl, h) and (flat(h.Position) - flat(cop:GetPivot().Position)).Magnitude < 35 then
						cd = 3
						shakedown(cop, pl)
						break
					end
				end
			end
		else
			task.wait(1)
		end
	end
end

local function buildJail()
	local floor = Util.part({ Name = "ChaiCellFloor", Size = Vector3.new(24, 2, 24), Position = JAIL_POS, Color = Color3.fromRGB(90, 90, 96), Material = Enum.Material.Concrete }, workspace)
	for _, w in { { 0, 12, 24, 1 }, { 0, -12, 24, 1 }, { 12, 0, 1, 24 }, { -12, 0, 1, 24 } } do
		Util.part({ Name = "ChaiCellWall", Size = Vector3.new(w[3], 18, w[4]), Position = JAIL_POS + Vector3.new(w[1], 9, w[2]), Color = Color3.fromRGB(150, 150, 156), Material = Enum.Material.Concrete }, workspace)
	end
	Util.part({ Name = "ChaiCellRoof", Size = Vector3.new(26, 1, 26), Position = JAIL_POS + Vector3.new(0, 18.5, 0), Color = Color3.fromRGB(110, 110, 116), Transparency = 0 }, workspace)
	local sign = Util.part({ Name = "CellSign", Size = Vector3.new(8, 3, 0.5), Position = JAIL_POS + Vector3.new(0, 8, 11.5), Color = Color3.fromRGB(240, 220, 120), CanCollide = false }, workspace)
	Util.billboard(sign, "☕ CHAI CELL ☕\nThink about your choices", { y = 0, w = 260, h = 50, color = Color3.fromRGB(40, 30, 20), onTop = true, maxDist = 80 })
	local lamp = Instance.new("PointLight")
	lamp.Range = 40
	lamp.Brightness = 2
	lamp.Parent = floor
end

local function addBribe(cop)
	Util.prompt(cop.HumanoidRootPart, "Bribe ₹" .. BRIBE_COST, "Buy a blind eye for " .. BLIND_EYE_SECONDS .. "s", { hold = 0.5, dist = 9 }).Triggered:Connect(function(player)
		if not State.spend(player, BRIBE_COST) then
			State.notify(player, "A bribe costs ₹" .. BRIBE_COST .. ". Come back richer.", Color3.fromRGB(255, 200, 120))
			return
		end
		Police.blind[player] = os.clock() + BLIND_EYE_SECONDS
		Story.event(player, "bribe")
		Police.wanted[player] = nil
		Util.say(cop, "Hm? I see nothing. My eyes are... closed. For " .. BLIND_EYE_SECONDS .. " seconds.", 4, true)
		State.notify(player, "🙈 Blind eye bought! Cops ignore you for " .. BLIND_EYE_SECONDS .. "s.", Color3.fromRGB(150, 255, 160))
	end)
end

-- A cop standing on a corner (visuals thread tags the spots): stops players who walk past
function Police.spawnCorner(pos)
	local cop = makeCop(pos)
	table.insert(patrols, cop)
	addBribe(cop)
	local cool = {}
	task.spawn(function()
		while cop.Parent do
			task.wait(2)
			if not cop:GetAttribute("Demand") then
				for _, pl in Players:GetPlayers() do
					local h = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
					local p = State.get(pl)
					if h and p and p.rupees >= 60 and not busy[pl] and not isBlind(pl) and not atHome(pl, h) and (flat(h.Position) - flat(cop:GetPivot().Position)).Magnitude < 18 and os.clock() - (cool[pl] or 0) > 45 then
						cool[pl] = os.clock()
						Util.say(cop, "You there! Stop!", 2, true)
						shakedown(cop, pl)
						break
					end
				end
			end
		end
	end)
	return cop
end

function Police.init(map, Combat, Plots)
	PlotsRef = Plots
	buildJail()
	Combat.onCrime = function(criminal, victim, crime)
		Police.report(criminal, victim, crime)
	end
	-- bribe prompt on the cops
	task.spawn(function()
		local spots = { Vector3.new(0, 0, 30), Vector3.new(-90, 0, -60), Vector3.new(90, 0, -80), Vector3.new(-60, 0, 90), Vector3.new(120, 0, 40), Vector3.new(-130, 0, 20), Vector3.new(-200, 0, 172), Vector3.new(-160, 0, 210), Vector3.new(220, 0, -130), Vector3.new(260, 0, -230), Vector3.new(190, 0, -190) }
		for i = 1, PATROL_COPS do
			local cop = makeCop(spots[i])
			table.insert(patrols, cop)
			addBribe(cop)
			task.spawn(patrol, cop, i)
			task.wait(0.2)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		busy[p], Police.wanted[p], Police.blind[p] = nil, nil, nil
	end)
end

return Police
