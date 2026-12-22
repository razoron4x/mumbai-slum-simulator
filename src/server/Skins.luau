-- Hand-built looks for the player's equipped wardrobe items. Every item in Config.Wardrobe has its own
-- shape and trim here, so a bought or spun skin is recognisable on the character (the random catalog
-- tee / turban used for NPCs would hide the item's colour). Parts are sized from the body part they sit
-- on, so they follow every build and height.
local Skins = {}

local C = Color3.fromRGB
local V = Vector3.new
local CF = CFrame.new
local RAD = math.rad
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
local FAB, METAL = Enum.Material.Fabric, Enum.Material.Metal
local SMOOTH, NEON = Enum.Material.SmoothPlastic, Enum.Material.Neon

local GOLD, CREAM = C(255, 200, 45), C(245, 238, 220)
local TAG = "MSBSkin"

local function put(model, host, size, color, offset, material, shape)
	local p = Instance.new("Part")
	p.Name = TAG
	p.Size = size
	p.Color = color
	p.Material = material or SMOOTH
	if shape then
		p.Shape = shape
	end
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Massless = true
	p.CastShadow = false
	p.CFrame = host.CFrame * offset
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = host, p
	w.Parent = p
	p.Parent = model
	return p
end

-- round disc lying flat (axis up)
local function disc(model, host, diameter, thick, color, offset, material)
	return put(model, host, V(thick, diameter, diameter), color, offset * CFrame.Angles(0, 0, RAD(90)), material, CYL)
end

local function glint(part, color)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.6, 1)
	e.Rate = 3
	e.Speed = NumberRange.new(0.2, 0.6)
	e.SpreadAngle = Vector2.new(180, 180)
	e.LightEmission = 0.8
	e:SetAttribute(TAG, true)
	e.Parent = part
end

-- ===== tops =====
-- Front of an R15 torso is -Z.
local function kurta(m, b, color, trim, opts)
	opts = opts or {}
	local up, lo = b.upper, b.lower
	local u, l = up.Size, lo.Size
	local mat = opts.material or FAB
	local len = opts.long and 2.7 or 2.0
	-- chest shell and flared tail
	put(m, up, V(u.X * 1.04, u.Y * 1.02, u.Z * 1.08), color, CF(), mat)
	put(m, lo, V(l.X * 1.08, len, l.Z * 1.16), color, CF(0, -len / 2 + l.Y / 2, 0), mat)
	-- hem and collar
	put(m, lo, V(l.X * 1.11, 0.14, l.Z * 1.19), trim, CF(0, -len + l.Y / 2 + 0.07, 0))
	put(m, up, V(u.X * 0.42, 0.16, u.Z * 1.14), trim, CF(0, u.Y / 2 - 0.02, 0))
	-- button placket
	put(m, up, V(0.16, u.Y * 0.8, 0.04), trim, CF(0, 0.08, -u.Z * 0.56))
	for i = 0, 2 do
		put(m, up, V(0.13, 0.13, 0.13), opts.button or CREAM, CF(0, u.Y * 0.28 - i * u.Y * 0.24, -u.Z * 0.6), METAL, BALL)
	end
	-- sleeve cuffs
	for _, arm in b.foreArms do
		local a = arm.Size
		put(m, arm, V(a.X * 1.12, 0.16, a.Z * 1.12), trim, CF(0, -a.Y / 2 + 0.1, 0))
	end
end

