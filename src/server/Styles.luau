-- Special fighting styles for Q. Rare ones are spectacular and silly: edited fireballs and a dragon,
-- a guardian spirit that unleashes a DHISHOOM flurry, and homing fart missiles (slapstick only).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)

local Styles = {}
local Combat
local C = Color3.fromRGB
local counts = {} -- [Player] = vfx casts

local function say(part, text, color, secs)
	local bg = Util.billboard(part, text, { y = 2.5, w = 240, h = 46, color = color or C(255, 230, 120), onTop = true })
	Debris:AddItem(bg, secs or 1.2)
	return bg
end

local function sound(parent, id, speed, vol)
	local snd = Instance.new("Sound")
	snd.SoundId = id
	snd.PlaybackSpeed = speed or 1
	snd.Volume = (vol or 1) * 0.5
	snd.Parent = parent
	snd:Play()
	Debris:AddItem(snd, 3)
end

local function targetPos(t)
	if not t then
		return nil
	end
	if t.kind == "player" then
		local h = t.ref.Character and t.ref.Character:FindFirstChild("HumanoidRootPart")
		return h and h.Position
	elseif t.ref and t.ref.Parent then
		return t.ref:GetPivot().Position
	end
	return nil
end

-- ===== Mallakhamb: whirling spin that hits everyone around you
local function spin(player, style, hrp)
	say(hrp, "🌀 MALLAKHAMB!", C(255, 190, 90))
	task.spawn(function()
		for i = 1, 6 do
			if not hrp.Parent then
				break
			end
			hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(60), 0)
			if i % 2 == 0 then
				Combat.strike(player, hrp.Position, style.range, style.damage, { stun = style.stun, fling = style.fling, dir = hrp.CFrame.LookVector, text = "🌀" })
			end
			task.wait(0.1)
		end
	end)
end

-- ===== Kabaddi: chant and dash through enemies
local function dash(player, style, hrp, look)
	say(hrp, "KABADDI KABADDI KABADDI!", C(255, 220, 90), 1.4)
	hrp.AssemblyLinearVelocity = look * 95 + Vector3.new(0, 6, 0)
	task.spawn(function()
		for _ = 1, 4 do
			task.wait(0.1)
			if not hrp.Parent then
				break
			end
			Combat.strike(player, hrp.Position + look * 3, 6, style.damage / 2, { stun = style.stun, fling = style.fling, dir = look, text = "🏃" })
		end
	end)
end

-- ===== VFX Editor: cheesy edited fireballs, every 3rd cast summons a dragon
local function explode(player, style, pos, big)
	local boom = Util.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Color = C(255, 140, 30), Material = Enum.Material.Neon, CanCollide = false, CFrame = CFrame.new(pos) }, workspace)
	TweenService:Create(boom, TweenInfo.new(0.4), { Size = Vector3.new(big and 22 or 14, big and 22 or 14, big and 22 or 14), Transparency = 1 }):Play()
	Debris:AddItem(boom, 0.5)
	say(boom, big and "🎬 4K CINEMATIC EXPLOSION" or "🎬 EDITED", C(255, 120, 60), 1.0)
	sound(boom, Config.Sounds.epic, 1.3, 1.5)
	Combat.strike(player, pos, big and 13 or 9, style.damage, { stun = style.stun, fling = style.fling, dir = Vector3.new(0, 0, 0), text = "🔥", noKnife = true })
end

local function fireball(player, style, hrp, look)
	local origin = hrp.Position + Vector3.new(0, 1.5, 0) + look * 3
	local ball = Util.part({ Name = "EditedFireball", Shape = Enum.PartType.Ball, Size = Vector3.new(3.2, 3.2, 3.2), Color = C(255, 120, 20), Material = Enum.Material.Neon, CanCollide = false, CFrame = CFrame.new(origin) }, workspace)
	local fire = Instance.new("Fire")
	fire.Size = 10
	fire.Parent = ball
	say(ball, "🔥 FIREBALL.mp4", C(255, 170, 60), 1.0)
	Debris:AddItem(ball, 2)
	task.spawn(function()
		local t0 = os.clock()
		while ball.Parent and os.clock() - t0 < 1.3 do
			ball.CFrame = ball.CFrame + look * 8
			local near = Combat.nearestTarget(player, 4.5, ball.Position)
			if near or ball.Position.Y < 0.5 then
				break
			end
			task.wait(0.06)
		end
		if ball.Parent then
			local pos = ball.Position
			ball:Destroy()
			explode(player, style, pos, false)
		end
	end)
