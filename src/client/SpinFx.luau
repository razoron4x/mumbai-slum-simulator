-- The spin show. Instead of a strip of boxes, the dealer hovers and channels while the prize cards
-- spiral around them with aura, lightning and shockwaves. Higher rarity = longer, louder, bigger.
-- Everything here is client-side and temporary; the server already decided the prize.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Icons = require(ReplicatedStorage.Shared.Icons)
local UI = require(script.Parent.UI)
local Anim = require(script.Parent.Anim)

local lp = Players.LocalPlayer
local C = Color3.fromRGB
local SpinFx = {}

local TIER_NAMES = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }
local TIER_WORD = { "COMMON", "UNCOMMON", "RARE", "EPIC", "LEGENDARY" }
local TIER_COLOR = {
	C(225, 225, 235), C(90, 230, 120), C(70, 160, 255), C(200, 95, 255), C(255, 200, 50),
}
local TIER_DARK = {
	C(55, 55, 66), C(20, 70, 38), C(18, 44, 100), C(60, 22, 98), C(105, 70, 8),
}
SpinFx.tierColor = TIER_COLOR
SpinFx.tierDark = TIER_DARK
SpinFx.tierWord = TIER_WORD

-- per tier: total orbit seconds, number of cards, bolts per second, shockwaves, camera sweep
local SHOW = {
	{ orbit = 2.2, cards = 6, bolts = 0, rings = 1, sweep = 0, shake = 0, rate = 18 },
	{ orbit = 2.8, cards = 7, bolts = 0, rings = 1, sweep = 0.15, shake = 0.1, rate = 30 },
	{ orbit = 3.4, cards = 8, bolts = 7, rings = 2, sweep = 0.4, shake = 0.35, rate = 50 },
	{ orbit = 4.2, cards = 10, bolts = 16, rings = 3, sweep = 0.8, shake = 0.7, rate = 90 },
	{ orbit = 5.4, cards = 12, bolts = 30, rings = 5, sweep = 1.3, shake = 1.2, rate = 150 },
}

local function make(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end

local function sfx(id, vol, speed)
	if UI.sfxVolume <= 0 then
		return
	end
	local s = make("Sound", { SoundId = id, Volume = (vol or 0.8) * UI.sfxVolume, PlaybackSpeed = speed or 1 }, workspace)
	s:Play()
	Debris:AddItem(s, 6)
end

-- ===== icon tile used on 3D cards and UI (image if one was uploaded, else a built tile with the emoji)
function SpinFx.iconTile(parent, iconKey, emoji, tier, size)
	local id = Icons.get(iconKey)
	local col = TIER_COLOR[tier or 1]
	local frame = make("Frame", { Size = size or UDim2.fromScale(1, 1), BackgroundColor3 = TIER_DARK[tier or 1], BorderSizePixel = 0 }, parent)
	make("UICorner", { CornerRadius = UDim.new(0.18, 0) }, frame)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(TIER_DARK[tier or 1]:Lerp(Color3.new(1, 1, 1), 0.18), TIER_DARK[tier or 1]:Lerp(Color3.new(0, 0, 0), 0.35)) }, frame)
	make("UIStroke", { Color = col, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, frame)
	-- soft glow disc behind the art
	local glow = make("Frame", { Size = UDim2.fromScale(0.7, 0.7), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = col, BackgroundTransparency = 0.78, BorderSizePixel = 0 }, frame)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, glow)
	if id then
		make("ImageLabel", { Size = UDim2.fromScale(0.86, 0.86), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Image = id, ScaleType = Enum.ScaleType.Fit }, frame)
	else
		make("TextLabel", { Size = UDim2.fromScale(0.8, 0.8), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Text = emoji or "?", TextScaled = true, Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1, 1, 1) }, frame)
	end
	return frame
end

local function ease(u)
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

local function findDealer(focus, name)
	local ok, parts = pcall(function()
		return workspace:GetPartBoundsInRadius(focus, 7)
	end)
	if not ok then
		return nil
	end
	for _, part in parts do
		local m = part:FindFirstAncestorOfClass("Model")
		while m do
			if m.Name == name then
				return m
			end
			m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model")
		end
	end
	return nil
end