local function sari(m, b, color, border, opts)
	opts = opts or {}
	local up, lo = b.upper, b.lower
	local u, l = up.Size, lo.Size
	-- wrapped skirt with front pleats and a wide border
	put(m, lo, V(l.X * 1.1, 2.5, l.Z * 1.18), color, CF(0, -1.45 + l.Y / 2, 0), FAB)
	for i = -2, 2 do
		put(m, lo, V(0.09, 2.35, 0.05), color:Lerp(Color3.new(0, 0, 0), 0.25), CF(i * 0.17, -1.45 + l.Y / 2, -l.Z * 0.61), FAB)
	end
	put(m, lo, V(l.X * 1.14, 0.3, l.Z * 1.22), border, CF(0, -2.55 + l.Y / 2, 0))
	put(m, lo, V(l.X * 1.13, 0.16, l.Z * 1.21), border, CF(0, l.Y / 2 - 0.02, 0))
	-- pallu: diagonal drape with gold edge, hanging down the back
	local tilt = CFrame.Angles(0, 0, RAD(-38))
	put(m, up, V(u.X * 0.42, u.Y * 1.4, 0.07), color, CF(0, 0, -u.Z * 0.57) * tilt, FAB)
	put(m, up, V(0.11, u.Y * 1.42, 0.09), border, CF(0, 0, -u.Z * 0.575) * tilt * CF(u.X * 0.21, 0, 0))
	put(m, up, V(u.X * 0.42, u.Y * 1.7, 0.07), color, CF(-u.X * 0.26, -u.Y * 0.3, u.Z * 0.6), FAB)
	put(m, up, V(u.X * 0.44, 0.16, 0.09), border, CF(-u.X * 0.26, -u.Y * 1.13, u.Z * 0.6))
	if opts.dots then
		-- peacock eyes / sequins scattered over the skirt
		for i = 0, 8 do
			local x = (i % 3 - 1) * l.X * 0.36
			local y = -0.6 - math.floor(i / 3) * 0.62 + l.Y / 2
			put(m, lo, V(0.2, 0.2, 0.08), opts.dots, CF(x, y, -l.Z * 0.62), opts.dotMaterial or SMOOTH, BALL)
		end
	end
end

local TOPS = {}
TOPS.kurta_white = function(m, b) kurta(m, b, C(242, 240, 232), C(170, 150, 110)) end
TOPS.kurta_red = function(m, b) kurta(m, b, C(190, 36, 48), GOLD) end
TOPS.kurta_blue = function(m, b) kurta(m, b, C(36, 62, 148), CREAM) end
TOPS.vest_white = function(m, b)
	local up = b.upper
	local u = up.Size
	put(m, up, V(u.X * 0.82, u.Y * 0.98, u.Z * 1.06), C(244, 244, 240), CF(0, -0.02, 0), FAB)
	for _, x in { -0.3, 0.3 } do
		put(m, up, V(u.X * 0.13, 0.12, u.Z * 1.12), C(244, 244, 240), CF(x * u.X, u.Y / 2, 0), FAB)
	end
	for i = -2, 2 do -- ribbed cotton
		put(m, up, V(0.03, u.Y * 0.9, 0.02), C(210, 210, 205), CF(i * 0.14, -0.02, -u.Z * 0.54), FAB)
	end
end
TOPS.sari_green = function(m, b) sari(m, b, C(30, 140, 96), GOLD) end
TOPS.sari_magenta = function(m, b) sari(m, b, C(200, 36, 120), C(250, 215, 110)) end
TOPS.sari_gold = function(m, b)
	sari(m, b, C(236, 186, 44), C(150, 24, 56), { dots = C(255, 240, 160), dotMaterial = METAL })
	glint(b.lower, C(255, 220, 90))
end
TOPS.sparkle_sari = function(m, b)
	sari(m, b, C(26, 26, 100), C(190, 200, 255), { dots = C(200, 225, 255), dotMaterial = NEON })
	glint(b.upper, C(190, 210, 255))
	glint(b.lower, C(190, 210, 255))
