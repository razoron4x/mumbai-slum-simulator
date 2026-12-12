-- Client weather: monsoon rain with ground splash rings, crashing-wave shake, and soft gray tint.
-- Rain density follows the quality setting so it stays smooth on mobile.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local WR = require(ReplicatedStorage.Shared.WorldRemotes)
local Assets = require(ReplicatedStorage.Shared.Assets)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)

local lp = Players.LocalPlayer
local cam = workspace.CurrentCamera
local make = Kit.make
local C = Color3.fromRGB
local WWeatherFx = {}

local mobile = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
local rain, splash, grade, root
local raining = false

local function build()
	if rain then
		return
	end
	local density = mobile and 0.45 or 1
	rain = make("Part", { Name = "WRainEmitter", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, Size = Vector3.new(90, 1, 90) }, workspace.CurrentCamera)
	local e = make("ParticleEmitter", {
		Texture = Assets.get("spark_streak"), Orientation = Enum.ParticleOrientation.VelocityParallel,
		Lifetime = NumberRange.new(0.8, 1), Speed = NumberRange.new(70, 90), Rate = 0, EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(4, 4), Size = NumberSequence.new(0.5), Squash = NumberSequence.new(2.4),
		Transparency = NumberSequence.new(0.45), Color = ColorSequence.new(C(190, 210, 240)), LightEmission = 0.3, LightInfluence = 0.3,
		Acceleration = Vector3.new(-6, -20, 0), LockedToPart = false,
	}, rain)
	e.Name = "Streaks"
	splash = make("Part", { Name = "WSplash", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, Size = Vector3.new(70, 0.2, 70) }, workspace.CurrentCamera)
	make("ParticleEmitter", {
		Texture = Assets.get("ring_thin"), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top,
		Lifetime = NumberRange.new(0.35, 0.5), Speed = NumberRange.new(0.01, 0.01), Rate = 0, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 2.4) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) }), Color = ColorSequence.new(C(220, 235, 255)), LightEmission = 0.5, SpreadAngle = Vector2.new(0, 0),
	}, splash).Name = "Rings"
	grade = make("ColorCorrectionEffect", { Name = "WRainGrade", Saturation = 0, Contrast = 0, Brightness = 0, TintColor = Color3.new(1, 1, 1) }, Lighting)
	rain:SetAttribute("Density", density)
end

local function setRaining(on)
	raining = on
	build()
	local e = rain:FindFirstChild("Streaks")
	local r = splash:FindFirstChild("Rings")
	local d = rain:GetAttribute("Density") or 1
	e.Rate = on and 380 * d or 0
	r.Rate = on and 38 * d or 0
	Kit.tween(grade, 4, { Saturation = on and -0.25 or 0, Contrast = on and 0.08 or 0, TintColor = on and C(205, 218, 240) or Color3.new(1, 1, 1) })
end

-- silent sky flash only; no zap or thunder sounds (removed on request)
local function flash(strength)
	local f = make("ColorCorrectionEffect", { Brightness = 0.25 * strength, TintColor = C(235, 240, 255) }, Lighting)
	Kit.tween(f, 0.5, { Brightness = 0 }).Completed:Connect(function()
		f:Destroy()
	end)
end

RunService.RenderStepped:Connect(function()
	if not raining or not rain or not cam then
		return
	end
	local c = cam.CFrame.Position
	rain.CFrame = CFrame.new(c.X, c.Y + 38, c.Z)
	local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if r then
		splash.CFrame = CFrame.new(r.Position.X, 0.45, r.Position.Z)
	end
end)

WR.Weather.OnClientEvent:Connect(function(kind, a, b)
	if kind == "state" then
		setRaining(a == "monsoon")
	elseif kind == "wave" then
		-- a: crash position. Shake the camera when the wave breaks nearby.
		local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		if r and typeof(a) == "Vector3" then
			local d = (r.Position - a).Magnitude
			if d < 90 then
				pcall(function()
					Fx.shake(0.35 * (1 - d / 90), 0.9, 16)
				end)
				flash(0.4)
			end
		end
	end
end)

root = nil
_ = root
return WWeatherFx
