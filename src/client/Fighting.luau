-- Combat feel, client side: procedural fighting animation on Motor6D joints (anticipation, snap,
-- follow-through, eased), limb trails, hit-stop, impact VFX with comic pop-ups, camera shake,
-- victim flinches and a hold-to-block guard (R). The server tells every client about each move
-- (CombatFx "anim") and each landed hit (CombatFx "hit"); damage itself stays on the server.
-- Joint conventions follow Anim.luau: shoulder -X = arm forward/up, elbow -X = bent,
-- waist +X = lean forward, hip -X = leg forward, knee +X = bent.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local UI = require(script.Parent.UI)

local lp = Players.LocalPlayer
local camera = workspace.CurrentCamera
local C = Color3.fromRGB

-- ===== joints =====
local ALIASES = {
	RS = { "RightShoulder", "Right Shoulder" }, LS = { "LeftShoulder", "Left Shoulder" },
	RE = { "RightElbow" }, LE = { "LeftElbow" },
	W = { "Waist" }, N = { "Neck" },
	RH = { "RightHip", "Right Hip" }, LH = { "LeftHip", "Left Hip" },
	RK = { "RightKnee" }, LK = { "LeftKnee" },
}
local jointCache = setmetatable({}, { __mode = "k" })
local function joints(model)
	local j = jointCache[model]
	if j then
		return j
	end
	local byName = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			byName[d.Name] = d
		end
	end
	j = {}
	for short, names in ALIASES do
		for _, n in names do
			if byName[n] then
				j[short] = byName[n]
				break
			end
		end
	end
	jointCache[model] = j
	return j
end

-- ===== poses and moves =====
local function mix(base, over)
	local t = table.clone(base)
	for k, v in over do
		t[k] = v
	end
	return t
end
local G = { RS = { -0.7, 0, 0.3 }, LS = { -0.7, 0, -0.3 }, RE = { -1.6, 0, 0 }, LE = { -1.6, 0, 0 }, W = { 0.1, 0, 0 }, RH = { -0.12, 0, 0 }, LH = { 0.12, 0, 0 } }
local Z = {} -- neutral (no override)

