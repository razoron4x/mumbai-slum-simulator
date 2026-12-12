-- Pet models, built from plain parts on the client (no uploads). Designs get wilder with rarity: horns, wings, crowns,
-- fire / rainbow / honey / galaxy / diamond effects. Also makes every player's equipped pets follow them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PetDefs = require(ReplicatedStorage.Shared.PetDefs)
local Assets = require(ReplicatedStorage.Shared.Assets)
local Quality = require(script.Parent.Quality)

local PetRig = {}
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

-- ===== species. Everything faces -Z. s = overall scale applied afterwards (model:ScaleTo).
local function legs(m, c, w, l, h, y, positions)
	for _, pz in positions do
		part(m, Vector3.new(w, h, w), Vector3.new(pz[1], y, pz[2]), c)
	end
end

local function quad(m, d, sp)
	local body, belly, head = d.c1, d.c2, d.c1
	local L = ({ cow = 2.7, tiger = 2.4, dog = 2.0, cat = 1.7, monkey = 1.5, goat = 2.1, rat = 1.3, dragon = 2.6 })[sp] or 2
	local H = ({ cow = 1.5, tiger = 1.2, dog = 1.1, cat = 0.9, monkey = 1.1, goat = 1.2, rat = 0.8, dragon = 1.3 })[sp] or 1.1
	local W = ({ cow = 1.8, tiger = 1.4, dog = 1.2, cat = 1.0, monkey = 1.1, goat = 1.2, rat = 0.9, dragon = 1.4 })[sp] or 1.2
	local legH = sp == "rat" and 0.5 or 0.9
	local y = legH + H / 2
	local mat = Enum.Material.SmoothPlastic
	part(m, Vector3.new(W, H, L), Vector3.new(0, y, 0), body, { mat = mat, name = "Body" })
	if sp == "cow" or d.spots then
		for _, s in { { -0.4, 0.3, -0.5 }, { 0.5, -0.1, 0.7 }, { -0.5, -0.2, 0.9 }, { 0.3, 0.35, -0.9 } } do
			part(m, Vector3.new(0.6, 0.15, 0.7), Vector3.new(s[1], y + H / 2 + 0.02, s[3]), d.c2, { name = "Spot" })
		end
	end
	if d.stripes then
		for i = -1, 1 do
			part(m, Vector3.new(W + 0.06, H * 0.9, 0.2), Vector3.new(0, y, i * 0.7), d.c2)
		end
	end
	part(m, Vector3.new(W * 0.7, 0.3, L * 0.7), Vector3.new(0, y - H / 2 + 0.05, 0), belly)
	legs(m, body, 0.38, 0, legH, legH / 2, { { -W / 2 + 0.25, -L / 2 + 0.3 }, { W / 2 - 0.25, -L / 2 + 0.3 }, { -W / 2 + 0.25, L / 2 - 0.3 }, { W / 2 - 0.25, L / 2 - 0.3 } })
	-- head
	local hs = sp == "cow" and 1.2 or (sp == "rat" and 0.75 or 0.95)
	local hz = -L / 2 - hs * 0.45
	local hy = y + H * 0.25
	part(m, Vector3.new(hs, hs * 0.9, hs), Vector3.new(0, hy, hz), head, { name = "Head" })
	part(m, Vector3.new(hs * 0.6, hs * 0.4, hs * 0.5), Vector3.new(0, hy - hs * 0.2, hz - hs * 0.6), (sp == "cow" and C(255, 190, 190)) or belly) -- snout
	part(m, Vector3.new(0.12, 0.12, 0.05), Vector3.new(-hs * 0.25, hy + hs * 0.15, hz - hs * 0.51), C(10, 10, 14))
	part(m, Vector3.new(0.12, 0.12, 0.05), Vector3.new(hs * 0.25, hy + hs * 0.15, hz - hs * 0.51), C(10, 10, 14))
	-- ears
	local earC = (sp == "dog" and d.c2) or body
	if sp == "cat" or sp == "tiger" then
		part(m, Vector3.new(0.25, 0.45, 0.2), Vector3.new(-hs * 0.35, hy + hs * 0.6, hz), earC)
		part(m, Vector3.new(0.25, 0.45, 0.2), Vector3.new(hs * 0.35, hy + hs * 0.6, hz), earC)
	elseif sp == "monkey" or sp == "rat" then
		ball(m, hs * 0.5, Vector3.new(-hs * 0.6, hy + hs * 0.2, hz), d.c2)
		ball(m, hs * 0.5, Vector3.new(hs * 0.6, hy + hs * 0.2, hz), d.c2)
	else
		part(m, Vector3.new(0.5, 0.2, 0.35), Vector3.new(-hs * 0.65, hy + hs * 0.3, hz), earC, { rot = CFrame.Angles(0, 0, 0.5) })
		part(m, Vector3.new(0.5, 0.2, 0.35), Vector3.new(hs * 0.65, hy + hs * 0.3, hz), earC, { rot = CFrame.Angles(0, 0, -0.5) })
	end
	if sp == "goat" or sp == "cow" or d.horns or sp == "dragon" then
		local hc = (d.fx == "fire" and C(255, 220, 60)) or C(250, 244, 220)
		local hl = sp == "dragon" and 0.8 or 0.55
		part(m, Vector3.new(0.18, hl, 0.18), Vector3.new(-hs * 0.4, hy + hs * 0.7, hz + 0.1), hc, { rot = CFrame.Angles(0, 0, 0.35), mat = Enum.Material.SmoothPlastic, name = "Horn" })
		part(m, Vector3.new(0.18, hl, 0.18), Vector3.new(hs * 0.4, hy + hs * 0.7, hz + 0.1), hc, { rot = CFrame.Angles(0, 0, -0.35), name = "Horn" })
	end
	if sp == "goat" then
		part(m, Vector3.new(0.2, 0.5, 0.2), Vector3.new(0, hy - hs * 0.6, hz - hs * 0.4), C(240, 240, 235)) -- beard
	end
	-- tail
	if sp == "monkey" then
		for i = 1, 5 do
			ball(m, 0.28, Vector3.new(0, y + 0.3 + math.sin(i * 0.9) * 0.5 + i * 0.12, L / 2 + 0.2 + i * 0.22), body)
		end
	elseif sp == "rat" then
		part(m, Vector3.new(0.1, 0.1, 1.4), Vector3.new(0, y, L / 2 + 0.7), d.c2)
	elseif sp == "dragon" then
		for i = 1, 5 do
			local s = 0.9 - i * 0.13
			part(m, Vector3.new(s, s, 0.8), Vector3.new(0, y - 0.1 + i * 0.05, L / 2 + i * 0.7), body)
		end
		for i = 0, 4 do
			part(m, Vector3.new(0.16, 0.45, 0.3), Vector3.new(0, y + H / 2 + 0.2, -L / 2 + 0.6 + i * 0.55), d.c2, { name = "Spike" })
		end
	else
		part(m, Vector3.new(0.22, 0.22, sp == "cat" and 1.1 or 0.8), Vector3.new(0, y + (sp == "cat" and 0.6 or 0.2), L / 2 + 0.3), body, { rot = CFrame.Angles(sp == "cat" and -0.7 or -0.4, 0, 0) })
	end
	if d.wings then
		for sgn = -1, 1, 2 do
			local w = part(m, Vector3.new(1.8, 0.1, 1.2), Vector3.new(sgn * (W / 2 + 0.9), y + H * 0.6, 0.1), d.c2, { name = "Wing", mat = Enum.Material.Neon, trans = 0.15, rot = CFrame.Angles(0, 0, sgn * -0.5) })
			w:SetAttribute("Side", sgn)
		end
	end
	return { top = hy + hs * 0.9, headZ = hz, headY = hy }
