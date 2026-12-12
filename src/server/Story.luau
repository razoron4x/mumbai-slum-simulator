-- Story mode: a flashy street-boss mentor ("Dhoom Dada") takes you from scavenger to street legend,
-- then an undercover inspector sends you into Call Center Row. Each step pays XP and rupees.
-- After the story, the mentor hands out repeatable side missions. Tutorial.luau is replaced by this.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Tutorial = require(script.Parent.Tutorial)

local Story = {}
local C = Color3.fromRGB
Story.targets = {} -- name -> Vector3, filled by the modules that own those places

local STEPS = {
	{ ev = "talk_mentor", need = 1, tgt = "mentor", text = "Find Dhoom Dada in the plaza and talk to him.", xp = 20, rupees = 30 },
	{ ev = "bag", need = 3, tgt = "bag", text = "Open 3 garbage bags up north, near the rickshaw gate.", xp = 40, rupees = 50 },
	{ ev = "sold", need = 1, tgt = "trader", text = "Sell what you found to Pappu the Trader at the end of Bazaar Lane.", xp = 40, rupees = 60, ticket = true },
	{ ev = "stylespin", need = 1, tgt = "guru", text = "Take your Bazaar Ticket to Guru Ji and spin for your first fighting style.", xp = 70, rupees = 80 },
	{ ev = "ko", need = 1, tgt = "gang", text = "Try it out. Knock out a street thug (Q to strike, F to throw a chappal).", xp = 80, rupees = 120 },
	{ ev = "bin", need = 2, tgt = "bin", text = "Search 2 street bins for leftover food.", xp = 40, rupees = 40 },
	{ ev = "foodsold", need = 1, tgt = "foodbuyer", text = "Sell it to the Chaat Wala. He pays triple.", xp = 50, rupees = 60 },
	{ ev = "spin", need = 1, tgt = "arms", text = "Spend a ticket (or your free spin) at the Arms Dealer.", xp = 60, rupees = 80 },
	{ ev = "dungsold", need = 3, tgt = "dungseller", text = "Collect 3 cow dung patties and sell them to the Dung-Cake Wala.", xp = 60, rupees = 80 },
	{ ev = "temple", need = 1, tgt = "temple", text = "Visit a temple and ask the priest for a karma blessing.", xp = 70, rupees = 90 },
	{ ev = "report", need = 1, tgt = "mentor", text = "Go back to Dhoom Dada.", xp = 200, rupees = 300, item = "smartphone", chapter = "Chapter 1: Street Hustle" },
	{ ev = "talk_inspector", need = 1, tgt = "inspector", text = "New chapter. Meet Inspector Meena near Call Center Row.", xp = 60, rupees = 100 },
	{ ev = "bribe", need = 1, tgt = "cop", text = "Gather evidence. Offer a cop a bribe (E) and see who takes it.", xp = 100, rupees = 150 },
	{ ev = "stash", need = 2, tgt = "callcenter", text = "Search 2 office stashes inside Call Center Row.", xp = 120, rupees = 200 },
	{ ev = "ko_leader", need = 1, tgt = "gang", text = "Knock out a gang leader in Call Center Row.", xp = 200, rupees = 300 },
	{ ev = "report2", need = 1, tgt = "inspector", text = "Report back to Inspector Meena.", xp = 500, rupees = 800, item = "golden_glove", chapter = "Chapter 2: Undercover" },
}

local SIDE = {
	{ text = "Knock out 3 thugs", ev = "ko", need = 3, rupees = 260, xp = 120 },
	{ text = "Open 5 garbage bags", ev = "bag", need = 5, rupees = 200, xp = 100 },
	{ text = "Sell 6 scavenged foods", ev = "foodsold", need = 6, rupees = 220, xp = 100 },
	{ text = "Dig 8 junk piles", ev = "dig", need = 8, rupees = 240, xp = 110 },
	{ text = "Sell 5 dung patties", ev = "dungsold", need = 5, rupees = 200, xp = 90 },
	{ text = "Search 4 bins", ev = "bin", need = 4, rupees = 160, xp = 80 },
	{ text = "Serve 6 customers", ev = "served", need = 6, rupees = 180, xp = 90 },
}

local function pointer(player, name, label)
	local pos = name and Story.targets[name]
	R.Pointer:FireClient(player, pos, label)
end

local LABELS = {
	mentor = "Dhoom Dada", bag = "Garbage bags", trader = "Pappu the Trader", guru = "Guru Ji", gang = "Street thugs", bin = "Street bins",
	foodbuyer = "Chaat Wala", arms = "Arms Dealer", dungseller = "Dung-Cake Wala", temple = "Temple", inspector = "Inspector Meena",
	cop = "A cop", callcenter = "Call Center Row",
}

