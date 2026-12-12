-- Keyframe animation player for characters, driven on Motor6D.Transform so nothing has to be uploaded.
-- Clips are hand-keyed poses (see Clips.luau) with per-key easing, per-joint lag for follow-through,
-- cross-fading layers and an additive procedural pass (breathing, trembling, hover).
-- Angles are radians in CFrame.Angles order. Conventions (R15): shoulder -X raises the arm forward/up,
-- right shoulder -Z / left +Z swings it out to the side, elbow -X bends, waist +X leans forward,
-- neck -X looks up, hip -X lifts the leg forward, knee +X bends.
local RunService = game:GetService("RunService")

local Poser = {}

local ALIASES = {
	RS = { "RightShoulder", "Right Shoulder" }, LS = { "LeftShoulder", "Left Shoulder" },
	RE = { "RightElbow" }, LE = { "LeftElbow" }, RW = { "RightWrist" }, LW = { "LeftWrist" },
	W = { "Waist" }, N = { "Neck" }, Root = { "Root", "RootJoint" },
	RH = { "RightHip", "Right Hip" }, LH = { "LeftHip", "Left Hip" },
	RK = { "RightKnee" }, LK = { "LeftKnee" }, RA = { "RightAnkle" }, LA = { "LeftAnkle" },
}

local EASE = {
	linear = function(u)
		return u
	end,
	smooth = function(u)
		return u * u * (3 - 2 * u)
	end,
	inCubic = function(u)
		return u * u * u
	end,
	outCubic = function(u)
		u = 1 - u
		return 1 - u * u * u
	end,
	inOutCubic = function(u)
		if u < 0.5 then
			return 4 * u * u * u
		end
		u = -2 * u + 2
		return 1 - u * u * u / 2
	end,
	outExpo = function(u)
		return u >= 1 and 1 or 1 - 2 ^ (-10 * u)
	end,
	outBack = function(u)
		u -= 1
		return 1 + u * u * (2.70158 * u + 1.70158)
	end,
	outElastic = function(u)
		if u <= 0 or u >= 1 then
			return math.clamp(u, 0, 1)
		end
		return 2 ^ (-9 * u) * math.sin((u * 8 - 0.75) * (2 * math.pi) / 3) + 1
	end,
}
Poser.ease = EASE