end

local function bird(m, d, sp)
	local peacock = sp == "peacock"
	local y = 1.4
	ball(m, 1.3, Vector3.new(0, y, 0), d.c1, { name = "Body" })
	ball(m, 0.75, Vector3.new(0, y + 0.8, -0.7), d.c1, { name = "Head" })
	part(m, Vector3.new(0.18, 0.18, 0.4), Vector3.new(0, y + 0.75, -1.2), C(255, 190, 40), { name = "Beak" })
	ball(m, 0.14, Vector3.new(-0.22, y + 0.9, -1.0), C(10, 10, 14))
	ball(m, 0.14, Vector3.new(0.22, y + 0.9, -1.0), C(10, 10, 14))
	for sgn = -1, 1, 2 do
		local w = part(m, Vector3.new(1.4, 0.12, 0.9), Vector3.new(sgn * 0.95, y + 0.1, 0.1), d.wings and d.c2 or d.c2, { name = "Wing", mat = d.wings and Enum.Material.Neon or Enum.Material.SmoothPlastic })
		w:SetAttribute("Side", sgn)
	end
	if peacock then
		for i = -3, 3 do
			part(m, Vector3.new(0.35, 1.8, 0.1), Vector3.new(i * 0.42, y + 0.9 + (3 - math.abs(i)) * 0.15, 0.9), d.c2, { rot = CFrame.Angles(0, 0, i * -0.18), mat = Enum.Material.Neon, name = "Fan" })
			ball(m, 0.22, Vector3.new(i * 0.5, y + 1.6 + (3 - math.abs(i)) * 0.16, 0.86), C(255, 230, 80), { mat = Enum.Material.Neon })
		end
	else
		for i = -1, 1 do
			part(m, Vector3.new(0.2, 0.1, 1.1), Vector3.new(i * 0.25, y - 0.1, 1.0), d.c2, { rot = CFrame.Angles(0.15, i * 0.25, 0) })
		end
	end
	part(m, Vector3.new(0.12, 0.5, 0.12), Vector3.new(-0.25, 0.4, 0), C(255, 170, 40))
	part(m, Vector3.new(0.12, 0.5, 0.12), Vector3.new(0.25, 0.4, 0), C(255, 170, 40))
	return { top = y + 1.2, headY = y + 0.8, headZ = -0.7 }
end

