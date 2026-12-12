-- Rain for the monsoon event (and any other wet weather). Any server script drives it with one attribute:
--   workspace:SetAttribute("Rain", 0..1)       0 = dry, 1 = downpour
-- Streaks fall in a box that follows the camera, splash rings pop on the ground nearby, the sky and light darken.
-- Lighter on phones: fewer splashes and no ring pool on low quality.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Fx = require(script.Parent.Fx)
local Quality = require(script.Parent.Quality)

local cam = workspace.CurrentCamera
local level = 0

local cloud = Instance.new("Part")
cloud.Anchored, cloud.CanCollide, cloud.CanQuery, cloud.CanTouch, cloud.CastShadow = true, false, false, false, false
cloud.Transparency = 1
cloud.Size = Vector3.new(90, 1, 90)
cloud.Name = "RainCloud"
local rain = Fx.make("ParticleEmitter", {
	Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 0, Lifetime = NumberRange.new(1.1, 1.3),
	Speed = NumberRange.new(70, 85), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(4, 4),
	Size = NumberSequence.new(0.14), Squash = NumberSequence.new(-4), Transparency = NumberSequence.new(0.55),
	Color = ColorSequence.new(Color3.fromRGB(200, 215, 235)), LightEmission = 0.2, LightInfluence = 0.5, Orientation = Enum.ParticleOrientation.VelocityParallel,
	Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
}, cloud)
local sound = Instance.new("Sound")
sound.SoundId = "rbxasset://sounds/impact_water.mp3"
sound.Looped = true
sound.Volume = 0
sound.Name = "RainLoop"
sound.Parent = SoundService

local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "RainTint"
cc.Parent = Lighting
local baseBright, baseAmbient = nil, nil

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
local splashAcc = 0
local lastChar

local function apply(v)
	level = v
	rain.Rate = v * (Quality.tier == 1 and 90 or Quality.tier == 2 and 160 or 260)
	cc.Saturation = -0.25 * v
	cc.Brightness = -0.06 * v
	cc.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(190, 205, 235), v)
	sound.Volume = 0.45 * v
	if v > 0 and not sound.IsPlaying then
		sound:Play()
	elseif v <= 0 then
		sound:Stop()
	end
end

workspace:GetAttributeChangedSignal("Rain"):Connect(function()
	apply(math.clamp(workspace:GetAttribute("Rain") or 0, 0, 1))
end)
cloud.Parent = workspace
apply(math.clamp(workspace:GetAttribute("Rain") or 0, 0, 1))

RunService.Heartbeat:Connect(function(dt)
	if level <= 0 then
		return
	end
	local pos = cam.CFrame.Position
	cloud.CFrame = CFrame.new(pos.X, pos.Y + 38, pos.Z)
	local char = game.Players.LocalPlayer.Character
	if char ~= lastChar then
		lastChar = char
		params.FilterDescendantsInstances = { cloud, char }
	end
	-- splash rings on the ground around the camera
	if Quality.tier > 1 then
		splashAcc += dt * level * (Quality.tier == 2 and 8 or 16)
		while splashAcc >= 1 do
			splashAcc -= 1
			local o = Vector3.new(pos.X + (math.random() - 0.5) * 60, pos.Y + 20, pos.Z + (math.random() - 0.5) * 60)
			local hit = workspace:Raycast(o, Vector3.new(0, -60, 0), params)
			if hit then
				Fx.shockwave(workspace, CFrame.new(hit.Position + Vector3.new(0, 0.08, 0)), Color3.fromRGB(215, 228, 245), 0.4, 3, 0.45, "ring_shock", 1.2)
			end
		end
	end
end)

return {}