end

local function dragon(player, style, hrp, look)
	R.Announce:FireAllClients("🎬🐉 " .. player.DisplayName .. " summoned an EDITED DRAGON!", "epic")
	local folder = Instance.new("Model")
	folder.Name = "EditedDragon"
	folder.Parent = workspace
	local segs = {}
	for i = 1, 11 do
		local head = i == 1
		local seg = Util.part({ Shape = Enum.PartType.Ball, Size = head and Vector3.new(6, 5, 7) or Vector3.new(4.2 - i * 0.2, 4.2 - i * 0.2, 4.2 - i * 0.2), Color = head and C(230, 40, 30) or (i % 2 == 0 and C(255, 190, 40) or C(210, 50, 40)), Material = Enum.Material.Neon, CanCollide = false, CFrame = hrp.CFrame }, folder)
		segs[i] = seg
	end
	say(segs[1], "🐉 DRAGON.exe", C(255, 220, 90), 3)
	sound(segs[1], Config.Sounds.epic, 0.6, 2)
	Debris:AddItem(folder, 4)
	local right = look:Cross(Vector3.new(0, 1, 0))
	task.spawn(function()
		local t0, dur, dist = os.clock(), 2.4, 110
		local last = {}
		while folder.Parent and os.clock() - t0 < dur do
			local a = (os.clock() - t0) / dur
			for i, seg in segs do
				local ta = math.max(0, a - (i - 1) * 0.035)
				local p = hrp.Position + Vector3.new(0, 7, 0) + look * (ta * dist) + right * math.sin(ta * 9) * 7
				seg.CFrame = CFrame.new(p)
			end
			if math.floor(a * 14) ~= last.k then
				last.k = math.floor(a * 14)
				Combat.strike(player, segs[1].Position - Vector3.new(0, 6, 0), 13, 16, { stun = 1.8, fling = 55, dir = look, text = "🐉", noKnife = true })
			end
			task.wait(0.05)
		end
		explode(player, style, segs[1].Position - Vector3.new(0, 6, 0), true)
		folder:Destroy()
	end)
end

local function vfx(player, style, hrp, look)
	counts[player] = (counts[player] or 0) + 1
	if counts[player] % 3 == 0 then
		dragon(player, style, hrp, look)
	else
		fireball(player, style, hrp, look)
	end
end

