-- Street atmosphere that follows you: drifting dust in the sunlight, and fly swarms over the garbage bags.
-- Everything is a handful of emitters, scaled by device quality (off on the lowest tier) and turned off in cinematics.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Quality = require(script.Parent.Quality)

local lp = Players.LocalPlayer
local cam = workspace.CurrentCamera

local function anchor(parent, size)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency, p.Size = true, false, false, false, false, 1, size
	p.Parent = parent
	return p
end

local followPart = anchor(workspace, Vector3.new(60, 14, 60))
followPart.Name = "DustBox"
local dust = Instance.new("ParticleEmitter")
dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
dust.Color = ColorSequence.new(Color3.fromRGB(226, 205, 168))
dust.Lifetime = NumberRange.new(5, 8)
dust.Speed = NumberRange.new(0.5, 1.5)
dust.Acceleration = Vector3.new(1.2, 0.2, 0.4)
dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 0.1) })
dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.7), NumberSequenceKeypoint.new(1, 1) })
dust.LightInfluence = 0.8
dust.Shape = Enum.ParticleEmitterShape.Box
dust.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
dust.Rate = 0
dust.Parent = followPart

-- heat shimmer: faint warm wavering haze low over the street, only around midday on medium and high devices
local haze = Instance.new("ParticleEmitter")
haze.Texture = "rbxasset://textures/particles/smoke_main.dds"
haze.Color = ColorSequence.new(Color3.fromRGB(255, 236, 200))
haze.Lifetime = NumberRange.new(3, 4)
haze.Speed = NumberRange.new(0.3, 0.8)
haze.Acceleration = Vector3.new(0, 0.8, 0)
haze.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6), NumberSequenceKeypoint.new(1, 10) })
haze.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.93), NumberSequenceKeypoint.new(1, 1) })
haze.RotSpeed = NumberRange.new(-8, 8)
haze.LightEmission = 0.3
haze.Shape = Enum.ParticleEmitterShape.Box
haze.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
haze.Rate = 0
haze.Parent = followPart

local function flyEmitter(parent)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(20, 20, 20))
	e.Lifetime = NumberRange.new(1.2, 2)
	e.Speed = NumberRange.new(2, 5)
	e.SpreadAngle = Vector2.new(180, 180)
	e.RotSpeed = NumberRange.new(-200, 200)
	e.Size = NumberSequence.new(0.18)
	e.Transparency = NumberSequence.new(0.1)
	e.Drag = 3
	e.LightInfluence = 1
	e.Rate = 6
	e.Parent = parent
	return e
end

local flies = {} -- bag part -> emitter

task.spawn(function()
	while true do
		local tier = Quality.tier
		local on = tier > 1 and not lp:GetAttribute("Cinematic")
		dust.Rate = on and (tier == 2 and 6 or 12) or 0
		local hour = game:GetService("Lighting").ClockTime
		haze.Rate = (on and hour >= 11 and hour <= 16) and (tier == 2 and 1 or 2) or 0
		-- flies: only bags within 45 studs, at most 5 swarms
		local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		local folder = workspace:FindFirstChild("GarbageBags", true)
		local near = {}
		if on and hrp and folder then
			for _, bag in folder:GetChildren() do
				local part = bag:IsA("Model") and (bag.PrimaryPart or bag:FindFirstChildWhichIsA("BasePart")) or (bag:IsA("BasePart") and bag)
				if part and (part.Position - hrp.Position).Magnitude < 45 then
					table.insert(near, part)
					if #near >= (tier == 2 and 3 or 5) then
						break
					end
				end
			end
		end
		local want = {}
		for _, part in near do
			want[part] = true
			if not flies[part] then
				flies[part] = flyEmitter(part)
			end
		end
		for part, e in flies do
			if not want[part] or not part.Parent then
				e:Destroy()
				flies[part] = nil
			end
		end
		task.wait(3)
	end
end)

RunService.Heartbeat:Connect(function()
	local p = cam.CFrame.Position
	followPart.CFrame = CFrame.new(p.X, p.Y + 2, p.Z)
end)

return {}