local function poop(m, d)
	local c1, c2 = d.c1, d.c2
	local mat = (d.fx == "diamond" or d.fx == "ice") and Enum.Material.Glass or Enum.Material.SmoothPlastic
	if d.fx == "gold" then
		mat = Enum.Material.Metal
	end
	part(m, Vector3.new(0.9, 2.2, 2.2), Vector3.new(0, 0.55, 0), c1, { shape = Enum.PartType.Cylinder, rot = CFrame.Angles(0, 0, math.rad(90)), mat = mat, name = "Body", refl = d.fx == "gold" and 0.3 or 0 })
	part(m, Vector3.new(0.8, 1.6, 1.6), Vector3.new(0, 1.35, 0), c2, { shape = Enum.PartType.Cylinder, rot = CFrame.Angles(0, 0, math.rad(90)), mat = mat, name = "Body" })
	part(m, Vector3.new(0.7, 1.0, 1.0), Vector3.new(0, 2.0, 0), c1, { shape = Enum.PartType.Cylinder, rot = CFrame.Angles(0, 0, math.rad(90)), mat = mat, name = "Body" })
	part(m, Vector3.new(0.3, 0.3, 0.3), Vector3.new(0.1, 2.6, 0), c2, { shape = Enum.PartType.Ball, mat = mat, name = "Body" })
	-- the face (Aaron's signature gag)
	ball(m, 0.5, Vector3.new(-0.42, 1.45, -0.78), C(255, 255, 255))
	ball(m, 0.5, Vector3.new(0.42, 1.45, -0.78), C(255, 255, 255))
	ball(m, 0.22, Vector3.new(-0.4, 1.45, -1.0), C(10, 10, 14))
	ball(m, 0.22, Vector3.new(0.4, 1.45, -1.0), C(10, 10, 14))
	for i, x in { -0.32, -0.12, 0.12, 0.32 } do
		part(m, Vector3.new(0.14, 0.12, 0.1), Vector3.new(x, (i == 1 or i == 4) and 1.0 or 0.92, -0.98), C(40, 14, 14), {})
	end
	if d.shades then
		part(m, Vector3.new(1.5, 0.35, 0.2), Vector3.new(0, 1.5, -1.0), C(10, 10, 20), { name = "Shades" })
	end
	return { top = 2.7, headY = 1.4, headZ = -0.8 }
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
			if p:IsA("BasePart") and p.Name ~= "Star" and p.Name ~= "Root" and p.Name ~= "Wing" then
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
function PetRig.build(def)
	local m = Instance.new("Model")
	m.Name = def.id
	local root = part(m, Vector3.new(0.4, 0.4, 0.4), Vector3.new(0, 0, 0), C(255, 255, 255), { trans = 1, name = "Root" })
	m.PrimaryPart = root
	local build = SPECIES[def.species] or quad
	local info = build(m, def, def.species)
	applyFx(m, root, def, info)
	local ridx = PetDefs.RarityIndex[def.rarity] or 1
	local sc = 0.7 + 0.07 * ridx
	if def.species == "rat" or def.species == "bird" then
		sc *= 0.95
	end
	m:ScaleTo(sc)
	m:SetAttribute("Fly", FLYERS[def.species] or false)
	m:SetAttribute("Hop", def.species == "poop")
	m:SetAttribute("ModelScale", sc)
	return m
end

-- global animation: rainbow / disco / glitch recolour, wing flaps
local t0 = os.clock()
local dynAcc = 0
RunService.Heartbeat:Connect(function(dt)
	-- colour cycling at 12 Hz (phones: 6 Hz) is indistinguishable and saves a recolour of every pet part per frame
	dynAcc += dt
	if dynAcc < (Quality.tier == 1 and 0.16 or 0.08) then
		return
	end
	dynAcc = 0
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
local FOLLOW_SHRINK = 0.45 -- equipped pets trail at under half size so they stay out of the way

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
			local m = PetRig.build(def)
			m:ScaleTo((m:GetAttribute("ModelScale") or 1) * FOLLOW_SHRINK)
			m.Parent = folder
			table.insert(r.models, m)
		end
	end
	rigs[pl] = r
	return r
end

local function followOffset(i, n)
	-- small pets hover just behind and to the sides of the owner, never in front
	local side = (i % 2 == 0) and 1 or -1
	local row = math.ceil(i / 2)
	local x = side * (2.6 + (row - 1) * 1.1)
	local back = 2.8 + (row - 1) * 1.6
	if n == 1 then
		x = 2.6
	end
	return Vector3.new(x, 0, back)
end

RunService.RenderStepped:Connect(function(dt)
	local cam = workspace.CurrentCamera
	local shown = 0
	for _, pl in Players:GetPlayers() do
		local root = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
		local hum = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
		local far = not root or not cam or (root.Position - cam.CFrame.Position).Magnitude > (pl == lp and 400 or Quality.tier == 1 and 70 or 130)
		if far or not hum or hum.Health <= 0 or shown >= (Quality.tier == 1 and 8 or Quality.tier == 2 and 14 or MAX_SHOWN) then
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
						y = 2.4 + math.sin(t) * 0.25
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
