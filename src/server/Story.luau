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
	{ ev = "talk_mentor", need = 1, tgt = "mentor", text = "❗ Find Dhoom Dada, the flashy gangster in the plaza, and talk to him.", xp = 20, rupees = 30 },
	{ ev = "bag", need = 3, tgt = "bag", text = "🗑️ Scavenge! Open 3 garbage bags up north (rickshaw gate).", xp = 40, rupees = 50 },
	{ ev = "sold", need = 1, tgt = "trader", text = "💰 Sell your finds to Pappu the Trader at the end of Bazaar Lane.", xp = 40, rupees = 60, ticket = true },
	{ ev = "stylespin", need = 1, tgt = "guru", text = "🥋 Learn your first Indian fighting style: spin at Guru Ji with the Bazaar Ticket you just earned.", xp = 70, rupees = 80 },
	{ ev = "ko", need = 1, tgt = "gang", text = "🥊 Try it out! Knock out a street thug (Q to strike, F to throw chappal).", xp = 80, rupees = 120 },
	{ ev = "bin", need = 2, tgt = "bin", text = "🥫 Search 2 street bins for scavenged food.", xp = 40, rupees = 40 },
	{ ev = "foodsold", need = 1, tgt = "foodbuyer", text = "🥟 Sell scavenged food to the Chaat Wala (he pays x3).", xp = 50, rupees = 60 },
	{ ev = "spin", need = 1, tgt = "arms", text = "🎰 Spend a Bazaar Ticket (or a free spin) at the Arms Dealer.", xp = 60, rupees = 80 },
	{ ev = "dungsold", need = 3, tgt = "dungseller", text = "🟤 Pick up 3 cow dung patties and sell them to the Dung-Cake Wala.", xp = 60, rupees = 80 },
	{ ev = "temple", need = 1, tgt = "temple", text = "🛕 Visit a temple and seek a blessing from the priest.", xp = 70, rupees = 90 },
	{ ev = "report", need = 1, tgt = "mentor", text = "❗ Report back to Dhoom Dada.", xp = 200, rupees = 300, item = "smartphone", chapter = "Chapter 1: Street Hustle" },
	{ ev = "talk_inspector", need = 1, tgt = "inspector", text = "🕵️ New chapter! Meet Inspector Meena (undercover) near Call Center Row.", xp = 60, rupees = 100 },
	{ ev = "bribe", need = 1, tgt = "cop", text = "📝 Gather evidence: bribe a cop (E on a constable) and see who asks for it.", xp = 100, rupees = 150 },
	{ ev = "stash", need = 2, tgt = "callcenter", text = "📦 Search 2 office stashes inside Call Center Row.", xp = 120, rupees = 200 },
	{ ev = "ko_leader", need = 1, tgt = "gang", text = "🥊 Knock out a gang leader in the call-center slums.", xp = 200, rupees = 300 },
	{ ev = "report2", need = 1, tgt = "inspector", text = "🕵️ Report back to Inspector Meena.", xp = 500, rupees = 800, item = "golden_glove", chapter = "Chapter 2: Undercover" },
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

local function describe(player)
	local p = State.get(player)
	if not p then
		return
	end
	local step = STEPS[p.storyStep]
	if step then
		local prog = step.need > 1 and (" (%d/%d)"):format(p.storyProg, step.need) or ""
		R.Objective:FireClient(player, step.text .. prog)
		pointer(player, step.tgt, step.text:match("^%S+ (.-)[%.:!]") or "Objective")
	elseif p.side.idx > 0 then
		local s = SIDE[p.side.idx]
		R.Objective:FireClient(player, ("📋 Side mission: %s (%d/%d)"):format(s.text, p.side.prog, s.need))
		pointer(player, nil)
	else
		R.Objective:FireClient(player, "🏆 Story done! Talk to Dhoom Dada for side missions.")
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
		State.notify(player, "✅ Mission step complete!", C(150, 255, 160))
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
	"Oye, chotu! New in the city? Everybody starts at the bottom. I started with one chappal and a big dream.",
	"Rule one: nothing is trash if somebody will buy it. Garbage bags up north, bins on the lanes, cows on the street... all of it is rupees.",
	"The loop is simple: pick up trash, sell it to Pappu the Trader, take your Bazaar Ticket to Guru Ji and learn a real Indian fighting style. Then you are ready for the street.",
	"Do my little tasks and I will make you a legend. Follow the pointer. Go go go!",
}

local MENTOR_REPORT = {
	"Chotu! You are not a chotu anymore. You scavenged, sold, spun, scrapped and even got blessed. Respect!",
	"Here, take this smartphone. It makes money while you sleep. Smart hustlers own phones.",
	"But the real money is in Call Center Row. A friend of mine, Inspector Meena, is working undercover there. Go find her.",
}

local INSPECTOR_INTRO = {
	"Shh. Keep your voice down. I am Inspector Meena, undercover.",
	"Call Center Row looks like offices. Underneath it, gangs and some very flexible policemen run everything.",
	"Gather proof: see who takes bribes, search the office stashes, and take down a gang leader. Then come back to me.",
}

local INSPECTOR_REPORT = {
	"Excellent work. The evidence is enough for now. The city is a little safer, and a little funnier.",
	"Take this Golden Boxing Glove. Show it to the Martial-Arts Guru for free boosted rolls at rare fighting styles.",
	"Stay sharp. There is always another case.",
}

local function talkMentor(player)
	local p = State.get(player)
	if not p then
		return
	end
	local step = STEPS[p.storyStep]
	if step and step.ev == "talk_mentor" then
		dialog(player, "Dhoom Dada", MENTOR_INTRO)
		Story.event(player, "talk_mentor")
	elseif step and step.ev == "report" then
		dialog(player, "Dhoom Dada", MENTOR_REPORT)
		Story.event(player, "report")
	elseif step then
		dialog(player, "Dhoom Dada", { "Keep going, chotu. " .. step.text })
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
	elseif p.storyStep < 11 then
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
	Story.targets.arms = Vector3.new(36, 0, 36)
	Story.targets.guru = Vector3.new(-36, 0, 36)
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
