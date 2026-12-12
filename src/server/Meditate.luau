-- Meditation (P): sit in a lotus pose, float a little in a soft glow, wear a saffron robe and heal slowly.
-- You cannot move or fight while meditating. Press P again, or take damage, to stop (the robe disappears).
-- The Meditation skill point speeds up the healing.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)

local Meditate = {}
local C = Color3.fromRGB
local active = {} -- [Player] = { stop = function }
local LIFT = 2.6
local SAFFRON = C(235, 130, 30)

local function robePart(hrp, size, offset, color)
	local p = Instance.new("Part")
	p.Name = "MeditationRobe"
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.Fabric
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CFrame = hrp.CFrame * offset
	p.Parent = hrp.Parent
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = hrp, p
	w.Parent = p
	return p
end

local function stop(player)
	local a = active[player]
	if a then
		a.stop()
	end
end

function Meditate.init(Combat)
	Players.PlayerRemoving:Connect(function(pl)
		active[pl] = nil
	end)
	R.Meditate.OnServerEvent:Connect(function(player)
		if active[player] then
			stop(player)
			return
		end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local p = State.get(player)
		if not hrp or not hum or not p or hum.Health <= 0 then
			return
		end
		if hum.FloorMaterial == Enum.Material.Air and hum:GetState() ~= Enum.HumanoidStateType.Running then
			State.notify(player, "Find solid ground to meditate.", C(255, 200, 120))
			return
		end
		local living = true
		local things = {}
		local base = hrp.CFrame
		Combat.setMeditating(player, true)
		hum.Sit = true
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.Anchored = true
		-- saffron robe over the usual clothes
		table.insert(things, robePart(hrp, Vector3.new(2.5, 2.3, 1.5), CFrame.new(0, 0.1, 0), SAFFRON))
		table.insert(things, robePart(hrp, Vector3.new(2.7, 1.2, 2.4), CFrame.new(0, -1.5, -0.5), C(215, 105, 20)))
		table.insert(things, robePart(hrp, Vector3.new(0.9, 2.5, 1.7), CFrame.new(-0.9, 0.1, 0) * CFrame.Angles(0, 0, math.rad(8)), C(255, 215, 120)))
		-- soft glow and drifting sparks
		local light = Instance.new("PointLight")
		light.Color, light.Brightness, light.Range = C(255, 200, 110), 1.6, 16
		light.Parent = hrp
		table.insert(things, light)
		local sparks = Instance.new("ParticleEmitter")
		sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparks.Rate = 10
		sparks.Lifetime = NumberRange.new(1.5, 2.5)
		sparks.Speed = NumberRange.new(1, 2.5)
		sparks.SpreadAngle = Vector2.new(180, 180)
		sparks.Color = ColorSequence.new(C(255, 220, 140))
		sparks.LightEmission = 0.8
		sparks.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
		sparks.Size = NumberSequence.new(0.4)
		sparks.Parent = hrp
		table.insert(things, sparks)
		R.Meditating:FireClient(player, true)
		State.notify(player, "You settle into meditation. Breathe.", C(255, 220, 150))

		local conns = {}
		local function finish()
			if not living then
				return
			end
			living = false
			active[player] = nil
			for _, c in conns do
				c:Disconnect()
			end
			for _, t in things do
				t:Destroy()
			end
			if hrp.Parent then
				hrp.CFrame = base
				hrp.Anchored = false
			end
			if hum.Parent then
				hum.Sit = false
			end
			if player.Parent then
				Combat.setMeditating(player, false)
				R.Meditating:FireClient(player, false)
			end
		end
		active[player] = { stop = finish }

		local lastHealth = hum.Health
		table.insert(conns, hum.HealthChanged:Connect(function(h)
			if h < lastHealth - 0.01 then
				State.notify(player, "Your meditation was broken.", C(255, 200, 120))
				finish()
			end
			lastHealth = h
		end))
		table.insert(conns, hum.Died:Connect(finish))
		task.spawn(function()
			local t = 0
			while living and player.Parent and hum.Parent and hrp.Parent do
				task.wait(0.1)
				t += 0.1
				local rise = LIFT * math.min(1, t / 1.2)
				hrp.CFrame = base * CFrame.new(0, rise + math.sin(t * 1.6) * 0.25 * (rise / LIFT), 0)
				if math.floor(t * 10) % 10 == 0 then
					local rate = 0.015 + 0.004 * ((p.stats and p.stats.med) or 0)
					local nh = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * rate)
					lastHealth = nh
					hum.Health = nh
				end
			end
			finish()
		end)
	end)
end

return Meditate
