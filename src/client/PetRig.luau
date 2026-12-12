-- Pet models, built from plain parts on the client (no uploads). Designs get wilder with rarity: horns, wings, crowns,
-- fire / rainbow / honey / galaxy / diamond effects. Also makes every player's equipped pets follow them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PetDefs = require(ReplicatedStorage.Shared.PetDefs)
local Assets = require(ReplicatedStorage.Shared.Assets)
local Quality = require(script.Parent.Quality)

local PetRig = {}
local FOLLOW_SCALE = 0.55
local C = Color3.fromRGB
local lp = Players.LocalPlayer
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local dynamic = setmetatable({}, { __mode = "k" }) -- [model] = { kind, parts = {...}, base = {...} }

local function glowTex()
	local g = Assets.get("glow_soft")
	return g ~= "" and g or SPARK
end

-- ===== part helper
local function part(model, size, off, color, opts)
	opts = opts or {}
	local p = Instance.new("Part")
	p.Size = size
	p.Color = color
	p.Material = opts.mat or Enum.Material.SmoothPlastic
	p.Shape = opts.shape or Enum.PartType.Block
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.Transparency = opts.trans or 0
	if opts.refl then
		p.Reflectance = opts.refl
	end
	p.CFrame = CFrame.new(off) * (opts.rot or CFrame.new())
	p.Name = opts.name or "P"
	p.Parent = model
	return p
end
local function ball(model, d, off, color, opts)
	opts = opts or {}
	opts.shape = Enum.PartType.Ball
	return part(model, Vector3.new(d, d, d), off, color, opts)
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Texture = props.tex or SPARK
	e.Rate = (props.rate or 10) * (Quality.tier == 1 and 0.3 or Quality.tier == 2 and 0.65 or 1)
	e.Lifetime = NumberRange.new(props.life or 0.8, (props.life or 0.8) * 1.4)
	e.Speed = NumberRange.new(props.speed or 1, (props.speed or 1) * 1.6)
	e.SpreadAngle = Vector2.new(props.spread or 180, props.spread or 180)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, props.size or 0.5), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Color = props.color or ColorSequence.new(C(255, 255, 255))
	e.LightEmission = props.emit or 0.8
	e.Acceleration = props.accel or Vector3.new(0, 0, 0)
	e.RotSpeed = NumberRange.new(-60, 60)
	e.Rotation = NumberRange.new(0, 360)
	e.LockedToPart = props.locked or false
	e.Parent = parent
	return e
end

local function rainbowSeq()
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, C(255, 70, 70)), ColorSequenceKeypoint.new(0.2, C(255, 200, 40)), ColorSequenceKeypoint.new(0.4, C(80, 230, 90)),
		ColorSequenceKeypoint.new(0.6, C(60, 200, 255)), ColorSequenceKeypoint.new(0.8, C(160, 90, 255)), ColorSequenceKeypoint.new(1, C(255, 80, 200)),
	})
end

-- ===== species: chibi style (big round head, big shiny eyes, ellipsoid body, stubby legs). Everything faces -Z.
-- Parts per pet stay around 40-60 so 20 followers on screen are fine. Quality tier 1 skips the tiny details.
local WHITE, DARK, PINK = C(255, 255, 255), C(26, 20, 32), C(255, 150, 170)
local curMat, curRefl = Enum.Material.SmoothPlastic, 0
local PLASTIC = Enum.Material.SmoothPlastic
local lite = false

local function shade(c, k)
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end
local function hash(s)
	local h = 0
	for i = 1, #s do
		h = (h * 31 + string.byte(s, i)) % 9973
	end
	return h
end
-- ellipsoid (a Ball with unequal size)
local function blob(m, size, off, color, opts)
	opts = opts or {}
	opts.shape = Enum.PartType.Ball
	if not opts.mat and curMat ~= PLASTIC then
		opts.mat = curMat
	end
	local p = part(m, size, off, color, opts)
	if curRefl > 0 and not opts.noRefl then
		p.Reflectance = curRefl
	end
	return p
end
-- sphere-ish eye with iris and two shines
local function eye(m, x, y, z, s)
	local sgn = x < 0 and -1 or 1
	ball(m, s, Vector3.new(x, y, z), WHITE, { name = "Eye" })
	ball(m, s * 0.78, Vector3.new(x * 0.97, y - s * 0.02, z - s * 0.2), DARK, { name = "Pupil" })
	ball(m, s * 0.3, Vector3.new(x * 0.97 + sgn * s * 0.12, y + s * 0.2, z - s * 0.42), WHITE, { name = "Shine" })
	if not lite then
		ball(m, s * 0.14, Vector3.new(x * 0.97 - sgn * s * 0.15, y - s * 0.2, z - s * 0.42), WHITE, { name = "Shine" })
	end
