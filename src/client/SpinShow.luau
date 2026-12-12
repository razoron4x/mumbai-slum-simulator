-- The spin show. The dealer bows, rises off the ground into a meditation pose on a glowing mandala,
-- and summons the prizes: they spiral up out of the ground and orbit over their head while an aura
-- builds around the body. The aura then breaks through one rarity after another (white, green, blue,
-- purple, gold) until it reaches the prize's rarity, everything collapses into one point, the world
-- freezes for a beat, and it bursts into the reveal. Rarer prize = more breakthroughs = a bigger show.
-- Everything is client-side and temporary; the server already decided the prize.
local StarterGui = game:GetService("StarterGui")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Assets = require(ReplicatedStorage.Shared.Assets)
local Config = require(ReplicatedStorage.Shared.Config)
local Tiers = require(ReplicatedStorage.Shared.Tiers)
local Aura = require(script.Parent.Aura)
local Clips = require(script.Parent.Clips)
local Fx = require(script.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Poser = require(script.Parent.Poser)
local UI = require(script.Parent.UI)

local lp = Players.LocalPlayer
local make = Fx.make
local ease = Fx.ease
local rng = Fx.rng
local WHITE = Color3.new(1, 1, 1)
local C = Color3.fromRGB
local UP = Vector3.yAxis

local SpinShow = {}
local live = nil -- the show kept alive between chained "spin again" rounds

-- per dealer kind: which clips to use and how high they float
local THEMES = {
	sage = { hover = 3.4, bow = "guru_bow", rise = "guru_rise", idle = "guru_lotus", summon = "guru_summon", strain = "guru_strain", gather = "guru_gather", release = "guru_release", present = "guru_present", land = "guru_land" },
	dealer = { hover = 1.1, bow = "deal_ready", rise = nil, idle = "deal_channel", summon = "deal_channel", strain = "deal_strain", gather = "deal_gather", release = "deal_release", present = "deal_present", land = "deal_land" },
}
local KIND_THEME = { guru = "sage", ability = "sage" }
local ORBS = { 6, 7, 8, 10, 12 }
local DWELL = { 0.85, 0.8, 0.75, 0.7, 0.95 } -- seconds spent at each rarity before the next breakthrough

local function sound(name, vol, pitch)
	Fx.volume = math.clamp(UI.sfxVolume * 2.2, 0, 1.2)
	return Fx.sound(name, vol, pitch)
end

local function approach(cur, goal, rate, dt)
	return cur + (goal - cur) * (1 - math.exp(-rate * dt))
end

-- ===================================================================== setup / teardown
local function setup(info)
	local ctx = { info = info, conns = {}, hidden = {}, banner = {}, t = 0, frozen = false, skip = false }
	local cam = workspace.CurrentCamera
	ctx.cam = cam
	ctx.origCF, ctx.origFov, ctx.origType = cam.CFrame, cam.FieldOfView, cam.CameraType
	cam.CameraType = Enum.CameraType.Scriptable

	local dealer = info.model
	ctx.dealer = (dealer and dealer.Parent) and dealer or nil
	local pivot = ctx.dealer and ctx.dealer:GetPivot() or CFrame.new(info.focus)
	local fwd = Vector3.new(pivot.LookVector.X, 0, pivot.LookVector.Z)
	fwd = fwd.Magnitude > 0.01 and fwd.Unit or Vector3.zAxis
	ctx.fwd = fwd

	-- ground under the dealer
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { ctx.dealer, lp.Character }
	local hit = workspace:Raycast(pivot.Position + Vector3.new(0, 2, 0), Vector3.new(0, -40, 0), rp)
	local groundY = hit and hit.Position.Y or (pivot.Position.Y - 3)
	ctx.base = Vector3.new(pivot.Position.X, groundY, pivot.Position.Z)
	ctx.bodyH = math.max(4.5, pivot.Position.Y - groundY + 2.6) -- roughly head height when standing

	ctx.theme = THEMES[KIND_THEME[info.kind] or "dealer"]
	ctx.fx = make("Folder", { Name = "SpinShow" }, workspace)
	ctx.gui = make("ScreenGui", { Name = "SpinShow", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60 }, lp:WaitForChild("PlayerGui"))
	local vp = cam.ViewportSize
	ctx.uiScale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.55, 1.25)

	-- the show owns the screen: hide the HUD, the dealer's signboard and the player's own character
	for _, g in lp.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled and g ~= ctx.gui then
			g.Enabled = false
			table.insert(ctx.hidden, g)
		end
	end
	lp:SetAttribute("Cinematic", true)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
	end)
	local sign = info.id and workspace:FindFirstChild("Banner_" .. info.id)
	if sign then
		for _, d in sign:GetDescendants() do
			if d:IsA("SurfaceGui") and d.Enabled then
				d.Enabled = false
				table.insert(ctx.banner, d)
			end
		end
		ctx.sign = sign
		for _, d in sign:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 1
			end
		end
		if sign:IsA("BasePart") then
			sign.LocalTransparencyModifier = 1
		end
	end

	ctx.grade = Fx.grading()
	ctx.grade.dof.FocusDistance = 15
	ctx.grade.dof.InFocusRadius = 9

	-- camera state: angle around the dealer (0 = straight in front), distance, height, look height, fov
	ctx.camNow = { ang = 0.5, dist = 17, h = 4, look = 3.6, fov = 58 }
	ctx.camGoal = table.clone(ctx.camNow)
	ctx.camRate = 2.4
	ctx.camBlend = 0
	ctx.hover, ctx.hoverGoal = 0, 0
	ctx.tremble = 0
	ctx.orbs = {}
	ctx.orbit = { ang = 0, speed = 0.9, radius = 6.2, collapse = 0, spread = 1 }
	ctx.spin = { outer = 0, inner = 0, vortex = 0 }
	ctx.stage = 1
	return ctx
end

local function teardown(ctx, instant)
	if ctx.dead then
		return
	end
	ctx.dead = true
	if live == ctx then
		live = nil
	end
	for _, c in ctx.conns do
		c:Disconnect()
	end
	if ctx.aura then
		ctx.aura:destroy(0.5)
	end
	if ctx.rig then
		local theme = ctx.theme
		ctx.rig.extra = nil
		ctx.rig:play(Clips[theme.land], { fade = 0.3 })
		local rig = ctx.rig
		task.delay(0.85, function()
			rig:destroy(0.25)
		end)
	end
	if ctx.grade then
		ctx.grade.destroy(0.5)
	end
	-- hand the camera back with a short glide so it never snaps
	local cam = ctx.cam
	local from, fromFov = cam.CFrame, cam.FieldOfView
	local secs = instant and 0 or 0.45
	local t0 = os.clock()
	while secs > 0 and os.clock() - t0 < secs do
		local u = ease.smooth((os.clock() - t0) / secs)
		cam.CFrame = from:Lerp(ctx.origCF, u)
		cam.FieldOfView = fromFov + (ctx.origFov - fromFov) * u
		RunService.RenderStepped:Wait()
	end
	cam.FieldOfView = ctx.origFov
	cam.CameraType = ctx.origType == Enum.CameraType.Scriptable and Enum.CameraType.Custom or ctx.origType
	if lp.Character then
		for _, d in lp.Character:GetDescendants() do
			if d:IsA("BasePart") or d:IsA("Decal") then
				d.LocalTransparencyModifier = 0
			end
		end
	end
	ctx.fx:Destroy()
	ctx.gui:Destroy()
	lp:SetAttribute("Cinematic", nil)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, true)
	end)
	for _, g in ctx.hidden do
		if g.Parent then
			g.Enabled = true
		end
	end
	for model in ctx.bystanders or {} do
		if model.Parent then
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") or d:IsA("Decal") then
					d.LocalTransparencyModifier = 0
				end
			end
		end
	end
	for part in ctx.occluders or {} do
		if part.Parent then
			part.LocalTransparencyModifier = 0
		end
	end
	if ctx.sign and ctx.sign.Parent then
		for _, d in ctx.sign:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 0
			end
		end
		if ctx.sign:IsA("BasePart") then
			ctx.sign.LocalTransparencyModifier = 0
		end
	end
	for _, b in ctx.banner do
		if b.Parent then
			b.Enabled = true
		end
	end
