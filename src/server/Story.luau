-- Story mode: a flashy street-boss mentor ("Dhoom Dada") takes you from scavenger to street legend,
-- then an undercover inspector sends you into Call Center Row. Each step pays XP and rupees.
-- After the story, the mentor hands out repeatable side missions. Tutorial.luau is replaced by this.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local WR = require(ReplicatedStorage.Shared.WorldRemotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Tutorial = require(script.Parent.Tutorial)

local Story = {}
local C = Color3.fromRGB
Story.targets = {} -- name -> Vector3, filled by the modules that own those places

-- text = objective bar (keep it short). quip = Dhoom Dada heckling you when the step is done.
local STEPS = {
	{ ev = "talk_mentor", need = 1, tgt = "mentor", text = "Meet Dhoom Dada in the plaza.", xp = 20, rupees = 30, quip = "First step done. You walked. Proud of you." },
	{ ev = "bag", need = 3, tgt = "bag", text = "Rip open 3 garbage bags up north.", xp = 40, rupees = 50, quip = "Three bags! You smell like a businessman." },
	{ ev = "sold", need = 1, tgt = "trader", text = "Sell your finds to Pappu the Trader.", xp = 40, rupees = 60, ticket = true, quip = "You sold garbage. MBA people are crying." },
	{ ev = "stylespin", need = 1, tgt = "guru", text = "Spend your ticket: spin at Guru Ji.", xp = 70, rupees = 80, quip = "A fighting style! Aura loading... 3 percent." },
	{ ev = "ko", need = 1, tgt = "gang", text = "Bonk a street thug (Q strike, F chappal).", xp = 80, rupees = 120, quip = "BONK. He will remember that. Mostly not." },
	{ ev = "bin", need = 2, tgt = "bin", text = "Raid 2 street bins for leftover food.", xp = 40, rupees = 40, quip = "Bin diving. Elite technique. Zero shame." },
	{ ev = "foodsold", need = 1, tgt = "foodbuyer", text = "Sell that food to the Chaat Wala.", xp = 50, rupees = 60, quip = "He paid triple. Do not ask what is in the chaat." },
	{ ev = "spin", need = 1, tgt = "arms", text = "Spin at the Arms Dealer (ticket or free).", xp = 60, rupees = 80, quip = "Gambling? In MY plaza? ...Show me what you got." },
	{ ev = "dungsold", need = 3, tgt = "dungseller", text = "Sell 3 cow dung patties. Yes, really.", xp = 60, rupees = 80, quip = "Certified patty dealer. Wash your hands, legend." },
	{ ev = "temple", need = 1, tgt = "temple", text = "Get a blessing at a temple.", xp = 70, rupees = 90, quip = "Blessed. Your aura has been updated." },
	{ ev = "report", need = 1, tgt = "mentor", text = "Flex on Dhoom Dada (go back to him).", xp = 200, rupees = 300, item = "smartphone", chapter = "Chapter 1: Street Hustle", nextCard = "Next: a cop with questions. And a lot of snacks." },
	{ ev = "talk_inspector", need = 1, tgt = "inspector", text = "Meet Inspector Meena near Call Center Row.", xp = 60, rupees = 100, quip = "She is undercover. Act normal. Not THAT normal." },
	{ ev = "bribe", need = 1, tgt = "cop", text = "Sting time: offer a cop a bribe (E).", xp = 100, rupees = 150, quip = "Evidence: 1 very happy, very guilty constable." },
	{ ev = "stash", need = 2, tgt = "callcenter", text = "Search 2 office stashes in Call Center Row.", xp = 120, rupees = 200, quip = "Stashes found. One was just old biscuits." },
	{ ev = "ko_leader", need = 1, tgt = "gang", text = "Knock out a gang leader in Call Center Row.", xp = 200, rupees = 300, quip = "Boss fight won. His minions just updated their resumes." },
	{ ev = "report2", need = 1, tgt = "inspector", text = "Report back to Inspector Meena.", xp = 500, rupees = 800, item = "golden_glove", chapter = "Chapter 2: Undercover", nextCard = "Next: a billionaire's party. You are not invited. Yet." },
}

-- Repeatable jobs after (and during) the story. Saved by index, so only ever append to this list.
local SIDE = {
	{ text = "Knock out 3 thugs", ev = "ko", need = 3, rupees = 260, xp = 120, title = "THE MEOW GANG", intro = { "A gang keeps meowing at my customers.", "Three of them need a nap. You are the lullaby." }, done = "The meowing has stopped. The silence is weird." },
	{ text = "Open 5 garbage bags", ev = "bag", need = 5, rupees = 200, xp = 100, title = "OPERATION LEFT SHOE", intro = { "I threw away my left shoe. It was emotional. I regret it.", "Open five bags. Bring back my dignity. Or anything shiny." }, done = "No shoe. But you found yourself. And some rupees." },
	{ text = "Sell 6 scavenged foods", ev = "foodsold", need = 6, rupees = 220, xp = 100, title = "THE FOOD CRITIC", intro = { "A famous food critic is eating at the Chaat Wala. Six plates.", "Do not tell him where it comes from. EVER." }, done = "Five stars. He said it tastes 'lived in'." },
	{ text = "Dig 8 junk piles", ev = "dig", need = 8, rupees = 240, xp = 110, title = "TREASURE, PROBABLY", intro = { "I buried one crore somewhere in 2019. Or a sandwich.", "Dig eight piles. Either way, we win." }, done = "It was the sandwich. It has evolved." },
	{ text = "Sell 5 dung patties", ev = "dungsold", need = 5, rupees = 200, xp = 90, title = "PATTY EMPIRE", intro = { "Dung cakes are up 4000 percent. My cousin told me.", "Five patties. To the moon, chotu." }, done = "The market crashed. We sold at the top. Sigma move." },
	{ text = "Search 4 bins", ev = "bin", need = 4, rupees = 160, xp = 80, title = "BIN THERE", intro = { "My WiFi password is in a bin. Which bin? Great question." }, done = "Password was 'password'. Worth it." },
	{ text = "Serve 6 customers", ev = "served", need = 6, rupees = 180, xp = 90, title = "CHAI EMERGENCY", intro = { "Six uncles have not had chai in eleven minutes.", "If they start giving life advice, it is over. GO." }, done = "Crisis avoided. Only one gave advice." },
	{ text = "Bonk 6 thugs", ev = "ko", need = 6, rupees = 560, xp = 240, title = "SIX BONK SPECIAL", intro = { "Someone filmed me tripping. Six thugs saw it.", "Make them forget. Gently. With a chappal." }, done = "Memory wiped. The video has 2 million views though." },
	{ text = "Sell loot 5 times", ev = "sold", need = 5, rupees = 320, xp = 140, title = "PAPPU IS SAD", intro = { "Pappu says business is slow. He is crying into his scale.", "Sell him stuff five times. Do not tell him I care." }, done = "Pappu smiled. It was frightening." },
	{ text = "Raid 2 office stashes", ev = "stash", need = 2, rupees = 380, xp = 170, title = "OFFICE SNACK HEIST", intro = { "Call Center Row has imported biscuits. IMPORTED.", "Raid two stashes. This is about justice. And biscuits." }, done = "Justice has been dunked in chai." },
	{ text = "Get 2 temple blessings", ev = "temple", need = 2, rupees = 240, xp = 120, title = "AURA REPAIR", intro = { "I lost an argument to a goat. My aura is at zero.", "Get two blessings and share the leftovers with me." }, done = "Aura restored. The goat still won." },
	{ text = "Open 12 garbage bags", ev = "bag", need = 12, rupees = 520, xp = 220, title = "THE BIG BAG THEORY", intro = { "Twelve bags. No questions.", "Okay one question: why do you enjoy this?" }, done = "Twelve bags. Someone call a documentary crew." },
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
Story.STEP_COUNT = #STEPS
Story.after = nil -- WStory sets this: function(player, busy) -> true if Chapter 3 owns the objective bar

local function describe(player)
	local p = State.get(player)
	if not p then
		return
	end
	local step = STEPS[p.storyStep]
	if not step and Story.after and Story.after(player, p.side.idx > 0) then
		return
	end
	if step then
		local prog = step.need > 1 and (" (%d/%d)"):format(p.storyProg, step.need) or ""
		R.Objective:FireClient(player, ("Mission %d/%d: %s%s"):format(p.storyStep, #STEPS, step.text, prog))
		pointer(player, step.tgt, LABELS[step.tgt] or "Objective")
	elseif p.side.idx > 0 then
		local s = SIDE[p.side.idx]
		R.Objective:FireClient(player, ("📋 Side mission: %s (%d/%d)"):format(s.text, p.side.prog, s.need))
		pointer(player, nil)
	else
		R.Objective:FireClient(player, "Dhoom Dada has a new scheme. Go talk to him.")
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
		WR.Cine:FireClient(player, "card", string.upper(step.chapter) .. " COMPLETE", step.nextCard)
	else
		local bits = {}
		if step.rupees then
			table.insert(bits, "₹" .. step.rupees)
		end
		if step.xp then
			table.insert(bits, step.xp .. " XP")
		end
		State.notify(player, "Step done. +" .. table.concat(bits, ", "), C(150, 255, 160))
		if step.quip then
			WR.Toast:FireClient(player, "Dada: " .. step.quip, "orange")
		end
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
			R.Announce:FireClient(player, "📋 " .. sd.title .. " complete! +₹" .. sd.rupees, "funny")
			WR.Toast:FireClient(player, "Dada: " .. sd.done, "orange")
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
	"Oye, chotu! New in the city? You have zero rupees, zero aura and one chappal. I respect the chappal.",
	"Rule one: trash is money. Rule two: Pappu the Trader pays for ANYTHING. I once sold him my own shadow.",
	"Sell to Pappu, get a Bazaar Ticket, take it to Guru Ji and spin. Then you fight like a legend. Or a confused legend.",
	"Follow the star. Do what I say and you will be a billionaire. Do what I DID and you will be me. Choose wisely. CHALO!",
}

local MENTOR_REPORT = {
	"Look at you. You scavenged, sold, bonked and got blessed. Yesterday you were a nobody. Today you are a nobody with a title.",
	"Take this smartphone. It earns while you sleep. It also judges your search history.",
	"Real money is in Call Center Row. My friend Inspector Meena is undercover there. Her disguise is a mustache. Do not mention the mustache.",
}

local INSPECTOR_INTRO = {
	"Psst. I am Inspector Meena. Undercover. Stop looking at the mustache.",
	"Those 'offices' are full of gangs and very flexible policemen. Very flexible. One bends for a samosa.",
	"I need proof: catch a cop taking a bribe, raid the office stashes and bonk a gang leader. Then report back. Quietly.",
}

local INSPECTOR_REPORT = {
	"Evidence received. A video, two files and one suspicious biscuit. Beautiful work.",
	"Take this Golden Boxing Glove. Guru Ji gives boosted rolls to anyone holding it. It is extremely not regulation.",
	"Stay sharp. A billionaire named Seth is throwing a gala, and a butler in the plaza is asking about you.",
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
		-- never let the story dead-end: a spin step with no ticket gets one from Dada
		if (step.ev == "stylespin" or step.ev == "spin") and State.count(player, "bazaar_ticket") < Config.SPIN_COST then
			State.addItem(player, "bazaar_ticket", Config.SPIN_COST)
			dialog(player, "Dhoom Dada", { "You lost your ticket? Spent it? ATE it? Fine. Take another. Do not tell my other students." })
		else
			local nags = { "Still not done? My chai got married and had children while waiting.", "Chotu. The job. The one I said. Remember?", "I believe in you. Slightly." }
			dialog(player, "Dhoom Dada", { nags[math.random(#nags)] .. " " .. step.text })
		end
		describe(player)
	elseif p.side.idx > 0 then
		local sd = SIDE[p.side.idx]
		dialog(player, "Dhoom Dada", { ("%s is still open: %s (%d/%d). The city is counting on you. Sadly."):format(sd.title, sd.text, p.side.prog, sd.need) })
	else
		local idx = math.random(#SIDE)
		if idx == p.side.last then
			idx = idx % #SIDE + 1
		end
		p.side.idx, p.side.last = idx, idx
		p.side.prog = 0
		local sd = SIDE[idx]
		local script_ = table.clone(sd.intro)
		table.insert(script_, ("JOB: %s. Pays %d rupees and %d XP. Go!"):format(sd.text, sd.rupees, sd.xp))
		dialog(player, "Dhoom Dada", script_)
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
