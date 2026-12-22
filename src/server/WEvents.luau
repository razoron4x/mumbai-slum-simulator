-- Street events: every few minutes something deeply stupid happens in the plaza and the whole server runs for it.
--   samosa: a giant samosa with shades falls from the sky, everyone takes bites
--   rain:   it rains rupee coins (plus one golden Mr. Poopsie drop)
--   cow:    the Sigma Cow walks through; pay respect for a luck buff
-- Cheap on purpose: a few anchored parts per event, one tween each, everything destroyed afterwards.
-- Owner / Studio: /demo event samosa | rain | cow
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local R = require(ReplicatedStorage.Shared.Remotes)
local WR = require(ReplicatedStorage.Shared.WorldRemotes)
local ChatCmd = require(script.Parent.ChatCmd)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local WLib = require(script.Parent.WLib)

local WEvents = {}
local C = WLib.C
local FIRST, EVERY = 150, 420
local PLAZA = Vector3.new(0, 0, -24)
local folder
local running = false

local function toast(text, color)
	WR.Toast:FireAllClients(text, color or "orange")
end
local function announce(text)
	R.Announce:FireAllClients(text, "epic")
end
local function bubble(part, text, tag)
	WR.Bubble:FireAllClients(part, text, tag or "WOW")
end
local function pick(list)
	return list[math.random(#list)]
end

-- invisible anchored root; everything else is welded to it so one tween moves the lot
local function rig(name, cf)
	local m = Instance.new("Model")
	m.Name = name
	local root = WLib.box(m, Vector3.new(1, 1, 1), cf, C(0, 0, 0), nil, { Transparency = 1, CanCollide = false, CanQuery = false, Name = "Root" })
	m.PrimaryPart = root
	m.Parent = folder
	local function add(part)
		part.Anchored = false
		part.CanCollide = false
		part.Massless = true
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = root, part
		w.Parent = part
		return part
	end
	return m, root, add
end

local function move(root, secs, cf, style)
	local t = TweenService:Create(root, TweenInfo.new(secs, style or Enum.EasingStyle.Linear), { CFrame = cf })
	t:Play()
	return t
end

-- ===== giant samosa =====
local BITE_LINES = { "CRUNCH. Aura +500", "It's still warm...", "I felt a pea. PEA DETECTED.", "This is my villain origin samosa", "10/10, no notes", "Bro is inhaling it", "Mint chutney where??" }

local function samosaEvent()
	local ground = CFrame.new(PLAZA + Vector3.new(0, 6.5, 0))
	local m, root, add = rig("GiantSamosa", ground + Vector3.new(0, 90, 0))
	local base = root.CFrame
	local CRUST = C(222, 160, 62)
	for _, side in { -1, 1 } do
		local w = Instance.new("WedgePart")
		w.Size = Vector3.new(5, 12, 7)
		w.Color, w.Material = CRUST, Enum.Material.Sand
		w.CFrame = base * CFrame.new(side * 3.5, 0, 0) * CFrame.Angles(0, side * math.rad(-90), 0)
		w.Anchored = true
		w.Parent = m
		add(w)
	end
	for _, side in { -1, 1 } do
		add(WLib.box(m, Vector3.new(2.4, 1.3, 0.3), base * CFrame.new(side * 1.6, -0.5, 2.75), C(20, 20, 26))) -- shades
	end
	add(WLib.box(m, Vector3.new(1, 0.25, 0.3), base * CFrame.new(0, -0.3, 2.75), C(20, 20, 26)))
	add(WLib.box(m, Vector3.new(2.6, 0.4, 0.3), base * CFrame.new(0, -3, 2.75), C(120, 40, 40))) -- smirk

	local need = 10 + 4 * #Players:GetPlayers()
	local left = need
	local _, label = Util.billboard(root, "GIANT SAMOSA " .. left .. "/" .. need, { y = 9, w = 360, h = 44, color = C(255, 220, 90), maxDist = 260 })
	announce("A GIANT SAMOSA is falling on the plaza! Go take a bite!")
	move(root, 1.6, ground, Enum.EasingStyle.Bounce)

	local biters, last = {}, {}
	local prompt = Util.prompt(root, "Take a bite", "Giant Samosa", { hold = 0.25, dist = 14 })
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(player)
		if left <= 0 or not WLib.cooldown(last, player, 1.2) then
			return
		end
		left -= 1
		biters[player] = (biters[player] or 0) + 1
		State.pay(player, 90, "Samosa bite")
		State.addXp(player, 6)
		bubble(root, pick(BITE_LINES), "YUM")
		if label then
			label.Text = "GIANT SAMOSA " .. left .. "/" .. need
		end
		if left <= 0 then
			prompt.Enabled = false
			for pl, n in biters do
				if pl.Parent then
					State.pay(pl, 300 + 20 * n, "Samosa finished!")
				end
			end
			toast("The samosa has been DEMOLISHED. Respect to all biters.", "green")
			move(root, 0.7, ground + Vector3.new(0, -16, 0))
			Debris:AddItem(m, 1)
		end
	end)
	for _ = 1, 90 do
		task.wait(1)
		if left <= 0 or not m.Parent then
			return
		end
	end
	toast("The samosa got cold and left. It deserved better.", "grey")
	move(root, 2, ground + Vector3.new(0, 90, 0))
	Debris:AddItem(m, 2.2)
end

-- ===== rupee rain =====
local function rainEvent()
	announce("RUPEE RAIN in the plaza! Grab it before the uncles do!")
	local coins = {}
	local function drop(i)
		local golden = i == 30
		local a, d = math.random() * math.pi * 2, 6 + math.random() * 34
		local at = PLAZA + Vector3.new(math.cos(a) * d, 1.8, math.sin(a) * d)
		local coin = WLib.cyl(folder, 0.3, golden and 3.4 or 2.2, CFrame.new(at + Vector3.new(0, 30, 0)) * CFrame.Angles(math.rad(90), 0, 0), golden and C(255, 250, 190) or C(255, 200, 40), Enum.Material.Neon, { CanCollide = false, CastShadow = false, Name = "RainCoin" })
		if golden then
			Util.billboard(coin, "💩 LUCKY DROP", { y = 2.4, w = 200, h = 34, color = C(255, 225, 90), maxDist = 90 })
		end
		move(coin, 1.1, coin.CFrame - Vector3.new(0, 30, 0), Enum.EasingStyle.Quad)
		local taken = false
		coin.Touched:Connect(function(hit)
			local player = Players:GetPlayerFromCharacter(hit.Parent)
			if taken or not player then
				return
			end
			taken = true
			coin:Destroy()
			if golden then
				State.pay(player, 1500, "Mr. Poopsie's lucky drop!")
				toast(player.DisplayName .. " caught the LUCKY DROP. Sniff it for good luck. (Don't.)", "yellow")
			else
				State.pay(player, math.random(25, 70), "Rupee rain")
			end
		end)
		table.insert(coins, coin)
	end
	for i = 1, 36 do
		drop(i)
		task.wait(0.18)
	end
	task.wait(30)
	for _, c in coins do
		if c.Parent then
			c:Destroy()
		end
	end
end

-- ===== sigma cow =====
local COW_LINES = { "moo.", "I don't chase grass. Grass chases me.", "Aura: immeasurable.", "Traffic waits. I do not.", "*stares in 4K*" }

local function cowEvent()
	local from, to = PLAZA + Vector3.new(-46, 3.6, 8), PLAZA + Vector3.new(46, 3.6, 8)
	local look = CFrame.lookAt(from, to)
	local m, root, add = rig("SigmaCow", look)
	local WHITE, BLACK = C(245, 240, 230), C(30, 28, 30)
	local function box(size, off, color)
		return add(WLib.box(m, size, look * off, color))
	end
	box(Vector3.new(3.4, 3, 6), CFrame.new(0, 0, 0), WHITE)
	box(Vector3.new(3.5, 1.4, 1.8), CFrame.new(0, 0.7, 1), BLACK)
	box(Vector3.new(2.4, 2.4, 2.2), CFrame.new(0, 1.4, -3.8), WHITE)
	box(Vector3.new(1.8, 0.9, 0.8), CFrame.new(0, 0.8, -5.1), C(240, 165, 170))
	box(Vector3.new(2.7, 0.7, 0.2), CFrame.new(0, 1.9, -4.95), BLACK) -- shades
	for _, x in { -1, 1 } do
		box(Vector3.new(0.4, 1.2, 0.4), CFrame.new(x, 3, -3.6) * CFrame.Angles(0, 0, -x * 0.4), C(230, 205, 140))
		for _, z in { -2.2, 2.2 } do
			box(Vector3.new(0.8, 2.2, 0.8), CFrame.new(x * 1.2, -2.5, z), BLACK)
		end
	end
	box(Vector3.new(2.6, 0.35, 0.35), CFrame.new(0, -0.1, -2.9), C(255, 205, 50)) -- chain
	Util.billboard(root, "SIGMA COW", { y = 5.5, w = 220, h = 36, color = C(255, 225, 90), maxDist = 110 })
	announce("The SIGMA COW is crossing the plaza. Pay your respect.")

	local paid = {}
	local prompt = Util.prompt(root, "Pay respect", "Sigma Cow", { hold = 0.6, dist = 14 })
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(player)
		local p = State.get(player)
		if not p or paid[player] then
			return
		end
		paid[player] = true
		p.luckUntil = math.max(p.luckUntil or 0, os.time()) + 180
		State.pay(player, 250, "Cow blessing")
		WR.Toast:FireClient(player, "The cow nodded. 3 minutes of better luck.", "green")
		bubble(root, "Respect received.", "NICE")
	end)
	move(root, 40, CFrame.lookAt(to, to + (to - from)))
	for i = 1, 40 do
		task.wait(1)
		if i % 9 == 3 then
			bubble(root, pick(COW_LINES), "")
		end
	end
	m:Destroy()