-- Key: { time, pose, easingStyle (default Quad), direction (default Out) }
local MOVES = {
	jab = { keys = {
		{ 0, G },
		{ 0.06, mix(G, { RS = { 0.25, 0, 0.2 }, RE = { -1.9, 0, 0 }, W = { 0.05, -0.4, 0 } }), "Quad", "InOut" },
		{ 0.095, mix(G, { RS = { -1.55, 0, 0.05 }, RE = { 0, 0, 0 }, W = { 0.2, 0.5, 0 }, LH = { -0.3, 0, 0 } }), "Back" },
		{ 0.17, mix(G, { RS = { -1.5, 0, 0.05 }, RE = { -0.05, 0, 0 }, W = { 0.2, 0.5, 0 }, LH = { -0.3, 0, 0 } }) },
		{ 0.34, G, "Quad", "InOut" },
	} },
	hook = { keys = {
		{ 0, G },
		{ 0.07, mix(G, { LS = { -1.0, 0, -1.5 }, LE = { -1.3, 0, 0 }, W = { 0.1, -0.7, 0 } }), "Quad", "InOut" },
		{ 0.105, mix(G, { LS = { -1.45, 0, 0.5 }, LE = { -0.6, 0, 0 }, W = { 0.2, 0.9, 0 } }), "Back" },
		{ 0.18, mix(G, { LS = { -1.4, 0, 0.5 }, LE = { -0.6, 0, 0 }, W = { 0.2, 0.9, 0 } }) },
		{ 0.38, G, "Quad", "InOut" },
	} },
	haymaker = { keys = {
		{ 0, G },
		{ 0.19, mix(G, { RS = { 1.5, 0, 0.5 }, RE = { -0.4, 0, 0 }, W = { -0.35, -0.8, 0 }, RH = { 0.3, 0, 0 }, LH = { -0.4, 0, 0 } }), "Cubic", "InOut" },
		{ 0.23, mix(G, { RS = { -1.95, 0, 0 }, RE = { 0, 0, 0 }, W = { 0.55, 1.0, 0 }, LH = { -0.5, 0, 0 }, RH = { 0.2, 0, 0 } }), "Back" },
		{ 0.36, mix(G, { RS = { -1.9, 0, 0 }, RE = { 0, 0, 0 }, W = { 0.55, 1.0, 0 }, LH = { -0.5, 0, 0 }, RH = { 0.2, 0, 0 } }) },
		{ 0.64, G, "Quad", "InOut" },
	} },
	roundhouse = { keys = {
		{ 0, G },
		{ 0.075, mix(G, { RH = { -1.2, 0, 0.3 }, RK = { 1.6, 0, 0 }, W = { -0.15, -0.5, 0 } }), "Quad", "InOut" },
		{ 0.11, mix(G, { RH = { -1.5, 0.5, -0.2 }, RK = { 0.1, 0, 0 }, W = { -0.2, 0.7, 0 }, RS = { -1.0, 0, 0.9 } }), "Back" },
		{ 0.2, mix(G, { RH = { -1.5, 0.5, -0.2 }, RK = { 0.1, 0, 0 }, W = { -0.2, 0.7, 0 }, RS = { -1.0, 0, 0.9 } }) },
		{ 0.42, G, "Quad", "InOut" },
	} },
	sidekick = { keys = {
		{ 0, G },
		{ 0.065, mix(G, { LH = { -1.3, 0, 0 }, LK = { 1.8, 0, 0 }, W = { 0.05, 0.3, 0 } }), "Quad", "InOut" },
		{ 0.1, mix(G, { LH = { -1.55, 0, 0 }, LK = { 0, 0, 0 }, W = { -0.25, 0.3, 0 } }), "Back" },
		{ 0.2, mix(G, { LH = { -1.55, 0, 0 }, LK = { 0, 0, 0 }, W = { -0.25, 0.3, 0 } }) },
		{ 0.38, G, "Quad", "InOut" },
	} },
	flipkick = { keys = {
		{ 0, G },
		{ 0.17, mix(G, { RH = { -0.7, 0, 0 }, LH = { -0.7, 0, 0 }, RK = { 1.3, 0, 0 }, LK = { 1.3, 0, 0 }, W = { 0.4, 0, 0 }, RS = { 0.9, 0, 0.3 }, LS = { 0.9, 0, -0.3 } }), "Cubic", "InOut" },
		{ 0.22, mix(G, { RH = { -1.75, 0, 0 }, LH = { -0.1, 0, 0 }, RK = { 0, 0, 0 }, LK = { 0.6, 0, 0 }, W = { -0.5, 0.4, 0 }, RS = { -2.7, 0, -0.5 }, LS = { -2.7, 0, 0.5 }, RE = { -0.3, 0, 0 }, LE = { -0.3, 0, 0 } }), "Back" },
		{ 0.4, mix(G, { RH = { -1.75, 0, 0 }, LH = { -0.1, 0, 0 }, RK = { 0, 0, 0 }, LK = { 0.6, 0, 0 }, W = { -0.5, 0.4, 0 }, RS = { -2.7, 0, -0.5 }, LS = { -2.7, 0, 0.5 } }) },
		{ 0.7, G, "Quad", "InOut" },
	} },
	stick1 = { keys = {
		{ 0, G },
		{ 0.14, mix(G, { RS = { -2.6, 0, -0.4 }, RE = { -0.6, 0, 0 }, LS = { -2.2, 0, 0.3 }, LE = { -0.9, 0, 0 }, W = { -0.1, -0.5, 0 } }), "Cubic", "InOut" },
		{ 0.175, mix(G, { RS = { -0.95, 0, 0.5 }, RE = { -0.2, 0, 0 }, LS = { -1.0, 0, 0.2 }, LE = { -0.4, 0, 0 }, W = { 0.4, 0.8, 0 } }), "Back" },
		{ 0.28, mix(G, { RS = { -0.9, 0, 0.5 }, RE = { -0.2, 0, 0 }, LS = { -1.0, 0, 0.2 }, LE = { -0.4, 0, 0 }, W = { 0.4, 0.8, 0 } }) },
		{ 0.5, G, "Quad", "InOut" },
	} },
	stick2 = { keys = {
		{ 0, G },
		{ 0.12, mix(G, { RS = { -0.9, 0, 0.5 }, RE = { -0.3, 0, 0 }, LS = { -1.0, 0, 0.2 }, LE = { -0.4, 0, 0 }, W = { 0.3, 0.8, 0 } }), "Cubic", "InOut" },
		{ 0.155, mix(G, { RS = { -1.0, 0, -0.6 }, RE = { -0.2, 0, 0 }, LS = { -1.1, 0, -0.3 }, LE = { -0.5, 0, 0 }, W = { 0.4, -0.9, 0 } }), "Back" },
		{ 0.26, mix(G, { RS = { -1.0, 0, -0.6 }, RE = { -0.2, 0, 0 }, LS = { -1.1, 0, -0.3 }, LE = { -0.5, 0, 0 }, W = { 0.4, -0.9, 0 } }) },
		{ 0.46, G, "Quad", "InOut" },
	} },
	stick3 = { keys = {
		{ 0, G },
		{ 0.24, mix(G, { RS = { -3.0, 0, 0.1 }, LS = { -3.0, 0, -0.1 }, RE = { -0.5, 0, 0 }, LE = { -0.5, 0, 0 }, W = { -0.45, 0, 0 }, RH = { 0.2, 0, 0 }, LH = { -0.3, 0, 0 } }), "Cubic", "InOut" },
		{ 0.29, mix(G, { RS = { -1.1, 0, 0.05 }, LS = { -1.1, 0, -0.05 }, RE = { -0.1, 0, 0 }, LE = { -0.1, 0, 0 }, W = { 0.85, 0, 0 }, RH = { -0.3, 0, 0 }, LH = { -0.4, 0, 0 } }), "Back" },
		{ 0.5, mix(G, { RS = { -1.1, 0, 0.05 }, LS = { -1.1, 0, -0.05 }, RE = { -0.1, 0, 0 }, LE = { -0.1, 0, 0 }, W = { 0.85, 0, 0 }, RH = { -0.3, 0, 0 }, LH = { -0.4, 0, 0 } }) },
		{ 0.82, G, "Quad", "InOut" },
	} },
	shove = { keys = {
		{ 0, G },
		{ 0.17, mix(G, { RS = { -0.9, 0, 0.9 }, LS = { -0.9, 0, -0.9 }, RE = { -0.5, 0, 0 }, LE = { -0.5, 0, 0 }, W = { 0.3, 0, 0 }, RH = { -0.3, 0, 0.3 }, LH = { 0.3, 0, -0.3 } }), "Cubic", "InOut" },
		{ 0.21, mix(G, { RS = { -1.5, 0, 0.1 }, LS = { -1.5, 0, -0.1 }, RE = { 0, 0, 0 }, LE = { 0, 0, 0 }, W = { 0.5, 0, 0 }, RH = { -0.5, 0, 0 }, LH = { 0.3, 0, 0 } }), "Back" },
		{ 0.32, mix(G, { RS = { -1.5, 0, 0.1 }, LS = { -1.5, 0, -0.1 }, RE = { 0, 0, 0 }, LE = { 0, 0, 0 }, W = { 0.5, 0, 0 }, RH = { -0.5, 0, 0 }, LH = { 0.3, 0, 0 } }) },
		{ 0.55, G, "Quad", "InOut" },
	} },
	grapple = { keys = {
		{ 0, G },
		{ 0.17, mix(G, { RS = { -1.0, 0, 1.0 }, LS = { -1.0, 0, -0.4 }, RE = { -0.4, 0, 0 }, LE = { -0.4, 0, 0 }, W = { 0.35, -0.6, 0 } }), "Cubic", "InOut" },
		{ 0.21, mix(G, { RS = { -1.4, 0, -0.2 }, LS = { -1.5, 0, 0.3 }, RE = { -0.2, 0, 0 }, LE = { -0.2, 0, 0 }, W = { 0.55, 0.7, 0 } }), "Back" },
		{ 0.34, mix(G, { RS = { -1.4, 0, -0.2 }, LS = { -1.5, 0, 0.3 }, RE = { -0.2, 0, 0 }, LE = { -0.2, 0, 0 }, W = { 0.55, 0.7, 0 } }) },
		{ 0.58, G, "Quad", "InOut" },
	} },
	bodyslam = { keys = {
		{ 0, G },
		{ 0.3, mix(G, { RS = { -2.9, 0, 0.2 }, LS = { -2.9, 0, -0.2 }, RE = { -0.3, 0, 0 }, LE = { -0.3, 0, 0 }, W = { -0.5, 0, 0 }, RH = { 0.25, 0, 0 }, LH = { -0.3, 0, 0 } }), "Cubic", "InOut" },
		{ 0.35, mix(G, { RS = { -0.6, 0, 0.1 }, LS = { -0.6, 0, -0.1 }, RE = { -0.1, 0, 0 }, LE = { -0.1, 0, 0 }, W = { 0.95, 0, 0 }, RH = { -0.5, 0, 0 }, LH = { -0.5, 0, 0 }, RK = { 0.5, 0, 0 }, LK = { 0.5, 0, 0 } }), "Back" },
		{ 0.6, mix(G, { RS = { -0.6, 0, 0.1 }, LS = { -0.6, 0, -0.1 }, W = { 0.95, 0, 0 }, RH = { -0.5, 0, 0 }, LH = { -0.5, 0, 0 }, RK = { 0.5, 0, 0 }, LK = { 0.5, 0, 0 } }) },
		{ 0.92, G, "Quad", "InOut" },
	} },
	spin = { keys = {
		{ 0, G },
		{ 0.07, mix(G, { RS = { -1.5, 0, 1.4 }, LS = { -1.5, 0, -1.4 }, RE = { -0.1, 0, 0 }, LE = { -0.1, 0, 0 }, W = { 0.15, 0, 0 } }), "Back" },
		{ 0.6, mix(G, { RS = { -1.5, 0, 1.4 }, LS = { -1.5, 0, -1.4 }, RE = { -0.1, 0, 0 }, LE = { -0.1, 0, 0 }, W = { 0.15, 0, 0 } }) },
		{ 0.7, G, "Quad", "InOut" },
	} },
	dash = { keys = {
		{ 0, G },
		{ 0.08, mix(G, { RS = { 1.2, 0, 0.2 }, LS = { 1.2, 0, -0.2 }, RE = { -0.2, 0, 0 }, LE = { -0.2, 0, 0 }, W = { 0.85, 0, 0 }, RH = { -0.9, 0, 0 }, LH = { 0.5, 0, 0 }, LK = { 0.8, 0, 0 } }), "Quad" },
		{ 0.4, mix(G, { RS = { 1.2, 0, 0.2 }, LS = { 1.2, 0, -0.2 }, RE = { -0.2, 0, 0 }, LE = { -0.2, 0, 0 }, W = { 0.85, 0, 0 }, RH = { 0.5, 0, 0 }, LH = { -0.9, 0, 0 }, RK = { 0.8, 0, 0 } }) },
		{ 0.5, G, "Quad", "InOut" },
	} },
	cast = { keys = {
		{ 0, G },
		{ 0.1, mix(G, { RS = { -0.5, 0, 0.8 }, LS = { -0.5, 0, -0.8 }, RE = { -1.5, 0, 0 }, LE = { -1.5, 0, 0 }, W = { -0.25, 0, 0 } }), "Quad", "InOut" },
		{ 0.16, mix(G, { RS = { -1.57, 0, 0.1 }, LS = { -1.57, 0, -0.1 }, RE = { 0, 0, 0 }, LE = { 0, 0, 0 }, W = { 0.3, 0, 0 } }), "Back" },
		{ 0.4, mix(G, { RS = { -1.57, 0, 0.1 }, LS = { -1.57, 0, -0.1 }, RE = { 0, 0, 0 }, LE = { 0, 0, 0 }, W = { 0.3, 0, 0 } }) },
		{ 0.6, G, "Quad", "InOut" },
	} },
	summon = { keys = {
		{ 0, G },
		{ 0.2, mix(G, { RS = { -2.8, 0, 0.5 }, LS = { -2.8, 0, -0.5 }, RE = { -0.4, 0, 0 }, LE = { -0.4, 0, 0 }, W = { -0.25, 0, 0 }, N = { -0.3, 0, 0 } }), "Back" },
		{ 0.6, mix(G, { RS = { -2.8, 0, 0.5 }, LS = { -2.8, 0, -0.5 }, RE = { -0.4, 0, 0 }, LE = { -0.4, 0, 0 }, W = { -0.25, 0, 0 }, N = { -0.3, 0, 0 } }) },
		{ 0.8, G, "Quad", "InOut" },
	} },
	flinch = { keys = {
		{ 0, Z },
		{ 0.05, { W = { -0.5, 0, 0.12 }, N = { -0.5, 0, 0 }, RS = { 0.5, 0, 0.5 }, LS = { 0.5, 0, -0.5 }, RH = { -0.25, 0, 0 }, LH = { 0.25, 0, 0 } }, "Quad" },
		{ 0.34, Z, "Quad", "InOut" },
	} },
	block = { hold = true, keys = {
		{ 0, Z },
		{ 0.1, { RS = { -1.2, 0, -0.45 }, LS = { -1.2, 0, 0.45 }, RE = { -2.1, 0, 0 }, LE = { -2.1, 0, 0 }, W = { 0.3, 0, 0 }, N = { 0.15, 0, 0 }, RH = { -0.2, 0, 0.1 }, LH = { 0.2, 0, -0.1 } }, "Back" },
	} },
}
for _, m in MOVES do
	m.total = m.keys[#m.keys][1]
end

local function sample(move, t, scale)
	local keys = move.keys
	local a, b = keys[1], keys[#keys]
	if t >= b[1] then
		a = b
	else
		for i = 1, #keys - 1 do
			if t >= keys[i][1] and t < keys[i + 1][1] then
				a, b = keys[i], keys[i + 1]
				break
			end
		end
	end
	local alpha = 1
	if a ~= b then
		alpha = TweenService:GetValue((t - a[1]) / (b[1] - a[1]), Enum.EasingStyle[b[3] or "Quad"], Enum.EasingDirection[b[4] or "Out"])
	end
	local out = {}
	for short in ALIASES do
		local pa, pb = a[2][short], b[2][short]
		if pa or pb then
			pa, pb = pa or { 0, 0, 0 }, pb or { 0, 0, 0 }
			out[short] = CFrame.Angles(
				(pa[1] + (pb[1] - pa[1]) * alpha) * scale,
				(pa[2] + (pb[2] - pa[2]) * alpha) * scale,
				(pa[3] + (pb[3] - pa[3]) * alpha) * scale
			)
		end
	end
	return out
end

-- ===== trails =====
local STYLE_COLOR = {
	brawl = C(255, 235, 140), kalari = C(255, 150, 80), gatka = C(230, 200, 150), pehlwani = C(255, 120, 120),
	mallakhamb = C(255, 190, 90), kabaddi = C(255, 220, 90), vfx_editor = C(255, 120, 40), guardian = C(150, 220, 255), gas_attack = C(170, 255, 140),
}
local trails = setmetatable({}, { __mode = "k" }) -- [part] = Trail
local function trailFor(part)
	local t = trails[part]
	if t and t.Parent then
		return t
	end
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, -0.6, 0)
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, 0.6, 0)
	a1.Parent = part
	t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = a0, a1
	t.Lifetime = 0.22
	t.LightEmission = 1
	t.FaceCamera = true
	t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 0.1) })
	t.Enabled = false
	t.Parent = part
	trails[part] = t
	return t