end
TOPS.peacock_sari = function(m, b)
	sari(m, b, C(0, 140, 142), GOLD, { dots = C(36, 56, 180), dotMaterial = METAL })
	for i = -3, 3 do -- feather fan at the back
		local base = CF(0, b.lower.Size.Y / 2, b.lower.Size.Z * 0.75) * CFrame.Angles(RAD(10), 0, RAD(i * 27))
		put(m, b.lower, V(0.46, 2.6, 0.06), C(0, 150, 110), base * CF(0, 1.3, 0), FAB)
		put(m, b.lower, V(0.56, 0.66, 0.1), GOLD, base * CF(0, 2.6, 0), METAL, BALL)
		put(m, b.lower, V(0.34, 0.4, 0.14), C(40, 70, 200), base * CF(0, 2.6, 0), METAL, BALL)
	end
end
TOPS.maharaja_top = function(m, b)
	kurta(m, b, C(140, 14, 56), GOLD, { long = true, button = C(255, 40, 70) })
	local up, u = b.upper, b.upper.Size
	for _, x in { -1, 1 } do -- epaulettes
		disc(m, up, 0.75, 0.18, GOLD, CF(x * u.X * 0.5, u.Y * 0.52, 0), METAL)
	end
	put(m, up, V(u.X * 0.22, u.Y * 1.35, 0.06), GOLD, CF(0, 0, -u.Z * 0.62) * CFrame.Angles(0, 0, RAD(40)), FAB)
	glint(up, GOLD)
end
TOPS.neon_kurta = function(m, b)
	kurta(m, b, C(14, 44, 46), C(30, 255, 180), { button = C(255, 60, 220) })
	local up, u = b.upper, b.upper.Size
	for _, x in { -0.34, 0.34 } do
		put(m, up, V(0.09, u.Y * 0.96, 0.05), C(30, 255, 180), CF(x * u.X, 0, -u.Z * 0.57), NEON)
		put(m, up, V(0.09, u.Y * 0.96, 0.05), C(255, 60, 220), CF(x * u.X, 0, u.Z * 0.57), NEON)
	end
end
TOPS.billionaire_suit = function(m, b)
	local up, lo = b.upper, b.lower
	local u, l = up.Size, lo.Size
	local suit = C(226, 170, 30)
	put(m, up, V(u.X * 1.06, u.Y * 1.03, u.Z * 1.1), suit, CF(), METAL)
	put(m, lo, V(l.X * 1.08, l.Y * 1.4, l.Z * 1.14), suit, CF(0, -0.1, 0), METAL)
	put(m, up, V(u.X * 0.3, u.Y * 0.95, 0.04), C(250, 250, 245), CF(0, 0.04, -u.Z * 0.57))
	for _, x in { -1, 1 } do -- lapels
		put(m, up, V(0.22, u.Y * 0.85, 0.07), C(255, 222, 90), CF(x * u.X * 0.17, 0.12, -u.Z * 0.59) * CFrame.Angles(0, 0, RAD(-x * 16)), METAL)
	end
	put(m, up, V(0.18, u.Y * 0.68, 0.05), C(190, 24, 48), CF(0, -0.05, -u.Z * 0.61), FAB)
	put(m, up, V(0.2, 0.2, 0.1), C(170, 240, 255), CF(u.X * 0.3, u.Y * 0.18, -u.Z * 0.62), NEON, BALL)
	for _, arm in b.foreArms do
		put(m, arm, V(arm.Size.X * 1.12, 0.18, arm.Size.Z * 1.12), C(250, 250, 245), CF(0, -arm.Size.Y / 2 + 0.1, 0))
	end
	glint(up, GOLD)
end
TOPS.cloud_kurta = function(m, b)
	kurta(m, b, C(206, 228, 255), C(255, 255, 255), { button = C(120, 180, 255) })
	local up, u = b.upper, b.upper.Size
	for _, x in { -1, 1 } do -- cloud puffs on the shoulders
		for i = -1, 1 do
			local s = i == 0 and 0.55 or 0.4
			put(m, up, V(s, s, s), C(255, 255, 255), CF(x * u.X * 0.52 + i * 0.22, u.Y * 0.55, 0), SMOOTH, BALL)
		end
	end
	glint(up, C(215, 235, 255))
