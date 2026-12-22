-- Story + humor: Chapter 3 "The Gala" heist with a branching ending (74), Dhoom Dada's backstory flashbacks (76),
-- and the absurd fake influencer who films you when you pose on P (79).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local WR = require(ReplicatedStorage.Shared.WorldRemotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Story = require(script.Parent.Story)
local WLib = require(script.Parent.WLib)

local WStory = {}
local C = WLib.C
local pos = { gate = Vector3.new(0, 0, -520), inside = Vector3.new(0, 4, -664), front = Vector3.new(0, 4, -640), service = Vector3.new(60, 0, -675) }
local built = false
local spotted = {}
local inGala = {} -- [Player] = true while inside the palace
local flashBusy = {}
local seth, sethWatching, sethTurns = nil, false, 0
local STORY_BUTLER = nil -- Butler Bhatt's spot, once built

-- ===== helpers =====
local function objective(player, text, target)
	R.Objective:FireClient(player, text)
	if target then
		R.Pointer:FireClient(player, target, "Gala")
	else
		R.Pointer:FireClient(player, nil)
	end
end

local function dialog(player, who, lines)
	R.Dialog:FireClient(player, who, lines)
end

local function chapterCard(player, title, sub)
	WR.Cine:FireClient(player, "card", title, sub)
end

local function say(model, text, tag)
	local head = model and (model:FindFirstChild("Head") or model.PrimaryPart)
	if head then
		WR.Bubble:FireAllClients(head, text, tag or "")
	end
end

local CHOICES = {
	{ title = "EXPOSE HIM", sub = "Hand the cufflink to Inspector Meena as evidence. Justice, plus a big reward." },
	{ title = "KEEP THE LOOT", sub = "Sell it and vanish. Maximum rupees, zero guilt." },
	{ title = "MAKE A DEAL", sub = "Return it and become Seth's personal chaiwala. A reliable, funny income." },
}
local function offerChoice(player)
	WR.Cine:FireClient(player, "choice", CHOICES)
end

-- ===== the Gala build =====
local function buildGala(folder)
	local lawn = WLib.slab(folder, -220, 220, -760, -440, C(70, 130, 70), Enum.Material.Grass, -0.97)
	lawn.Name = "GalaLawn"
	WLib.box(folder, Vector3.new(18, 0.2, 200), CFrame.new(0, 0.12, -420), C(80, 78, 82), Enum.Material.Asphalt, { Name = "GalaRoad" })
	WLib.box(folder, Vector3.new(14, 0.2, 130), CFrame.new(0, 0.1, -585), C(235, 225, 200), Enum.Material.Marble, { Name = "GalaDrive" })
	-- gate
	for _, dx in { -9, 9 } do
		WLib.box(folder, Vector3.new(3, 16, 3), CFrame.new(dx, 8, -520), C(240, 235, 220), Enum.Material.Marble)
		WLib.ball(folder, 3.4, CFrame.new(dx, 17, -520), C(255, 215, 90), Enum.Material.Metal, { CanCollide = false })
	end
	local arch = WLib.box(folder, Vector3.new(21, 3.4, 1.2), CFrame.new(0, 14.5, -520), C(30, 24, 40), Enum.Material.SmoothPlastic)
	WLib.sign(arch, "SETH BILLIONAIRE'S PALACE GARDENS", Enum.NormalId.Back, C(255, 215, 90), C(30, 24, 40), 22)
	WLib.sign(arch, "SETH BILLIONAIRE'S PALACE GARDENS", Enum.NormalId.Front, C(255, 215, 90), C(30, 24, 40), 22)
	-- fences left and right of the gate
	for _, s in { -1, 1 } do
		WLib.box(folder, Vector3.new(212, 5, 0.8), CFrame.new(s * 116, 2.5, -520), C(40, 40, 46), Enum.Material.Metal)
		WLib.box(folder, Vector3.new(0.8, 5, 240), CFrame.new(s * 219, 2.5, -640), C(40, 40, 46), Enum.Material.Metal)
	end
	-- fountain and hedges
	WLib.cyl(folder, 1.2, 18, CFrame.new(0, 0.6, -585), C(230, 225, 215), Enum.Material.Marble)
	WLib.cyl(folder, 0.8, 16, CFrame.new(0, 1.4, -585), C(90, 170, 220), Enum.Material.Glass, { CanCollide = false, Transparency = 0.4 })
	WLib.cyl(folder, 6, 2.4, CFrame.new(0, 4, -585), C(240, 235, 220), Enum.Material.Marble)
	for _, s in { -1, 1 } do
		for z = -540, -640, -20 do
			WLib.box(folder, Vector3.new(4, 4, 14), CFrame.new(s * 16, 2, z), C(40, 110, 50), Enum.Material.Grass)
		end
	end
	require(script.Parent.GardenDress)(folder)
	-- palace
	local W, D, H = 100, 50, 22
	local cx, cz = 0, -675
	local MAR, GOLD = C(240, 236, 224), C(255, 215, 90)
	WLib.box(folder, Vector3.new(W, 0.6, D), CFrame.new(cx, 0.3, cz), C(220, 215, 200), Enum.Material.Marble, { Name = "PalaceFloor" })
	WLib.box(folder, Vector3.new(W, 1, D), CFrame.new(cx, H + 0.5, cz), C(200, 195, 185), Enum.Material.Marble, { Name = "PalaceRoof" })
	WLib.box(folder, Vector3.new(W, H, 1), CFrame.new(cx, H / 2, cz - D / 2), MAR, Enum.Material.Marble) -- back wall (north)
	for _, s in { -1, 1 } do
		-- front wall pieces with a 10 wide doorway
		WLib.box(folder, Vector3.new(W / 2 - 5, H, 1), CFrame.new(cx + s * (W / 4 + 2.5), H / 2, cz + D / 2), MAR, Enum.Material.Marble)
	end
	WLib.box(folder, Vector3.new(10, H - 12, 1), CFrame.new(cx, 12 + (H - 12) / 2, cz + D / 2), MAR, Enum.Material.Marble)
	WLib.box(folder, Vector3.new(1, H, D), CFrame.new(cx - W / 2, H / 2, cz), MAR, Enum.Material.Marble) -- west wall
	-- east wall with a 6 wide service door
	WLib.box(folder, Vector3.new(1, H, D / 2 - 3), CFrame.new(cx + W / 2, H / 2, cz - D / 4 - 1.5), MAR, Enum.Material.Marble)
	WLib.box(folder, Vector3.new(1, H, D / 2 - 3), CFrame.new(cx + W / 2, H / 2, cz + D / 4 + 1.5), MAR, Enum.Material.Marble)
	WLib.box(folder, Vector3.new(1, H - 10, 6), CFrame.new(cx + W / 2, 10 + (H - 10) / 2, cz), MAR, Enum.Material.Marble)
	-- columns + golden trim on the front
	for x = -44, 44, 11 do
		WLib.cyl(folder, 18, 2.2, CFrame.new(cx + x, 9.6, cz + D / 2 + 3), MAR, Enum.Material.Marble)
	end
	WLib.box(folder, Vector3.new(W + 4, 1.4, 1.4), CFrame.new(cx, H + 1.4, cz + D / 2 + 0.5), GOLD, Enum.Material.Metal, { CanCollide = false })
	local sign = WLib.box(folder, Vector3.new(30, 4, 0.5), CFrame.new(cx, H + 4, cz + D / 2 + 0.6), C(30, 24, 40), Enum.Material.SmoothPlastic, { CanCollide = false })
	WLib.sign(sign, "GALA NIGHT - BY INVITATION ONLY", Enum.NormalId.Front, GOLD, C(30, 24, 40), 24)
	-- interior: carpet, stage, tables, chandeliers, diamond case
	WLib.box(folder, Vector3.new(10, 0.15, 36), CFrame.new(0, 0.7, -668), C(160, 30, 50), Enum.Material.Fabric, { CanCollide = false })
	WLib.box(folder, Vector3.new(40, 2, 10), CFrame.new(0, 1.6, -696), C(90, 50, 30), Enum.Material.WoodPlanks, { Name = "Stage" })
	for _, p in { Vector3.new(-26, 0, -665), Vector3.new(26, 0, -665), Vector3.new(-26, 0, -680), Vector3.new(26, 0, -682) } do
		WLib.cyl(folder, 2.6, 6, CFrame.new(p.X, 1.9, p.Z), C(250, 245, 240), Enum.Material.Fabric)
		WLib.cyl(folder, 1.8, 0.8, CFrame.new(p.X, 0.9, p.Z), C(80, 70, 60), Enum.Material.Metal)
	end
	for _, p in { Vector3.new(-18, 0, -668), Vector3.new(18, 0, -668) } do
		local ch = WLib.ball(folder, 5, CFrame.new(p.X, 17, p.Z), C(255, 245, 200), Enum.Material.Neon, { CanCollide = false, Name = "Chandelier" })
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Color, l.Shadows = 55, 1.5, C(255, 235, 190), false
		l.Parent = ch
	end
	local pedestal = WLib.box(folder, Vector3.new(4, 3.4, 4), CFrame.new(0, 1.7, -680), C(240, 236, 224), Enum.Material.Marble)
	WLib.box(folder, Vector3.new(3.4, 3.4, 3.4), CFrame.new(0, 5.1, -680), C(200, 230, 255), Enum.Material.Glass, { CanCollide = false, Transparency = 0.7 })
	local gem = WLib.ball(folder, 2.2, CFrame.new(0, 5.1, -680), C(190, 240, 255), Enum.Material.Neon, { CanCollide = false })
	game:GetService("TweenService"):Create(gem, TweenInfo.new(2.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { CFrame = gem.CFrame + Vector3.new(0, 0.6, 0) }):Play()
	Util.billboard(pedestal, "THE HEART OF MUMBAI (diamond, definitely real)", { y = 7, w = 340, h = 40, color = C(200, 240, 255), maxDist = 70 })
	-- searchlights (visual + detection)
	WStory.lights = {}
	for i, base in { Vector3.new(-70, 0, -560), Vector3.new(70, 0, -600) } do
		WLib.box(folder, Vector3.new(2, 14, 2), CFrame.new(base.X, 7, base.Z), C(60, 60, 66), Enum.Material.Metal)
		local head = WLib.box(folder, Vector3.new(3, 3, 3), CFrame.new(base.X, 15, base.Z), C(40, 40, 46), Enum.Material.Metal, { CanCollide = false })
		local beam = WLib.box(folder, Vector3.new(7, 0.3, 60), CFrame.new(base.X, 0.35, base.Z), C(255, 250, 200), Enum.Material.Neon, { CanCollide = false, Transparency = 0.6, CastShadow = false, Name = "Beam" })
		table.insert(WStory.lights, { base = base, beam = beam, head = head, phase = i * 2.1, range = 58 })
	end
	-- guests and band
	local guestSpots = { Vector3.new(-20, 0, -660), Vector3.new(22, 0, -672), Vector3.new(-8, 0, -690), Vector3.new(12, 0, -656), Vector3.new(-32, 0, -676) }
	WStory.guests = {}
	local lines = {
		{ "Seth Billionaire says money cannot buy happiness. He says it from a yacht.", "Have you tried the canapés? They are small. Everything here is small except the bills." },
		{ "I am a professional gala guest. Today my job is to hold this glass and laugh at jokes.", "Between us, the diamond is cubic zirconia. Do not tell Seth. He cried at the insurance meeting." },
		{ "Darling, in this room even the napkins have a net worth.", "If you see a waiter with a tray of chai, follow him. That is the real party." },
		{ "I came for the music. The music left an hour ago. I stayed for the cake.", "Stand near the chandelier for the best aura. Free of charge." },
		{ "Seth keeps saying 'my humble home'. It has a fountain with a smaller fountain inside.", "Pssst. He checks his cufflinks every few seconds. Maybe he loves them. Maybe he is nervous." },
	}
	for i, p in guestSpots do
		local npc = WLib.npc(folder, CFrame.lookAt(p, p + Vector3.new(0, 0, 8)), "Gala Guest", "citizen", {
			tag = "Gala Guest",
			shirt = C(math.random(30, 255), math.random(30, 255), math.random(30, 255)),
			onTalk = function(player)
				local w = WLib.data(player)
				dialog(player, "Gala Guest", lines[i])
				if w and w.gala == 2 then
					w.galaTalked = w.galaTalked or {}
					if not w.galaTalked[tostring(i)] then
						w.galaTalked[tostring(i)] = true
						local n = 0
						for _ in w.galaTalked do
							n += 1
						end
						if n >= 3 then
							w.gala = 3
							objective(player, "Chapter 3: Lift Seth's cufflink (hold E) while he looks away.", seth and seth:GetPivot().Position)
							WLib.note(player, "Now find Seth and take his cufflink. Wait until he turns!", C(255, 230, 140))
						else
							WLib.note(player, ("Guests chatted: %d/3"):format(n), C(255, 230, 140))
						end
					end
				end
			end,
		})
		Util.setActivity(npc, i % 2 == 0 and "dance" or "warm")
		table.insert(WStory.guests, npc)
	end
	for i, bp in { Vector3.new(-8, 2.6, -696), Vector3.new(0, 2.6, -696), Vector3.new(8, 2.6, -696) } do
		local m = WLib.npc(folder, CFrame.lookAt(bp, bp + Vector3.new(0, 0, 10)), "Band " .. i, "citizen", { tag = false })
		Util.setActivity(m, "dance")
	end
	-- Seth
	seth = WLib.npc(folder, CFrame.lookAt(Vector3.new(16, 0, -678), Vector3.new(16, 0, -660)), "Seth Billionaire", "gangleader", {
		tag = "Seth Billionaire",
		tagColor = C(255, 215, 90),
		shirt = C(30, 30, 40),
		pants = C(20, 20, 30),
		hat = C(255, 215, 90),
		mustache = true,
	})
	local watchLabel = select(2, Util.billboard(seth.Head, "watching: no", { y = 5.6, w = 200, h = 30, color = C(150, 255, 150), maxDist = 40 }))
	local pp = Util.prompt(seth.HumanoidRootPart, "Lift Cufflink", "Seth Billionaire", { hold = 2.4, dist = 7 })
	local startTurns
	pp.PromptButtonHoldBegan:Connect(function()
		startTurns = sethTurns
	end)
	pp.Triggered:Connect(function(player)
		local w = WLib.data(player)
		if w and w.gala == 4 then
			offerChoice(player)
			return
		end
		if not w or w.gala ~= 3 then
			dialog(player, "Seth Billionaire", { "Oh, hello. Are you the caterer? The chai is over there. Please do not touch my cufflinks.", "They are heirlooms. From my grandfather. Who bought them last year." })
			return
		end
		if sethWatching or startTurns ~= sethTurns then
			WLib.note(player, "Seth noticed! Wait until he looks away (the label turns red).", C(255, 130, 110))
			say(seth, "Hey! Hands off the cufflinks!", "!!")
			return
		end
		w.gala = 4
		WLib.give(player, "billionaire_cufflink", 1, "lifted")
		R.Announce:FireClient(player, "You got the Billionaire's Cufflink! Now decide what to do with it.", "tier")
		offerChoice(player)
		objective(player, "Chapter 3: Choose how the night ends.", nil)
	end)
	task.spawn(function()
		while seth.Parent do
			task.wait(3.2)
			sethWatching = true
			sethTurns += 1
			watchLabel.Text = "watching: YES"
			watchLabel.TextColor3 = C(255, 110, 100)
			seth:PivotTo(CFrame.lookAt(seth:GetPivot().Position, Vector3.new(0, seth:GetPivot().Position.Y, -640)))
			task.wait(2.2)
			sethWatching = false
			watchLabel.Text = "watching: no (go!)"
			watchLabel.TextColor3 = C(150, 255, 150)
			seth:PivotTo(CFrame.lookAt(seth:GetPivot().Position, Vector3.new(60, seth:GetPivot().Position.Y, -700)))
			task.wait(3.4)
		end
	end)
	-- exits from inside
	local exit = WLib.box(folder, Vector3.new(8, 8, 1), CFrame.new(0, 4, -651), C(255, 255, 255), Enum.Material.SmoothPlastic, { Transparency = 1, CanCollide = false })
	Util.prompt(exit, "Leave the Palace", "Front door", { dist = 9 }).Triggered:Connect(function(player)
		inGala[player] = nil
		local r = WLib.rootOf(player)
		if r then
			r.CFrame = CFrame.new(pos.front + Vector3.new(0, 0, 18))
		end
	end)
end

-- ===== entrances =====
local function buildEntrances(folder)
	-- front: Bouncer Bhim checks your invitation + Gala Suit
	local bouncer = WLib.npc(folder, CFrame.lookAt(Vector3.new(-6, 0, -636), Vector3.new(0, 0, -600)), "Bouncer Bhim", "gangleader", {
		tag = "Bouncer Bhim (guest list)",
		action = "Show Invitation",
		onTalk = function(player)
			local w = WLib.data(player)
			if not w or w.gala < 1 then
				dialog(player, "Bouncer Bhim", { "Invitation only. If your name is not on the list, your name is not on the list. That is how lists work." })
				return
			end
			if w.gala >= 2 or inGala[player] then
				dialog(player, "Bouncer Bhim", { "Welcome back. Wipe your feet. Not on the carpet. On your conscience." })
				if not inGala[player] and w.gala < 4 then
					WStory.enter(player, "front")
				elseif w.gala == 4 then
					offerChoice(player)
				end
				return
			end
			if not w.suit then
				dialog(player, "Bouncer Bhim", { "Invitation, yes. But those clothes? My dog has better clothes. Visit Tailor Tiwari near the plaza for a Gala Suit.", "Or find the service door on the east side. I did not say that. I am not even here." })
				return
			end
			dialog(player, "Bouncer Bhim", { "Invitation, suit, confidence. You are in. Mind the chandelier." })
			WStory.enter(player, "front")
		end,
	})
	WLib.voice(bouncer, "boss")
	-- back: service door touch zone
	local sd = WLib.box(folder, Vector3.new(4, 8, 6), CFrame.new(pos.service.X + 2, 4, pos.service.Z), C(255, 255, 255), Enum.Material.SmoothPlastic, { Transparency = 1, CanCollide = false })
	Util.billboard(sd, "SERVICE DOOR", { y = 3, w = 200, h = 30, color = C(200, 200, 200), maxDist = 50 })
	local pp = Util.prompt(sd, "Slip Inside", "Service door", { hold = 0.6, dist = 8 })
	pp.Triggered:Connect(function(player)
		local w = WLib.data(player)
		if w and w.gala >= 1 and w.gala < 4 and not inGala[player] then
			WStory.enter(player, "service")
		else
			WLib.note(player, "A mop and a bucket. Nothing to see here.", C(255, 210, 140))
		end
	end)
end

function WStory.enter(player, how)
	local w = WLib.data(player)
	local r = WLib.rootOf(player)
	if not w or not r then
		return
	end
	inGala[player] = true
	r.CFrame = CFrame.new(pos.inside)
	if w.gala ~= 1 then
		WStory.describe(player) -- coming back in: put the right objective up again
	else
		w.gala = 2
		w.galaTalked = {}
		w.sneaky = how == "service"
		chapterCard(player, "THE GALA", how == "service" and "You slipped in through the kitchen." or "You walked in like you own the place.")
		objective(player, "Chapter 3: Mingle. Chat with 3 gala guests to blend in.", nil)
		State.addXp(player, 60)
	end
end

-- searchlight sweep: if a pre-gala player (not inside) stays in a beam they are marched back to the gate
local function sweepLights()
	local t = 0
	local sweepAcc = 0
	while true do
		local dt = RunService.Heartbeat:Wait()
		t += dt
		-- searchlight beams: 15 Hz is plenty (was every frame)
		sweepAcc = (sweepAcc or 0) + dt
		if sweepAcc < 0.066 then
			continue
		end
		sweepAcc = 0
		if WStory.lights then
			for _, l in WStory.lights do
				local center = (Vector3.new(0, 0, -585) - l.base) * Vector3.new(1, 0, 1)
				center = center.Unit
				local ang = math.sin(t * 0.55 + l.phase) * 0.95
				local dir = CFrame.Angles(0, ang, 0):VectorToWorldSpace(center)
				l.dir = dir
				l.beam.CFrame = CFrame.lookAt(l.base + Vector3.new(0, 0.35, 0) + dir * 30, l.base + Vector3.new(0, 0.35, 0) + dir * 60)
			end
		end
		if math.floor(t * 8) % 2 == 0 then
			for _, pl in Players:GetPlayers() do
				local r = WLib.rootOf(pl)
				local w = WLib.data(pl)
				if r and w and w.gala == 1 and not inGala[pl] and r.Position.Z < -520 and r.Position.Z > -650 and r.Position.Y < 8 then
					for _, l in WStory.lights or {} do
						local d = (r.Position - l.base) * Vector3.new(1, 0, 1)
						if d.Magnitude < l.range and l.dir and d.Magnitude > 3 and d.Unit:Dot(l.dir) > 0.93 then
							if WLib.cooldown(spotted, pl, 3) then
								r.CFrame = CFrame.new(pos.gate + Vector3.new(0, 4, 14))
								WR.Toast:FireClient(pl, "SPOTTED by the searchlight! Back to the gate. Time it better.", "red")
							end
						end
					end
				end
			end
		end
	end
end

-- ===== plaza NPCs: Butler Bhatt (chapter start), Tailor Tiwari (Gala Suit) =====
local function suitOn(player)
	local ch = player.Character
	local head = ch and ch:FindFirstChild("Head")
	if not head or ch:FindFirstChild("GalaTie") then
		return
	end
	local function acc(name, size, color, off, shape)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Shape = shape or Enum.PartType.Block
		p.CanCollide = false
		p.Massless = true
		p.Material = Enum.Material.Fabric
		p.CFrame = head.CFrame * off
		p.Parent = ch
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = head, p
		w.Parent = p
	end
	acc("GalaTie", Vector3.new(1.4, 0.5, 0.3), C(170, 20, 40), CFrame.new(0, -1.1, -0.6))
	acc("GalaHat", Vector3.new(1.3, 1, 1.3), C(20, 20, 26), CFrame.new(0, 1.1, 0))
	acc("GalaBrim", Vector3.new(2, 0.2, 2), C(20, 20, 26), CFrame.new(0, 0.6, 0))
end

local function plazaNpcs(folder)
	local spots = { Vector3.new(-18, 0, 60), Vector3.new(18, 0, 60), Vector3.new(-28, 0, 54), Vector3.new(28, 0, 54), Vector3.new(0, 0, 70), Vector3.new(-40, 0, 62), Vector3.new(40, 0, 62) }
	local idx = 0
	local function nextSpot()
		while idx < #spots do
			idx += 1
			if WLib.free(spots[idx] + Vector3.new(0, 4, 0), Vector3.new(4, 8, 4)) then
				return spots[idx]
			end
		end
		return Vector3.new(0, 0, 66)
	end
	local bp = nextSpot()
	STORY_BUTLER = bp
	local butler = WLib.npc(folder, CFrame.lookAt(bp, bp + Vector3.new(0, 0, -10)), "Butler Bhatt", "citizen", {
		tag = "Butler Bhatt (Chapter 3)",
		tagColor = C(255, 215, 90),
		shirt = C(30, 30, 38),
		pants = C(30, 30, 38),
		onTalk = function(player)
			local p, w = State.get(player), WLib.data(player)
			if not p or not w then
				return
			end
			if w.gala >= 99 then
				dialog(player, "Butler Bhatt", { "Seth still talks about that night. Thank you for the entertainment, sahib." })
			elseif w.gala == 4 then
				offerChoice(player)
			elseif w.gala >= 1 then
				dialog(player, "Butler Bhatt", { "The palace is at the north end of Bazaar Lane North. Do not be late. Gala guests are never early." })
				WStory.describe(player)
			elseif (p.storyStep or 1) <= Story.STEP_COUNT then
				dialog(player, "Butler Bhatt", { "Hmm. You smell of garbage bags and ambition. Come back when you have finished Dhoom Dada and Inspector Meena's cases.", "A butler's standards are... flexible, but not that flexible." })
			else
				w.gala = 1
				WLib.give(player, "gala_invite", 1)
				chapterCard(player, "CHAPTER 3: THE GALA", "A night, a diamond, and a very rich man.")
				dialog(player, "Butler Bhatt", {
					"Sahib, Mr. Seth Billionaire hosts a gala tonight. You have, ahem, 'impressed' the right people. Here is an invitation.",
					"Inspector Meena says Seth's fortune smells wrong. His diamond is called the Heart of Mumbai, and he keeps it in the palace hall.",
					"Dress sharp: Tailor Tiwari sells a Gala Suit. Or sneak past the searchlights to the service door on the east side. I saw nothing.",
					"Inside, blend in, then lift his cufflink when he looks away. What you do with it... is up to you.",
				})
				objective(player, "Chapter 3: Reach Seth Billionaire's Palace (north end of Bazaar Lane North). Get in by suit or sneak.", pos.gate)
			end
		end,
	})
	WLib.voice(butler, "boss")
	local tp = nextSpot()
	local tailor = WLib.npc(folder, CFrame.lookAt(tp, tp + Vector3.new(0, 0, -10)), "Tailor Tiwari", "vendor", {
		tag = "Tailor Tiwari (Gala Suit)",
		action = "Buy Gala Suit (Rs 500)",
		onTalk = function(player)
			local w = WLib.data(player)
			if not w then
				return
			end
			if w.suit then
				suitOn(player)
				WLib.note(player, "You are already dressed to impress.", C(255, 230, 140))
				return
			end
			if not State.spend(player, 500) then
				dialog(player, "Tailor Tiwari", { "A Gala Suit costs Rs 500, sahib. Fine fabric, slightly used by a very small man." })
				return
			end
			w.suit = true
			suitOn(player)
			WLib.note(player, "Dapper! Top hat and bow tie equipped.", C(255, 215, 90))
		end,
	})
	WLib.voice(tailor, "vendor")
	Players.PlayerAdded:Connect(function(pl)
		pl.CharacterAdded:Connect(function()
			task.wait(1)
			local w = WLib.data(pl)
			if w and w.suit then
				suitOn(pl)
			end
		end)
	end)
	for _, pl in Players:GetPlayers() do
		pl.CharacterAdded:Connect(function()
			task.wait(1)
			local w = WLib.data(pl)
			if w and w.suit then
				suitOn(pl)
			end
		end)
	end
end

function WStory.describe(player)
	local w = WLib.data(player)
	if not w then
		return
	end
	if w.gala == 1 then
		objective(player, "Chapter 3: Get into the palace. Gala Suit at the front (Bouncer Bhim) or sneak to the service door on the east side.", pos.gate)
	elseif w.gala == 2 then
		objective(player, "Chapter 3: Chat with 3 gala guests to blend in.", nil)
	elseif w.gala == 3 then
		objective(player, "Chapter 3: Lift Seth's cufflink (hold E) while he looks away.", seth and seth:GetPivot().Position)
	elseif w.gala == 4 then
		objective(player, "Chapter 3: Choose how the night ends (talk to Butler Bhatt).", STORY_BUTLER)
	end
end

-- ===== endings =====
local ENDINGS = {
	{
		name = "JUSTICE",
		lines = { "Inspector Meena reads the receipts hidden inside the cufflink.", "Seth's 'fortune' was a very elaborate pyramid scheme of chai coupons. The gala ends with sirens and confetti.", "Meena hands you a reward and a salute." },
		run = function(player)
			State.pay(player, 6000, "Justice served!")
			State.addXp(player, 800)
			State.grantAura(player, 3)
			WLib.give(player, "golden_umbrella", 1, "Meena's thank-you")
		end,
	},
	{
		name = "THE SCORE",
		lines = { "You sell the cufflink to a very discreet buyer. He pays in cash. And one mango.", "Seth never notices. He just buys more cufflinks. You are rich, and a tiny bit haunted by guilt-free joy." },
		run = function(player)
			State.pay(player, 9000, "The Score!")
			State.addXp(player, 500)
			WLib.give(player, "golden_mango", 1, "the mango")
		end,
	},
	{
		name = "THE DEAL",
		lines = { "You return the cufflink. Seth is so moved he hires you as his personal chaiwala.", "'Chai at 3 AM, sahib?' 'Always.' A beautiful, caffeinated friendship begins." },
		run = function(player)
			State.pay(player, 4000, "A fair deal!")
			State.addXp(player, 600)
			local p = State.get(player)
			if p then
				p.luckUntil = math.max(p.luckUntil or 0, os.time() + 1800)
			end
			WLib.give(player, "jalebi_sword", 1, "Seth's thank-you gift")
		end,
	},
}

local function chooseEnding(player, idx)
	local w = WLib.data(player)
	local e = ENDINGS[idx]
	if not w or w.gala ~= 4 or not e then
		return
	end
	w.gala = 99
	w.galaEnd = e.name
	chapterCard(player, "ENDING: " .. e.name, w.sneaky and "(The sneaky route. Smooth.)" or "(The dapper route. Smooth.)")
	task.delay(3, function()
		dialog(player, "Butler Bhatt", e.lines)
		e.run(player)
		inGala[player] = nil
		local r = WLib.rootOf(player)
		if r then
			r.CFrame = CFrame.new(pos.front + Vector3.new(0, 0, 18))
		end
		objective(player, "Chapter 3 complete: " .. e.name .. ". Talk to Dhoom Dada for side missions.", nil)
		R.Pointer:FireClient(player, nil)
		WLib.pushBook(player)
	end)
end

-- ===== Dhoom Dada flashbacks (76) =====
local FLASH = {
	{ title = "DADA, AGE 9", panels = {
		{ text = "A tiny Dada sells chai from a thermos bigger than him.", col = C(235, 170, 90) },
		{ text = "First customer: a very confused goat. First rupee: found on the road.", col = C(120, 170, 220) },
		{ text = "He framed that rupee. Then he spent it on more chai. Business!", col = C(130, 200, 130) },
	}, tag = "BOOM" },
	{ title = "THE GREAT CHAPPAL INCIDENT", panels = {
		{ text = "Dada loses his left chappal in a stampede of pigeons.", col = C(210, 120, 120) },
		{ text = "He runs home with one chappal and a lot of confidence.", col = C(240, 200, 100) },
		{ text = "That is why Dada says: one chappal is plenty, if you run fast.", col = C(140, 180, 230) },
	}, tag = "WHOOSH" },
	{ title = "THE ROOFTOP RIVALRY", panels = {
		{ text = "Dada and Pappu the Trader open a stall together. Samosa recipe: top secret.", col = C(220, 160, 80) },
		{ text = "They argue for three days over how many chillies. The recipe is split. So is the friendship.", col = C(200, 100, 100) },
		{ text = "Today they still pretend not to wave at each other.", col = C(160, 200, 160) },
	}, tag = "OOPS" },
	{ title = "THE COW WHO SAVED ME", panels = {
		{ text = "A rival gang's van chases Dada through Bazaar Lane.", col = C(200, 110, 90) },
		{ text = "A calm cow sits down in the middle of the road. Nobody argues with a cow.", col = C(250, 230, 150) },
		{ text = "Dada bows to every cow since. Respect.", col = C(170, 210, 170) },
	}, tag = "MOO" },
	{ title = "WHY 'DHOOM'?", panels = {
		{ text = "At his first big wedding job, Dada lit one tiny firecracker to announce the chai.", col = C(240, 140, 70) },
		{ text = "It was not tiny. The whole street shouted DHOOM!", col = C(240, 210, 90) },
		{ text = "The name stuck. The eyebrows grew back. Mostly.", col = C(190, 160, 220) },
	}, tag = "DHOOM" },
}

local function playFlashback(player)
	local w = WLib.data(player)
	if not w then
		return
	end
	if (flashBusy[player] or 0) > os.clock() then
		return
	end
	local n = (w.flash and #w.flash or 0)
	local idx = (n % #FLASH) + 1
	flashBusy[player] = os.clock() + 25
	table.insert(w.flash, idx)
	local f = FLASH[idx]
	WR.Cine:FireClient(player, "flashback", f)
	task.delay(18, function()
		if player.Parent then
			State.pay(player, 120 + 40 * idx, "Dada's memory!")
			State.addXp(player, 40)
			WLib.note(player, ("Dada flashback %d/%d unlocked"):format(math.min(#w.flash, #FLASH), #FLASH), C(255, 220, 150))
		end
	end)
end

local function hookDada()
	for _ = 1, 10 do
		for _, m in workspace:GetDescendants() do
			if m:IsA("Model") and m.Name == "Dhoom Dada" and m:FindFirstChild("HumanoidRootPart") then
				local pp = Util.prompt(m.HumanoidRootPart, "Ask About His Past", "Dhoom Dada", { hold = 0.2, dist = 10, key = Enum.KeyCode.R })
				pp.UIOffset = Vector2.new(0, -70)
				pp.Triggered:Connect(playFlashback)
				WLib.voice(m, "boss")
				return
			end
		end
		task.wait(3)
	end
end

-- ===== the fake influencer (79) =====
local influencer
local followers = {}
local function buildInfluencer(folder)
	local spots = { Vector3.new(34, 0, 36), Vector3.new(-34, 0, 40), Vector3.new(44, 0, -28), Vector3.new(-44, 0, -30) }
	local spot
	for _, s in spots do
		if WLib.free(s + Vector3.new(0, 4, 0), Vector3.new(9, 8, 9)) then
			spot = s
			break
		end
	end
	spot = spot or Vector3.new(34, 0, 36)
	-- ring light + tripod + banner
	local m = Instance.new("Model")
	m.Name = "InfluencerSetup"
	m.Parent = folder
	WLib.box(m, Vector3.new(0.4, 6, 0.4), CFrame.new(spot + Vector3.new(3.5, 3, 1)), C(40, 40, 46), Enum.Material.Metal)
	local ring = WLib.cyl(m, 0.5, 5.6, CFrame.new(spot + Vector3.new(3.5, 7.2, 1)) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(math.rad(90), 0, 0), C(255, 250, 240), Enum.Material.Neon, { CanCollide = false })
	local rl = Instance.new("PointLight")
	rl.Range, rl.Brightness, rl.Color, rl.Shadows = 24, 1.4, C(255, 240, 230), false
	rl.Parent = ring
	local banner = WLib.box(m, Vector3.new(11, 3, 0.4), CFrame.new(spot + Vector3.new(0, 7.5, 3)), C(250, 60, 140), Enum.Material.SmoothPlastic)
	WLib.sign(banner, "LIVE: 3 viewers (2 are bots)", Enum.NormalId.Front, C(255, 255, 255), C(250, 60, 140), 24)
	WLib.sign(banner, "LIVE: 3 viewers (2 are bots)", Enum.NormalId.Back, C(255, 255, 255), C(250, 60, 140), 24)
	influencer = WLib.npc(m, CFrame.lookAt(spot, spot + Vector3.new(0, 0, -10)), "Glamour Gopal", "citizen", {
		tag = "Glamour Gopal (influencer)",
		tagColor = C(255, 130, 200),
		shirt = C(255, 80, 190),
		pants = C(250, 210, 40),
		hat = C(30, 30, 30),
		mustache = true,
		action = "Chat",
		onTalk = function(player)
			dialog(player, "Glamour Gopal", {
				"Hey guys, welcome back to my channel, 'Gopal Glows'! Today: how to look rich with zero rupees!",
				"Step one: stand still and breathe aesthetically. Press P next to me and pose. I will film it. You will heal. Everybody wins.",
				"Do not look at the camera. Look at it casually. No, not that casually.",
			})
		end,
	})
	WLib.voice(influencer, "influencer")
	-- selfie stick
	WLib.box(m, Vector3.new(0.2, 4, 0.2), CFrame.new(spot + Vector3.new(1.4, 5, -1.2)) * CFrame.Angles(math.rad(25), 0, 0), C(30, 30, 30), Enum.Material.Metal, { CanCollide = false })
	WLib.box(m, Vector3.new(0.9, 1.6, 0.2), CFrame.new(spot + Vector3.new(1.4, 7, -2)), C(20, 20, 24), Enum.Material.Metal, { CanCollide = false })
end

local function influencerLoop()
	local Combat = require(script.Parent.Combat)
	local lastLine = 0
	while true do
		task.wait(1)
		if not influencer or not influencer.Parent then
			continue
		end
		local ip = influencer:GetPivot().Position
		for _, pl in Players:GetPlayers() do
			local r = WLib.rootOf(pl)
			local hum = WLib.humOf(pl)
			if r and hum and (r.Position - ip).Magnitude < 24 and Combat.isMeditating(pl) then
				hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * 0.05)
				followers[pl] = (followers[pl] or 0) + math.random(7, 38)
				pcall(function()
					require(script.Parent.Loot).lucky[pl] = math.max(require(script.Parent.Loot).lucky[pl] or 0, os.clock() + 40)
				end)
				if os.clock() - lastLine > 6 then
					lastLine = os.clock()
					influencer:PivotTo(CFrame.lookAt(ip, Vector3.new(r.Position.X, ip.Y, r.Position.Z)))
					WR.Pose:FireClient(pl, influencer)
					local l = { "Slay! Hold that pose!", "That's content, queen... I mean king!", "Beautiful! Followers: +" .. followers[pl], "Aura check: immaculate." }
					say(influencer, l[math.random(#l)], "SNAP")
					local w = WLib.data(pl)
					if w then
						w.followers = (w.followers or 0) + followers[pl]
					end
					followers[pl] = 0
				end
			end
		end
	end
end

function WStory.init()
	local folder = WLib.folder("Story3")
	local ok, err = pcall(buildGala, folder)
	if not ok then
		warn("[WStory] gala: " .. tostring(err))
	end
	pcall(buildEntrances, folder)
	pcall(plazaNpcs, folder)
	pcall(buildInfluencer, folder)
	WR.GalaChoice.OnServerEvent:Connect(function(player, idx)
		if type(idx) == "number" then
			chooseEnding(player, math.floor(idx))
		end
	end)
	Players.PlayerRemoving:Connect(function(pl)
		inGala[pl] = nil
	end)
	-- connect Chapter 3 to the main story: the objective bar leads there instead of saying "story done"
	Story.after = function(player, onSideJob)
		local w = WLib.data(player)
		if not w then
			return false
		end
		if w.gala >= 1 and w.gala <= 4 then
			WStory.describe(player)
			return true
		end
		if w.gala == 0 and not onSideJob then
			objective(player, "A butler is looking for you. Chapter 3 awaits.", STORY_BUTLER)
			return true
		end
		return false
	end
	for _, pl in Players:GetPlayers() do
		local p = State.get(pl)
		if p and p.storyStep > Story.STEP_COUNT then
			Story.describe(pl)
		end
	end
	task.spawn(sweepLights)
	task.spawn(influencerLoop)
	task.spawn(hookDada)
	built = true
	_ = Config
	_ = built
end

function WStory.demoGala(player, step)
	local w = WLib.data(player)
	if not w then
		return
	end
	w.gala = tonumber(step) or 1
	w.galaTalked = {}
	w.suit = true
	suitOn(player)
	local r = WLib.rootOf(player)
	if r then
		if w.gala <= 1 then
			r.CFrame = CFrame.lookAt(pos.gate + Vector3.new(0, 4, 30), pos.gate)
		else
			inGala[player] = true
			r.CFrame = CFrame.new(pos.inside)
		end
	end
	WStory.describe(player)
	if w.gala == 4 then
		offerChoice(player)
	end
end

function WStory.demoFlash(player)
	flashBusy[player] = 0
	playFlashback(player)
end

function WStory.demoInfluencer(player)
	local r = WLib.rootOf(player)
	if r and influencer then
		local p = influencer:GetPivot().Position
		r.CFrame = CFrame.lookAt(p + Vector3.new(0, 4, 9), p)
	end
end

WStory.collect = CollectionService
return WStory
