-- Effects toolkit: textured particle presets (flipbook flames, lightning, smoke, sparks), glowing discs
-- and billboards, lightning beams, shockwaves, lights, camera shake, screen flashes and layered sounds.
-- Everything is client-side and parented under a folder the caller owns, so cleanup is one :Destroy().
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Assets = require(ReplicatedStorage.Shared.Assets)

local Fx = {}
local WHITE = Color3.new(1, 1, 1)
local rng = Random.new()

function Fx.make(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end
local make = Fx.make

function Fx.tween(inst, secs, props, style, dir)
	local t = TweenService:Create(inst, TweenInfo.new(secs, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

-- ===== easing (plain functions, used by hand-driven timelines)
Fx.ease = {
	smooth = function(u)
		u = math.clamp(u, 0, 1)
		return u * u * (3 - 2 * u)
	end,
	outCubic = function(u)
		u = 1 - math.clamp(u, 0, 1)
		return 1 - u * u * u
	end,
	inCubic = function(u)
		u = math.clamp(u, 0, 1)
		return u * u * u
	end,
	outExpo = function(u)
		u = math.clamp(u, 0, 1)
		return u >= 1 and 1 or 1 - 2 ^ (-10 * u)
	end,
	outBack = function(u)
		u = math.clamp(u, 0, 1) - 1
		return 1 + u * u * (2.70158 * u + 1.70158)
	end,
	outElastic = function(u)
		u = math.clamp(u, 0, 1)
		if u == 0 or u == 1 then
			return u
		end
		return 2 ^ (-10 * u) * math.sin((u * 10 - 0.75) * (2 * math.pi) / 3) + 1
	end,
}

-- ===== anchors
function Fx.anchor(parent, cf, size)
	return make("Part", {
		Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Transparency = 1, Size = size or Vector3.one, CFrame = typeof(cf) == "Vector3" and CFrame.new(cf) or cf,
	}, parent)
end

-- ===== sequences
local function nseq(points)
	local k = table.create(#points)
	for i, p in points do
		k[i] = NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)
	end
	return NumberSequence.new(k)
end
Fx.nseq = nseq

function Fx.cseq(a, b, c)
	if c then
		return ColorSequence.new({ ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.5, b), ColorSequenceKeypoint.new(1, c) })
	end
	return ColorSequence.new(a, b or a)
end

-- ===== particle presets. Each returns a property table; Fx.emitter fills in colour and overrides.
local G4 = Enum.ParticleFlipbookLayout.Grid4x4
local PRESETS = {
	-- cel-shaded flame tongues, upright, play once over their life
	flame = {
		tex = "flame_4x4", FlipbookLayout = G4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Orientation = Enum.ParticleOrientation.FacingCameraWorldUp,
		Lifetime = NumberRange.new(0.75, 1.15), Speed = NumberRange.new(3, 6), Rate = 14,
		Size = nseq({ { 0, 3.2 }, { 0.3, 4.6 }, { 1, 5.4 } }), Transparency = nseq({ { 0, 0.15 }, { 0.7, 0.2 }, { 1, 1 } }),
		SpreadAngle = Vector2.new(8, 8), LightEmission = 0.8, Brightness = 1.25, ZOffset = -0.5,
	},
	-- thin fast licks that rise around the body
	wisp = {
		tex = "wisp_4x4", FlipbookLayout = G4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Orientation = Enum.ParticleOrientation.FacingCameraWorldUp,
		Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(6, 11), Rate = 16,
		Size = nseq({ { 0, 2.4 }, { 1, 4.2 } }), Transparency = nseq({ { 0, 0.1 }, { 0.75, 0.25 }, { 1, 1 } }),
		SpreadAngle = Vector2.new(5, 5), LightEmission = 0.9, Brightness = 1.5,
	},
	-- soft smoky glow that hugs a limb: the body aura
	haze = {
		tex = "flame_soft_4x4", FlipbookLayout = G4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Orientation = Enum.ParticleOrientation.FacingCameraWorldUp,
		Lifetime = NumberRange.new(0.45, 0.8), Speed = NumberRange.new(1.2, 2.6), Rate = 16,
		Size = nseq({ { 0, 1.5 }, { 0.4, 2.2 }, { 1, 2.6 } }), Transparency = nseq({ { 0, 0.9 }, { 0.3, 0.78 }, { 1, 1 } }),
		SpreadAngle = Vector2.new(25, 25), LightEmission = 0.75, Brightness = 0.9, LockedToPart = true, ZOffset = -1.1,
		Acceleration = Vector3.new(0, 3, 0),
	},
	glow = {
		tex = "glow_soft", Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(0, 0.4), Rate = 8,
		Size = nseq({ { 0, 2.5 }, { 0.5, 3.4 }, { 1, 2.5 } }), Transparency = nseq({ { 0, 1 }, { 0.3, 0.85 }, { 1, 1 } }),
		LightEmission = 0.8, Brightness = 0.8, LockedToPart = true, ZOffset = -1.4,
	},
	-- crackling arcs: each particle shows a random bolt, flickers through a few and dies
	lightning = {
		tex = "lightning_4x4", FlipbookLayout = G4, FlipbookMode = Enum.ParticleFlipbookMode.Random, FlipbookFramerate = NumberRange.new(22, 30),
		Lifetime = NumberRange.new(0.1, 0.22), Speed = NumberRange.new(0, 0), Rate = 10,
		Rotation = NumberRange.new(0, 360), Size = nseq({ { 0, 4.5 }, { 1, 5.5 } }), Transparency = nseq({ { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }),
		LightEmission = 1, Brightness = 5,
	},
	smoke = {
		tex = "smoke_4x4", FlipbookLayout = G4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Lifetime = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(5, 12), Rate = 0, Drag = 4,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40),
		Size = nseq({ { 0, 1.5 }, { 0.25, 3.6 }, { 1, 4.6 } }), Transparency = nseq({ { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } }),
		SpreadAngle = Vector2.new(180, 180), LightEmission = 0, LightInfluence = 0.2, Brightness = 1,
	},
	explosion = {
		tex = "explosion_4x4", FlipbookLayout = G4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Lifetime = NumberRange.new(0.55, 0.8), Speed = NumberRange.new(0, 3), Rate = 0,
		Rotation = NumberRange.new(0, 360), Size = nseq({ { 0, 6 }, { 0.2, 13 }, { 1, 16 } }),
		Transparency = nseq({ { 0, 0 }, { 0.75, 0.1 }, { 1, 1 } }), LightEmission = 0.7, Brightness = 3,
	},
	impact = {
		tex = "impact_4x4", FlipbookLayout = G4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Lifetime = NumberRange.new(0.32, 0.4), Speed = NumberRange.new(0, 0), Rate = 0,
		Rotation = NumberRange.new(0, 360), Size = nseq({ { 0, 5 }, { 1, 9 } }), Transparency = nseq({ { 0, 0 }, { 1, 0.2 } }),
		LightEmission = 1, Brightness = 6, ZOffset = 1,
	},
	-- hot streaks that fly outward and stretch along their motion
	sparks = {
		tex = "spark_streak", Orientation = Enum.ParticleOrientation.VelocityParallel,
		Lifetime = NumberRange.new(0.35, 0.8), Speed = NumberRange.new(26, 60), Rate = 0, Drag = 3.2,
		Size = nseq({ { 0, 1.6 }, { 1, 0.2 } }), Squash = nseq({ { 0, 2.2 }, { 1, 0.6 } }),
		Transparency = nseq({ { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } }), SpreadAngle = Vector2.new(180, 180),
		LightEmission = 1, Brightness = 5, Acceleration = Vector3.new(0, -18, 0),
	},
	stars = {
		tex = "star4", Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(1, 5), Rate = 12, Drag = 2,
		Rotation = NumberRange.new(-20, 20), RotSpeed = NumberRange.new(-90, 90),
		Size = nseq({ { 0, 0 }, { 0.25, 1.3 }, { 1, 0 } }), Transparency = nseq({ { 0, 0 }, { 1, 0 } }),
		SpreadAngle = Vector2.new(180, 180), LightEmission = 1, Brightness = 4,
	},
	embers = {
		tex = "glow_soft", Lifetime = NumberRange.new(1.2, 2.4), Speed = NumberRange.new(3, 8), Rate = 20, Drag = 0.6,
		Size = nseq({ { 0, 0.28 }, { 0.6, 0.22 }, { 1, 0 } }), Transparency = nseq({ { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }),
		SpreadAngle = Vector2.new(22, 22), LightEmission = 1, Brightness = 6, Acceleration = Vector3.new(0, 5, 0),
	},
	shards = {
		tex = "shard", Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(14, 34), Rate = 0, Drag = 2.4,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-420, 420),
		Size = nseq({ { 0, 0.9 }, { 0.7, 0.7 }, { 1, 0 } }), Transparency = nseq({ { 0, 0 }, { 1, 0 } }),
		SpreadAngle = Vector2.new(180, 180), LightEmission = 0.7, Brightness = 3, Acceleration = Vector3.new(0, -30, 0),
	},
	petals = {
		tex = "petal", Lifetime = NumberRange.new(2.4, 4), Speed = NumberRange.new(2, 7), Rate = 0, Drag = 1.2,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-220, 220),
		Size = nseq({ { 0, 0.55 }, { 0.9, 0.55 }, { 1, 0 } }), Transparency = nseq({ { 0, 0 }, { 0.9, 0 }, { 1, 1 } }),
		SpreadAngle = Vector2.new(60, 60), LightEmission = 0.15, LightInfluence = 0.3, Brightness = 1.6, Acceleration = Vector3.new(0, -7, 0),
	},
	ringpuff = { -- flat ring that lies on the ground and grows (dust ring, landing ripple)
		tex = "ring_shock", Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Lifetime = NumberRange.new(0.5, 0.7), Speed = NumberRange.new(0.01, 0.01), Rate = 0,
		Size = nseq({ { 0, 2 }, { 1, 16 } }), Transparency = nseq({ { 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 } }),
		LightEmission = 1, Brightness = 3, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(0, 0),
	},
}
Fx.presets = PRESETS

-- color may be a Color3 (auto hot-core gradient) or a ColorSequence
function Fx.emitter(parent, preset, color, overrides)
	local p = PRESETS[preset]
	local e = Instance.new("ParticleEmitter")
	e.LightInfluence = 0
	e.Texture = Assets.get(p.tex)
	for k, v in p do
		if k ~= "tex" then
			e[k] = v
		end
	end
	if typeof(color) == "Color3" then
		e.Color = ColorSequence.new(color)
	elseif color then
		e.Color = color
	end
	if overrides then
		for k, v in overrides do
			e[k] = v
		end
	end
	e.Parent = parent
	return e
end

-- scale a preset's size curve (handy for the same effect at different scales)
function Fx.sized(preset, k)
	local src = PRESETS[preset].Size
	local keys = {}
	for i, kp in src.Keypoints do
		keys[i] = NumberSequenceKeypoint.new(kp.Time, kp.Value * k, kp.Envelope * k)
	end
	return NumberSequence.new(keys)
end

-- one-shot burst at a point; cleans itself up
function Fx.burst(parent, pos, preset, color, count, overrides)
	local a = Fx.anchor(parent, pos)
	local o = overrides and table.clone(overrides) or {}
	o.Rate = 0
	local e = Fx.emitter(a, preset, color, o)
	e:Emit(count)
	Debris:AddItem(a, e.Lifetime.Max + 0.2)
	return a, e
end

-- ===== glowing flat disc (mandalas, shockwaves, vortex). Unlit, tintable, both faces.
export type Disc = { part: BasePart, images: { ImageLabel }, guis: { SurfaceGui } }
-- one dial for how hot unlit images render; bloom turns anything much above 1 into a white wash
local GLOW = 0.45

function Fx.disc(parent, tex, cf, diameter, color, opts)
	opts = opts or {}
	local part = Fx.anchor(parent, cf, Vector3.new(diameter, 0.05, diameter))
	local disc = { part = part, images = {}, guis = {} }
	for _, face in { Enum.NormalId.Top, Enum.NormalId.Bottom } do
		local g = make("SurfaceGui", {
			Face = face, LightInfluence = 0, Brightness = (opts.brightness or 3) * GLOW, CanvasSize = Vector2.new(512, 512),
			SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, ZOffset = opts.z or 0, ResetOnSpawn = false,
		}, part)
		local img = make("ImageLabel", {
			Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 1, Image = Assets.get(tex), ImageColor3 = color or WHITE, ImageTransparency = opts.alpha or 0,
		}, g)
		table.insert(disc.images, img)
		table.insert(disc.guis, g)
	end
	return disc
end
function Fx.discSet(disc, diameter, alpha, color, rotation)
	if diameter then
		disc.part.Size = Vector3.new(diameter, 0.05, diameter)
	end
	for _, img in disc.images do
		if alpha then
			img.ImageTransparency = alpha
		end
		if color then
			img.ImageColor3 = color
		end
		if rotation then
			img.Rotation = rotation
		end
	end
end

-- expanding ring that fades: the standard shockwave. cf's Y axis is the ring's normal.
function Fx.shockwave(parent, cf, color, fromD, toD, secs, tex, brightness)
	local disc = Fx.disc(parent, tex or "ring_shock", cf, fromD, color, { brightness = brightness or 4 })
	Fx.tween(disc.part, secs, { Size = Vector3.new(toD, 0.05, toD) }, Enum.EasingStyle.Quint)
	for _, img in disc.images do
		Fx.tween(img, secs, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	Debris:AddItem(disc.part, secs + 0.1)
	return disc
end

-- ===== camera-facing image (glows, god rays, halo rings)
function Fx.sprite(parent, tex, studs, color, opts)
	opts = opts or {}
	local bb = make("BillboardGui", {
		Size = UDim2.fromScale(studs, studs), LightInfluence = 0, Brightness = (opts.brightness or 3) * GLOW, MaxDistance = 600,
		AlwaysOnTop = opts.onTop or false, ResetOnSpawn = false, StudsOffsetWorldSpace = opts.offset or Vector3.zero,
	}, parent)
	local img = make("ImageLabel", {
		Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1, Image = Assets.get(tex), ImageColor3 = color or WHITE, ImageTransparency = opts.alpha or 0,
		Rotation = opts.rotation or 0,
	}, bb)
	return bb, img
end

-- ===== lightning between two points: a textured beam that flickers through shapes and dies
local BOLTS = { "bolt_a", "bolt_b", "bolt_c" }
function Fx.bolt(parent, p0, p1, color, width, life)
	local a = Fx.anchor(parent, p0, Vector3.one * 0.2)
	local b = Fx.anchor(parent, p1, Vector3.one * 0.2)
	local a0 = make("Attachment", {}, a)
	local a1 = make("Attachment", {}, b)
	local dist = (p1 - p0).Magnitude
	local function beam(w, col, alpha)
		return make("Beam", {
			Attachment0 = a0, Attachment1 = a1, Texture = Assets.get(BOLTS[rng:NextInteger(1, 3)]),
			TextureMode = Enum.TextureMode.Stretch, TextureLength = 1, TextureSpeed = 0,
			Color = ColorSequence.new(col), Width0 = w, Width1 = w * 0.8, Segments = 10, FaceCamera = true,
			CurveSize0 = rng:NextNumber(-0.18, 0.18) * dist, CurveSize1 = rng:NextNumber(-0.18, 0.18) * dist,
			LightEmission = 1, LightInfluence = 0, Brightness = 6, Transparency = NumberSequence.new(alpha),
		}, a)
	end
	local glow = beam(width * 2.2, color, 0.35)
	local core = beam(width, WHITE:Lerp(color, 0.25), 0)
	life = life or 0.16
	task.spawn(function()
		local flips = math.max(2, math.floor(life / 0.045))
		for i = 1, flips do
			task.wait(life / flips)
			if not core.Parent then
				return
			end
			local tex = Assets.get(BOLTS[rng:NextInteger(1, 3)])
			core.Texture, glow.Texture = tex, tex
			local flipSign = (i % 2 == 0) and 1 or -1
			core.Width0, core.Width1 = width * flipSign, width * 0.8 * flipSign
			local fade = i / flips
			core.Transparency = NumberSequence.new(fade * 0.6)
			glow.Transparency = NumberSequence.new(0.35 + fade * 0.6)
		end
		a:Destroy()
		b:Destroy()
	end)
	return a, b
end

-- ===== light pulse
function Fx.light(parent, color, brightness, range, secs)
	local l = make("PointLight", { Color = color, Brightness = brightness, Range = range, Shadows = false }, parent)
	if secs then
		Fx.tween(l, secs, { Brightness = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(l, secs + 0.05)
	end
	return l
end

-- ===== camera shake: layered noise with decay. Callers multiply their camera CFrame by Fx.shakeCFrame(dt).
local shakes = {}
function Fx.shake(amount, secs, freq)
	table.insert(shakes, { amp = amount, t = 0, dur = secs or 0.4, freq = freq or 22, seed = rng:NextNumber(0, 100) })
end
function Fx.shakeCFrame(dt)
	local x, y, r = 0, 0, 0
	for i = #shakes, 1, -1 do
		local s = shakes[i]
		s.t += dt
		if s.t >= s.dur then
			table.remove(shakes, i)
		else
			local k = (1 - s.t / s.dur) ^ 2 * s.amp
			local n = s.t * s.freq
			x += math.noise(n, s.seed) * k
			y += math.noise(s.seed, n) * k
			r += math.noise(n, n * 0.5, s.seed) * k
		end
	end
	if x == 0 and y == 0 then
		return CFrame.identity
	end
	return CFrame.new(x * 0.6, y * 0.6, 0) * CFrame.Angles(math.rad(y * 1.6), math.rad(x * 1.6), math.rad(r * 2.4))
end

-- ===== screen-space helpers (need a ScreenGui to draw in)
function Fx.flash(gui, color, alpha, secs, z)
	local f = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color or WHITE, BackgroundTransparency = 1 - (alpha or 1), BorderSizePixel = 0, ZIndex = z or 50 }, gui)
	Fx.tween(f, secs or 0.4, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	Debris:AddItem(f, (secs or 0.4) + 0.05)
	return f
end

-- post-processing bundle owned by one effect: grade(), then destroy()
function Fx.grading()
	local g = {
		cc = make("ColorCorrectionEffect", { Name = "FxCC" }, Lighting),
		bloom = make("BloomEffect", { Name = "FxBloom", Intensity = 0, Size = 30, Threshold = 1.2 }, Lighting),
		dof = make("DepthOfFieldEffect", { Name = "FxDof", FarIntensity = 0, NearIntensity = 0, FocusDistance = 16, InFocusRadius = 10 }, Lighting),
	}
	function g.destroy(secs)
		secs = secs or 0.5
		Fx.tween(g.cc, secs, { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = WHITE })
		Fx.tween(g.bloom, secs, { Intensity = 0, Threshold = 2 })
		Fx.tween(g.dof, secs, { FarIntensity = 0, NearIntensity = 0 })
		Debris:AddItem(g.cc, secs + 0.1)
		Debris:AddItem(g.bloom, secs + 0.1)
		Debris:AddItem(g.dof, secs + 0.1)
	end
	return g
end

-- ===== sound. Layered built-in sounds until custom audio is uploaded.
Fx.volume = 1
local SOUNDS = {
	tick = "rbxasset://sounds/clickfast.wav",
	ping = "rbxasset://sounds/electronicpingshort.wav",
	whoosh = "rbxasset://sounds/swoosh.wav",
	rise = "rbxasset://sounds/Rocket whoosh 01.wav",
	thump = "rbxasset://sounds/bass.wav",
	boom = "rbxasset://sounds/impact_explosion_03.mp3",
	thunder = "rbxasset://sounds/HalloweenThunder.wav",
	zap = "rbxasset://sounds/HalloweenLightning.wav",
	win = "rbxasset://sounds/victory.wav",
	snap = "rbxasset://sounds/snap.mp3",
	slash = "rbxasset://sounds/swordslash.wav",
	pop = "rbxasset://sounds/button.wav",
	page = "rbxasset://sounds/switch.wav",
	hit = "rbxasset://sounds/hit.wav",
}
Fx.sounds = SOUNDS
function Fx.sound(name, volume, pitch, parent)
	if Fx.volume <= 0 then
		return nil
	end
	local s = make("Sound", { SoundId = SOUNDS[name] or name, Volume = (volume or 0.8) * Fx.volume, PlaybackSpeed = pitch or 1 }, parent or workspace)
	s:Play()
	Debris:AddItem(s, 8)
	return s
end

Fx.rng = rng
Fx.RunService = RunService
return Fx