local function describe(player)
	local p = State.get(player)
	if not p then
		return
	end
	local step = STEPS[p.storyStep]
	if step then
		local prog = step.need > 1 and (" (%d/%d)"):format(p.storyProg, step.need) or ""
		R.Objective:FireClient(player, ("Mission %d/%d: %s%s"):format(p.storyStep, #STEPS, step.text, prog))
		pointer(player, step.tgt, LABELS[step.tgt] or "Objective")
	elseif p.side.idx > 0 then
		local s = SIDE[p.side.idx]
		R.Objective:FireClient(player, ("📋 Side mission: %s (%d/%d)"):format(s.text, p.side.prog, s.need))
		pointer(player, nil)
	else
		R.Objective:FireClient(player, "Story done. Talk to Dhoom Dada for side missions.")
		pointer(player, "mentor", "Dhoom Dada")
	end
end
Story.describe = describe

local function reward(player, xp, rupees, item)
	if rupees and rupees > 0 then
		State.pay(player, rupees, "Mission")
	end
	if xp and xp > 0 then
		State.addXp(player, xp)
	end
	if item then
		State.addItem(player, item, 1)
		State.notify(player, "🎁 Reward: " .. Config.Items[item].emoji .. " " .. Config.Items[item].name .. "!", C(255, 230, 120))
	end
end

local function advance(player)
	local p = State.get(player)
	local step = STEPS[p.storyStep]
	reward(player, step.xp, step.rupees, step.item)
	if step.ticket then
		State.addItem(player, "bazaar_ticket", 1)
		State.notify(player, "🎟️ Bonus Bazaar Ticket for the spin!", C(255, 230, 120))
	end
	if step.chapter then
		R.Announce:FireAllClients("🏆 " .. player.DisplayName .. " completed " .. step.chapter .. "!", "legendary")
	else
		local bits = {}
		if step.rupees then
			table.insert(bits, "₹" .. step.rupees)
		end
		if step.xp then
			table.insert(bits, step.xp .. " XP")
		end
		State.notify(player, "Step done. +" .. table.concat(bits, ", "), C(150, 255, 160))
	end
	p.storyStep += 1
	p.storyProg = 0
	describe(player)
end

function Story.event(player, name, n)
	local p = State.get(player)
	if not p then
		return
	end
	n = n or 1
	if Story.onEvent then
		Story.onEvent(player, name, n)
	end
	local step = STEPS[p.storyStep]
	if step and step.ev == name then
		p.storyProg += n
		if p.storyProg >= step.need then
			advance(player)
		else
			describe(player)
		end
	end
	local sd = p.side.idx > 0 and SIDE[p.side.idx]
	if sd and sd.ev == name then
		p.side.prog = math.min(sd.need, p.side.prog + n)
		if not step then
			describe(player)
		end
		if p.side.prog >= sd.need then
			p.side.idx = 0
			p.side.prog = 0
			p.side.done += 1
			reward(player, sd.xp, sd.rupees)
			R.Announce:FireClient(player, "📋 Side mission done: " .. sd.text .. "! Talk to Dhoom Dada for another.", "funny")
			describe(player)
		end
	end
	-- the "ko" event also fires for leaders
	if name == "ko_leader" then
		Story.event(player, "ko", n)
	end
end

function Story.resume(player)
	describe(player)
end

local function dialog(player, speaker, lines)
	R.Dialog:FireClient(player, speaker, lines)
end

local MENTOR_INTRO = {
	"Oye, chotu. New in the city? Everyone starts at the bottom. I started with one chappal and a big mouth.",
	"Here is how it works. Pick up trash, because somebody always pays for it. Sell it to Pappu the Trader at the end of Bazaar Lane.",
	"Pappu gives you a Bazaar Ticket. Take it to Guru Ji and spin for a real Indian fighting style. Then you can handle the street.",
	"Follow the star on your map. Do what I say and I will make you a legend. Chalo!",
}

local MENTOR_REPORT = {
	"Look at you. Not a chotu any more. You scavenged, sold, fought and even got blessed.",
	"Take this smartphone. It earns while you sleep. Smart hustlers always own a phone.",
	"The real money is in Call Center Row. My friend Inspector Meena is working undercover there. Go find her.",
}

local INSPECTOR_INTRO = {
	"Shh. Keep your voice down. I am Inspector Meena, undercover.",
	"Call Center Row looks like offices. Underneath, gangs and some very flexible policemen run the place.",
	"Get me proof. See who takes a bribe, search the office stashes and drop a gang leader. Then come back.",
}

local INSPECTOR_REPORT = {
	"Good work. That is enough evidence for now. The city is a little safer, and a little funnier.",
	"Take this Golden Boxing Glove. Show it to Guru Ji for free boosted rolls on rare fighting styles.",
	"Stay sharp. There is always another case.",
}

-- First meeting: a short welcome and sky tour of the city (client Intro.luau), then the mission talk.
local introPending = {}
local function finishIntro(player)
	if not introPending[player] then
		return
	end
	local real = introPending[player] == "story"
	introPending[player] = nil
	if real then
		local p = State.get(player)
		local step = p and STEPS[p.storyStep]
		if step and step.ev == "talk_mentor" then
			dialog(player, "Dhoom Dada", MENTOR_INTRO)
			Story.event(player, "talk_mentor")
		end
	end
end
R.IntroDone.OnServerEvent:Connect(finishIntro)
Players.PlayerRemoving:Connect(function(player)
	introPending[player] = nil
end)

function Story.intro(player, demo)
	if introPending[player] then
		return
	end
	introPending[player] = demo and "demo" or "story"
	local t = Story.targets
	local m = t.mentor + Vector3.new(0, 4.5, 0)
	local plaza = Vector3.new(0, 6, -70)
	local guru = (t.guru or Vector3.new(0, 0, -120)) + Vector3.new(0, 6, 0)
	local cc = (t.callcenter or Vector3.new(244, 0, -150)) + Vector3.new(0, 20, 0)
	local shots = {
		{ at = m, from = m + Vector3.new(2.5, 0.5, 9), to = m + Vector3.new(12, 30, 46), secs = 4, text = "Welcome to Chai Chowk, chotu. I am Dhoom Dada." },
		{ at = plaza, from = plaza + Vector3.new(-70, 95, 120), to = plaza + Vector3.new(50, 80, 70), secs = 5, text = "This city runs on hustle. Trash is cash, and somebody always pays." },
		{ at = guru, from = guru + Vector3.new(-45, 42, 55), to = guru + Vector3.new(28, 26, 38), secs = 4.5, text = "Sell your finds, spin with Guru Ji, and earn a fighting style." },
		{ at = cc, from = cc + Vector3.new(-90, 70, 80), to = cc + Vector3.new(-20, 40, 70), secs = 4.5, text = "Then climb to Call Center Row. That is where the real money is." },
	}
	task.spawn(function()
		for _, s in shots do
			pcall(function()
				player:RequestStreamAroundAsync(s.at, 1.5)
			end)
		end
		if introPending[player] then
			R.Demo:FireClient(player, "intro", "Dhoom Dada", shots)
		end
	end)
	-- never leave the story stuck if the client does not answer
	task.delay(45, function()
		finishIntro(player)
	end)
end

local function talkMentor(player)
	local p = State.get(player)
	if not p then
		return
	end
	local step = STEPS[p.storyStep]
	if step and step.ev == "talk_mentor" then
		Story.intro(player)
	elseif step and step.ev == "report" then
		dialog(player, "Dhoom Dada", MENTOR_REPORT)
		Story.event(player, "report")
	elseif step then
		dialog(player, "Dhoom Dada", { "Not done yet, chotu. " .. step.text })
		describe(player)
	elseif p.side.idx > 0 then
		local sd = SIDE[p.side.idx]
		dialog(player, "Dhoom Dada", { ("Still on the job: %s (%d/%d). Get it done, chotu."):format(sd.text, p.side.prog, sd.need) })
	else
		p.side.idx = math.random(#SIDE)
		p.side.prog = 0
		local sd = SIDE[p.side.idx]
		dialog(player, "Dhoom Dada", { ("New job for you: %s. Pays ₹%d and %d XP."):format(sd.text, sd.rupees, sd.xp) })
		describe(player)
	end
end

local function talkInspector(player)
	local p = State.get(player)
	if not p then
		return
	end
	local step = STEPS[p.storyStep]
	if step and step.ev == "talk_inspector" then
		dialog(player, "Inspector Meena", INSPECTOR_INTRO)
		Story.event(player, "talk_inspector")
	elseif step and step.ev == "report2" then
		dialog(player, "Inspector Meena", INSPECTOR_REPORT)
		Story.event(player, "report2")
	elseif p.storyStep < 12 then
		dialog(player, "Inspector Meena", { "Not yet. Finish your business with Dhoom Dada first." })
	elseif step then
		dialog(player, "Inspector Meena", { "Stay on the case. " .. step.text })
		describe(player)
	else
		dialog(player, "Inspector Meena", { "The case is closed for now. Good work, partner." })
	end
end

function Story.init(map)
	Tutorial.disabled = true
	Story.targets.mentor = Vector3.new(20, 0, 12)
	Story.targets.inspector = Vector3.new(244, 0, -62)
	Story.targets.callcenter = Vector3.new(244, 0, -150)
	Story.targets.gang = Vector3.new(210, 0, -130)
	Story.targets.arms = Story.targets.arms or Vector3.new(36, 0, 36)
	Story.targets.guru = Story.targets.guru or Vector3.new(-36, 0, 36)
	Story.targets.cop = Vector3.new(0, 0, 30)
	if map.trader then
		Story.targets.trader = map.trader:GetPivot().Position
	end
	if map.bags and map.bags[1] and map.bags[1].Sack then
		Story.targets.bag = map.bags[1].Sack.Position
	end

	local function npc(pos, name, tag, role, onTalk)
		local m = Util.person(CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)), { name = name, role = role })
		Util.billboard(m.Head, "❗ " .. name, { y = 3, w = 260, h = 40, color = C(255, 220, 60), maxDist = 200 })
		Util.prompt(m.HumanoidRootPart, "Talk", name, { hold = 0.2, dist = 11 }).Triggered:Connect(onTalk)
		return m
	end
	npc(Story.targets.mentor, "Dhoom Dada", "mentor", "gangleader", talkMentor)
	npc(Story.targets.inspector, "Inspector Meena", "inspector", "citizen", talkInspector)
end

return Story