-- ===== Guardian Spirit: a pal appears and unleashes a flurry (original, no borrowed names)
local function guardian(player, style, hrp, look)
	local spirit = Instance.new("Model")
	spirit.Name = "GuardianSpirit"
	spirit.Parent = workspace
	local base = hrp.CFrame * CFrame.new(0, 1, -4.5)
	local function P(size, off, shape)
		return Util.part({ Size = size, Color = C(110, 190, 255), Material = Enum.Material.Neon, Transparency = 0.35, CanCollide = false, Shape = shape, CFrame = base * off }, spirit)
	end
	local head = P(Vector3.new(2, 2, 2), CFrame.new(0, 3.2, 0), Enum.PartType.Ball)
	local torso = P(Vector3.new(3, 3.4, 1.6), CFrame.new(0, 0.6, 0))
	local armL = P(Vector3.new(1.1, 3, 1.1), CFrame.new(-2.2, 0.8, 0))
	local armR = P(Vector3.new(1.1, 3, 1.1), CFrame.new(2.2, 0.8, 0))
	say(head, "👻 GUARDIAN!", C(150, 220, 255), 2)
	Debris:AddItem(spirit, 3)
	local words = { "DHISHOOM!", "BAM BAM BAM!", "WHOOSH!", "THWACK!", "DHAAKAD!" }
	task.spawn(function()
		for i = 1, 10 do
			if not spirit.Parent or not hrp.Parent then
				break
			end
			local fwd = hrp.Position + look * (3 + i * 0.6) + Vector3.new(0, 1, 0)
			local sc = CFrame.lookAt(fwd, fwd + look)
			local reach = (i % 2 == 0) and armL or armR
			reach.CFrame = sc * CFrame.new(i % 2 == 0 and -2 or 2, 1.5, -3)
			torso.CFrame = sc * CFrame.new(0, 0.6, 1)
			head.CFrame = sc * CFrame.new(0, 3.2, 1)
			Combat.strike(player, fwd + look * 4, 9, style.damage, { stun = 0.5, fling = style.fling * 0.5, dir = look, text = words[math.random(#words)] })
			task.wait(0.15)
		end
		if spirit.Parent then
			Combat.strike(player, hrp.Position + look * 12, 12, style.damage * 3, { stun = style.stun * 2, fling = 80, dir = look, text = "💥 FINISH!" })
		end
	end)
end

-- ===== Gas Attack: homing fart missiles (comic, never lethal)
local function gas(player, style, hrp, look, target)
	local aim = target
	for k = 1, 3 do
		task.delay((k - 1) * 0.18, function()
			if not hrp.Parent then
				return
			end
			local spread = CFrame.Angles(0, math.rad((k - 2) * 28), 0)
			local dir = (spread * CFrame.new(look)).Position
			local m = Util.part({ Name = "FartMissile", Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Color = C(170, 210, 70), Material = Enum.Material.Neon, Transparency = 0.15, CanCollide = false, CFrame = CFrame.new(hrp.Position + Vector3.new(0, 2, 0) + dir * 3) }, workspace)
			say(m, "💨", C(190, 230, 90), 0.8)
			sound(m, Config.Sounds.fart, 0.8 + k * 0.1, 1.2)
			Debris:AddItem(m, 4)
			task.spawn(function()
				local vel = dir * 38
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < 3 do
					local tgt = aim or Combat.nearestTarget(player, style.range, m.Position)
					local tp = targetPos(tgt)
					if tp then
						local want = (tp + Vector3.new(0, 2, 0) - m.Position)
						if want.Magnitude < 4 then
							break
						end
						vel = vel:Lerp(want.Unit * 52, 0.25)
					end
					m.CFrame = m.CFrame + vel * 0.06
					task.wait(0.06)
				end
				if m.Parent then
					local pos = m.Position
					m:Destroy()
					local puff = Util.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Color = C(170, 210, 70), Material = Enum.Material.Neon, CanCollide = false, Transparency = 0.2, CFrame = CFrame.new(pos) }, workspace)
					TweenService:Create(puff, TweenInfo.new(0.5), { Size = Vector3.new(11, 11, 11), Transparency = 1 }):Play()
					Debris:AddItem(puff, 0.6)
					say(puff, "PFFFT!", C(190, 230, 90), 1)
					sound(puff, Config.Sounds.fart, 0.6, 1.5)
					Combat.strike(player, pos, 6.5, style.damage, { stun = style.stun, fling = style.fling, dir = look, text = "💨", noKnife = true })
					for _, other in Players:GetPlayers() do
						local oh = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
						if other ~= player and oh and not require(script.Parent.Safe).blocked(player, other) and (oh.Position - pos).Magnitude < 7 then
							Combat.tummyTrouble(other)
						end
					end
				end
			end)
		end)
	end
end

function Styles.cast(player, style, look, target)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local sp = style.special
	if sp == "spin" then
		spin(player, style, hrp)
	elseif sp == "dash" then
		dash(player, style, hrp, look)
	elseif sp == "vfx" then
		vfx(player, style, hrp, look)
	elseif sp == "guardian" then
		guardian(player, style, hrp, look)
	elseif sp == "gas" then
		gas(player, style, hrp, look, target)
	end
end

function Styles.init(combat)
	Combat = combat
	Players.PlayerRemoving:Connect(function(p)
		counts[p] = nil
	end)
end

return Styles