end
local function pulseTrails(model, names, color, from, dur)
	task.delay(from, function()
		local list = {}
		for _, n in names do
			local part = model:FindFirstChild(n, true)
			if part and part:IsA("BasePart") then
				local t = trailFor(part)
				t.Color = ColorSequence.new(color)
				t.Enabled = true
				table.insert(list, t)
			end
		end
		task.delay(dur, function()
			for _, t in list do
				t.Enabled = false
			end
		end)
	end)
end

-- ===== active animations =====
local active = setmetatable({}, { __mode = "k" }) -- [model] = state
local function play(model, key, style, scale, extra)
	local move = MOVES[key]
	if not move or not model or not model.Parent then
		return
	end
	local a = { key = key, style = style, move = move, t = 0, scale = scale or 1, frozenUntil = 0, hold = move.hold, fadeOut = nil }
	if extra then
		for k, v in extra do
			a[k] = v
		end
	end
	active[model] = a
	local info = Config.Moves[key]
	if info and info.limb then
		pulseTrails(model, info.limb, STYLE_COLOR[style] or C(255, 235, 140), math.max(0, info.windup - 0.05), 0.24)
	end
	return a
end

RunService.PreRender:Connect(function(dt)
	for model, a in active do
		if not model.Parent then
			active[model] = nil
		else
			local now = os.clock()
			if now >= a.frozenUntil then
				a.t += dt
			end
			local move = a.move
			local t = a.t
			local w = 1
			if a.hold then
				t = math.min(t, move.total)
				if a.fadeOut then
					w = 1 - math.clamp((now - a.fadeOut) / 0.15, 0, 1)
					if w <= 0 then
						active[model] = nil
						continue
					end
				end
				w = math.min(w, math.clamp(a.t / 0.08, 0, 1))
			else
				if t >= move.total then
					active[model] = nil
					continue
				end
				w = math.min(math.clamp(t / 0.04, 0, 1), math.clamp((move.total - t) / 0.12, 0, 1))
			end
			local j = joints(model)
			for short, cf in sample(move, t, a.scale) do
				local m = j[short]
				if m then
					m.Transform = m.Transform:Lerp(cf, w)
				end
			end
		end
	end
	-- block pose follows the Blocking attribute on any player's character
	for _, pl in Players:GetPlayers() do
		local char = pl.Character
		if char then
			local blocking = char:GetAttribute("Blocking") == true
			local a = active[char]
			if blocking and (not a or a.key ~= "block") then
				play(char, "block", nil, 1)
			elseif not blocking and a and a.key == "block" and not a.fadeOut then
				a.fadeOut = os.clock()
			end
		end
	end
end)

