-- Body aura. A soft glowing haze that hugs every limb, a plume of stylised flame behind the body,
-- rising wisps and embers, rim light and (at higher tiers) crackling lightning and stars.
-- Used by the spin show on dealers and reusable on any character.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Fx = require(script.Parent.Fx)
local Tiers = require(ReplicatedStorage.Shared.Tiers)

local Aura = {}
Aura.__index = Aura
local WHITE = Color3.new(1, 1, 1)

local LIMBS = {
	"UpperTorso", "LowerTorso", "Head", "RightUpperArm", "RightLowerArm", "LeftUpperArm", "LeftLowerArm",
	"RightUpperLeg", "RightLowerLeg", "LeftUpperLeg", "LeftLowerLeg", "RightHand", "LeftHand",
	-- R6 names so the aura also works on classic rigs
	"Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg",
}

local function volume(e)
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
end

-- model: a character. tier 1..5 picks the palette; level 0..1.5 scales how intense it is.
function Aura.attach(model, tier, level)
	local self = setmetatable({ model = model, haze = {}, glow = {}, all = {}, base = {}, level = 0, tier = Tiers.clamp(tier) }, Aura)
	local torso = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso") or model:FindFirstChild("HumanoidRootPart")
	local lower = model:FindFirstChild("LowerTorso") or torso
	self.torso = torso
	if not torso then
		return self
	end
	local function add(e, list)
		table.insert(self.all, e)
		self.base[e] = e.Rate
		if list then
			table.insert(list, e)
		end
		return e
	end
	for _, name in LIMBS do
		local part = model:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			local big = name == "UpperTorso" or name == "Torso" or name == "LowerTorso" or name == "Head"
			local e = add(Fx.emitter(part, "haze", nil, { Rate = big and 9 or 5, Size = Fx.sized("haze", big and 1.25 or 0.85) }), self.haze)
			volume(e)
			if big then
				add(Fx.emitter(part, "glow", nil, { Rate = 3 }), self.glow)
			end
		end
	end
	-- flame plume: rises from the hips, drawn behind the body
	self.flame = add(Fx.emitter(lower, "flame", nil, {
		Speed = NumberRange.new(0.6, 1.4), Acceleration = Vector3.new(0, 16, 0), EmissionDirection = Enum.NormalId.Top,
		Rate = 11, ZOffset = -2.2, SpreadAngle = Vector2.new(35, 35),
	}))
	self.flame2 = add(Fx.emitter(lower, "flame", nil, {
		Speed = NumberRange.new(0.6, 1.4), Acceleration = Vector3.new(0, 11, 0), EmissionDirection = Enum.NormalId.Top,
		Rate = 6, ZOffset = -2.6, SpreadAngle = Vector2.new(60, 60), Size = Fx.sized("flame", 1.45), Lifetime = NumberRange.new(0.9, 1.3),
		Transparency = Fx.nseq({ { 0, 0.45 }, { 0.7, 0.5 }, { 1, 1 } }),
	}))
	self.wisp = add(Fx.emitter(lower, "wisp", nil, {
		Speed = NumberRange.new(1, 2), Acceleration = Vector3.new(0, 22, 0), EmissionDirection = Enum.NormalId.Top,
		Rate = 9, SpreadAngle = Vector2.new(70, 70), ZOffset = 0.4,
	}))
	self.embers = add(Fx.emitter(torso, "embers", nil, { Rate = 22, SpreadAngle = Vector2.new(180, 180), Speed = NumberRange.new(2, 6) }))
	volume(self.embers)
	self.stars = add(Fx.emitter(torso, "stars", nil, { Rate = 0, Speed = NumberRange.new(3, 9) }))
	self.lightning = add(Fx.emitter(torso, "lightning", nil, { Rate = 0, Size = Fx.sized("lightning", 1.1), LockedToPart = true }))
	volume(self.lightning)
	self.light = Fx.make("PointLight", { Brightness = 0, Range = 26, Shadows = false }, torso)
	self.highlight = Fx.make("Highlight", {
		Adornee = model, FillTransparency = 1, OutlineTransparency = 1, DepthMode = Enum.HighlightDepthMode.Occluded,
	}, model)
	self:setTier(self.tier, true)
	self:setLevel(level or 1)
	return self
end

function Aura:setTier(tier, instant)
	tier = Tiers.clamp(tier)
	self.tier = tier
	local main, hot, accent, dark = Tiers.main[tier], Tiers.hot[tier], Tiers.accent[tier], Tiers.dark[tier]
	for _, e in self.haze do
		e.Color = Fx.cseq(hot, main, accent)
	end
	for _, e in self.glow do
		e.Color = ColorSequence.new(main)
	end
	if self.flame then
		self.flame.Color = Fx.cseq(hot:Lerp(main, 0.35), main, accent)
		self.flame2.Color = Fx.cseq(main, accent:Lerp(dark, 0.4))
		self.wisp.Color = Fx.cseq(WHITE, hot, main)
		self.embers.Color = Fx.cseq(WHITE, main)
		self.stars.Color = ColorSequence.new(hot)
		self.lightning.Color = ColorSequence.new(WHITE:Lerp(main, 0.3))
		self.stars.Rate = tier >= 2 and 6 * (tier - 1) or 0
		self.lightning.Rate = tier >= 3 and (tier - 2) * 5 or 0
		self.base[self.stars] = self.stars.Rate
		self.base[self.lightning] = self.lightning.Rate
		self.light.Color = main
		local secs = instant and 0 or 0.25
		Fx.tween(self.highlight, secs, { FillColor = main, OutlineColor = hot })
	end
	self:setLevel(self.level)
end

-- 0 = off, 1 = normal, up to ~1.6 for the peak of a spin
function Aura:setLevel(level)
	self.level = level
	for e, base in self.base do
		e.Rate = base * level
	end
	if self.light then
		self.light.Brightness = 1.1 * level
		self.highlight.FillTransparency = 1 - math.clamp(0.1 * level, 0, 0.2)
		self.highlight.OutlineTransparency = 1 - math.clamp(0.9 * level, 0, 1)
	end
end

-- a visible surge: extra particles thrown at once
function Aura:pulse(amount)
	amount = amount or 1
	for _, e in self.haze do
		e:Emit(math.floor(5 * amount))
	end
	if self.flame then
		self.flame:Emit(math.floor(6 * amount))
		self.wisp:Emit(math.floor(8 * amount))
		self.embers:Emit(math.floor(30 * amount))
		self.stars:Emit(math.floor(10 * amount))
		if self.tier >= 3 then
			self.lightning:Emit(math.floor(3 * amount))
		end
	end
end

function Aura:setTimeScale(k)
	for _, e in self.all do
		e.TimeScale = k
	end
end

function Aura:destroy(fade)
	fade = fade or 0.6
	for _, e in self.all do
		e.Enabled = false
	end
	if self.light then
		Fx.tween(self.light, fade, { Brightness = 0 })
		Fx.tween(self.highlight, fade, { FillTransparency = 1, OutlineTransparency = 1 })
	end
	local all, light, hl = self.all, self.light, self.highlight
	task.delay(fade + 1.4, function()
		for _, e in all do
			e:Destroy()
		end
		if light then
			light:Destroy()
			hl:Destroy()
		end
	end)
end

return Aura