local function bolt(fx, a, b, color, width)
	local p1 = make("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one * 0.2, Position = a }, fx)
	local p2 = make("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one * 0.2, Position = b }, fx)
	local a1 = make("Attachment", {}, p1)
	local a2 = make("Attachment", {}, p2)
	make("Beam", {
		Attachment0 = a1, Attachment1 = a2, Color = ColorSequence.new(Color3.new(1, 1, 1):Lerp(color, 0.55)),
		Width0 = width, Width1 = width * 0.6, Segments = 14, CurveSize0 = (math.random() - 0.5) * 8, CurveSize1 = (math.random() - 0.5) * 8,
		LightEmission = 1, LightInfluence = 0, FaceCamera = true, Transparency = NumberSequence.new(0.05),
	}, p1)
	Debris:AddItem(p1, 0.08)
	Debris:AddItem(p2, 0.08)
end

local function emitter(parent, color, rate, props)
	local e = make("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(color, Color3.new(1, 1, 1):Lerp(color, 0.4)),
		LightEmission = 1, LightInfluence = 0, Rate = rate,
		Lifetime = NumberRange.new(0.9, 1.8), Speed = NumberRange.new(3, 9),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0.2), NumberSequenceKeypoint.new(1, 1) }),
		SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 4, 0), Drag = 1.5,
	}, parent)
	for k, v in props or {} do
		e[k] = v
	end
	return e
end

local function ring(fx, pos, color, maxSize, secs, thick)
	local r = make("Part", {
		Shape = Enum.PartType.Cylinder, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
		Material = Enum.Material.Neon, Color = color, Size = Vector3.new(thick or 0.4, 2, 2),
		CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 0.1,
	}, fx)
	TweenService:Create(r, TweenInfo.new(secs, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.1, maxSize, maxSize), Transparency = 1 }):Play()
	Debris:AddItem(r, secs + 0.1)
end

