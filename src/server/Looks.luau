-- Mix-and-match character looks for R15 NPCs: dozens of combinations of builds, outfits,
-- headwear, hair and beards. Everyone is always decently covered (dhoti, shorts or trousers at minimum).
local Looks = {}

local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local function pick(t)
	return t[math.random(#t)]
end
local function chance(p)
	return math.random() < p
end

local SKINS = { C(92, 58, 32), C(110, 70, 40), C(141, 85, 36), C(165, 105, 58), C(190, 128, 72), C(214, 160, 100), C(235, 185, 125) }
local BRIGHT = { C(220, 70, 60), C(60, 120, 210), C(240, 190, 50), C(70, 170, 110), C(230, 120, 40), C(160, 80, 190), C(235, 100, 150), C(40, 160, 170) }
local MUTED = { C(120, 110, 100), C(150, 130, 105), C(95, 105, 115), C(135, 100, 90), C(105, 120, 100), C(160, 150, 130) }
local DARK = { C(30, 30, 35), C(45, 40, 45), C(25, 30, 45), C(50, 30, 30) }
local WHITES = { C(245, 245, 240), C(235, 230, 215), C(225, 225, 230) }
local HAIR = { C(20, 18, 18), C(40, 28, 22), C(60, 45, 35), C(110, 110, 112), C(205, 205, 205) }
local SARIS = { C(200, 40, 70), C(230, 140, 30), C(40, 140, 120), C(120, 50, 150), C(30, 90, 170), C(220, 190, 40), C(235, 90, 130) }
local TURBANS = { C(230, 120, 30), C(200, 40, 50), C(240, 240, 235), C(40, 90, 170), C(240, 200, 60), C(40, 140, 100), C(150, 60, 160) }

local function attach(model, part, size, color, offset, shape, material, transparency)
	if not part then
		return nil
	end
	local p = Instance.new("Part")
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	if transparency then
		p.Transparency = transparency
	end
	p.CanCollide = false
	p.Massless = true
	p.CastShadow = false
	p.CFrame = part.CFrame * offset
	local w = Instance.new("WeldConstraint")
	w.Part0 = part
	w.Part1 = p
	w.Parent = p
	p.Parent = model
	return p
end
local BALL = Enum.PartType.Ball
local FAB = Enum.Material.Fabric

-- ===== random looks =====
local ROLE_MAKERS = {}

local function base()
	return {
		skin = pick(SKINS),
		build = pick({ "thin", "thin", "average", "average", "average", "heavy", "heavy", "veryheavy" }),
		height = 0.92 + math.random() * 0.2,
		hairy = chance(0.2),
		teeth = chance(0.2), -- missing front teeth
		glasses = chance(0.1),
	}
end

local function civilian(feminine)
	local c = base()
	if feminine then
		c.top, c.topColor = "sari", pick(SARIS)
		c.blouse = pick(BRIGHT)
		c.bottom = "sari"
		c.hair = pick({ "long", "long", "bun" })
		c.hairColor = pick(HAIR)
		c.head = chance(0.25) and "scarf" or "none"
		c.headColor = pick(SARIS)
		c.beard = "none"
	else
		c.top = pick({ "shirt", "shirt", "kurta", "vest", "shirtless" })
		c.topColor = pick(BRIGHT)
		c.bottom = pick({ "trousers", "trousers", "dhoti", "shorts" })
		c.bottomColor = c.bottom == "dhoti" and pick(WHITES) or pick(DARK)
		c.hair = pick({ "short", "short", "none", "bald" })
		c.hairColor = pick(HAIR)
		c.head = pick({ "none", "none", "turban", "cap", "cap" })
		c.headColor = pick(TURBANS)
		c.beard = pick({ "none", "none", "stubble", "mustache", "mustache", "full", "big" })
		if c.head == "turban" and chance(0.5) then
			c.beard = pick({ "full", "big", "long" })
		end
		if chance(0.08) then
			c.hair, c.beard = "dreads", pick({ "full", "big", "long" })
		end
	end
	c.beardColor = pick(HAIR)
	return c
end

ROLE_MAKERS.citizen = function()
	return civilian(chance(0.4))
end
ROLE_MAKERS.vendor = function()
	local c = civilian(chance(0.25))
	if c.top ~= "sari" then
		c.top = pick({ "vest", "shirt", "kurta" })
		c.topColor = pick(WHITES)
		c.beard = pick({ "mustache", "mustache", "full", "stubble" })
		c.head = pick({ "cap", "turban", "none" })
	end
	return c
end
ROLE_MAKERS.shopkeeper = function()
	local c = civilian(chance(0.3))
	c.glasses = chance(0.4)
	if c.top ~= "sari" then
		c.top = pick({ "shirt", "kurta" })
		c.build = pick({ "average", "heavy" })
	end
	return c
end
ROLE_MAKERS.beggar = function()
	local c = civilian(chance(0.35))
	c.build = pick({ "thin", "thin", "average" })
	if c.top ~= "sari" then
		c.top = pick({ "shirt", "vest" })
		c.topColor = pick(MUTED)
		c.bottom = pick({ "dhoti", "shorts" })
		c.bottomColor = pick(MUTED)
		c.beard = pick({ "stubble", "full", "long" })
	else
		c.topColor = pick(MUTED)
	end
	return c
end
ROLE_MAKERS.thug = function()
	local c = base()
	c.top = pick({ "vest", "shirt", "shirtless" })
	c.topColor = pick(DARK)
	c.bottom = pick({ "trousers", "shorts" })
	c.bottomColor = pick(DARK)
	c.hair = pick({ "short", "bald" })
	c.hairColor = pick(HAIR)
	c.head = pick({ "bandana", "cap", "none" })
	c.headColor = pick({ C(200, 30, 40), C(30, 30, 35), C(40, 60, 150) })
	c.beard = pick({ "stubble", "mustache", "full", "big" })
	c.beardColor = pick(HAIR)
	c.sunglasses = true
	c.chain = chance(0.7)
	c.build = pick({ "average", "heavy", "heavy", "veryheavy" })
	c.hairy = chance(0.4)
	return c
end
ROLE_MAKERS.gangleader = function()
	local c = ROLE_MAKERS.thug()
	c.chain = true
	c.height = 1.1
	c.head = "cap"
	c.headColor = C(25, 25, 30)
	c.build = "heavy"
	c.top = "shirt"
	c.topColor = C(120, 20, 30)
	return c
end
ROLE_MAKERS.pickpocket = function()
	local c = base()
	c.top, c.topColor = "shirt", C(50, 50, 62)
	c.bottom, c.bottomColor = "trousers", C(35, 35, 45)
	c.head, c.headColor = "cap", C(60, 60, 72)
	c.hair, c.hairColor = "short", pick(HAIR)
	c.beard, c.beardColor = "stubble", pick(HAIR)
	c.build = "thin"
	return c
end
ROLE_MAKERS.sadhu = function()
	local c = base()
	local ochre = pick({ C(215, 130, 30), C(190, 110, 40), C(225, 160, 50) })
	c.top, c.topColor = "wrap", ochre
	c.bottom, c.bottomColor = "dhoti", ochre
	c.hair, c.hairColor = "dreads", pick({ C(90, 90, 92), C(200, 200, 200), C(40, 30, 25) })
	c.beard, c.beardColor = "long", c.hairColor
	c.beads = true
	c.build = pick({ "thin", "average" })
	c.skin = pick({ SKINS[3], SKINS[4], SKINS[5] })
	return c
end
ROLE_MAKERS.kid = function()
	local c = civilian(false)
	c.beard, c.hair, c.head = "none", "short", pick({ "cap", "none" })
	c.build = "thin"
	c.height = 0.7
	return c
end

ROLE_MAKERS.police = function()
	local c = base()
	local khaki = C(176, 150, 96)
	c.top, c.topColor = "shirt", khaki
	c.bottom, c.bottomColor = "trousers", C(120, 100, 62)
	c.head, c.headColor = "cap", khaki
	c.hair, c.hairColor = "short", C(25, 22, 20)
	c.beard, c.beardColor = "mustache", C(25, 22, 20)
	c.build = pick({ "heavy", "veryheavy", "veryheavy", "veryheavy" })
	c.height = 1.02 + math.random() * 0.1
	return c
end
function Looks.random(role)
	local maker = ROLE_MAKERS[role] or ROLE_MAKERS.citizen
	return maker()
end

-- ===== dressing =====
local WIDTH = { thin = { 0.78, 0.8 }, average = { 1, 1 }, heavy = { 1.2, 1.25 }, veryheavy = { 1.38, 1.5 } }

function Looks.dress(model, cfg, catalogMode)
	local function part(name)
		return model:FindFirstChild(name)
	end
	local function color(name, c)
		local p = part(name)
		if p then
			p.Color = c
		end
	end
	local skin = cfg.skin
	local head, upper, lower = part("Head"), part("UpperTorso"), part("LowerTorso")
	local sides = { "Left", "Right" }

	-- body shape
	local hum = model:FindFirstChildOfClass("Humanoid")
	local w = WIDTH[cfg.build] or WIDTH.average
	if hum then
		local bw, bd = hum:FindFirstChild("BodyWidthScale"), hum:FindFirstChild("BodyDepthScale")
		if bw then
			bw.Value = w[1]
		end
		if bd then
			bd.Value = w[2]
		end
	end

	if catalogMode then
		-- real catalog items dress this character; the underlay guarantees coverage if any of them failed to load
		Looks.underlay(model, cfg, model:GetAttribute("MSBShirt") == true, model:GetAttribute("MSBPants") == true)
		local up = part("UpperTorso")
		local ownExtra = cfg.skins and (cfg.skins.extra or cfg.skins.top) -- Skins draws these
		if cfg.chain and up and not ownExtra then
			for i = 0, 7 do
				local a = i / 8 * math.pi
				attach(model, up, Vector3.new(0.22, 0.22, 0.22), C(240, 200, 60), CFrame.new(math.cos(a) * 0.6, 0.5 - math.sin(a) * 0.5, -0.58), BALL, Enum.Material.Metal)
			end
		end
		if cfg.beads and up and not ownExtra then
			for i = 0, 8 do
				local a = i / 9 * math.pi
				attach(model, up, Vector3.new(0.2, 0.2, 0.2), C(110, 70, 40), CFrame.new(math.cos(a) * 0.6, 0.55 - math.sin(a) * 0.55, -0.58), BALL)
			end
		end
		return cfg.height or 1
	end

	-- equipped wardrobe items are drawn by Skins, so leave out the plain versions underneath
	local fullCfg = cfg
	if cfg.skins then
		cfg = table.clone(cfg)
		if cfg.skins.head then
			cfg.head = "none"
		end
		if cfg.skins.extra or cfg.skins.top then
			cfg.chain, cfg.beads = false, false
		end
		if require(script.Parent.Skins).hasGlasses(cfg.skins) then
			cfg.sunglasses, cfg.glasses = false, false
		end
	end

	-- skin everywhere first
	color("Head", skin)
	for _, n in { "UpperTorso", "LowerTorso" } do
		color(n, skin)
	end
	for _, s in sides do
		for _, n in { "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot" } do
			color(s .. n, skin)
		end
	end
	for _, s in sides do
		color(s .. "Foot", C(70, 50, 40)) -- sandals
	end

	-- top
	local tc = cfg.topColor or C(200, 200, 200)
	if cfg.top == "shirt" or cfg.top == "kurta" then
		color("UpperTorso", tc)
		for _, s in sides do
			color(s .. "UpperArm", tc)
			color(s .. "LowerArm", tc)
		end
		if cfg.top == "kurta" then
			attach(model, lower, Vector3.new(2.1, 2.2, 1.15), tc, CFrame.new(0, -0.9, 0), nil, FAB)
		end
	elseif cfg.top == "vest" then
		color("UpperTorso", chance(0.5) and C(240, 240, 235) or tc)
	elseif cfg.top == "wrap" then
		color("UpperTorso", tc)
		for _, s in sides do
			color(s .. "UpperArm", tc)
		end
		attach(model, upper, Vector3.new(0.7, 2.1, 1.25), C(235, 230, 215), CFrame.new(0.5, -0.1, 0), nil, FAB) -- shoulder cloth
	elseif cfg.top == "sari" then
		color("UpperTorso", cfg.blouse or tc)
		color("LowerTorso", tc)
		attach(model, upper, Vector3.new(0.7, 2.2, 1.25), tc, CFrame.new(-0.55, -0.2, 0), nil, FAB) -- draped over the shoulder
		attach(model, lower, Vector3.new(2.15, 2.6, 1.2), tc, CFrame.new(0, -1.5, 0), nil, FAB) -- long wrapped skirt
	elseif cfg.top == "shirtless" then
		if cfg.hairy then
			attach(model, upper, Vector3.new(1.3, 1, 0.05), C(30, 22, 18), CFrame.new(0, 0.3, -0.52), nil, FAB, 0.15)
		end
		if cfg.build == "heavy" or cfg.build == "veryheavy" then
			attach(model, lower, Vector3.new(2.3, 1.7, 1.3), skin, CFrame.new(0, 0.5, -0.1), BALL)
		end
	end
	if cfg.build == "veryheavy" and cfg.top ~= "shirtless" and cfg.top ~= "sari" then
		attach(model, lower, Vector3.new(2.4, 1.8, 1.4), tc, CFrame.new(0, 0.5, -0.1), BALL, FAB)
	end

	-- bottoms: always covered
	local bc = cfg.bottomColor or C(50, 50, 80)
	if cfg.bottom == "trousers" then
		color("LowerTorso", bc)
		for _, s in sides do
			color(s .. "UpperLeg", bc)
			color(s .. "LowerLeg", bc)
		end
	elseif cfg.bottom == "dhoti" then
		color("LowerTorso", bc)
		attach(model, lower, Vector3.new(2.15, 2.3, 1.25), bc, CFrame.new(0, -1.1, 0), nil, FAB)
		for _, s in sides do
			color(s .. "UpperLeg", bc)
		end
	elseif cfg.bottom == "shorts" then
		color("LowerTorso", bc)
		for _, s in sides do
			color(s .. "UpperLeg", bc)
		end
	end

	-- head / hair / headwear
	if head then
		if cfg.hair == "short" then
			attach(model, head, Vector3.new(1.35, 0.4, 1.35), cfg.hairColor, CFrame.new(0, 0.5, 0.05))
		elseif cfg.hair == "long" then
			attach(model, head, Vector3.new(1.35, 0.4, 1.35), cfg.hairColor, CFrame.new(0, 0.5, 0.05))
			attach(model, head, Vector3.new(1.3, 2.3, 0.35), cfg.hairColor, CFrame.new(0, -0.6, 0.55))
		elseif cfg.hair == "bun" then
			attach(model, head, Vector3.new(1.35, 0.4, 1.35), cfg.hairColor, CFrame.new(0, 0.5, 0.05))
			attach(model, head, Vector3.new(0.7, 0.7, 0.7), cfg.hairColor, CFrame.new(0, 0.95, 0.35), BALL)
		elseif cfg.hair == "dreads" then
			attach(model, head, Vector3.new(1.35, 0.4, 1.35), cfg.hairColor, CFrame.new(0, 0.5, 0.05))
			for i = 0, 9 do
				local a = i / 10 * math.pi * 2
				local len = 1.8 + (i % 3) * 0.6
				attach(model, head, Vector3.new(0.2, len, 0.2), cfg.hairColor, CFrame.new(math.cos(a) * 0.62, 0.3 - len / 2, math.sin(a) * 0.62 + 0.05), nil, FAB)
			end
		end
		local hc = cfg.headColor or C(230, 120, 30)
		if cfg.head == "turban" then
			attach(model, head, Vector3.new(1.6, 0.9, 1.6), hc, CFrame.new(0, 0.55, 0), BALL, FAB)
			attach(model, head, Vector3.new(1.35, 0.75, 1.35), hc, CFrame.new(0, 1.05, 0), BALL, FAB)
			attach(model, head, Vector3.new(0.5, 0.5, 0.5), hc, CFrame.new(0.5, 0.85, -0.5), BALL, FAB)
		elseif cfg.head == "cap" then
			attach(model, head, Vector3.new(1.4, 0.5, 1.4), hc, CFrame.new(0, 0.65, 0))
			attach(model, head, Vector3.new(1.4, 0.12, 0.6), hc, CFrame.new(0, 0.5, -0.85))
		elseif cfg.head == "bandana" then
			attach(model, head, Vector3.new(1.4, 0.35, 1.4), hc, CFrame.new(0, 0.35, 0), nil, FAB)
		elseif cfg.head == "scarf" then
			attach(model, head, Vector3.new(1.5, 0.5, 1.5), hc, CFrame.new(0, 0.55, 0.05), BALL, FAB)
			attach(model, head, Vector3.new(1.4, 1.3, 0.3), hc, CFrame.new(0, -0.1, 0.6), nil, FAB)
		end
		local bcl = cfg.beardColor or C(30, 25, 22)
		if cfg.beard == "stubble" then
			attach(model, head, Vector3.new(1.15, 0.5, 0.2), bcl, CFrame.new(0, -0.35, -0.5), nil, FAB, 0.45)
		elseif cfg.beard == "mustache" then
			attach(model, head, Vector3.new(0.85, 0.2, 0.2), bcl, CFrame.new(0, -0.15, -0.62), nil, FAB)
		elseif cfg.beard == "full" then
			attach(model, head, Vector3.new(1.3, 1.1, 0.9), bcl, CFrame.new(0, -0.4, -0.3), BALL, FAB)
		elseif cfg.beard == "big" then
			attach(model, head, Vector3.new(1.5, 1.7, 1.0), bcl, CFrame.new(0, -0.7, -0.3), BALL, FAB)
			attach(model, head, Vector3.new(0.9, 0.2, 0.2), bcl, CFrame.new(0, -0.15, -0.62), nil, FAB)
		elseif cfg.beard == "long" then
			attach(model, head, Vector3.new(1.4, 2.4, 0.9), bcl, CFrame.new(0, -1.2, -0.3), BALL, FAB)
			attach(model, head, Vector3.new(0.9, 0.2, 0.2), bcl, CFrame.new(0, -0.15, -0.62), nil, FAB)
		end
		if cfg.glasses then
			attach(model, head, Vector3.new(1.2, 0.3, 0.1), C(30, 30, 35), CFrame.new(0, 0.1, -0.62), nil, nil, 0.3)
		end
		if cfg.sunglasses then
			attach(model, head, Vector3.new(1.25, 0.3, 0.12), C(10, 10, 12), CFrame.new(0, 0.1, -0.62))
		end
		if cfg.teeth then
			attach(model, head, Vector3.new(0.5, 0.12, 0.05), C(245, 245, 235), CFrame.new(0, -0.28, -0.62))
			attach(model, head, Vector3.new(0.12, 0.13, 0.06), C(20, 10, 10), CFrame.new(0.05, -0.28, -0.63))
		end
	end
	if cfg.hairy then
		for _, s in sides do
			attach(model, part(s .. "UpperArm"), Vector3.new(0.35, 0.8, 0.35), C(35, 25, 20), CFrame.new(0, 0, 0), nil, FAB, 0.5)
		end
	end
	if cfg.chain then
		for i = 0, 7 do
			local a = i / 8 * math.pi
			attach(model, upper, Vector3.new(0.22, 0.22, 0.22), C(240, 200, 60), CFrame.new(math.cos(a) * 0.6, 0.5 - math.sin(a) * 0.5, -0.58), BALL, Enum.Material.Metal)
		end
	end
	if cfg.beads then
		for i = 0, 8 do
			local a = i / 9 * math.pi
			attach(model, upper, Vector3.new(0.2, 0.2, 0.2), C(110, 70, 40), CFrame.new(math.cos(a) * 0.6, 0.55 - math.sin(a) * 0.55, -0.58), BALL)
		end
	end
	if fullCfg.skins then
		require(script.Parent.Skins).apply(model, fullCfg)
	end
	return cfg.height or 1
end

-- ===== guaranteed clothing =====
-- Catalog clothing can silently fail to load (bad id, asset not available to this account/experience,
-- layered item rejected), which leaves a bare skin-colored body. This procedural layer sits UNDER any real
-- clothes (colored torso/thighs/legs plus cloth panels) so nobody is ever shown without clothes.
-- state: { shirt = bool, pants = bool } = whether real catalog clothing actually loaded.
function Looks.clothingState(model)
	local shirt, pants = false, false
	local checks = {}
	for _, d in model:GetChildren() do
		if d:IsA("Shirt") and d.ShirtTemplate ~= "" then
			shirt = true
			table.insert(checks, d)
		elseif d:IsA("Pants") and d.PantsTemplate ~= "" then
			pants = true
			table.insert(checks, d)
		elseif d:IsA("Accessory") and d:FindFirstChildWhichIsA("WrapLayer", true) then
			shirt = true -- layered tee
		end
	end
	if #checks > 0 then
		-- an asset that fails to fetch leaves a blank texture: count it as missing
		local ok, CP = pcall(game.GetService, game, "ContentProvider")
		if ok then
			pcall(function()
				CP:PreloadAsync(checks, function(_, status)
					if status ~= Enum.AssetFetchStatus.Success then
						for _, c in checks do
							if c:IsA("Shirt") then
								shirt = false
							elseif c:IsA("Pants") then
								pants = false
							end
						end
					end
				end)
			end)
		end
	end
	return shirt, pants
end

function Looks.underlay(model, cfg, hasShirt, hasPants)
	for _, old in model:GetChildren() do
		if old:IsA("BasePart") and old.Name == "MSBCloth" then
			old:Destroy()
		end
	end
	local function part(n)
		return model:FindFirstChild(n)
	end
	local function color(n, c)
		local p = part(n)
		if p then
			p.Color = c
		end
	end
	local sides = { "Left", "Right" }
	local upper, lower = part("UpperTorso"), part("LowerTorso")
	local skins = cfg.skins or {} -- Skins draws the cloth for equipped items
	hasShirt = hasShirt or skins.top ~= nil
	hasPants = hasPants or skins.bottom ~= nil or (cfg.top == "sari" and skins.top ~= nil)
	local function cloth(host, size, c, offset, shape)
		if host then
			attach(model, host, size, c, offset, shape, FAB).Name = "MSBCloth"
		end
	end
	local top = cfg.top or "shirt"
	local tc = cfg.topColor or C(200, 200, 200)
	local bottom = cfg.bottom or "trousers"
	local bc = cfg.bottomColor or C(50, 50, 80)
	if top == "sari" then
		bottom = "sari"
	end
	-- top: everyone except an explicit shirtless look gets a covered torso
	if top ~= "shirtless" then
		color("UpperTorso", top == "sari" and (cfg.blouse or tc) or tc)
		if top ~= "vest" and top ~= "sari" then
			for _, s in sides do
				color(s .. "UpperArm", tc)
			end
		end
		if not hasShirt then
			if top == "kurta" then
				cloth(lower, Vector3.new(2.1, 2.2, 1.15), tc, CFrame.new(0, -0.9, 0))
			elseif top == "wrap" then
				cloth(upper, Vector3.new(0.7, 2.1, 1.25), C(235, 230, 215), CFrame.new(0.5, -0.1, 0))
			elseif top == "sari" then
				cloth(upper, Vector3.new(0.7, 2.2, 1.25), tc, CFrame.new(-0.55, -0.2, 0))
			end
		end
	end
	-- bottoms: ALWAYS covered, at least shorts-length
	color("LowerTorso", bottom == "sari" and tc or bc)
	local bcol = bottom == "sari" and tc or bc
	for _, s in sides do
		color(s .. "UpperLeg", bcol)
		if bottom == "trousers" or bottom == "dhoti" or bottom == "sari" then
			color(s .. "LowerLeg", bcol)
		end
	end
	if not hasPants then
		if bottom == "dhoti" then
			cloth(lower, Vector3.new(2.15, 2.3, 1.25), bc, CFrame.new(0, -1.1, 0))
		elseif bottom == "sari" then
			cloth(lower, Vector3.new(2.15, 2.6, 1.2), tc, CFrame.new(0, -1.5, 0))
		end
	end
end

-- Generic outfit for a character that has no look config yet (e.g. a player still in the creator).
function Looks.fallbackOutfit(model)
	if not model:GetAttribute("MSBFallbackSkin") then
		model:SetAttribute("MSBFallbackSkin", true)
	end
	Looks.underlay(model, { top = "shirt", topColor = C(70, 120, 170), bottom = "trousers", bottomColor = C(45, 45, 60) }, false, false)
end

return Looks