-- ===== camera shake + FOV punch =====
local shakeAmp, fovKick, lastKick = 0, 0, 0
RunService:BindToRenderStep("CombatCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	shakeAmp = math.max(0, shakeAmp - dt * 2.8)
	fovKick = fovKick * math.exp(-dt * 12)
	if shakeAmp > 0.003 then
		local r = shakeAmp * 0.012
		camera.CFrame = camera.CFrame * CFrame.Angles((math.random() - 0.5) * r, (math.random() - 0.5) * r, (math.random() - 0.5) * r * 2)
	end
	camera.FieldOfView = camera.FieldOfView - lastKick + fovKick
	lastKick = fovKick
end)
local function shake(power, fov)
	shakeAmp = math.min(2.5, shakeAmp + power)
	if fov then
		fovKick = math.min(9, fovKick + fov)
	end
end

-- ===== impact VFX =====
local POPS = { "DHISHOOM!", "THWACK!", "BAM!", "KAPOW!", "CHAPAK!", "WHAM!", "DHAMAAL!" }
local function impact(pos, dir, power, color)
	local anchor = Instance.new("Part")
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.CFrame = CFrame.new(pos + Vector3.new(0, 2.5, 0))
	anchor.Parent = workspace
	-- sparks
	local sp = Instance.new("ParticleEmitter")
	sp.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sp.Color = ColorSequence.new(color, C(255, 255, 255))
	sp.LightEmission = 1
	sp.Lifetime = NumberRange.new(0.2, 0.45)
	sp.Speed = NumberRange.new(14, 30)
	sp.SpreadAngle = Vector2.new(180, 180)
	sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 0) })
	sp.Rate = 0
	sp.Parent = anchor
	sp:Emit(math.floor(10 + 8 * power))
	-- flash ring
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Ball
	ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch = true, false, false, false
	ring.Material = Enum.Material.Neon
	ring.Color = color
	ring.Transparency = 0.2
	ring.Size = Vector3.new(1, 1, 1)
	ring.CFrame = anchor.CFrame
	ring.Parent = workspace
	local s = 4 + 2.2 * power
	TweenService:Create(ring, TweenInfo.new(0.16, Enum.EasingStyle.Quad), { Size = Vector3.new(s, s, s), Transparency = 1 }):Play()
	-- comic word
	if power >= 0.9 then
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(10, 4)
		bb.StudsOffset = Vector3.new(0, 1.2, 0)
		bb.AlwaysOnTop = true
		bb.Adornee = anchor
		bb.Parent = anchor
		local tl = Instance.new("TextLabel")
		tl.BackgroundTransparency = 1
		tl.Size = UDim2.fromScale(1, 1)
		tl.Text = POPS[math.random(#POPS)]
		tl.Font = Enum.Font.FredokaOne
		tl.TextScaled = true
		tl.TextColor3 = color
		tl.TextStrokeTransparency = 0
		tl.Rotation = math.random(-12, 12)
		tl.Parent = bb
		local big = 0.7 + 0.35 * math.min(power, 2.5)
		bb.Size = UDim2.fromOffset(40, 16)
		TweenService:Create(bb, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(130 * big, 52 * big) }):Play()
		TweenService:Create(bb, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { StudsOffset = Vector3.new(0, 3.2, 0) }):Play()
		task.delay(0.28, function()
			TweenService:Create(tl, TweenInfo.new(0.2), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end)
	end
	Debris:AddItem(anchor, 0.7)
	Debris:AddItem(ring, 0.3)
end

local function sfx(id, vol, speed, parent)
	if UI.sfxVolume <= 0 then
		return
	end
	local snd = Instance.new("Sound")
	snd.SoundId = id
	snd.Volume = vol * UI.sfxVolume
	snd.PlaybackSpeed = speed
	snd.Parent = parent
	snd:Play()
	Debris:AddItem(snd, 1.5)
end

R.CombatFx.OnClientEvent:Connect(function(kind, a, b, c, d, e, f)
	if kind == "anim" then
		-- a = model, b = move key, c = style key, d = scale
		play(a, b, c, d)
	elseif kind == "hit" then
		-- a = pos, b = dir, c = power, d = victim model, e = attacker model, f = hit-stop seconds
		local power = math.clamp(c or 1, 0.4, 2.5)
		local stop = f or 0.05
		local color = (e and active[e] and STYLE_COLOR[active[e].style]) or STYLE_COLOR.brawl
		impact(a, b, power, color)
		local mine = lp.Character
		if e and active[e] then
			active[e].frozenUntil = os.clock() + stop
		end
		if d and d.Parent and d:GetAttribute("Blocking") ~= true then
			play(d, "flinch", nil, math.clamp(power, 0.6, 1.6), { frozenUntil = os.clock() + stop })
			local root = d:FindFirstChild("HumanoidRootPart")
			if root then
				sfx("rbxasset://sounds/uuhhh.mp3", 0.35, 1.3 - 0.2 * power, root)
			end
		end
		if d == mine then
			shake(0.9 * power, 2)
		elseif e == mine then
			shake(0.35 * power, power > 1.4 and 4 or 0)
		end
	end
end)

-- ===== blocking input: hold R, or tap the button on touch =====
local blocking = false
local function setBlock(on)
	if blocking == on then
		return
	end
	blocking = on
	R.Block:FireServer(on)
end
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.R then
		setBlock(true)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.R then
		setBlock(false)
	end
end)
local blockBtn
blockBtn = UI.addAction("🛡️\nBlock (R)", function()
	setBlock(not blocking)
	blockBtn.BackgroundColor3 = blocking and C(40, 120, 190) or C(40, 35, 30)
end)

return {}