end
-- a curved chain of balls (tails, horns)
local function chain(m, pts, sizes, color, tip)
	for i, p in pts do
		local s = sizes[math.min(i, #sizes)]
		blob(m, Vector3.new(s, s, s), p, (i == #pts and tip) or color, { name = "Tail" })
	end
end

local CFG = {
	dog = { L = 1.9, W = 1.3, H = 1.2, legH = 0.65, hs = 1.55, ear = "floppy", snout = 0.55, tail = "wag", tongue = true },
	cat = { L = 1.6, W = 1.1, H = 1.0, legH = 0.6, hs = 1.55, ear = "point", snout = 0.3, tail = "long", whiskers = true },
	cow = { L = 2.4, W = 1.7, H = 1.5, legH = 0.7, hs = 1.7, ear = "side", snout = 0.7, tail = "tuft", horns = "cow", muzzle = C(255, 190, 200), spots = true },
	monkey = { L = 1.5, W = 1.1, H = 1.1, legH = 0.6, hs = 1.55, ear = "round", snout = 0.45, tail = "curl", facePatch = true },
	goat = { L = 1.9, W = 1.2, H = 1.15, legH = 0.8, hs = 1.4, ear = "side", snout = 0.5, tail = "short", horns = "goat", beard = true },
	rat = { L = 1.3, W = 0.95, H = 0.85, legH = 0.4, hs = 1.4, ear = "round", snout = 0.4, tail = "thin", teeth = true, bigEars = true },
	tiger = { L = 2.2, W = 1.4, H = 1.3, legH = 0.7, hs = 1.6, ear = "round", snout = 0.5, tail = "stripe", stripes = true, muzzle = C(250, 245, 235) },
	dragon = { L = 2.4, W = 1.4, H = 1.3, legH = 0.7, hs = 1.55, ear = "none", snout = 0.55, tail = "dragon", horns = "dragon", spikes = true, belly = true },
}

local function quad(m, d, sp)
	local cfg = CFG[sp] or CFG.dog
	local body, accent = d.c1, d.c2
	local L, W, H, legH, hs = cfg.L, cfg.W, cfg.H, cfg.legH, cfg.hs
	local y = legH + H * 0.45
	local pat = hash(d.id) % 4 -- 0 plain, 1 socks, 2 blaze, 3 back spots
	local muzzleC = cfg.muzzle or accent
	-- body and belly
	blob(m, Vector3.new(W, H, L), Vector3.new(0, y, 0), body, { name = "Body" })
	blob(m, Vector3.new(W * 0.9, H * 0.62, L * 0.7), Vector3.new(0, y - H * 0.22, -L * 0.04), cfg.belly and accent or muzzleC, { name = "Belly" })
	-- legs and paws
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local lx, lz = sx * W * 0.3, sz * L * 0.28
			blob(m, Vector3.new(0.5, legH + 0.3, 0.5), Vector3.new(lx, legH * 0.55, lz), body, { name = "Leg" })
			blob(m, Vector3.new(0.58, 0.3, 0.7), Vector3.new(lx, 0.15, lz - 0.06), (pat == 1 or sp == "cow" or sp == "tiger") and accent or shade(body, 0.85), { name = "Paw" })
		end
	end
	-- head
	local hy = y + H * 0.5
	local hz = -L * 0.42 - hs * 0.08
	blob(m, Vector3.new(hs * 1.15, hs, hs * 1.05), Vector3.new(0, hy, hz), body, { name = "Head" })
	-- cheeks and muzzle
	local sn = cfg.snout
	blob(m, Vector3.new(hs * 0.52, hs * 0.38, hs * 0.2 + sn * 0.45), Vector3.new(0, hy - hs * 0.2, hz - hs * 0.4), muzzleC, { name = "Muzzle" })
	blob(m, Vector3.new(0.24, 0.17, 0.2), Vector3.new(0, hy - hs * 0.08, hz - hs * (0.42 + sn * 0.45)), DARK, { name = "Nose", mat = PLASTIC, noRefl = true })
	if sp == "cow" then
		for sx = -1, 1, 2 do
			ball(m, 0.07, Vector3.new(sx * 0.12, hy - hs * 0.2, hz - hs * 0.8), shade(muzzleC, 0.6), { name = "Detail" })
		end
	end
	for sx = -1, 1, 2 do
		part(m, Vector3.new(0.17, 0.05, 0.05), Vector3.new(sx * 0.1, hy - hs * 0.3, hz - hs * (0.4 + sn * 0.5)), DARK, { rot = CFrame.Angles(0, 0, sx * 0.5), name = "Detail" })
		eye(m, sx * hs * 0.27, hy + hs * 0.05, hz - hs * 0.36, hs * 0.34)
		if not lite then
			blob(m, Vector3.new(0.26, 0.14, 0.1), Vector3.new(sx * hs * 0.4, hy - hs * 0.14, hz - hs * 0.36), PINK, { name = "Detail", trans = 0.35, mat = PLASTIC, noRefl = true })
		end
	end
	if cfg.tongue then
		blob(m, Vector3.new(0.2, 0.06, 0.26), Vector3.new(0, hy - hs * 0.34, hz - hs * 0.66), PINK, { name = "Detail", mat = PLASTIC, noRefl = true })
	end
	if cfg.teeth then
		part(m, Vector3.new(0.12, 0.16, 0.05), Vector3.new(0, hy - hs * 0.34, hz - hs * 0.62), WHITE, { name = "Detail" })
	end
	if cfg.beard then
		blob(m, Vector3.new(0.24, 0.5, 0.24), Vector3.new(0, hy - hs * 0.5, hz - hs * 0.3), C(245, 245, 240), { name = "Detail" })
	end
	if cfg.facePatch then
		blob(m, Vector3.new(hs * 0.8, hs * 0.55, 0.2), Vector3.new(0, hy - hs * 0.08, hz - hs * 0.44), accent, { name = "Detail" })
		for sx = -1, 1, 2 do
			ball(m, 0.05, Vector3.new(sx * 0.07, hy - hs * 0.12, hz - hs * 0.5), DARK, { name = "Detail" })
		end
	end
	if cfg.whiskers and not lite then
		for sx = -1, 1, 2 do
			for k = -1, 1 do
				part(m, Vector3.new(0.7, 0.03, 0.03), Vector3.new(sx * (hs * 0.45 + 0.3), hy - hs * 0.15 + k * 0.08, hz - hs * 0.28), WHITE, { rot = CFrame.Angles(0, 0, sx * k * 0.18), name = "Detail" })
			end
		end
	end
	if pat == 2 or cfg.stripes then
		blob(m, Vector3.new(hs * 0.2, hs * 0.5, 0.14), Vector3.new(0, hy + hs * 0.32, hz - hs * 0.4), cfg.stripes and DARK or accent, { name = "Detail", rot = CFrame.Angles(-0.5, 0, 0) })
		if cfg.stripes then
			for sx = -1, 1, 2 do
				blob(m, Vector3.new(hs * 0.28, 0.1, 0.12), Vector3.new(sx * hs * 0.5, hy + hs * 0.05, hz - hs * 0.2), DARK, { name = "Detail", rot = CFrame.Angles(0, sx * 0.6, sx * 0.2) })
			end
		end
	end
	-- ears
	local earC = (cfg.ear == "floppy" and accent) or body
	for sx = -1, 1, 2 do
		if cfg.ear == "floppy" then
			blob(m, Vector3.new(0.5, 0.95, 0.5), Vector3.new(sx * hs * 0.55, hy + hs * 0.02, hz + 0.05), earC, { rot = CFrame.Angles(0, 0, sx * 0.35), name = "Ear" })
		elseif cfg.ear == "point" then
			blob(m, Vector3.new(0.5, 0.8, 0.22), Vector3.new(sx * hs * 0.38, hy + hs * 0.55, hz + 0.05), body, { rot = CFrame.Angles(0, 0, sx * -0.3), name = "Ear" })
			if not lite then
				blob(m, Vector3.new(0.28, 0.5, 0.1), Vector3.new(sx * hs * 0.38, hy + hs * 0.52, hz - 0.06), PINK, { rot = CFrame.Angles(0, 0, sx * -0.3), name = "Detail", mat = PLASTIC, noRefl = true })
			end
		elseif cfg.ear == "round" then
			local es = cfg.bigEars and hs * 0.62 or hs * 0.4
			blob(m, Vector3.new(es, es, es * 0.5), Vector3.new(sx * hs * 0.47, hy + hs * 0.46, hz + 0.1), body, { name = "Ear" })
			if not lite then
				blob(m, Vector3.new(es * 0.65, es * 0.65, es * 0.3), Vector3.new(sx * hs * 0.47, hy + hs * 0.46, hz - 0.02), (sp == "rat" or sp == "monkey") and PINK or accent, { name = "Detail", mat = PLASTIC, noRefl = true })
			end
		elseif cfg.ear == "side" then
			blob(m, Vector3.new(0.75, 0.3, 0.45), Vector3.new(sx * hs * 0.66, hy + hs * 0.22, hz + 0.1), earC, { rot = CFrame.Angles(0, 0, sx * -0.35), name = "Ear" })
		end
	end
	-- horns
	if cfg.horns or d.horns then
		local kind = cfg.horns or "cow"
		local hc = (d.fx == "fire" and C(255, 220, 60)) or C(250, 240, 210)
		for sx = -1, 1, 2 do
			local bx = sx * hs * 0.34
			local by = hy + hs * 0.5
			if kind == "dragon" then
				chain(m, { Vector3.new(bx, by, hz + 0.1), Vector3.new(bx * 1.1, by + 0.3, hz + 0.3), Vector3.new(bx * 1.2, by + 0.55, hz + 0.6) }, { 0.3, 0.24, 0.16 }, hc, shade(hc, 0.8))
			elseif kind == "goat" then
				chain(m, { Vector3.new(bx, by, hz + 0.1), Vector3.new(bx * 1.1, by + 0.3, hz + 0.25), Vector3.new(bx * 1.3, by + 0.45, hz + 0.55) }, { 0.26, 0.22, 0.16 }, hc, hc)
			else
				chain(m, { Vector3.new(bx * 1.4, by - 0.05, hz), Vector3.new(bx * 1.9, by + 0.12, hz), Vector3.new(bx * 2.1, by + 0.4, hz) }, { 0.28, 0.22, 0.16 }, hc, hc)
			end
		end
	end
	-- patterns on the body
	if sp == "cow" or (pat == 3 and not cfg.stripes) or d.spots then
		for _, s in { { -0.35, 0.3, -0.45 }, { 0.4, 0.34, 0.5 }, { -0.45, 0.0, 0.45 }, { 0.5, -0.05, -0.35 } } do
			blob(m, Vector3.new(0.6, 0.5, 0.7), Vector3.new(s[1] * W * 0.6, y + s[2] * H * 0.55, s[3] * L * 0.5), accent, { name = "Spot", noRefl = true })
		end
	end
	if cfg.stripes then
		for i = -1, 1 do
			for sx = -1, 1, 2 do
				blob(m, Vector3.new(0.12, H * 0.5, 0.3), Vector3.new(sx * W * 0.46, y + H * 0.05, i * L * 0.28), DARK, { name = "Stripe", rot = CFrame.Angles(0, 0, sx * -0.2) })
			end
			blob(m, Vector3.new(W * 0.5, 0.1, 0.3), Vector3.new(0, y + H * 0.48, i * L * 0.28), DARK, { name = "Stripe" })
		end
	end
	-- tails
	local tz = L * 0.5
	if cfg.tail == "wag" then
		chain(m, { Vector3.new(0, y + 0.15, tz), Vector3.new(0, y + 0.4, tz + 0.2), Vector3.new(0, y + 0.7, tz + 0.25) }, { 0.3, 0.28, 0.24 }, body, accent)
	elseif cfg.tail == "long" then
		local pts = {}
		for i = 1, 6 do
			table.insert(pts, Vector3.new(0, y + 0.1 + i * 0.16 + math.sin(i * 0.7) * 0.1, tz + 0.1 + math.sin(i * 0.5) * 0.25))
		end
		chain(m, pts, { 0.26, 0.24, 0.22, 0.2, 0.2, 0.2 }, body, accent)
	elseif cfg.tail == "tuft" then
		chain(m, { Vector3.new(0, y + 0.2, tz + 0.05), Vector3.new(0, y - 0.1, tz + 0.2), Vector3.new(0, y - 0.45, tz + 0.25), Vector3.new(0, y - 0.75, tz + 0.25) }, { 0.16, 0.14, 0.14, 0.36 }, body, DARK)
	elseif cfg.tail == "curl" then
		local pts = {}
		for i = 1, 7 do
			local a = i * 0.55
			table.insert(pts, Vector3.new(0, y + 0.1 + math.sin(a) * 0.55, tz + 0.1 + (1 - math.cos(a)) * 0.45))
		end
		chain(m, pts, { 0.26, 0.24, 0.22, 0.2, 0.2, 0.2, 0.22 }, body, accent)
	elseif cfg.tail == "thin" then
		local pts = {}
		for i = 1, 7 do
			table.insert(pts, Vector3.new(math.sin(i * 0.9) * 0.15, 0.3 + i * 0.03, tz + i * 0.2))
		end
		chain(m, pts, { 0.14, 0.12, 0.12, 0.1, 0.1, 0.09, 0.08 }, PINK, PINK)
	elseif cfg.tail == "stripe" then
		local pts = {}
		for i = 1, 6 do
			table.insert(pts, Vector3.new(0, y + 0.1 + i * 0.14, tz + 0.1 + math.sin(i * 0.6) * 0.3))
		end
		chain(m, pts, { 0.28, 0.26, 0.26, 0.24, 0.24, 0.24 }, body, DARK)
	elseif cfg.tail == "dragon" then
		local pts = {}
		for i = 1, 6 do
			table.insert(pts, Vector3.new(0, y - 0.1 - i * 0.02, tz + i * 0.5 - 0.2))
		end
		chain(m, pts, { 0.8, 0.7, 0.58, 0.46, 0.34, 0.5 }, body, accent)
	else
		blob(m, Vector3.new(0.3, 0.3, 0.3), Vector3.new(0, y + 0.2, tz + 0.05), body, { name = "Tail" })
	end
	if cfg.spikes then
		for i = 0, 4 do
			blob(m, Vector3.new(0.2, 0.45, 0.3), Vector3.new(0, y + H * 0.5 + 0.05, -L * 0.3 + i * 0.5), accent, { name = "Spike", rot = CFrame.Angles(0.3, 0, 0) })
		end
	end
	if d.wings or sp == "dragon" then
		for sgn = -1, 1, 2 do
			local w = blob(m, Vector3.new(1.9, 0.1, 1.2), Vector3.new(sgn * (W / 2 + 0.85), y + H * 0.55, 0.1), accent, { name = "Wing", mat = Enum.Material.Neon, trans = 0.15, rot = CFrame.Angles(0, 0, sgn * -0.5), noRefl = true })
			w:SetAttribute("Side", sgn)
			if not lite then
				blob(m, Vector3.new(0.9, 0.12, 0.5), Vector3.new(sgn * (W / 2 + 0.35), y + H * 0.5, 0.05), body, { name = "Detail", rot = CFrame.Angles(0, 0, sgn * -0.5) })
			end
		end
	end
	-- rarity skins: scarf, gem, saddle, halo, back orbs. They stack as the rarity goes up.
	local r = PetDefs.RarityIndex[d.rarity] or 1
	local rc = PetDefs.Rarities[r].color
	if r >= 2 then
		part(m, Vector3.new(0.3, hs * 0.82, hs * 0.82), Vector3.new(0, hy - hs * 0.5, hz + hs * 0.3), rc, { shape = Enum.PartType.Cylinder, rot = CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, 0, 0.15), name = "Scarf", mat = PLASTIC })
		ball(m, 0.3, Vector3.new(0.3, hy - hs * 0.62, hz - hs * 0.28), shade(rc, 0.85), { name = "Scarf", mat = PLASTIC })
	end
	if r >= 3 then
		ball(m, 0.24, Vector3.new(0, hy + hs * 0.3, hz - hs * 0.46), rc, { name = "Gem", mat = Enum.Material.Neon })
	end
	if r >= 4 then
		blob(m, Vector3.new(W * 0.95, 0.16, L * 0.45), Vector3.new(0, y + H * 0.42, 0), rc, { name = "Saddle", mat = PLASTIC, noRefl = true })
		ball(m, 0.2, Vector3.new(0, y + H * 0.52, 0), WHITE, { name = "Gem", mat = Enum.Material.Neon })
	end
	if r >= 5 then
		part(m, Vector3.new(0.08, hs * 0.85, hs * 0.85), Vector3.new(0, hy + hs * 0.78, hz), C(255, 220, 90), { shape = Enum.PartType.Cylinder, rot = CFrame.Angles(0, 0, math.rad(90)), mat = Enum.Material.Neon, name = "Halo" })
	end
	if r >= 6 and not lite then
		for i = 1, 3 do
			blob(m, Vector3.new(0.22, 0.4, 0.22), Vector3.new(0, y + H * 0.58 + 0.1, -L * 0.2 + i * 0.4), rc, { name = "Gem", mat = Enum.Material.Neon, rot = CFrame.Angles(0.3, 0, 0) })
		end
	end
	if r >= 7 and not lite then
		for sx = -1, 1, 2 do
			ball(m, 0.3, Vector3.new(sx * 1.4, y + H * 0.9, -0.3), rc, { name = "Star", mat = Enum.Material.Neon })
		end
	end
	return { top = hy + hs * 0.55, headZ = hz, headY = hy }
end

local function bird(m, d, sp)
	local peacock = sp == "peacock"
	local y = 1.35
	local body, accent = d.c1, d.c2
	blob(m, Vector3.new(1.5, 1.45, 1.6), Vector3.new(0, y, 0.1), body, { name = "Body" })
	blob(m, Vector3.new(1.1, 1.0, 0.9), Vector3.new(0, y - 0.2, -0.45), accent, { name = "Belly" })
	blob(m, Vector3.new(1.35, 1.2, 1.25), Vector3.new(0, y + 0.85, -0.45), body, { name = "Head" })
	-- beak (two halves) and eyes
	blob(m, Vector3.new(0.3, 0.16, 0.48), Vector3.new(0, y + 0.8, -1.12), C(255, 190, 40), { name = "Beak", mat = PLASTIC, noRefl = true })
	blob(m, Vector3.new(0.26, 0.12, 0.38), Vector3.new(0, y + 0.66, -1.08), C(240, 150, 30), { name = "Beak", mat = PLASTIC, noRefl = true })
	for sx = -1, 1, 2 do
		eye(m, sx * 0.36, y + 0.95, -0.95, 0.4)
		if not lite then
			blob(m, Vector3.new(0.24, 0.12, 0.1), Vector3.new(sx * 0.52, y + 0.7, -0.88), PINK, { name = "Detail", trans = 0.35, mat = PLASTIC, noRefl = true })
		end
		local w = blob(m, Vector3.new(0.35, 1.0, 1.1), Vector3.new(sx * 0.85, y + 0.05, 0.15), accent, { name = "Wing", rot = CFrame.Angles(0, 0, sx * -0.2), mat = d.wings and Enum.Material.Neon or nil })
		w:SetAttribute("Side", sx)
		part(m, Vector3.new(0.2, 0.45, 0.2), Vector3.new(sx * 0.3, 0.22, 0.05), C(255, 170, 40), { name = "Leg", mat = PLASTIC })
		blob(m, Vector3.new(0.34, 0.14, 0.5), Vector3.new(sx * 0.3, 0.05, -0.08), C(255, 150, 30), { name = "Leg", mat = PLASTIC, noRefl = true })
	end
	-- crest
	for i = -1, 1 do
		blob(m, Vector3.new(0.14, 0.45, 0.14), Vector3.new(i * 0.16, y + 1.6 - math.abs(i) * 0.08, -0.5), accent, { name = "Crest", rot = CFrame.Angles(0, 0, i * -0.3) })
	end
	if peacock then
		for i = -3, 3 do
			local h = 1.9 + (3 - math.abs(i)) * 0.15
			blob(m, Vector3.new(0.4, h, 0.1), Vector3.new(i * 0.4, y + 0.6 + h * 0.3, 1.0), accent, { rot = CFrame.Angles(0, 0, i * -0.2), mat = Enum.Material.Neon, name = "Fan", noRefl = true })
			ball(m, 0.3, Vector3.new(i * 0.5, y + 0.8 + h * 0.5, 0.93), C(255, 230, 80), { mat = Enum.Material.Neon, name = "Star" })
			ball(m, 0.14, Vector3.new(i * 0.5, y + 0.8 + h * 0.5, 0.86), C(40, 120, 255), { mat = Enum.Material.Neon, name = "Star" })
		end
	else
		for i = -1, 1 do
			blob(m, Vector3.new(0.3, 0.12, 1.1), Vector3.new(i * 0.28, y - 0.05, 1.0), accent, { rot = CFrame.Angles(0.15, i * 0.3, 0), name = "Tail" })
		end
	end
	local r = PetDefs.RarityIndex[d.rarity] or 1
	local rc = PetDefs.Rarities[r].color
	if r >= 2 then
		part(m, Vector3.new(0.26, 0.9, 0.9), Vector3.new(0, y + 0.35, -0.5), rc, { shape = Enum.PartType.Cylinder, rot = CFrame.Angles(0, 0, math.rad(90)), name = "Scarf", mat = PLASTIC })
	end
	if r >= 3 then
		ball(m, 0.22, Vector3.new(0, y + 1.25, -0.9), rc, { name = "Gem", mat = Enum.Material.Neon })
	end
	if r >= 5 then
		part(m, Vector3.new(0.08, 0.95, 0.95), Vector3.new(0, y + 1.95, -0.45), C(255, 220, 90), { shape = Enum.PartType.Cylinder, rot = CFrame.Angles(0, 0, math.rad(90)), mat = Enum.Material.Neon, name = "Halo" })
	end
	return { top = y + 1.5, headY = y + 0.85, headZ = -0.45 }
end

local function poop(m, d)
	local c1, c2 = d.c1, d.c2
	local gold = d.fx == "gold"
	local mat = (d.fx == "diamond" or d.fx == "ice") and Enum.Material.Glass or (gold and Enum.Material.Metal or PLASTIC)
	local o = function(extra)
		extra = extra or {}
		extra.mat, extra.name, extra.refl = mat, "Body", gold and 0.3 or 0
		return extra
	end
	blob(m, Vector3.new(2.5, 1.0, 2.5), Vector3.new(0, 0.5, 0), c1, o())
	blob(m, Vector3.new(2.0, 0.95, 2.0), Vector3.new(0, 1.25, 0), c2, o())
	blob(m, Vector3.new(1.45, 0.9, 1.45), Vector3.new(0, 1.95, 0), c1, o())
	blob(m, Vector3.new(0.9, 0.8, 0.9), Vector3.new(0.05, 2.55, 0), c2, o())
	blob(m, Vector3.new(0.3, 0.55, 0.3), Vector3.new(0.12, 3.0, 0), c1, o({ rot = CFrame.Angles(0, 0, -0.5) }))
	-- glossy highlight
	blob(m, Vector3.new(0.35, 0.8, 0.2), Vector3.new(-0.7, 1.45, -0.9), WHITE, { name = "Shine", trans = 0.45, mat = PLASTIC, rot = CFrame.Angles(0, 0.4, 0.3) })
	-- the face (Aaron's signature gag): big eyes, blush, wide smile
	eye(m, -0.5, 1.35, -0.82, 0.78)
	eye(m, 0.5, 1.35, -0.82, 0.78)
	for sx = -1, 1, 2 do
		blob(m, Vector3.new(0.4, 0.2, 0.12), Vector3.new(sx * 0.82, 0.95, -0.82), PINK, { name = "Detail", trans = 0.3, mat = PLASTIC })
	end
	part(m, Vector3.new(0.8, 0.28, 0.1), Vector3.new(0, 0.85, -0.92), C(60, 16, 20), { name = "Detail" })
	part(m, Vector3.new(0.5, 0.12, 0.12), Vector3.new(0, 0.97, -0.94), WHITE, { name = "Detail" })
	if d.shades then
		part(m, Vector3.new(1.9, 0.38, 0.2), Vector3.new(0, 1.42, -1.05), C(10, 10, 20), { name = "Shades" })
	end
	local r = PetDefs.RarityIndex[d.rarity] or 1
	if r >= 5 then
		part(m, Vector3.new(0.08, 0.9, 0.9), Vector3.new(0, 3.5, 0), C(255, 220, 90), { shape = Enum.PartType.Cylinder, rot = CFrame.Angles(0, 0, math.rad(90)), mat = Enum.Material.Neon, name = "Halo" })
	end
	return { top = 3.2, headY = 1.4, headZ = -0.8 }
end

local SPECIES = {
	dog = quad, cat = quad, cow = quad, monkey = quad, goat = quad, rat = quad, tiger = quad, dragon = quad,
	bird = bird, peacock = bird, poop = poop,
}
local FLYERS = { bird = true, peacock = true }

local function applyFx(model, root, d, info)
	local att = Instance.new("Attachment")
	att.Position = Vector3.new(0, 1.5, 0)
	att.Parent = root
	local fx = d.fx
	local c1, c2 = d.c1, d.c2
	if fx == "fire" then
		emitter(att, { tex = glowTex(), rate = 30, life = 0.8, speed = 3, size = 1.1, spread = 40, color = ColorSequence.new(C(255, 220, 60), C(255, 60, 20)), accel = Vector3.new(0, 6, 0), emit = 1 })
	elseif fx == "rainbow" then
		emitter(att, { rate = 22, life = 1, speed = 2, size = 0.7, color = rainbowSeq(), emit = 1 })
		dynamic[model] = { kind = "rainbow", parts = {} }
	elseif fx == "honey" then
		emitter(att, { tex = glowTex(), rate = 8, life = 1.2, speed = 0.5, size = 0.35, spread = 30, color = ColorSequence.new(C(255, 190, 30)), accel = Vector3.new(0, -8, 0), emit = 0.3 })
	elseif fx == "petals" then
		emitter(att, { rate = 8, life = 2, speed = 1, size = 0.4, color = ColorSequence.new(C(255, 170, 30), C(255, 110, 30)), accel = Vector3.new(0, -1.5, 0), emit = 0.2 })
	elseif fx == "spice" then
		emitter(att, { tex = glowTex(), rate = 12, life = 0.7, speed = 2, size = 0.7, color = ColorSequence.new(C(230, 80, 30), C(255, 190, 80)), emit = 0.4 })
	elseif fx == "bubbles" then
		emitter(att, { tex = glowTex(), rate = 6, life = 1.6, speed = 1, size = 0.5, color = ColorSequence.new(C(130, 230, 255)), accel = Vector3.new(0, 3, 0), emit = 0.1 })
	elseif fx == "disco" then
		emitter(att, { rate = 26, life = 0.8, speed = 3, size = 0.6, color = rainbowSeq(), emit = 1 })
		dynamic[model] = { kind = "disco", parts = {} }
	elseif fx == "neon" then
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = c1, 10, 1.5
		l.Parent = root
		emitter(att, { rate = 10, life = 0.8, speed = 1.5, size = 0.5, color = ColorSequence.new(c1, c2), emit = 1 })
	elseif fx == "ice" then
		emitter(att, { rate = 12, life = 1.2, speed = 1, size = 0.5, color = ColorSequence.new(C(230, 250, 255), C(120, 190, 255)), accel = Vector3.new(0, -1, 0), emit = 0.8 })
	elseif fx == "gold" then
		emitter(att, { rate = 14, life = 1.1, speed = 1.5, size = 0.55, color = ColorSequence.new(C(255, 240, 150), C(255, 190, 30)), emit = 1 })
	elseif fx == "cosmic" then
		emitter(att, { rate = 22, life = 1.6, speed = 2, size = 0.55, color = ColorSequence.new(C(180, 120, 255), C(90, 200, 255)), emit = 1 })
		for i = 1, 10 do
			local a = i * 2.4
			local star = ball(model, 0.18, Vector3.new(math.cos(a) * 0.7, 1.3 + math.sin(a * 1.7) * 0.5, math.sin(a) * 0.9), C(255, 255, 255), { mat = Enum.Material.Neon, name = "Star" })
			star.Transparency = 0.1
		end
	elseif fx == "storm" then
		emitter(att, { rate = 24, life = 0.35, speed = 7, size = 0.4, color = ColorSequence.new(C(255, 250, 150), C(120, 200, 255)), emit = 1 })
	elseif fx == "diamond" then
		emitter(att, { rate = 18, life = 1, speed = 1.5, size = 0.6, color = ColorSequence.new(C(255, 255, 255), C(130, 240, 255)), emit = 1 })
		for _, p in model:GetChildren() do
			if p:IsA("BasePart") and p.Name ~= "Star" and p.Shape ~= Enum.PartType.Ball then
				p.Material = Enum.Material.Glass
				p.Reflectance = 0.25
			end
		end
	elseif fx == "glitch" then
		emitter(att, { rate = 20, life = 0.4, speed = 3, size = 0.35, color = ColorSequence.new(C(40, 255, 120), C(255, 40, 140)), emit = 1 })
		dynamic[model] = { kind = "glitch", parts = {} }
	elseif fx == "sparkle" then
		emitter(att, { rate = 10, life = 1, speed = 1.2, size = 0.45, color = ColorSequence.new(C(255, 255, 255), c2), emit = 0.8 })
	end
	if dynamic[model] then
		for _, p in model:GetChildren() do
			if p:IsA("BasePart") and (p.Name == "Body" or p.Name == "Head" or p.Name == "Belly" or p.Name == "Leg" or p.Name == "Paw" or p.Name == "Ear" or p.Name == "Tail" or p.Name == "Muzzle") then
				table.insert(dynamic[model].parts, p)
				p:SetAttribute("BaseX", p.Position.X)
			end
		end
		dynamic[model].origin = root
	end
	if d.crown then
		local top = info.top
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			part(model, Vector3.new(0.18, 0.5, 0.18), Vector3.new(math.cos(a) * 0.45, top + 0.2, info.headZ + math.sin(a) * 0.45), C(255, 214, 50), { mat = Enum.Material.Neon, name = "Crown" })
		end
		part(model, Vector3.new(0.2, 1.1, 1.1), Vector3.new(0, top, info.headZ), C(255, 214, 50), { mat = Enum.Material.Neon, shape = Enum.PartType.Cylinder, rot = CFrame.Angles(0, 0, math.rad(90)), name = "Crown" })
	end
end

-- builds a pet model at the origin (root at 0,0,0, feet on y=0 in model space). scale by rarity.
function PetRig.build(def, follow)
	local m = Instance.new("Model")
	m.Name = def.id
	local root = part(m, Vector3.new(0.4, 0.4, 0.4), Vector3.new(0, 0, 0), C(255, 255, 255), { trans = 1, name = "Root" })
	m.PrimaryPart = root
	lite = Quality.tier == 1
	curMat = PLASTIC
	curRefl = 0
	if def.fx == "diamond" or def.fx == "ice" then
		curMat, curRefl = Enum.Material.Glass, 0.2
	elseif def.fx == "gold" then
		curMat, curRefl = Enum.Material.Metal, 0.25
	end
	local build = SPECIES[def.species] or quad
	local info = build(m, def, def.species)
	curMat, curRefl = PLASTIC, 0
	applyFx(m, root, def, info)
	local ridx = PetDefs.RarityIndex[def.rarity] or 1
	local sc = 0.7 + 0.07 * ridx
	if def.species == "rat" or def.species == "bird" then
		sc *= 0.95
	end
	if follow then
		sc *= FOLLOW_SCALE -- equipped pets trot along smaller
	end
	m:ScaleTo(sc)
	m:SetAttribute("Fly", FLYERS[def.species] or false)
	m:SetAttribute("Hop", def.species == "poop")
	m:SetAttribute("ModelScale", sc)
	return m
end

-- global animation: rainbow / disco / glitch recolour, wing flaps
local t0 = os.clock()
RunService.Heartbeat:Connect(function()
	local t = os.clock() - t0
	for model, dyn in dynamic do
		if not model.Parent then
			dynamic[model] = nil
		else
			local hue = (t * (dyn.kind == "disco" and 0.9 or 0.25)) % 1
			for i, p in dyn.parts do
				if dyn.kind == "rainbow" then
					p.Color = Color3.fromHSV((hue + i * 0.07) % 1, 0.75, 1)
				elseif dyn.kind == "disco" then
					p.Color = Color3.fromHSV((hue + i * 0.13) % 1, 0.9, 1)
				elseif dyn.kind == "glitch" and math.random() < 0.02 then
					p.Color = math.random() < 0.5 and Color3.fromRGB(40, 255, 120) or Color3.fromRGB(255, 40, 160)
				end
			end
		end
	end
end)

-- ===== followers
local rigs = {} -- [Player] = { ids = "a,b", models = { Model } }
local folder = Instance.new("Folder")
folder.Name = "PetFollowers"
folder.Parent = workspace
local MAX_SHOWN = 20

local function clearRig(pl)
	local r = rigs[pl]
	if r then
		for _, m in r.models do
			m:Destroy()
		end
		rigs[pl] = nil
	end
end

local function sync(pl)
	local ids = pl:GetAttribute("Pets") or ""
	local r = rigs[pl]
	if r and r.ids == ids then
		return r
	end
	clearRig(pl)
	if ids == "" then
		return nil
	end
	r = { ids = ids, models = {}, pos = {} }
	for id in string.gmatch(ids, "[^,]+") do
		local def = PetDefs.ById[id]
		if def then
			local m = PetRig.build(def, true)
			m.Parent = folder
			table.insert(r.models, m)
		end
	end
	rigs[pl] = r
	return r
end

local function followOffset(i, n)
	-- fan out behind the owner
	local a = (i - (n + 1) / 2) * 0.62
	local back = 3.2 + (n > 3 and (i % 2) * 1.6 or 0)
	return Vector3.new(math.sin(a) * back * 0.9, 0, math.cos(a) * back)
end

RunService.RenderStepped:Connect(function(dt)
	local cam = workspace.CurrentCamera
	local shown = 0
	for _, pl in Players:GetPlayers() do
		local root = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
		local hum = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
		local far = not root or not cam or (root.Position - cam.CFrame.Position).Magnitude > (pl == lp and 400 or Quality.tier == 1 and 70 or 130)
		if far or not hum or hum.Health <= 0 or shown >= MAX_SHOWN then
			if rigs[pl] then
				clearRig(pl)
			end
		else
			local r = sync(pl)
			if r then
				local n = #r.models
				local ground = root.Position.Y - (hum.HipHeight + root.Size.Y / 2)
				local moving = root.AssemblyLinearVelocity.Magnitude > 2
				for i, m in r.models do
					shown += 1
					local off = root.CFrame:VectorToWorldSpace(followOffset(i, n))
					local goal = Vector3.new(root.Position.X + off.X, ground, root.Position.Z + off.Z)
					local cur = r.pos[i] or goal
					if (cur - goal).Magnitude > 45 then
						cur = goal
					end
					cur = cur:Lerp(goal, 1 - math.exp(-dt * 5))
					r.pos[i] = cur
					local t = os.clock() * 2 + i
					local y = 0
					if m:GetAttribute("Fly") then
						y = 1.6 + math.sin(t) * 0.25
					elseif m:GetAttribute("Hop") then
						y = math.abs(math.sin(t * (moving and 2.2 or 1))) * (moving and 1.2 or 0.35)
					elseif moving then
						y = math.abs(math.sin(t * 3)) * 0.25
					end
					local dir = goal - cur
					local face = (dir.Magnitude > 0.4) and dir.Unit or root.CFrame.LookVector
					local pos = cur + Vector3.new(0, y, 0)
					m:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(face.X, 0, face.Z)))
				end
			end
		end
	end
	for pl in rigs do
		if not pl.Parent then
			clearRig(pl)
		end
	end
end)

Players.PlayerRemoving:Connect(clearRig)

return PetRig