-- ===== clips
-- raw = { len = seconds, loop = bool, lag = { RE = 0.04, ... }, keys = { { t, { RS = {x,y,z[,px,py,pz]}, ... }, "ease" }, ... } }
-- Keys may leave joints out; each joint interpolates between the keys that mention it.
local compiled = setmetatable({}, { __mode = "k" })
local function compile(raw)
	local c = compiled[raw]
	if c then
		return c
	end
	c = { len = raw.len, loop = raw.loop or false, lag = raw.lag or {}, tracks = {} }
	for _, key in raw.keys do
		local t, pose, ease = key[1], key[2], key[3]
		for joint, v in pose do
			local track = c.tracks[joint]
			if not track then
				track = {}
				c.tracks[joint] = track
			end
			table.insert(track, { t = t, v = { v[1] or 0, v[2] or 0, v[3] or 0, v[4] or 0, v[5] or 0, v[6] or 0 }, ease = EASE[ease or "smooth"] or EASE.smooth })
		end
	end
	for _, track in c.tracks do
		table.sort(track, function(a, b)
			return a.t < b.t
		end)
		if c.loop and track[1].t > 0 or (c.loop and track[#track].t < c.len) then
			-- close the loop: the first pose is also the pose at the end
			table.insert(track, { t = c.len + track[1].t, v = track[1].v, ease = track[1].ease })
		end
	end
	compiled[raw] = c
	return c
end

local function sample(track, t, out)
	local n = #track
	if t <= track[1].t then
		local v = track[1].v
		out[1], out[2], out[3], out[4], out[5], out[6] = v[1], v[2], v[3], v[4], v[5], v[6]
		return
	end
	for i = 2, n do
		local b = track[i]
		if t <= b.t then
			local a = track[i - 1]
			local u = b.ease((t - a.t) / math.max(1e-4, b.t - a.t))
			local av, bv = a.v, b.v
			for k = 1, 6 do
				out[k] = av[k] + (bv[k] - av[k]) * u
			end
			return
		end
	end
	local v = track[n].v
	out[1], out[2], out[3], out[4], out[5], out[6] = v[1], v[2], v[3], v[4], v[5], v[6]
end

-- ===== rigs
local rigs = {}
local Rig = {}
Rig.__index = Rig

function Poser.rig(model)
	local existing = rigs[model]
	if existing then
		existing.dying = nil -- reclaimed before it finished fading out
		return existing
	end
	local byName = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			byName[d.Name] = d
		end
	end
	local joints = {}
	for short, names in ALIASES do
		for _, n in names do
			if byName[n] then
				joints[short] = byName[n]
				break
			end
		end
	end
	local rig = setmetatable({ model = model, joints = joints, layers = {}, clock = 0, extra = nil, dying = nil, values = {} }, Rig)
	for short in joints do
		rig.values[short] = { 0, 0, 0, 0, 0, 0 }
	end
	rigs[model] = rig
	return rig
end

-- Play a clip on top of whatever is playing. opts: fade (seconds, default 0.25), speed, weight, at (start time)
function Rig:play(raw, opts)
	opts = opts or {}
	local layer = {
		clip = compile(raw), raw = raw, t = opts.at or 0, speed = opts.speed or 1,
		weight = 0, goal = opts.weight or 1, rate = 1 / math.max(0.001, opts.fade or 0.25),
	}
	if (opts.fade or 0.25) <= 0 then
		layer.weight = layer.goal
	end
	-- older layers fade out as the new one takes over (unless it is an overlay)
	if not opts.overlay then
		for _, other in self.layers do
			if not other.overlay then
				other.goal = 0
				other.rate = layer.rate
			end
		end
	end
	layer.overlay = opts.overlay or false
	table.insert(self.layers, layer)
	return layer
end

function Rig:stop(layer, fade)
	layer.goal = 0
	layer.rate = 1 / math.max(0.001, fade or 0.25)
end

-- seconds left on a non-looping layer
function Rig:remaining(layer)
	return math.max(0, (layer.clip.len - layer.t) / math.max(0.01, layer.speed))
end

function Rig:destroy(fade)
	self.dying = math.max(0.01, fade or 0.3)
	for _, layer in self.layers do
		layer.goal = 0
		layer.rate = 1 / self.dying
	end
end

local tmp = { 0, 0, 0, 0, 0, 0 }
local function step(rig, dt)
	rig.clock += dt
	local values = rig.values
	for _, v in values do
		v[1], v[2], v[3], v[4], v[5], v[6] = 0, 0, 0, 0, 0, 0
	end
	local layers = rig.layers
	for i = #layers, 1, -1 do
		local L = layers[i]
		if L.weight < L.goal then
			L.weight = math.min(L.goal, L.weight + L.rate * dt)
		elseif L.weight > L.goal then
			L.weight = math.max(L.goal, L.weight - L.rate * dt)
		end
		L.t += dt * L.speed
		if L.clip.loop then
			L.t %= L.clip.len
		end
		if L.weight <= 0 and L.goal <= 0 then
			table.remove(layers, i)
		end
	end
	for _, L in layers do
		local w = L.weight * L.weight * (3 - 2 * L.weight)
		local clip = L.clip
		for joint, track in clip.tracks do
			local v = values[joint]
			if v then
				local t = L.t - (clip.lag[joint] or 0)
				if clip.loop then
					t %= clip.len
				elseif t < 0 then
					t = 0
				end
				sample(track, t, tmp)
				for k = 1, 6 do
					v[k] += (tmp[k] - v[k]) * w
				end
			end
		end
	end
	if rig.extra then
		rig.extra(rig.clock, values, dt)
	end
	for short, motor in rig.joints do
		local v = values[short]
		if v then
			motor.Transform = CFrame.new(v[4], v[5], v[6]) * CFrame.Angles(v[1], v[2], v[3])
		end
	end
	if rig.dying then
		rig.dying -= dt
		if rig.dying <= 0 then
			for _, motor in rig.joints do
				motor.Transform = CFrame.identity
			end
			rigs[rig.model] = nil
		end
	end
end

RunService.PreRender:Connect(function(dt)
	for model, rig in rigs do
		if not model.Parent then
			rigs[model] = nil
		else
			step(rig, math.min(dt, 0.1) * (rig.timeScale or 1))
		end
	end
end)

return Poser