end

local EVENTS = { samosa = samosaEvent, rain = rainEvent, cow = cowEvent }
local ORDER = { "samosa", "rain", "cow" }

function WEvents.start(kind)
	local fn = EVENTS[kind]
	if not fn or running then
		return false
	end
	running = true
	task.spawn(function()
		local ok, err = pcall(fn)
		if not ok then
			warn("[WEvents] " .. kind .. ": " .. tostring(err))
		end
		running = false
	end)
	return true
end

function WEvents.init()
	folder = WLib.folder("StreetEvents")
	local function hook(player)
		ChatCmd.hook(player, function(msg)
			if not (RunService:IsStudio() or player.UserId == game.CreatorId) then
				return
			end
			local kind = string.match(string.lower(msg), "^/demo%s+event%s+(%a+)")
			if kind and WEvents.start(kind) then
				local root = WLib.rootOf(player)
				if root then
					root.CFrame = CFrame.lookAt(PLAZA + Vector3.new(0, 4, 26), PLAZA + Vector3.new(0, 4, 0))
				end
			end
		end)
	end
	Players.PlayerAdded:Connect(hook)
	for _, p in Players:GetPlayers() do
		hook(p)
	end
	task.spawn(function()
		local i = 0
		task.wait(FIRST)
		while true do
			if #Players:GetPlayers() > 0 and WEvents.start(ORDER[i % #ORDER + 1]) then
				i += 1
			end
			task.wait(EVERY)
		end
	end)
end

return WEvents
