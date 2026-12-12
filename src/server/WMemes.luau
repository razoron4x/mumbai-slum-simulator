-- Meme NPC pack (79): five original brainrot-style characters wandering the plazas. Talk to one for a joke and a small
-- tip. No real brands or existing meme characters.
local Players = game:GetService("Players")
local State = require(script.Parent.State)
local WLib = require(script.Parent.WLib)
local WR = require(game:GetService("ReplicatedStorage").Shared.WorldRemotes)

local WMemes = {}
local C = WLib.C
local npcs = {}
local lastTalk = {}

local CAST = {
	{ name = "Samosa Sigma", shirt = C(230, 170, 60), pants = C(60, 50, 40), hat = C(255, 200, 80), lines = { "I do not chase customers. Customers chase my aura.", "Triangle shape. Triangle mindset. Triangle wallet.", "Mid? I am crispy." } },
	{ name = "Rickshaw Rizzler", shirt = C(250, 210, 40), pants = C(30, 30, 30), hat = C(20, 20, 20), lines = { "Meter chalu hai, rizz chalu hai.", "I honk once. Everyone knows. Ratio'd by traffic.", "Fare is 40 rupees. Rizz is free." } },
	{ name = "Jalebi Jester", shirt = C(255, 140, 30), pants = C(190, 90, 20), hat = C(255, 170, 60), lines = { "I am literally a spiral. Think about it.", "Sweet, sticky, unbothered.", "Brainrot? No. Syrup-rot." } },
	{ name = "Ghoomta Gobi", shirt = C(150, 200, 120), pants = C(70, 100, 60), hat = C(200, 235, 170), lines = { "I spin when I think. I think always.", "Cauliflower of destiny.", "Chat, I am the vegetable of the people." } },
	{ name = "Chai Goblin Chintu", shirt = C(150, 90, 50), pants = C(50, 35, 25), hat = C(110, 70, 40), lines = { "Chai. Chai. Chai. Chai. Hello. Chai.", "I have been awake since 2019.", "Sip happens." } },
}
local SPOTS = { Vector3.new(20, 0, 24), Vector3.new(-20, 0, 26), Vector3.new(26, 0, -18), Vector3.new(-26, 0, -16), Vector3.new(0, 0, 40), Vector3.new(-8, 0, -34), Vector3.new(60, 0, 10), Vector3.new(-60, 0, 8) }

local function say(model, text)
	local head = model and (model:FindFirstChild("Head") or model.PrimaryPart)
	if head then
		WR.Bubble:FireAllClients(head, text, "SKIBIDI")
	end
end

local function spawnOne(folder, def, spot)
	local m
	m = WLib.npc(folder, CFrame.new(spot), def.name, "citizen", {
		tag = def.name .. " (meme)",
		tagColor = C(190, 120, 255),
		shirt = def.shirt,
		pants = def.pants,
		hat = def.hat,
		action = "Vibe",
		onTalk = function(player)
			say(m, def.lines[math.random(#def.lines)])
			if WLib.cooldown(lastTalk, player.UserId .. def.name, 60) then
				State.pay(player, math.random(40, 120), "Meme tip")
			end
		end,
	})
	WLib.voice(m, "meme")
	m:SetAttribute("Home", spot)
	table.insert(npcs, m)
	return m
end

function WMemes.init()
	local folder = WLib.folder("MemeNPCs")
	local used = 0
	for _, spot in SPOTS do
		if used < #CAST and WLib.free(spot + Vector3.new(0, 4, 0), Vector3.new(4, 7, 4)) then
			used += 1
			spawnOne(folder, CAST[used], spot)
		end
	end
	task.spawn(function()
		while true do
			task.wait(4 + math.random() * 3)
			for _, m in npcs do
				local hum = m.Parent and m:FindFirstChildOfClass("Humanoid")
				local home = m:GetAttribute("Home")
				if hum and home and WLib.nearPlayer(home, 80) then
					hum:MoveTo(home + Vector3.new(math.random(-8, 8), 0, math.random(-8, 8)))
					if math.random() < 0.2 then
						say(m, CAST[1 + (_ - 1) % #CAST].lines[math.random(3)])
					end
				end
			end
		end
	end)
end

function WMemes.demo(player)
	local r = WLib.rootOf(player)
	local m = npcs[1]
	if r and m then
		local p = m:GetPivot().Position
		r.CFrame = CFrame.lookAt(p + Vector3.new(0, 3, 10), p)
		say(m, "Aura +9999, bhai.")
		return p
	end
end

return WMemes