end
TOPS.marigold_sherwani = function(m, b)
	kurta(m, b, C(246, 140, 16), GOLD, { long = true })
	local up, u = b.upper, b.upper.Size
	for i = 0, 12 do -- fat marigold garland
		local a = i / 12 * math.pi
		local col = i % 2 == 0 and C(255, 176, 0) or C(255, 98, 0)
		put(m, up, V(0.3, 0.3, 0.3), col, CF(math.cos(a) * u.X * 0.34, u.Y * 0.5 - math.sin(a) * u.Y * 0.62, -u.Z * 0.66), FAB, BALL)
	end
	glint(up, C(255, 190, 60))
end

-- ===== bottoms =====
local function belt(m, b, color)
	local lo, l = b.lower, b.lower.Size
	put(m, lo, V(l.X * 1.05, 0.2, l.Z * 1.08), color, CF(0, l.Y / 2 - 0.08, 0))
	put(m, lo, V(0.3, 0.24, 0.06), GOLD, CF(0, l.Y / 2 - 0.08, -l.Z * 0.56), METAL)
end
local BOTTOMS = {}
BOTTOMS.dhoti_white = function(m, b)
	local lo, l = b.lower, b.lower.Size
	put(m, lo, V(l.X * 1.08, 1.9, l.Z * 1.16), C(242, 239, 228), CF(0, -0.95 + l.Y / 2, 0), FAB)
	for i = -1, 1 do
		put(m, lo, V(0.1, 1.75, 0.05), C(214, 208, 190), CF(i * 0.2, -0.95 + l.Y / 2, -l.Z * 0.6), FAB)
	end
	put(m, lo, V(l.X * 1.11, 0.14, l.Z * 1.19), C(200, 160, 50), CF(0, -1.85 + l.Y / 2, 0))
end
BOTTOMS.trousers_dark = function(m, b)
	belt(m, b, C(20, 18, 18))
	for _, leg in b.shins do
		put(m, leg, V(0.05, leg.Size.Y * 0.96, 0.03), C(70, 70, 84), CF(0, 0, -leg.Size.Z * 0.52)) -- crease
	end
end
BOTTOMS.shorts_khaki = function(m, b)
	belt(m, b, C(96, 70, 40))
	for i, leg in b.thighs do
		local s = leg.Size
		put(m, leg, V(0.12, s.Y * 0.4, s.Z * 0.6), C(128, 108, 70), CF((i == 1 and -1 or 1) * s.X * 0.54, -s.Y * 0.1, 0), FAB)
		put(m, leg, V(s.X * 1.08, 0.14, s.Z * 1.08), C(128, 108, 70), CF(0, -s.Y / 2 + 0.07, 0), FAB)
	end
end

-- ===== headwear =====
local function turban(m, b, color, opts)
	opts = opts or {}
	local h, s = b.head, b.head.Size
	local w = math.max(s.X, s.Z) * 1.18
	local mat = opts.material or FAB
	local shade = color:Lerp(Color3.new(0, 0, 0), 0.18)
	-- stacked wraps, each tilted a little so the cloth looks wound
	disc(m, h, w * 1.04, 0.3, opts.band or color, CF(0, s.Y * 0.36, 0), mat)
	for i, t in { -10, 10, -7 } do
		disc(m, h, w * (1.08 - i * 0.07), 0.26, i == 2 and (opts.second or shade) or color, CF(0, s.Y * 0.36 + i * 0.19, 0) * CFrame.Angles(0, 0, RAD(t)), mat)
	end
	put(m, h, V(w * 0.72, 0.55, w * 0.72), opts.third or color, CF(0, s.Y * 0.36 + 0.68, 0), mat, BALL)
	if opts.jewel then
		put(m, h, V(0.34, 0.42, 0.18), GOLD, CF(0, s.Y * 0.5, -w * 0.53), METAL, BALL)
		put(m, h, V(0.2, 0.26, 0.14), opts.jewel, CF(0, s.Y * 0.5, -w * 0.6), NEON, BALL)
		put(m, h, V(0.14, 0.75, 0.05), opts.plume or CREAM, CF(0, s.Y * 0.5 + 0.55, -w * 0.5) * CFrame.Angles(RAD(-10), 0, 0))
	end