end

-- yields for `secs` of show time (skipping ends waits early)
local function hold(ctx, secs)
	local t0 = ctx.t
	while ctx.t - t0 < secs and not ctx.skip and not ctx.dead do
		RunService.RenderStepped:Wait()
	end
end

-- ===================================================================== per-frame driver
local function centre(ctx)
	return ctx.base + Vector3.new(0, ctx.hover + ctx.bodyH + 3.6, 0)
end

local function orbPosition(ctx, orb, c)
	local o = ctx.orbit
	local a = orb.a + o.ang * orb.dir
	local r = o.radius * (1 - o.collapse) * (0.82 + 0.18 * math.sin(ctx.t * 1.7 + orb.k))
	local flat = Vector3.new(math.cos(a) * r, math.sin(a * 2 + orb.k) * 0.5 * (1 - o.collapse), math.sin(a) * r)
	return c + orb.tilt:VectorToWorldSpace(flat)
end

local function frame(ctx, dt)
	local sdt = ctx.frozen and 0 or dt
	ctx.t += dt
	local cam = ctx.cam

	-- hover
	ctx.hover = approach(ctx.hover, ctx.hoverGoal, 3.2, sdt)

	-- camera
	local now, goal = ctx.camNow, ctx.camGoal
	for k, v in goal do
		now[k] = approach(now[k], v, ctx.camRate, dt)
	end
	ctx.camBlend = math.min(1, ctx.camBlend + dt / 0.8)
	local side = ctx.fwd:Cross(UP)
	local dir = ctx.fwd * math.cos(now.ang) + side * math.sin(now.ang)
	local pos = ctx.base + dir * now.dist + Vector3.new(0, now.h + ctx.hover * 0.55, 0)
	local look = ctx.base + Vector3.new(0, now.look + ctx.hover, 0)
	local cf = CFrame.lookAt(pos, look)
	cf = ctx.origCF:Lerp(cf, ease.smooth(ctx.camBlend)) * Fx.shakeCFrame(dt)
	cam.CFrame = cf
	cam.FieldOfView = ctx.origFov + (now.fov - ctx.origFov) * ease.smooth(ctx.camBlend)
	ctx.grade.dof.FocusDistance = (pos - look).Magnitude

	-- keep the player's own character out of the shot
	if lp.Character then
		for _, d in lp.Character:GetDescendants() do
			if d:IsA("BasePart") or d:IsA("Decal") then
				d.LocalTransparencyModifier = 1
			end
		end
	end

	-- passers-by who wander between the camera and the dealer step out of the shot too
	ctx.byT = (ctx.byT or 1) + dt
	if ctx.byT > 0.35 then
		ctx.byT = 0
		ctx.bystanders = ctx.bystanders or {}
		for _, spot in { { ctx.base, 13 }, { pos, 9 } } do
			for _, part in workspace:GetPartBoundsInRadius(spot[1], spot[2]) do
				local model = part:FindFirstAncestorOfClass("Model")
				if model and model ~= ctx.dealer and model ~= lp.Character and not ctx.bystanders[model] and model:FindFirstChild("Head") and not model:IsDescendantOf(ctx.fx) then
					ctx.bystanders[model] = true
					for _, d in model:GetDescendants() do
						if d:IsA("BasePart") or d:IsA("Decal") then
							d.LocalTransparencyModifier = 1
						elseif d:IsA("BillboardGui") and d.Enabled then
							d.Enabled = false
							table.insert(ctx.banner, d)
						end
					end
				end
			end
		end
	end

	-- stall posts, awnings and walls that stand between the camera and the dealer fade out of the shot
	ctx.occT = (ctx.occT or 1) + dt
	if ctx.occT > 0.25 then
		ctx.occT = 0
		ctx.occluders = ctx.occluders or {}
		local target = ctx.base + Vector3.new(0, ctx.bodyH + 2, 0)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local skipList = { ctx.fx }
		if ctx.dealer then
			table.insert(skipList, ctx.dealer)
		end
		if lp.Character then
			table.insert(skipList, lp.Character)
		end
		for part in ctx.occluders do
			table.insert(skipList, part)
		end
		params.FilterDescendantsInstances = skipList
		for _, aim in { target, ctx.base + Vector3.new(0, ctx.bodyH * 0.5, 0) } do
			for _ = 1, 6 do
				local hit = workspace:Raycast(pos, aim - pos, params)
				local part = hit and hit.Instance
				if not part or not part:IsA("BasePart") or part:IsA("Terrain") then
					break
				end
				ctx.occluders[part] = true
				part.LocalTransparencyModifier = 1
				params:AddToFilter(part)
			end
		end
	end

	-- ground mandala and the vortex over the head
	local s = ctx.spin
	s.outer += sdt * (14 + 10 * ctx.stage)
	s.inner -= sdt * (34 + 22 * ctx.stage)
	s.vortex += sdt * (150 + 60 * ctx.stage)
	if ctx.mOuter then
		Fx.discSet(ctx.mOuter, nil, nil, nil, s.outer)
		Fx.discSet(ctx.mInner, nil, nil, nil, s.inner)
	end
	local c = centre(ctx)
	if ctx.vortex then
		ctx.vortex.part.CFrame = CFrame.new(c + Vector3.new(0, 0.6, 0))
		ctx.vortex2.part.CFrame = CFrame.new(c - Vector3.new(0, 0.4, 0))
		Fx.discSet(ctx.vortex, nil, nil, nil, s.vortex)
		Fx.discSet(ctx.vortex2, nil, nil, nil, -s.vortex * 0.6)
	end

	-- energy ribbons: three arcs sweeping from the mandala up to the vortex
	if ctx.ribbons then
		for i, rb in ctx.ribbons do
			local a = s.vortex * 0.012 + i * (math.pi * 2 / #ctx.ribbons)
			local p0 = ctx.base + Vector3.new(math.cos(a) * 6.5, 0.4, math.sin(a) * 6.5)
			local a1 = a + 2.3
			local p1 = c + Vector3.new(math.cos(a1) * 1.6, -0.5, math.sin(a1) * 1.6)
			rb.a0.WorldCFrame = CFrame.fromMatrix(p0, Vector3.new(-math.sin(a), 0.35, math.cos(a)).Unit, UP)
			rb.a1.WorldCFrame = CFrame.fromMatrix(p1, Vector3.new(-math.sin(a1), -0.5, math.cos(a1)).Unit, UP)
		end
	end

	-- prizes in orbit
	local o = ctx.orbit
	o.ang += sdt * o.speed
	for _, orb in ctx.orbs do
		local target = orbPosition(ctx, orb, c)
		local age = ctx.t - orb.born
		if age < 0 then
			orb.gui.Enabled = false
		else
			orb.gui.Enabled = true
			local u = ease.outCubic(age / 0.75)
			local from = ctx.base + orb.from
			local p = from:Lerp(target, u) + Vector3.new(0, math.sin(u * math.pi) * 1.6, 0)
			orb.part.Position = p
			local pop = ease.outBack(age / 0.45)
			local sz = orb.size * pop * (1 - 0.82 * o.collapse) * (1 + 0.07 * math.sin(ctx.t * 5 + orb.k))
			orb.gui.Size = UDim2.fromScale(sz, sz)
			orb.spinner.Rotation = ctx.t * 90 * orb.dir
		end
	end

	-- dealer body: hover, bob and tremble are added on top of the keyed animation
	ctx.bob = math.sin(ctx.t * 2.1) * 0.22
end

-- ===================================================================== pieces
local function buildStage(ctx)
	local fx, base = ctx.fx, ctx.base
	local col = Tiers.main[1]
	ctx.mGlow = Fx.disc(fx, "glow_soft", CFrame.new(base + Vector3.new(0, 0.1, 0)), 4, col, { alpha = 1, brightness = 2 })
	ctx.mOuter = Fx.disc(fx, "mandala_outer", CFrame.new(base + Vector3.new(0, 0.16, 0)), 2, col, { alpha = 1, brightness = 4 })
	ctx.mInner = Fx.disc(fx, "mandala_inner", CFrame.new(base + Vector3.new(0, 0.22, 0)), 2, col, { alpha = 1, brightness = 4 })
	ctx.groundAnchor = Fx.anchor(fx, CFrame.new(base + Vector3.new(0, 0.3, 0)), Vector3.new(15, 0.2, 15))
	ctx.groundWisps = Fx.emitter(ctx.groundAnchor, "wisp", col, {
		Rate = 0, Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(5, 10), SpreadAngle = Vector2.new(6, 6),
	})
	ctx.groundEmbers = Fx.emitter(ctx.groundAnchor, "embers", col, {
		Rate = 0, Shape = Enum.ParticleEmitterShape.Cylinder, EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(4, 11),
	})
	ctx.keyLight = Fx.light(ctx.groundAnchor, col, 0, 44)
end

local function drawMandala(ctx)
	local big = Enum.EasingStyle.Back
	Fx.tween(ctx.mOuter.part, 0.8, { Size = Vector3.new(27, 0.05, 27) }, big)
	Fx.tween(ctx.mInner.part, 0.65, { Size = Vector3.new(16, 0.05, 16) }, big)
	Fx.tween(ctx.mGlow.part, 0.8, { Size = Vector3.new(40, 0.05, 40) })
	for _, d in { ctx.mOuter, ctx.mInner } do
		for _, img in d.images do
			Fx.tween(img, 0.35, { ImageTransparency = 0 })
		end
	end
	for _, img in ctx.mGlow.images do
		Fx.tween(img, 0.6, { ImageTransparency = 0.45 })
	end
	Fx.shockwave(ctx.fx, CFrame.new(ctx.base + Vector3.new(0, 0.3, 0)), WHITE, 3, 34, 0.7, "ring_thin")
	Fx.burst(ctx.fx, ctx.base + Vector3.new(0, 0.6, 0), "smoke", C(235, 225, 210), 14, { SpreadAngle = Vector2.new(88, 88), EmissionDirection = Enum.NormalId.Right, Speed = NumberRange.new(14, 22) })
	ctx.groundWisps.Rate = 26
	ctx.groundEmbers.Rate = 30
	Fx.tween(ctx.keyLight, 0.6, { Brightness = 2.5 })
	sound("whoosh", 0.7, 0.55)
	sound("thump", 0.5, 0.8)
end

local function buildSky(ctx)
	local c = centre(ctx)
	local col = Tiers.main[1]
	ctx.vortex = Fx.disc(ctx.fx, "vortex", CFrame.new(c), 12, col, { alpha = 1, brightness = 3 })
	ctx.vortex2 = Fx.disc(ctx.fx, "vortex", CFrame.new(c), 5.5, col:Lerp(WHITE, 0.35), { alpha = 1, brightness = 2 })
	for _, img in ctx.vortex.images do
		Fx.tween(img, 0.8, { ImageTransparency = 0.45 })
	end
	for _, img in ctx.vortex2.images do
		Fx.tween(img, 0.8, { ImageTransparency = 0.62 })
	end
	ctx.ribbons = {}
	for i = 1, 3 do
		local holder = Fx.anchor(ctx.fx, ctx.base)
		local a0 = make("Attachment", {}, holder)
		local a1 = make("Attachment", {}, holder)
		local beam = make("Beam", {
			Attachment0 = a0, Attachment1 = a1, Texture = Assets.get("ribbon"), TextureMode = Enum.TextureMode.Stretch, TextureLength = 1,
			TextureSpeed = 1.6, Width0 = 1.7, Width1 = 0.6, CurveSize0 = 9, CurveSize1 = 6, Segments = 28, FaceCamera = true,
			LightEmission = 1, LightInfluence = 0, Brightness = 1.5, Color = ColorSequence.new(col),
			Transparency = Fx.nseq({ { 0, 1 }, { 0.15, 0.35 }, { 0.8, 0.25 }, { 1, 1 } }),
		}, holder)
		ctx.ribbons[i] = { a0 = a0, a1 = a1, beam = beam }
	end
end

local function spawnOrbs(ctx)
	local info = ctx.info
	local tier = Tiers.clamp(info.tier)
	-- a varied set of prizes from the dealer's pool, always including the real one
	local pool, seen = {}, { [info.winner.icon or info.winner.emoji or "?"] = true }
	for _, card in info.cards or {} do
		local key = card.icon or card.emoji
		if key and not seen[key] then
			seen[key] = true
			table.insert(pool, card)
		end
	end
	for i = #pool, 2, -1 do
		local j = rng:NextInteger(1, i)
		pool[i], pool[j] = pool[j], pool[i]
	end
	local cards = {}
	for i = 1, math.min(#pool, ORBS[tier] - 1) do
		cards[i] = pool[i]
	end
	table.insert(cards, rng:NextInteger(1, #cards + 1), info.winner)

	local tilts = { CFrame.identity, CFrame.Angles(math.rad(24), 0, math.rad(10)), CFrame.Angles(math.rad(-20), 0, math.rad(-14)) }
	for i, card in cards do
		local ct = Tiers.clamp(card.tier)
		local part = Fx.anchor(ctx.fx, ctx.base, Vector3.one * 0.4)
		local gui = make("BillboardGui", { Size = UDim2.fromScale(0, 0), LightInfluence = 0, Brightness = 2.2, MaxDistance = 500, Enabled = false, ResetOnSpawn = false }, part)
		make("ImageLabel", { Size = UDim2.fromScale(1.9, 1.9), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Image = Assets.get("glow_soft"), ImageColor3 = Tiers.main[ct], ImageTransparency = 0.25 }, gui)
		local spinner = make("ImageLabel", { Size = UDim2.fromScale(1.25, 1.25), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Image = Assets.get("ring_thin"), ImageColor3 = Tiers.hot[ct] }, gui)
		Kit.art(gui, card.icon, card.emoji, { Size = UDim2.fromScale(0.88, 0.88), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 3 })
		local a0 = make("Attachment", { Position = Vector3.new(0, 0.55, 0) }, part)
		local a1 = make("Attachment", { Position = Vector3.new(0, -0.55, 0) }, part)
		make("Trail", {
			Attachment0 = a0, Attachment1 = a1, Lifetime = 0.4, LightEmission = 1, LightInfluence = 0, Brightness = 1.5, FaceCamera = true,
			Color = ColorSequence.new(Tiers.hot[ct], Tiers.main[ct]), Transparency = Fx.nseq({ { 0, 0.2 }, { 1, 1 } }),
			WidthScale = Fx.nseq({ { 0, 1 }, { 1, 0 } }),
		}, part)
		Fx.emitter(part, "stars", Tiers.hot[ct], { Rate = 5, Size = Fx.sized("stars", 0.6) })
		local fromA = rng:NextNumber(0, math.pi * 2)
		table.insert(ctx.orbs, {
			part = part, gui = gui, spinner = spinner, card = card, winner = card == info.winner,
			a = (i / #cards) * math.pi * 2, k = i * 1.7, dir = (i % 3 == 0) and -1 or 1, tilt = tilts[(i % 3) + 1],
			size = 3.1, born = ctx.t + 0.09 * i, from = Vector3.new(math.cos(fromA) * 5, 0.4, math.sin(fromA) * 5),
		})
		task.delay(0.09 * i, function()
			if not ctx.dead and not ctx.skip then
				sound("ping", 0.22, 0.8 + i * 0.07)
			end
		end)
	end
end

local function recolor(ctx, tier)
	local main, hot = Tiers.main[tier], Tiers.hot[tier]
	Fx.discSet(ctx.mOuter, nil, nil, main)
	Fx.discSet(ctx.mInner, nil, nil, hot)
	Fx.discSet(ctx.mGlow, nil, nil, main)
	if ctx.vortex then
		Fx.discSet(ctx.vortex, nil, nil, main)
		Fx.discSet(ctx.vortex2, nil, nil, main:Lerp(WHITE, 0.35))
		for _, rb in ctx.ribbons do
			rb.beam.Color = Fx.cseq(hot, main, Tiers.accent[tier])
		end
	end
	ctx.groundWisps.Color = Fx.cseq(WHITE, main)
	ctx.groundEmbers.Color = Fx.cseq(hot, main)
	ctx.keyLight.Color = main
	if ctx.aura then
		ctx.aura:setTier(tier)
	end
	if ctx.meter then
		ctx.meter.set(tier)
	end
	local g = ctx.grade
	Fx.tween(g.cc, 0.3, { TintColor = WHITE:Lerp(main, 0.1 + 0.03 * tier), Saturation = 0.06 * tier, Contrast = 0.05 + 0.03 * tier, Brightness = -0.04 - 0.02 * tier })
	Fx.tween(g.bloom, 0.3, { Intensity = 0.35 + 0.1 * tier, Threshold = 1.3 - 0.05 * tier })
end

-- the aura breaks through to the next rarity
local function breakthrough(ctx, tier)
	ctx.stage = tier
	local main = Tiers.main[tier]
	recolor(ctx, tier)
	local c = centre(ctx)
	local body = ctx.base + Vector3.new(0, ctx.hover + ctx.bodyH * 0.55, 0)
	ctx.aura:setLevel(0.6 + 0.13 * tier)
	ctx.aura:pulse(0.6 + 0.3 * tier)
	Fx.shockwave(ctx.fx, CFrame.new(ctx.base + Vector3.new(0, 0.35, 0)), main, 4, 30 + 6 * tier, 0.55)
	Fx.shockwave(ctx.fx, CFrame.new(body) * CFrame.Angles(math.rad(90), 0, 0), main, 2, 16 + 4 * tier, 0.4, "ring_thin")
	Fx.burst(ctx.fx, body, "sparks", Fx.cseq(WHITE, main), 14 + 10 * tier)
	Fx.burst(ctx.fx, body, "impact", Tiers.hot[tier], 1, { Size = Fx.sized("impact", 1 + 0.25 * tier) })
	Fx.light(Fx.anchor(ctx.fx, body), main, 6 + 2 * tier, 50, 0.35)
	Fx.flash(ctx.gui, main, 0.1 + 0.03 * tier, 0.22)
	Fx.shake(0.12 + 0.1 * tier, 0.35)
	ctx.camNow.fov -= 3 + tier -- a little punch in; the spring eases it back
	ctx.camGoal.ang = -ctx.camGoal.ang * 0.9 + (tier % 2 == 0 and 0.1 or -0.1)
	ctx.camGoal.dist = math.max(13, ctx.camGoal.dist - 0.6)
	ctx.orbit.speed = 1.2 + 0.75 * tier
	ctx.groundWisps.Rate = 26 + 14 * tier
	sound("thump", 0.7, 0.7 + 0.12 * tier)
	sound("ping", 0.5, 0.9 + 0.18 * tier)
	if tier >= 3 then
		sound("zap", 0.35 + 0.1 * tier, 1.3)
		for _ = 1, tier - 1 do
			local orb = ctx.orbs[rng:NextInteger(1, #ctx.orbs)]
			Fx.bolt(ctx.fx, c, orb.part.Position, main, 0.9, 0.18)
		end
	end
end

-- ===================================================================== overlay UI
local function buildOverlay(ctx)
	local gui = ctx.gui
	local top = make("Frame", { Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 5 }, gui)
	local bot = make("Frame", { Size = UDim2.fromScale(1, 0), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 5 }, gui)
	Fx.tween(top, 0.5, { Size = UDim2.fromScale(1, 0.1) })
	Fx.tween(bot, 0.5, { Size = UDim2.fromScale(1, 0.1) })
	ctx.bars = { top, bot }
	ctx.vignette = make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = Assets.get("vignette"), ImageColor3 = Color3.new(0, 0, 0), ImageTransparency = 1, ZIndex = 2 }, gui)
	Fx.tween(ctx.vignette, 0.8, { ImageTransparency = 0.15 })
	ctx.lines = make("ImageLabel", { Size = UDim2.fromScale(1.15, 1.15), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Image = Assets.get("speedlines_a"), ImageTransparency = 1, ZIndex = 3 }, gui)

	-- rarity meter: five gems that light up as the aura breaks through each rarity
	local holder = make("Frame", { Size = UDim2.fromOffset(360, 84), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.9, -14), BackgroundTransparency = 1, ZIndex = 6 }, gui)
	make("UIScale", { Scale = ctx.uiScale }, holder)
	local word = Kit.text(holder, { Size = UDim2.new(1, 0, 0, 34), Text = "", TextSize = 30, Outline = 3.5, ZIndex = 7 })
	local wordScale = make("UIScale", { Scale = 1 }, word)
	local gems = {}
	for i = 1, 5 do
		local g = make("Frame", { Size = UDim2.fromOffset(30, 30), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, (i - 3) * 52, 0, 62), Rotation = 45, BackgroundColor3 = C(34, 30, 60), BorderSizePixel = 0, ZIndex = 7 }, holder)
		Kit.corner(g, 6)
		Kit.stroke(g, 3.5)
		local s = make("UIScale", { Scale = 0 }, g)
		Fx.tween(s, 0.3 + i * 0.06, { Scale = 1 }, Enum.EasingStyle.Back)
		gems[i] = { frame = g, scale = s }
	end
	ctx.meter = { holder = holder }
	function ctx.meter.set(tier)
		word.Text = Tiers.words[tier]
		word.TextColor3 = Tiers.main[tier]
		wordScale.Scale = 1.7
		Fx.tween(wordScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		for i, g in gems do
			if i <= tier and not g.lit then
				g.lit = true
				Kit.fill(g.frame, { Tiers.hot[i], Tiers.main[i], Tiers.dark[i] })
				g.scale.Scale = 1.9
				Fx.tween(g.scale, 0.35, { Scale = 1.15 }, Enum.EasingStyle.Back)
			end
		end
	end
	function ctx.meter.hide()
		Fx.tween(holder, 0.25, { Position = UDim2.new(0.5, 0, 1.2, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	end

	local skip = Kit.button(gui, "SKIP", UDim2.fromOffset(96, 38), "dark", function()
		ctx.skip = true
	end)
	skip.AnchorPoint = Vector2.new(1, 1)
	skip.Position = UDim2.new(1, -18, 0.9, -12)
	skip.ZIndex = 8
	ctx.skipButton = skip
	table.insert(ctx.conns, UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA) then
			ctx.skip = true
		end
	end))
end

local function confetti(root, tier, z)
	local palette = { Tiers.main[tier], WHITE, Tiers.accent[tier], Tiers.hot[tier], C(255, 120, 90) }
	for _ = 1, 14 + tier * 18 do
		local w = rng:NextInteger(8, 16)
		local bit = make("Frame", {
			Size = UDim2.fromOffset(w, rng:NextInteger(6, 12)), Position = UDim2.new(rng:NextNumber(), 0, -0.08, 0),
			BackgroundColor3 = palette[rng:NextInteger(1, #palette)], Rotation = rng:NextInteger(0, 360), BorderSizePixel = 0, ZIndex = z,
		}, root)
		Kit.corner(bit, 2)
		local secs = rng:NextNumber(1.5, 3.2)
		Fx.tween(bit, secs, { Position = UDim2.new(bit.Position.X.Scale + rng:NextNumber(-0.12, 0.12), 0, 1.1, 0), Rotation = bit.Rotation + rng:NextInteger(-540, 540) }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		game:GetService("Debris"):AddItem(bit, secs + 0.1)
	end
end

-- The reveal: rotating sunburst, the prize illustration bursting in, rarity ribbon, name, buttons.
-- Returns "again" or "done".
local function reveal(ctx, label)
	local info = ctx.info
	local tier = Tiers.clamp(info.tier)
	local main, hot, dark = Tiers.main[tier], Tiers.hot[tier], Tiers.dark[tier]
	local name, dup = string.match(label, "^(.-)%s*%((duplicate.-)%)$")
	name = string.gsub(name or label, "^[^%w₹]+", "")

	local root = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 10 }, ctx.gui)
	ctx.revealRoot = root
	local dim = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Tiers.deep[tier]:Lerp(Color3.new(0, 0, 0), 0.6), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 10 }, root)
	Fx.tween(dim, 0.4, { BackgroundTransparency = 0.42 })
	local stage = make("Frame", { Size = UDim2.fromOffset(900, 640), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 11 }, root)
	make("UIScale", { Scale = ctx.uiScale }, stage)

	local function centred(class, props)
		props.AnchorPoint = Vector2.new(0.5, 0.5)
		props.BackgroundTransparency = 1
		return make(class, props, stage)
	end
	local burstSize = 620 + 90 * tier
	local sun = centred("ImageLabel", { Size = UDim2.fromOffset(burstSize, burstSize), Position = UDim2.fromScale(0.5, 0.42), Image = Assets.get("sunburst"), ImageColor3 = main, ImageTransparency = 1, ZIndex = 11 })
	local rays = centred("ImageLabel", { Size = UDim2.fromOffset(burstSize * 0.8, burstSize * 0.8), Position = UDim2.fromScale(0.5, 0.42), Image = Assets.get("rays"), ImageColor3 = hot, ImageTransparency = 1, ZIndex = 12 })
	local glow = centred("ImageLabel", { Size = UDim2.fromOffset(520, 520), Position = UDim2.fromScale(0.5, 0.42), Image = Assets.get("glow_soft"), ImageColor3 = main, ImageTransparency = 1, ZIndex = 12 })
	Fx.tween(sun, 0.5, { ImageTransparency = 0.45 })
	Fx.tween(rays, 0.5, { ImageTransparency = tier >= 3 and 0.2 or 0.55 })
	Fx.tween(glow, 0.4, { ImageTransparency = 0.1 })
	local turn = RunService.RenderStepped:Connect(function(dt)
		sun.Rotation += dt * (10 + 5 * tier)
		rays.Rotation -= dt * (16 + 8 * tier)
	end)
	table.insert(ctx.conns, turn)

	-- the prize
	local hero = make("Frame", { Size = UDim2.fromOffset(300, 300), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), BackgroundTransparency = 1, ZIndex = 14 }, stage)
	local heroScale = make("UIScale", { Scale = 0 }, hero)
	local art = Kit.art(hero, info.icon, info.emoji, { ZIndex = 14, Rotation = -14 })
	Fx.tween(heroScale, 0.55, { Scale = 1 }, Enum.EasingStyle.Back)
	Fx.tween(art, 0.7, { Rotation = 0 }, Enum.EasingStyle.Elastic)
	task.delay(0.6, function()
		if hero.Parent then
			game:GetService("TweenService"):Create(hero, TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.new(0.5, 0, 0.42, -12) }):Play()
			game:GetService("TweenService"):Create(art, TweenInfo.new(2.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 4 }):Play()
		end
	end)
	-- twinkles around it
	task.spawn(function()
		while hero.Parent do
			local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(130, 250)
			local size = rng:NextInteger(26, 64)
			local tw = centred("ImageLabel", { Size = UDim2.fromOffset(0, 0), Position = UDim2.new(0.5, math.cos(a) * r, 0.42, math.sin(a) * r * 0.8), Image = Assets.get("star4"), ImageColor3 = hot, ZIndex = 15 })
			Fx.tween(tw, 0.22, { Size = UDim2.fromOffset(size, size) }, Enum.EasingStyle.Back)
			task.delay(0.24, function()
				Fx.tween(tw, 0.3, { Size = UDim2.fromOffset(0, 0), Rotation = 45 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
			game:GetService("Debris"):AddItem(tw, 0.6)
			task.wait(0.5 / tier + 0.05)
		end
	end)

	-- rarity ribbon slams in over the prize
	local ribbon = make("Frame", { Size = UDim2.fromOffset(250 + 34 * #Tiers.words[tier], 64), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.42, -196), Rotation = -3, BackgroundColor3 = WHITE, ZIndex = 16 }, stage)
	Kit.corner(ribbon, 10)
	Kit.fill(ribbon, { hot, main, dark })
	Kit.stroke(ribbon, 4.5)
	Kit.dots(ribbon, 0.86, 10).ZIndex = 16
	Kit.gloss(ribbon, 8).ZIndex = 17
	Kit.text(ribbon, { Size = UDim2.fromScale(1, 1), Text = Tiers.words[tier] .. (tier >= 4 and "!!" or (tier >= 3 and "!" or "")), TextSize = 44, Outline = 4, ZIndex = 18 })
	local ribbonScale = make("UIScale", { Scale = 3.2 }, ribbon)
	ribbon.Visible = false
	task.delay(0.28, function()
		ribbon.Visible = true
		Fx.tween(ribbonScale, 0.26, { Scale = 1 }, Enum.EasingStyle.Back)
		sound("hit", 0.6, 0.8 + 0.08 * tier)
		if tier >= 3 then
			Fx.shake(0.12 * tier, 0.25)
		end
	end)

	-- name and note
	local nameLabel = Kit.text(stage, { Size = UDim2.fromOffset(820, 64), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.42, 150), Text = name, TextScaled = true, Outline = 4.5, ZIndex = 16, TextTransparency = 1 })
	make("UITextSizeConstraint", { MaxTextSize = 54, MinTextSize = 22 }, nameLabel)
	local sub = dup and (string.gsub(dup, "duplicate", "You already own this:") .. "") or Config.Rarities[Tiers.names[tier]].reveal
	local subLabel = Kit.text(stage, { Size = UDim2.fromOffset(820, 30), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.42, 212), Text = sub, TextSize = 22, TextColor3 = dup and C(255, 226, 150) or hot, Outline = 2.5, ZIndex = 16, TextTransparency = 1 })
	task.delay(0.45, function()
		Fx.tween(nameLabel, 0.25, { TextTransparency = 0 })
		Fx.tween(subLabel, 0.35, { TextTransparency = 0 })
	end)
	confetti(root, tier, 19)

	-- buttons
	local choice = nil
	local row = make("Frame", { Size = UDim2.fromOffset(560, 70), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 10), BackgroundTransparency = 1, ZIndex = 20 }, stage)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 18) }, row)
	local rowScale = make("UIScale", { Scale = 0 }, row)
	if info.again then
		local again = Kit.button(row, "SPIN AGAIN", UDim2.fromOffset(280, 68), "green", function()
			choice = "again"
		end)
		again.ZIndex = 21
		Kit.pulse(again)
	end
	local ok = Kit.button(row, info.again and "DONE" or "AWESOME!", UDim2.fromOffset(info.again and 200 or 300, 68), info.again and "blue" or "green", function()
		choice = "done"
	end)
	ok.ZIndex = 21
	task.delay(tier >= 4 and 1.3 or 0.7, function()
		Fx.tween(rowScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	table.insert(ctx.conns, UserInputService.InputBegan:Connect(function(input)
		if rowScale.Scale > 0.9 and (input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.E) then
			choice = choice or (info.again and "again" or "done")
		end
	end))

	local t0 = os.clock()
	local limit = info.demo and 4.5 or 40
	while not choice and os.clock() - t0 < limit and not ctx.dead do
		task.wait(0.05)
	end
	choice = choice or "done"
	turn:Disconnect()
	Fx.tween(heroScale, 0.2, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	Fx.tween(dim, 0.25, { BackgroundTransparency = 1 })
	task.wait(0.22)
	root:Destroy()
	ctx.revealRoot = nil
	return choice
end

-- ===================================================================== the round
local function intro(ctx)
	local theme = ctx.theme
	buildOverlay(ctx)
	buildStage(ctx)
	local g = ctx.grade
	Fx.tween(g.cc, 0.8, { Brightness = -0.08, Contrast = 0.08, Saturation = -0.1 })
	Fx.tween(g.bloom, 0.8, { Intensity = 0.55, Threshold = 1.05 })
	Fx.tween(g.dof, 0.8, { FarIntensity = 0.45, NearIntensity = 0.08 })

	if ctx.dealer then
		ctx.rig = Poser.rig(ctx.dealer)
		ctx.rig.timeScale = 1
		ctx.rig.extra = function(_, values)
			local root = values.Root
			if root then
				root[5] += ctx.hover + (ctx.hover > 0.3 and ctx.bob or 0)
				root[3] += math.sin(ctx.t * 1.3) * 0.02
			end
			if ctx.tremble > 0 then
				local k = ctx.tremble
				for _, j in { "RS", "LS", "RE", "LE", "N", "W" } do
					local v = values[j]
					if v then
						v[1] += math.noise(ctx.t * 38, #j, 1) * 0.09 * k
						v[3] += math.noise(ctx.t * 38, #j, 7) * 0.06 * k
					end
				end
			end
		end
		ctx.rig:play(Clips[theme.bow], { fade = 0.2, speed = 1.5 })
	end
	ctx.camGoal = { ang = 0.42, dist = 14.5, h = 2.4, look = ctx.bodyH * 0.62, fov = 52 }
	sound("whoosh", 0.4, 0.7)
	hold(ctx, 0.62)

	-- rise
	drawMandala(ctx)
	if ctx.dealer then
		ctx.aura = Aura.attach(ctx.dealer, 1, 0)
		if theme.rise then
			ctx.rig:play(Clips[theme.rise], { fade = 0.15, speed = 1.2 })
		else
			ctx.rig:play(Clips[theme.idle], { fade = 0.3 })
		end
	end
	ctx.hoverGoal = theme.hover
	ctx.camGoal = { ang = 0.3, dist = 15.5, h = 1.6, look = ctx.bodyH * 0.8 + 1.2, fov = 56 }
	hold(ctx, 0.5)
	if ctx.aura then
		ctx.aura:setLevel(0.75)
		ctx.aura:pulse(0.8)
	end
	hold(ctx, 0.6)
end

local function round(ctx, info, label)
	ctx.info = info
	local theme = ctx.theme
	local tier = Tiers.clamp(info.tier)
	local rig = ctx.rig
	ctx.skip = false
	ctx.stage = 1
	ctx.orbit.collapse = 0
	ctx.orbit.speed = 1.2
	ctx.skipButton.Visible = true

	-- summon the prizes
	if not ctx.vortex then
		buildSky(ctx)
	end
	recolor(ctx, 1)
	if ctx.aura then
		ctx.aura:setLevel(0.8)
	end
	spawnOrbs(ctx)
	if rig then
		rig:play(Clips[theme.summon], { fade = 0.35 })
	end
	ctx.camGoal = { ang = -0.34, dist = 16.5, h = 1.4, look = ctx.bodyH + 0.6, fov = 60 }
	ctx.camRate = 1.5
	local rise = sound("rise", 0.25, 0.45)
	hold(ctx, DWELL[1] + 0.09 * #ctx.orbs * 0.5)

	-- the aura climbs through the rarities
	for stage = 2, tier do
		if ctx.skip then
			break
		end
		breakthrough(ctx, stage)
		hold(ctx, DWELL[stage])
	end

	-- strain: everything winds up
	if not ctx.skip then
		if rig then
			rig:play(Clips[theme.strain], { fade = 0.25 })
		end
		ctx.tremble = 0.6 + 0.25 * tier
		ctx.orbit.speed = 4.5 + 1.2 * tier
		ctx.camGoal = { ang = 0.12, dist = 15, h = 1.1, look = ctx.bodyH + 0.9, fov = 56 }
		ctx.camRate = 2.2
		if ctx.aura then
			ctx.aura:setLevel(0.9 + 0.1 * tier)
		end
		Fx.shake(0.1 + 0.05 * tier, 0.7, 30)
		local t0 = ctx.t
		local last = 0
		while ctx.t - t0 < 0.55 + 0.08 * tier and not ctx.skip do
			if tier >= 3 and ctx.t - last > 0.11 then
				last = ctx.t
				local a = rng:NextNumber(0, math.pi * 2)
				Fx.bolt(ctx.fx, centre(ctx), ctx.base + Vector3.new(math.cos(a) * 12, 0.4, math.sin(a) * 12), Tiers.main[tier], 0.8, 0.14)
				sound("tick", 0.3, 1.6)
			end
			RunService.RenderStepped:Wait()
		end
	end

	-- gather: the prizes are pulled into one point
	if rig then
		rig:play(Clips[theme.gather], { fade = 0.08 })
	end
	ctx.tremble = 0
	sound("whoosh", 0.8, 1.7)
	local c0 = ctx.t
	local gatherSecs = ctx.skip and 0.12 or 0.36
	while ctx.t - c0 < gatherSecs do
		ctx.orbit.collapse = ease.inCubic((ctx.t - c0) / gatherSecs)
		ctx.orbit.speed += 40 * (1 / 60)
		RunService.RenderStepped:Wait()
	end
	ctx.orbit.collapse = 1
	if rise then
		rise:Stop()
	end
	local main, hot = Tiers.main[tier], Tiers.hot[tier]
	if ctx.stage ~= tier then -- skipped: jump straight to the real rarity
		ctx.stage = tier
		recolor(ctx, tier)
	end
	local c = centre(ctx)
	local core = Fx.anchor(ctx.fx, c)
	local _, coreImg = Fx.sprite(core, "glow_soft", 7, WHITE, { brightness = 6 })
	Fx.sprite(core, "star4", 12, hot, { brightness = 6 })

	-- freeze frame
	if not ctx.skip and tier >= 2 then
		ctx.frozen = true
		if rig then
			rig.timeScale = 0
		end
		if ctx.aura then
			ctx.aura:setTimeScale(0.05)
		end
		local g = ctx.grade
		g.cc.Saturation, g.cc.Contrast, g.cc.Brightness = -1, 0.55, 0.08
		ctx.lines.ImageTransparency = 0.1
		ctx.lines.ImageColor3 = WHITE
		local t0 = os.clock()
		local stop = 0.16 + 0.05 * tier
		while os.clock() - t0 < stop do
			ctx.lines.Image = Assets.get((math.floor((os.clock() - t0) / 0.05) % 2 == 0) and "speedlines_a" or "speedlines_b")
			ctx.lines.Rotation = rng:NextInteger(0, 3) * 90
			RunService.RenderStepped:Wait()
		end
		ctx.lines.ImageTransparency = 1
		ctx.frozen = false
		if rig then
			rig.timeScale = 1
		end
		if ctx.aura then
			ctx.aura:setTimeScale(1)
		end
	end

	-- BURST
	for _, orb in ctx.orbs do
		orb.part:Destroy()
	end
	ctx.orbs = {}
	core:Destroy()
	if rig then
		rig:play(Clips[theme.release], { fade = 0.04 })
	end
	local g = ctx.grade
	g.cc.Saturation, g.cc.Contrast, g.cc.Brightness = 0.1 * tier, 0.1, 0
	Fx.tween(g.cc, 0.8, { Brightness = -0.06, Contrast = 0.12, Saturation = 0.08 * tier, TintColor = WHITE:Lerp(main, 0.16) })
	g.bloom.Intensity = 1.3
	Fx.tween(g.bloom, 0.9, { Intensity = 0.45 + 0.08 * tier })
	Fx.flash(ctx.gui, WHITE, tier >= 3 and 0.9 or 0.6, 0.3 + 0.07 * tier, 9)
	Fx.shake(0.35 + 0.4 * tier, 0.5 + 0.12 * tier)
	ctx.camNow.fov = 40
	ctx.camNow.dist = ctx.camNow.dist - 2
	ctx.camGoal = { ang = -0.22, dist = 17 + tier, h = 0.8, look = ctx.bodyH + 1 + tier * 0.2, fov = 64 + tier }
	ctx.camRate = 3.2
	ctx.meter.hide()
	ctx.skipButton.Visible = false

	local body = ctx.base + Vector3.new(0, ctx.hover + ctx.bodyH * 0.55, 0)
	Fx.burst(ctx.fx, c, "explosion", Fx.cseq(WHITE, hot, main), 2 + tier)
	Fx.burst(ctx.fx, c, "impact", WHITE, 2, { Size = Fx.sized("impact", 2 + 0.5 * tier) })
	Fx.burst(ctx.fx, c, "sparks", Fx.cseq(WHITE, main), 30 + 28 * tier)
	Fx.burst(ctx.fx, c, "stars", hot, 16 + 12 * tier, { Speed = NumberRange.new(14, 40), Lifetime = NumberRange.new(0.6, 1.4), Size = Fx.sized("stars", 1.6) })
	Fx.burst(ctx.fx, c, "smoke", Fx.cseq(hot, main), 8 + 3 * tier, { Speed = NumberRange.new(16, 30) })
	for i = 1, 1 + tier do
		task.delay(0.07 * (i - 1), function()
			if ctx.dead then
				return
			end
			Fx.shockwave(ctx.fx, CFrame.new(c) * CFrame.Angles(math.rad(90 * (i % 2)), 0, math.rad(rng:NextNumber(-25, 25))), main, 3, 34 + 12 * i, 0.6 + 0.08 * i)
		end)
	end
	Fx.shockwave(ctx.fx, CFrame.new(ctx.base + Vector3.new(0, 0.4, 0)), hot, 5, 60 + 12 * tier, 0.9, "ring_shock", 5)
	Fx.light(Fx.anchor(ctx.fx, c), main, 14 + 4 * tier, 80, 0.9)
	if ctx.aura then
		ctx.aura:setLevel(1 + 0.12 * tier)
		ctx.aura:pulse(1.5 + 0.5 * tier)
	end
	-- god rays behind the dealer
	local raysAnchor = Fx.anchor(ctx.fx, body + Vector3.new(0, 1.5, 0))
	local _, rayImg = Fx.sprite(raysAnchor, "rays", 30 + 7 * tier, main, { brightness = 3, alpha = 0.2 })
	local _, rayImg2 = Fx.sprite(raysAnchor, "rays", 20 + 5 * tier, hot, { brightness = 4, alpha = 0.3, rotation = 40 })
	table.insert(ctx.conns, RunService.RenderStepped:Connect(function(dt)
		rayImg.Rotation += dt * 22
		rayImg2.Rotation -= dt * 34
	end))
	sound("thump", 1, 0.6)
	sound("win", 0.7, tier >= 4 and 0.85 or 1.1)
	if tier >= 3 then
		sound("boom", 0.6 + 0.12 * tier, tier == 5 and 0.7 or 1)
		-- marigold petals rain down
		local petals = Fx.anchor(ctx.fx, c + Vector3.new(0, 9, 0), Vector3.new(26, 1, 26))
		local pe = Fx.emitter(petals, "petals", Fx.cseq(C(255, 170, 30), C(255, 110, 20)), { Rate = 10 * tier, EmissionDirection = Enum.NormalId.Bottom })
		pe:Emit(20 * tier)
	end
	if tier >= 4 then
		-- pillar of light to the sky
		local holder = Fx.anchor(ctx.fx, ctx.base)
		local a0 = make("Attachment", { Position = Vector3.new(0, 0.5, 0) }, holder)
		local a1 = make("Attachment", { Position = Vector3.new(0, 150, 0) }, holder)
		for i = 1, 2 do
			local beam = make("Beam", {
				Attachment0 = a0, Attachment1 = a1, Texture = Assets.get("ribbon"), TextureMode = Enum.TextureMode.Wrap, TextureLength = 46, TextureSpeed = 2.2 * i,
				Width0 = 0, Width1 = 0, FaceCamera = true, LightEmission = 1, LightInfluence = 0, Brightness = 4,
				Color = ColorSequence.new(i == 1 and main or hot), Transparency = Fx.nseq({ { 0, 0.15 }, { 0.7, 0.35 }, { 1, 1 } }),
			}, holder)
			local w = (i == 1 and 13 or 6) * (tier == 5 and 1.4 or 1)
			Fx.tween(beam, 0.3, { Width0 = w, Width1 = w * 1.5 }, Enum.EasingStyle.Back)
		end
		Fx.burst(ctx.fx, c, "shards", Fx.cseq(hot, main), 30 * (tier - 3))
	end
	if tier == 5 then
		sound("thunder", 0.9, 1)
		task.spawn(function()
			for i = 1, 7 do
				task.wait(0.12 + 0.05 * i)
				if ctx.dead then
					return
				end
				local a = rng:NextNumber(0, math.pi * 2)
				local r = rng:NextNumber(9, 17)
				local p = ctx.base + Vector3.new(math.cos(a) * r, 0.3, math.sin(a) * r)
				Fx.bolt(ctx.fx, p + Vector3.new(rng:NextNumber(-6, 6), 70, rng:NextNumber(-6, 6)), p, main, 3.2, 0.24)
				Fx.shockwave(ctx.fx, CFrame.new(p), hot, 1, 14, 0.4)
				Fx.burst(ctx.fx, p, "sparks", Fx.cseq(WHITE, main), 26, { SpreadAngle = Vector2.new(70, 70), EmissionDirection = Enum.NormalId.Top })
				Fx.light(Fx.anchor(ctx.fx, p + Vector3.new(0, 3, 0)), hot, 16, 40, 0.25)
				Fx.flash(ctx.gui, WHITE, 0.3, 0.12, 9)
				Fx.shake(0.5, 0.2)
				sound("zap", 0.6, rng:NextNumber(0.8, 1.2))
			end
		end)
	end

	hold(ctx, 0.25 + 0.1 * tier)
	ctx.skip = false
	if rig then
		rig:play(Clips[theme.present], { fade = 0.5 })
	end
	ctx.camGoal = { ang = 0.3, dist = 15, h = 1.4, look = ctx.bodyH + 1.4, fov = 56 }
	ctx.camRate = 1.2
	hold(ctx, tier >= 4 and 0.5 or 0.1)
	return reveal(ctx, label)
end

-- ===================================================================== public
-- info: { tier, focus, kind, name, model, id, icon, emoji, cards, winner, demo, again }
-- Returns "again" when the player asked to spin again (the show stays up, waiting for the next result).
function SpinShow.play(info, label)
	local ctx = live
	local fresh = not (ctx and not ctx.dead and ctx.dealer == info.model)
	if fresh then
		if ctx then
			teardown(ctx, true)
		end
		ctx = setup(info)
		table.insert(ctx.conns, RunService.RenderStepped:Connect(function(dt)
			if not ctx.dead then
				frame(ctx, math.min(dt, 0.1))
			end
		end))
	end
	live = nil
	ctx.token = (ctx.token or 0) + 1
	local choice = "done"
	local ok, err = pcall(function()
		if fresh then
			intro(ctx)
		else
			ctx.meter.holder.Position = UDim2.new(0.5, 0, 0.9, -14)
			ctx.meter.holder:Destroy()
			ctx.skipButton:Destroy()
			for _, b in ctx.bars do
				b:Destroy()
			end
			ctx.vignette:Destroy()
			ctx.lines:Destroy()
			buildOverlay(ctx)
		end
		choice = round(ctx, info, label)
	end)
	if not ok then
		warn("SpinShow failed: " .. tostring(err))
		UI.notify("You got: " .. label, C(255, 230, 120))
		teardown(ctx, true)
		return "done"
	end
	if choice == "again" then
		-- keep the dealer floating for the next round; give up if no result arrives
		live = ctx
		ctx.camGoal = { ang = 0.3, dist = 15.5, h = 1.6, look = ctx.bodyH * 0.8 + 1.2, fov = 56 }
		if ctx.rig then
			ctx.rig:play(Clips[ctx.theme.idle], { fade = 0.4 })
		end
		if ctx.aura then
			ctx.aura:setTier(1)
			ctx.aura:setLevel(0.7)
		end
		recolor(ctx, 1)
		local token = ctx.token
		task.delay(3, function()
			if live == ctx and ctx.token == token then
				teardown(ctx)
			end
		end)
		return "again"
	end
	teardown(ctx)
	return "done"
end

function SpinShow.busy()
	return live ~= nil
end

return SpinShow