local function run(info, ctx)
	local tier = math.clamp(info.tier or 1, 1, 5)
	local S = SHOW[tier]
	local col = TIER_COLOR[tier]
	local cam = workspace.CurrentCamera
	local focus = info.focus
	local origCF, origFov = cam.CFrame, cam.FieldOfView
	ctx.cam, ctx.fov = true, origFov

	local fx = make("Folder", { Name = "SpinFx" }, workspace)
	ctx.fx = fx
	if info.demo then -- recording mode: hide every other screen gui while the show runs
		ctx.hidden = {}
		for _, g in lp:WaitForChild("PlayerGui"):GetChildren() do
			if g:IsA("ScreenGui") and g.Enabled then
				g.Enabled = false
				table.insert(ctx.hidden, g)
			end
		end
	end
	local gui = make("ScreenGui", { Name = "SpinFxGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60 }, lp:WaitForChild("PlayerGui"))
	ctx.gui = gui

	-- ground height under the dealer
	local ground = focus.Y - 3
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { lp.Character }
	local hit = workspace:Raycast(focus + Vector3.new(0, 3, 0), Vector3.new(0, -30, 0), rp)
	if hit then
		ground = hit.Position.Y
	end
	local base = Vector3.new(focus.X, ground, focus.Z)
	local CENTER = base + Vector3.new(0, 11.5, 0)

	-- the prize banner stands between the dealer and the camera: hide it for the show
	ctx.banner = {}
	local bp = info.id and workspace:FindFirstChild("Banner_" .. info.id)
	if bp then
		for _, g in bp:GetChildren() do
			if g:IsA("SurfaceGui") and g.Enabled then
				g.Enabled = false
				table.insert(ctx.banner, g)
			end
		end
		bp.LocalTransparencyModifier = 1
		table.insert(ctx.banner, bp)
	end

	-- dealer: hover and channel
	local dealer = (info.model and info.model.Parent) and info.model or findDealer(focus, info.name or "")
	local dealerHome = dealer and dealer:GetPivot()
	ctx.dealer, ctx.dealerHome = dealer, dealerHome
	local sadhu = info.kind == "guru" or info.kind == "ability"
	local hover = sadhu and 3.6 or 1.4

	-- lighting punch
	local cc = make("ColorCorrectionEffect", { Saturation = 0, Contrast = 0, Brightness = 0, TintColor = Color3.new(1, 1, 1) }, Lighting)
	local bloom = make("BloomEffect", { Intensity = 0.4, Size = 24, Threshold = 1 }, Lighting)
	ctx.fxl = { cc, bloom }

	-- letterbox + vignette + skip
	local top = make("Frame", { Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, gui)
	local bot = make("Frame", { Size = UDim2.fromScale(1, 0), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, gui)
	local bars = TweenInfo.new(0.5, Enum.EasingStyle.Quad)
	TweenService:Create(top, bars, { Size = UDim2.fromScale(1, 0.09) }):Play()
	TweenService:Create(bot, bars, { Size = UDim2.fromScale(1, 0.09) }):Play()
	local dim = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0 }, gui)
	if tier >= 3 then
		TweenService:Create(dim, TweenInfo.new(0.8), { BackgroundTransparency = tier == 5 and 0.45 or 0.7 }):Play()
	end
	local flash = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 20 }, gui)
	local skipped = false
	local skip = make("TextButton", { Size = UDim2.fromOffset(110, 34), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16), BackgroundColor3 = C(20, 16, 14), BackgroundTransparency = 0.25, Text = "SKIP  ›", TextColor3 = C(235, 235, 235), TextSize = 16, Font = Enum.Font.GothamBold, ZIndex = 30 }, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, skip)
	skip.Activated:Connect(function()
		skipped = true
	end)

	-- aura source (invisible) + ground runes + light column
	local src = make("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(4, 5, 4), Position = base + Vector3.new(0, 4.5, 0) }, fx)
	local aura = emitter(src, col, S.rate, { Shape = Enum.ParticleEmitterShape.Cylinder, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward })
	local runes = {}
	for layer = 1, 2 do
		local n = layer == 1 and 14 or 20
		for i = 1, n do
			local r = make("Part", {
				Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Material = Enum.Material.Neon,
				Color = layer == 1 and col or Color3.new(1, 1, 1):Lerp(col, 0.5), Size = layer == 1 and Vector3.new(0.9, 0.2, 2.2) or Vector3.new(0.5, 0.2, 0.5), Transparency = 0.15,
			}, fx)
			table.insert(runes, { part = r, i = i, n = n, layer = layer })
		end
	end
	local column
	if tier >= 3 then
		column = make("Part", {
			Shape = Enum.PartType.Cylinder, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Material = Enum.Material.Neon,
			Color = col, Transparency = 1, Size = Vector3.new(40, 0.2, 0.2), CFrame = CFrame.new(base + Vector3.new(0, 20, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		}, fx)
		TweenService:Create(column, TweenInfo.new(S.orbit * 0.8, Enum.EasingStyle.Quad), { Transparency = tier == 5 and 0.55 or 0.72, Size = Vector3.new(40, tier == 5 and 5 or 3, tier == 5 and 5 or 3) }):Play()
	end

	-- orbiting prize cards
	local pool, seen = {}, { [info.winner.icon or info.winner.emoji] = true }
	for _, c in info.cards or {} do
		local key = c.icon or c.emoji
		if not seen[key] then
			seen[key] = true
			table.insert(pool, c)
		end
	end
	for i = #pool, 2, -1 do
		local j = math.random(i)
		pool[i], pool[j] = pool[j], pool[i]
	end
	local cards = {}
	for i = 1, math.min(#pool, S.cards - 1) do
		cards[i] = pool[i]
	end
	table.insert(cards, math.random(#cards + 1), info.winner)
	local orbs, winnerOrb = {}, nil
	for i, c in cards do
		local p = make("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, Position = CENTER }, fx)
		local bb = make("BillboardGui", { Size = UDim2.fromScale(5, 5), AlwaysOnTop = false, LightInfluence = 0, MaxDistance = 400 }, p)
		SpinFx.iconTile(bb, c.icon, c.emoji, c.tier or 1)
		local a0 = make("Attachment", { Position = Vector3.new(0, 0.9, 0) }, p)
		local a1 = make("Attachment", { Position = Vector3.new(0, -0.9, 0) }, p)
		make("Trail", {
			Attachment0 = a0, Attachment1 = a1, Lifetime = 0.45, LightEmission = 1, LightInfluence = 0,
			Color = ColorSequence.new(TIER_COLOR[c.tier or 1]), Transparency = NumberSequence.new(0.2, 1),
		}, p)
		local orb = { part = p, bb = bb, a = (i / #cards) * math.pi * 2, k = i, winner = c == info.winner }
		if orb.winner then
			winnerOrb = orb
		end
		table.insert(orbs, orb)
	end

	local orbitT, convT = S.orbit, 0.6
	local total = orbitT + convT
	local t0 = os.clock()
	local lastBolt, lastTick, tickN = 0, 0, 0
	local shake = 0
	local last = t0
	local fovPunched = false

	local function frame(t, dt)
		local u = math.clamp(t / orbitT, 0, 1)
		local cu = math.clamp((t - orbitT) / convT, 0, 1)

		-- camera
		local blend = ease(t / 0.7)
		local th = S.sweep * (t / total - 0.4)
		local dist = 23 - 6 * ease(t / total)
		local h = 6.5 + (tier == 5 and 6 * ease(t / total) or 2.5 * ease(t / total))
		local target = base + Vector3.new(math.sin(th) * dist, h, math.cos(th) * dist)
		local look = CENTER - Vector3.new(0, 3.5 - 3 * cu, 0)
		local cf = CFrame.lookAt(target, look)
		cf = origCF:Lerp(cf, blend)
		if shake > 0.01 then
			cf = cf * CFrame.new((math.random() - 0.5) * shake, (math.random() - 0.5) * shake, 0)
			shake *= math.max(0, 1 - dt * 4)
		end
		cam.CFrame = cf
		cam.FieldOfView = origFov + (fovPunched and 0 or (-8 * u * (tier >= 3 and 1 or 0.3)))

		-- dealer hover + pose
		if dealer and dealerHome then
			local rise = hover * ease(t / 0.9) * (1 - cu * 0.0)
			local bob = math.sin(t * 2.2) * 0.25
			dealer:PivotTo(dealerHome * CFrame.new(0, rise + bob, 0) * CFrame.Angles(0, 0, math.sin(t * 1.3) * 0.02))
			if sadhu and u < 0.6 then
				Anim.pose(dealer, "meditate", t)
			else
				Anim.pose(dealer, "channel", t, 0.5 + 1.5 * u)
			end
		end

		-- runes
		local spinR = t * (1.2 + 3 * u * u)
		for _, r in runes do
			local ang = (r.i / r.n) * math.pi * 2 + spinR * (r.layer == 1 and 1 or -1.4)
			local rad = r.layer == 1 and 7.5 or 10.5
			local pos = base + Vector3.new(math.cos(ang) * rad, 0.3, math.sin(ang) * rad)
			r.part.CFrame = CFrame.lookAt(pos, base + Vector3.new(0, 0.3, 0))
			r.part.Transparency = 0.15 + 0.6 * cu
		end
		aura.Rate = S.rate * (1 + 3 * u * u)

		-- cards
		local ang0 = 1.4 * t + 3 * orbitT * (u ^ 3)
		for _, o in orbs do
			local ang = o.a + ang0
			local radius = (8 - 1.2 * u) * (1 - ease(cu))
			local y = 11.5 + math.sin(ang * 0.5 + o.k) * (1.4 * (1 - cu)) + 1.6 * u * math.sin(o.k)
			local pos = base + Vector3.new(math.cos(ang) * radius, y, math.sin(ang) * radius)
			if cu > 0 then
				pos = pos:Lerp(CENTER, ease(cu))
			end
			o.part.Position = pos
			local grow = 1 + 0.12 * math.sin(t * 6 + o.k)
			if o.winner then
				o.bb.Size = UDim2.fromScale(5 * grow + 5 * ease(cu), 5 * grow + 5 * ease(cu))
			else
				local s = 5 * grow * (1 - ease(cu))
				o.bb.Size = UDim2.fromScale(s, s)
			end
		end

		-- ticking sound that speeds up
		if t - lastTick > math.max(0.05, 0.3 - 0.25 * u) and cu == 0 then
			lastTick = t
			tickN += 1
			sfx(Config.Sounds.coin, 0.35, 0.8 + 0.9 * u + (tier >= 4 and 0.2 or 0))
		end

		-- lightning
		if S.bolts > 0 and t > 0.8 and t - lastBolt > 1 / (S.bolts * (0.5 + u)) then
			lastBolt = t
			local o = orbs[math.random(#orbs)]
			local from = (math.random() < 0.5) and CENTER or (base + Vector3.new(0, 4, 0))
			bolt(fx, from, o.part.Position, col, tier == 5 and 0.55 or 0.3)
			if tier >= 4 and math.random() < 0.5 then
				local ang = math.random() * math.pi * 2
				bolt(fx, CENTER, base + Vector3.new(math.cos(ang) * 11, 0.3, math.sin(ang) * 11), col, 0.35)
			end
		end

		-- grading
		cc.Saturation = 0.15 * u * tier / 3
		cc.Contrast = 0.1 * u
		cc.TintColor = Color3.new(1, 1, 1):Lerp(col, 0.12 * u)
		bloom.Intensity = 0.4 + (0.5 + tier * 0.25) * u
		bloom.Threshold = 1 - 0.18 * u * (tier / 5)
	end

	-- main loop
	while true do
		local now = os.clock()
		local t = now - t0
		local dt = now - last
		last = now
		if skipped or t >= total then
			break
		end
		frame(t, dt)
		RunService.RenderStepped:Wait()
	end

	-- ===== climax
	local function setFlash(a, secs)
		flash.BackgroundTransparency = 1 - a
		TweenService:Create(flash, TweenInfo.new(secs), { BackgroundTransparency = 1 }):Play()
	end
	if not skipped then
		setFlash(tier >= 4 and 1 or 0.8, tier == 5 and 1.4 or 0.7)
		shake = S.shake * 3
		-- punch FOV
		if tier >= 3 then
			cam.FieldOfView = origFov - 10
			TweenService:Create(cam, TweenInfo.new(0.9, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { FieldOfView = origFov + 6 * tier / 5 }):Play()
			fovPunched = true
		end
		for i = 1, S.rings do
			task.delay((i - 1) * 0.12, function()
				ring(fx, CENTER - Vector3.new(0, 7, 0) * (i % 2), col, 30 + 16 * i, 0.9 + 0.1 * i, 0.5)
			end)
		end
		ring(fx, base + Vector3.new(0, 0.4, 0), col, 46, 1.1, 0.6)
		local burst = make("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, Position = CENTER }, fx)
		local be = emitter(burst, col, 0, { Speed = NumberRange.new(16, 34), Lifetime = NumberRange.new(0.8, 1.6), Acceleration = Vector3.new(0, -6, 0), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.8), NumberSequenceKeypoint.new(1, 0) }) })
		be:Emit(25 + tier * 30)
		if tier == 5 then
			for i = 1, 6 do
				task.delay(0.15 * i, function()
					local ang = math.random() * math.pi * 2
					local p = CENTER + Vector3.new(math.cos(ang) * 9, math.random(-3, 6), math.sin(ang) * 9)
					local b2 = make("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, Position = p }, fx)
					local fe = emitter(b2, TIER_COLOR[math.random(2, 5)], 0, { Speed = NumberRange.new(10, 26), Acceleration = Vector3.new(0, -14, 0) })
					fe:Emit(70)
					sfx(Config.Sounds.coin, 0.6, 1.4 + math.random() * 0.6)
				end)
			end
		end
		sfx(Config.Sounds.epic, tier >= 4 and 1.3 or 0.7, tier == 5 and 0.7 or 1.1)
		sfx(Config.Sounds.reveal, 0.8 + 0.1 * tier, tier >= 4 and 0.9 or 1.15)
		if tier >= 4 then
			task.delay(0.2, function()
				sfx("rbxasset://sounds/impact_explosion_03.mp3", 0.9, tier == 5 and 0.7 or 1)
			end)
		end
		for _, o in orbs do
			if not o.winner then
				o.bb.Enabled = false
			end
		end

		-- banner slam for rare and up
		if tier >= 3 then
			local banner = make("TextLabel", {
				Size = UDim2.fromScale(1, 0.2), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), BackgroundTransparency = 1,
				Text = TIER_WORD[tier] .. (tier >= 4 and "!!" or "!"), TextColor3 = col, Font = Enum.Font.FredokaOne, TextScaled = true, TextTransparency = 1, ZIndex = 25,
			}, gui)
			make("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 5 }, banner)
			local sc = make("UIScale", { Scale = 2.6 }, banner)
			TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			TweenService:Create(banner, TweenInfo.new(0.15), { TextTransparency = 0 }):Play()
			local tm = os.clock()
			while os.clock() - tm < (tier == 5 and 1.5 or 1.0) and not skipped do
				cam.CFrame = cam.CFrame * CFrame.new((math.random() - 0.5) * shake, (math.random() - 0.5) * shake, 0)
				shake *= 0.94
				if dealer and dealerHome then
					Anim.pose(dealer, "reveal", os.clock(), (os.clock() - tm) * 4)
					dealer:PivotTo(dealerHome * CFrame.new(0, hover + math.sin(os.clock() * 2.2) * 0.25, 0))
				end
				RunService.RenderStepped:Wait()
			end
			TweenService:Create(banner, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
			Debris:AddItem(banner, 0.2)
		else
			task.wait(0.4)
		end
	end
	-- settle the dealer
	if dealer and dealerHome then
		Anim.pose(dealer, "celebrate", os.clock())
	end
	return fx, gui, tier, col, flash, dim
end

local function cleanup(ctx)
	if ctx.fx then
		ctx.fx:Destroy()
	end
	for _, e in ctx.fxl or {} do
		TweenService:Create(e, TweenInfo.new(0.6), e:IsA("BloomEffect") and { Intensity = 0, Threshold = 2 } or { Saturation = 0, Contrast = 0, TintColor = Color3.new(1, 1, 1) }):Play()
		Debris:AddItem(e, 0.7)
	end
	if ctx.dealer and ctx.dealerHome and ctx.dealer.Parent then
		ctx.dealer:PivotTo(ctx.dealerHome)
		Anim.reset(ctx.dealer)
	end
	if ctx.cam then
		local cam = workspace.CurrentCamera
		cam.FieldOfView = ctx.fov or 70
		cam.CameraType = Enum.CameraType.Custom
	end
	if ctx.gui then
		ctx.gui:Destroy()
	end
	for _, g in ctx.hidden or {} do
		g.Enabled = true
	end
	for _, b in ctx.banner or {} do
		if b:IsA("SurfaceGui") then
			b.Enabled = true
		else
			b.LocalTransparencyModifier = 0
		end
	end
end

-- Full-screen reveal card. Yields until the player taps through.
local function revealCard(ctx, info, label)
	local tier = math.clamp(info.tier or 1, 1, 5)
	local col = TIER_COLOR[tier]
	local gui = ctx.gui
	local root = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 10 }, gui)
	local vp = workspace.CurrentCamera.ViewportSize
	make("UIScale", { Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.6, 1.15) }, root)
	local backdrop = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 10 }, root)
	TweenService:Create(backdrop, TweenInfo.new(0.35), { BackgroundTransparency = 0.35 }):Play()

	-- rotating sunburst
	local rays = make("Frame", { Size = UDim2.fromOffset(900, 900), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), BackgroundTransparency = 1, ZIndex = 11 }, root)
	for i = 0, 9 do
		local r = make("Frame", { Size = UDim2.new(0, 70, 1, 0), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = i * 18, BackgroundColor3 = col, BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 11 }, rays)
		make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, r)
	end
	local spinConn = RunService.RenderStepped:Connect(function(dt)
		rays.Rotation += dt * (8 + 6 * tier)
	end)

	local card = make("Frame", { Size = UDim2.fromOffset(310, 400), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.47), BackgroundColor3 = TIER_DARK[tier], ClipsDescendants = true, ZIndex = 12 }, root)
	make("UICorner", { CornerRadius = UDim.new(0, 20) }, card)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(TIER_DARK[tier]:Lerp(Color3.new(1, 1, 1), 0.12), TIER_DARK[tier]:Lerp(Color3.new(0, 0, 0), 0.55)) }, card)
	local stroke = make("UIStroke", { Color = col, Thickness = 4 }, card)
	local sc = make("UIScale", { Scale = 0.05 }, card)
	card.Rotation = -12
	TweenService:Create(sc, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(card, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 0 }):Play()

	-- ribbon
	local ribbon = make("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = 13 }, card)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1):Lerp(col, 0.35), col:Lerp(Color3.new(0, 0, 0), 0.25)) }, ribbon)
	make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = TIER_WORD[tier], TextColor3 = tier == 1 and C(40, 40, 50) or Color3.new(1, 1, 1), Font = Enum.Font.FredokaOne, TextSize = 28, ZIndex = 14 }, ribbon)
	if tier >= 2 then
		make("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5, Transparency = 0.5 }, ribbon:FindFirstChildOfClass("TextLabel"))
	end

	-- art plate
	local plate = make("Frame", { Size = UDim2.fromOffset(210, 210), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 66), BackgroundTransparency = 1, ZIndex = 13 }, card)
	local tile = SpinFx.iconTile(plate, info.icon, info.emoji, tier)
	tile.ZIndex = 13
	for _, d in tile:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 14
		end
	end
	local glyph = tile:FindFirstChildOfClass("TextLabel")
	if glyph then
		TweenService:Create(glyph, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromScale(0.5, 0.46) }):Play()
	end

	local name = make("TextLabel", { Size = UDim2.new(1, -28, 0, 70), Position = UDim2.fromOffset(14, 290), BackgroundTransparency = 1, Text = label, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.FredokaOne, TextScaled = true, TextWrapped = true, ZIndex = 14 }, card)
	make("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2, Transparency = 0.4 }, name)
	make("UITextSizeConstraint", { MaxTextSize = 32, MinTextSize = 16 }, name)
	local sub = make("TextLabel", { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 366), BackgroundTransparency = 1, Text = Config.Rarities[TIER_NAMES[tier]].reveal, TextColor3 = col, Font = Enum.Font.GothamBold, TextSize = 15, ZIndex = 14 }, card)

	-- shine sweep
	local shine = make("Frame", { Size = UDim2.fromOffset(70, 520), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(-0.3, 0, 0.5, 0), Rotation = 20, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 15 }, card)
	make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, shine)
	task.spawn(function()
		task.wait(0.6)
		while card.Parent do
			shine.Position = UDim2.new(-0.3, 0, 0.5, 0)
			TweenService:Create(shine, TweenInfo.new(0.9, Enum.EasingStyle.Quad), { Position = UDim2.new(1.3, 0, 0.5, 0) }):Play()
			task.wait(2.6)
		end
	end)
	if tier >= 3 then
		TweenService:Create(stroke, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Thickness = 8 }):Play()
	end

	local hint = make("TextLabel", { Size = UDim2.fromOffset(300, 26), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.47, 215), BackgroundTransparency = 1, Text = "TAP TO CONTINUE", TextColor3 = C(235, 235, 235), TextTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 16, ZIndex = 14 }, root)
	local done = false
	local btn = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 40 }, root)
	btn.Activated:Connect(function()
		done = true
	end)
	task.delay(1.0, function()
		if hint.Parent then
			TweenService:Create(hint, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { TextTransparency = 0.1 }):Play()
		end
	end)
	-- extra confetti burst
	local palette = { col, C(255, 255, 255), TIER_COLOR[math.min(5, tier + 1)], C(255, 120, 90) }
	for _ = 1, tier * 22 do
		local bit = make("Frame", { Size = UDim2.fromOffset(math.random(7, 14), math.random(7, 14)), Position = UDim2.new(math.random(), 0, -0.1, 0), BackgroundColor3 = palette[math.random(#palette)], Rotation = math.random(0, 360), BorderSizePixel = 0, ZIndex = 16 }, root)
		local secs = 1.6 + math.random() * 1.6
		TweenService:Create(bit, TweenInfo.new(secs, Enum.EasingStyle.Quad), { Position = UDim2.new(bit.Position.X.Scale + (math.random() - 0.5) * 0.2, 0, 1.1, 0), Rotation = bit.Rotation + math.random(-360, 360) }):Play()
		Debris:AddItem(bit, secs + 0.1)
	end

	local t = os.clock()
	while not done and os.clock() - t < 14 do
		task.wait(0.1)
	end
	spinConn:Disconnect()
	TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0.01 }):Play()
	TweenService:Create(backdrop, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
	task.wait(0.28)
end

-- info: { tier, focus, name, kind, icon, emoji, cards = { {emoji, icon, tier}, ... } }
function SpinFx.play(info, label)
	local ctx = {}
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local ok, err = pcall(function()
		run(info, ctx)
		revealCard(ctx, info, label)
	end)
	if not ok then
		warn("SpinFx failed: " .. tostring(err))
		UI.notify("🎰 You got: " .. label, C(255, 230, 120))
	end
	cleanup(ctx)
end

return SpinFx