end

local HEADS = {}
HEADS.turban_orange = function(m, b) turban(m, b, C(232, 118, 26)) end
HEADS.turban_blue = function(m, b) turban(m, b, C(38, 88, 172)) end
HEADS.turban_white = function(m, b) turban(m, b, C(240, 240, 234)) end
HEADS.royal_turban = function(m, b)
	turban(m, b, C(190, 18, 56), { band = GOLD, jewel = C(255, 30, 60) })
end
HEADS.gold_turban = function(m, b)
	turban(m, b, C(248, 196, 36), { material = METAL, band = C(255, 225, 110), jewel = C(150, 240, 255) })
	glint(b.head, GOLD)
end
HEADS.jaipur_turban = function(m, b)
	turban(m, b, C(236, 82, 146), { second = C(255, 160, 196), band = GOLD, jewel = C(255, 60, 110), plume = C(255, 190, 215) })
end
HEADS.sunrise_turban = function(m, b)
	turban(m, b, C(255, 116, 52), { band = C(214, 40, 90), second = C(255, 164, 40), third = C(255, 214, 66) })
	glint(b.head, C(255, 170, 80))
end
HEADS.cap_black = function(m, b)
	local h, s = b.head, b.head.Size
	local col = C(28, 28, 32)
	local w = math.max(s.X, s.Z) * 1.1
	disc(m, h, w, 0.36, col, CF(0, s.Y * 0.4, 0), FAB)
	put(m, h, V(w * 0.9, 0.5, w * 0.9), col, CF(0, s.Y * 0.52, 0), FAB, BALL)
	put(m, h, V(w * 0.62, 0.09, w * 0.5), col, CF(0, s.Y * 0.3, -w * 0.62))
	put(m, h, V(0.16, 0.16, 0.16), C(230, 60, 50), CF(0, s.Y * 0.52 + 0.27, 0), SMOOTH, BALL)
end
HEADS.bandana_red = function(m, b)
	local h, s = b.head, b.head.Size
	local col = C(200, 30, 40)
	local w = math.max(s.X, s.Z) * 1.08
	disc(m, h, w, 0.34, col, CF(0, s.Y * 0.34, 0), FAB)
	put(m, h, V(0.3, 0.3, 0.3), col, CF(0, s.Y * 0.32, w * 0.52), FAB, BALL)
	for _, x in { -1, 1 } do
		put(m, h, V(0.16, 0.7, 0.06), col, CF(x * 0.14, s.Y * 0.05, w * 0.55) * CFrame.Angles(RAD(-14), 0, RAD(x * 18)), FAB)
	end
	for i = -2, 2 do
		put(m, h, V(0.08, 0.08, 0.05), CREAM, CF(i * 0.22, s.Y * 0.34, -w * 0.5 + math.abs(i) * 0.06), SMOOTH, BALL)
	end
end

-- ===== extras =====
local function necklace(m, b, color, material, size, depth, gem)
	local up, u = b.upper, b.upper.Size
	for i = 0, 10 do
		local a = i / 10 * math.pi
		put(m, up, V(size, size, size), color, CF(math.cos(a) * u.X * 0.28, u.Y * 0.48 - math.sin(a) * u.Y * depth, -u.Z * 0.66), material, BALL)
	end
	if gem then
		put(m, up, V(size * 2, size * 2.3, size), gem, CF(0, u.Y * 0.48 - u.Y * depth - size, -u.Z * 0.68), NEON, BALL)
	end
end

