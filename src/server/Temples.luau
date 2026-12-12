-- Temples: a few small ones and a grand one, with respectful priests who give a luck blessing for
-- spins and loot. Standing in the courtyard slowly earns offerings money (and a little XP).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Loot = require(script.Parent.Loot)
local Story = require(script.Parent.Story)

local Temples = {}
local C = Color3.fromRGB
local temples = {} -- { pos, radius, big }

local SMALL = { Vector3.new(112, 0, -42), Vector3.new(-122, 0, 62), Vector3.new(238, 0, 42), Vector3.new(-48, 0, 178), Vector3.new(60, 0, -62), Vector3.new(-180, 0, 40), Vector3.new(150, 0, 80) }
local BIG = { Vector3.new(95, 0, 226), Vector3.new(-70, 0, 226), Vector3.new(252, 0, 232), Vector3.new(-250, 0, 110) }
local NAMES_SMALL = { "Shanti Mandir", "Sukh Mandir", "Prem Mandir" }

local function build(world, pos, big, name)
	local m = Instance.new("Model")
	m.Name = big and "GrandTemple" or "SmallTemple"
	m.Parent = world
	local s = big and 1.9 or 1
	local function P(size, off, color, mat, shape)
		return Util.part({ Size = size, Color = color, Material = mat or Enum.Material.Concrete, Shape = shape, CFrame = CFrame.new(pos + off) }, m)
	end
	local stone, saffron, gold = C(205, 190, 165), C(225, 130, 45), C(235, 190, 60)
	P(Vector3.new(26 * s, 1, 26 * s), Vector3.new(0, 0.5, 0), C(170, 155, 135)) -- courtyard
	P(Vector3.new(14 * s, 3, 14 * s), Vector3.new(0, 2.5, 0), stone)
	P(Vector3.new(11 * s, 7 * s, 11 * s), Vector3.new(0, 6.5 + 3.5 * s - 3.5, 0), stone)
	-- stepped shikhara tower
	local y = 10 + 7 * s - 3.5
	for i = 1, big and 7 or 4 do
		local w = (10 * s) * (1 - i * (big and 0.11 or 0.18))
		P(Vector3.new(w, 3 * s, w), Vector3.new(0, y + 1.5 * s, 0), i % 2 == 0 and saffron or stone)
		y += 3 * s
	end
	P(Vector3.new(1.5, 4 * s, 1.5), Vector3.new(0, y + 2 * s, 0), gold, Enum.Material.Metal)
	P(Vector3.new(2, 2, 2), Vector3.new(0, y + 4.5 * s, 0), gold, Enum.Material.Neon, Enum.PartType.Ball)
	-- doorway glow, bell and lamps
	local door = P(Vector3.new(4 * s, 5 * s, 0.4), Vector3.new(0, 6.5, -5.6 * s), C(255, 200, 110), Enum.Material.Neon)
	door.CanCollide = false
	local light = Instance.new("PointLight")
	light.Color = C(255, 190, 100)
	light.Range = 30
	light.Brightness = 1.4
	light.Parent = door
	P(Vector3.new(1.4, 1.6, 1.4), Vector3.new(0, 10 * s, -6 * s), gold, Enum.Material.Metal, Enum.PartType.Ball)
	for i = -3, 3 do
		local l = P(Vector3.new(0.8, 0.8, 0.8), Vector3.new(i * 3.2 * s, 1.6, -11 * s), C(255, 170, 50), Enum.Material.Neon, Enum.PartType.Ball)
		l.CanCollide = false
		P(Vector3.new(1, 1, 1), Vector3.new(i * 3.2 * s, 6, -11 * s), C(240, 150, 30), Enum.Material.Fabric, Enum.PartType.Ball).CanCollide = false -- marigold garland
	end
	-- low courtyard wall with a gap in front
	for _, w in { { -13 * s, 0, 1, 26 * s }, { 13 * s, 0, 1, 26 * s }, { 0, 13 * s, 26 * s, 1 } } do
		P(Vector3.new(w[3], 2.4, w[4]), Vector3.new(w[1], 1.7, w[2]), stone)
	end
	local sign = P(Vector3.new(10, 2, 0.4), Vector3.new(0, 16 * s, -6.5 * s), C(70, 40, 20), Enum.Material.Wood)
	sign.CanCollide = false
	Util.billboard(sign, "🛕 " .. name, { y = 0, w = 240, h = 40, color = C(255, 220, 140), maxDist = 140 })
	-- priest
	local pp = pos + Vector3.new(6 * s, 0, -14 * s)
	local priest = Util.person(CFrame.lookAt(pp, pp + Vector3.new(0, 0, -1)), { name = "Temple Priest", role = "sadhu" })
	Util.billboard(priest.Head, "🪔 Priest", { y = 2.6, w = 160, h = 26, color = C(255, 230, 160), maxDist = 70 })
	local cd = {}
	Util.prompt(priest.HumanoidRootPart, "Seek blessing", "Karma for spins, bags and every find", { hold = 0.8, dist = 10 }).Triggered:Connect(function(player)
		local p = State.get(player)
		if not p then
			return
		end
		if cd[player] and os.clock() - cd[player] < 90 then
			Util.say(priest, "Peace, child. The blessing is still with you.", 3, true)
			return
		end
		cd[player] = os.clock()
		p.luckUntil = os.time() + Config.TEMPLE_LUCK_SECS
		Loot.lucky[player] = os.clock() + Config.TEMPLE_LUCK_SECS
		Util.say(priest, "May fortune walk beside you.", 3, true)
		State.notify(player, "🪔 Karma blessing! Rarer finds everywhere for " .. Config.TEMPLE_LUCK_SECS // 60 .. " minutes.", C(255, 220, 130))
		State.addXp(player, big and 40 or 20)
		Story.event(player, "temple")
		State.push(player)
	end)
	Story.targets.temple = Story.targets.temple or pos
	table.insert(temples, { pos = pos, radius = (big and 30 or 16), big = big })
end

function Temples.build(world, H)
	local function ok(pos, half)
		for dx = -half, half, half do
			for dz = -half, half, half do
				local x, z = pos.X + dx, pos.Z + dz
				if H.inRect(x, z) or H.nearRiver(x, z, 20) or H.onRoad(x, z, 10) then
					return false
				end
			end
		end
		return true
	end
	local n = 0
	for _, pos in SMALL do
		if n < 3 and ok(pos, 16) then
			n += 1
			build(world, pos, false, NAMES_SMALL[n])
			H.addRect(pos.X, pos.Z, 30, 30)
		end
	end
	for _, pos in BIG do
		if ok(pos, 28) then
			build(world, pos, true, "Maha Mandir (Grand Temple)")
			H.addRect(pos.X, pos.Z, 56, 56)
			break
		end
	end
	for _, pos in BIG do
		-- a second grand temple if a second spot is free
		if ok(pos, 28) then
			build(world, pos, true, "Vishram Maha Mandir")
			H.addRect(pos.X, pos.Z, 56, 56)
			break
		end
	end
end

-- Offerings: standing in the courtyard slowly earns money
function Temples.init()
	task.spawn(function()
		while true do
			task.wait(5)
			for _, pl in Players:GetPlayers() do
				local hrp = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
				if hrp then
					for _, t in temples do
						if (Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - Vector3.new(t.pos.X, 0, t.pos.Z)).Magnitude < t.radius then
							local amt = t.big and 9 or 4
							State.pay(pl, amt, "🪔 Offerings")
							State.addXp(pl, 1)
							Story.event(pl, "temple")
							break
						end
					end
				end
			end
		end
	end)
end

return Temples