local function glasses(m, b, frame, lens, round, lensMaterial)
	local h, s = b.head, b.head.Size
	local z = -s.Z * 0.52
	for _, x in { -1, 1 } do
		put(m, h, V(0.46, round and 0.36 or 0.3, 0.07), frame, CF(x * 0.27, s.Y * 0.09, z), METAL, round and BALL or nil)
		put(m, h, V(0.38, round and 0.28 or 0.22, 0.09), lens, CF(x * 0.27, s.Y * 0.09, z - 0.02), lensMaterial or SMOOTH, round and BALL or nil)
		put(m, h, V(0.06, 0.07, s.Z * 0.6), frame, CF(x * s.X * 0.45, s.Y * 0.12, z + s.Z * 0.3), METAL)
	end
	put(m, h, V(0.14, 0.06, 0.06), frame, CF(0, s.Y * 0.15, z), METAL)
end

local EXTRAS = {}
EXTRAS.chain_gold = function(m, b) necklace(m, b, GOLD, METAL, 0.22, 0.55) end
EXTRAS.diamond_chain = function(m, b)
	necklace(m, b, C(190, 240, 255), Enum.Material.Glass, 0.22, 0.55, C(120, 230, 255))
	glint(b.upper, C(190, 240, 255))
end
EXTRAS.raja_haar = function(m, b)
	necklace(m, b, GOLD, METAL, 0.17, 0.3)
	necklace(m, b, C(255, 235, 200), SMOOTH, 0.17, 0.55)
	necklace(m, b, GOLD, METAL, 0.2, 0.82, C(230, 20, 60))
	glint(b.upper, GOLD)
end
EXTRAS.shades = function(m, b) glasses(m, b, C(16, 16, 18), C(34, 34, 44), false) end
EXTRAS.gold_aviators = function(m, b) glasses(m, b, GOLD, C(150, 100, 30), true) end
EXTRAS.bling_shades = function(m, b)
	glasses(m, b, GOLD, C(255, 70, 200), false, NEON)
	glint(b.head, C(255, 140, 220))
end

local GLASSES = { shades = true, gold_aviators = true, bling_shades = true }

-- true when the equipped extra is a pair of glasses (so no catalog / block glasses are added under it)
function Skins.hasGlasses(skins)
	return skins ~= nil and GLASSES[skins.extra] == true
end

local BY_SLOT = { top = TOPS, bottom = BOTTOMS, head = HEADS, extra = EXTRAS }

function Skins.clear(model)
	for _, old in model:GetChildren() do
		if old.Name == TAG then
			old:Destroy()
		end
	end
	for _, name in { "Head", "UpperTorso", "LowerTorso" } do
		local p = model:FindFirstChild(name)
		if p then
			for _, e in p:GetChildren() do
				if e:IsA("ParticleEmitter") and e:GetAttribute(TAG) then
					e:Destroy()
				end
			end
		end
	end
end

-- cfg.skins = { top = id, bottom = id, head = id, extra = id } (set by Creator from the player's outfit)
function Skins.apply(model, cfg)
	Skins.clear(model)
	if not cfg.skins then
		return
	end
	local function parts(a, b)
		local out = {}
		for _, n in { a, b } do
			local p = model:FindFirstChild(n)
			if p then
				table.insert(out, p)
			end
		end
		return out
	end
	local body = {
		head = model:FindFirstChild("Head"),
		upper = model:FindFirstChild("UpperTorso"),
		lower = model:FindFirstChild("LowerTorso"),
		foreArms = parts("LeftLowerArm", "RightLowerArm"),
		thighs = parts("LeftUpperLeg", "RightUpperLeg"),
		shins = parts("LeftLowerLeg", "RightLowerLeg"),
	}
	if not (body.head and body.upper and body.lower) then
		return
	end
	for slot, makers in BY_SLOT do
		local make = makers[cfg.skins[slot]]
		-- a sari already covers the legs
		if make and not (slot == "bottom" and cfg.top == "sari") then
			make(model, body)
		end
	end
end

return Skins
