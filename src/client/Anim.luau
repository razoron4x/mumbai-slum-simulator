-- Poses for NPCs with a purpose (washing, scrubbing, bathing, dancing, warming hands, stirring, sweeping).
-- The server tags them "ActNpc" with an Activity attribute; we drive the joints locally, only near the camera.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Quality = require(script.Parent.Quality)
local Anim = {}

local JOINTS = { "RightShoulder", "LeftShoulder", "RightElbow", "LeftElbow", "Waist", "Neck", "RightHip", "LeftHip", "Right Shoulder", "Left Shoulder" }
local cache = setmetatable({}, { __mode = "k" })

local function joints(model)
	local j = cache[model]
	if j then
		return j
	end
	j = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			j[d.Name] = d
		end
	end
	cache[model] = j
	return j
end

local A = CFrame.Angles
local posed = {} -- what the current pose wrote this frame, so the life layer can add to it instead of piling up
local function set(j, name, cf)
	local m = j[name]
	if m then
		m.Transform = cf
		posed[name] = cf
	end
end

-- Life layer on top of every activity: breathing, weight shifts, a wandering gaze, and a glance at a
-- player who walks up. Without it the loops read as machines; with it each NPC looks like it is thinking.
local IDENT = CFrame.new()
local gaze = setmetatable({}, { __mode = "k" }) -- [model] = smoothed head yaw toward the player
local function alive(j, t, model, root, cpos, dt)
	local seed = (model:GetAttribute("Phase") or 0) * 7.3
	local breath = math.sin(t * 1.7 + seed)
	local drift = math.noise(t * 0.22, seed)
	local nod = math.noise(t * 0.31, seed + 40)
	local want = 0
	local to = cpos - root.Position
	if to.Magnitude < 16 then
		local loc = root.CFrame:VectorToObjectSpace(to)
		if loc.Z < 2 then
			want = math.clamp(math.atan2(-loc.X, -loc.Z), -1.1, 1.1)
		end
	end
	local g = gaze[model] or 0
	g += (want - g) * math.min(1, dt * 4)
	gaze[model] = g
	local neck, waist = j.Neck, j.Waist
	if neck then
		neck.Transform = (posed.Neck or IDENT) * CFrame.Angles(0.1 * nod - 0.02 * breath, g + 0.45 * drift * (1 - math.abs(g)), 0.04 * drift)
	end
	if waist then
		waist.Transform = (posed.Waist or IDENT) * CFrame.Angles(0.022 * breath, 0.07 * drift + g * 0.25, 0.03 * math.sin(t * 0.6 + seed))
	end
end

local POSES = {
	scrub = function(j, t)
		set(j, "RightShoulder", A(-1.25 + 0.3 * math.sin(t * 9), 0, 0))
		set(j, "LeftShoulder", A(-1.0 + 0.3 * math.sin(t * 9 + 2), 0, 0))
		set(j, "RightElbow", A(-0.5, 0, 0))
		set(j, "Waist", A(0.55 + 0.05 * math.sin(t * 9), 0, 0))
	end,
	wash = function(j, t)
		set(j, "RightShoulder", A(-0.9 + 0.55 * math.sin(t * 4), 0, 0))
		set(j, "LeftShoulder", A(-0.9 - 0.55 * math.sin(t * 4), 0, 0))
		set(j, "RightElbow", A(-0.7, 0, 0))
		set(j, "LeftElbow", A(-0.7, 0, 0))
		set(j, "Waist", A(0.7, 0, 0))
	end,
	bathe = function(j, t)
		set(j, "RightShoulder", A(-2.6 + 0.25 * math.sin(t * 2.5), 0, -0.2))
		set(j, "RightElbow", A(-0.9 + 0.3 * math.sin(t * 2.5), 0, 0))
		set(j, "LeftShoulder", A(-0.7 + 0.4 * math.sin(t * 5), 0, 0.3))
		set(j, "Neck", A(0.25 * math.sin(t * 2.5), 0, 0))
	end,
	dance = function(j, t)
		local s = math.sin(t * 5)
		set(j, "RightShoulder", A(-2.7 + 0.4 * s, 0, -0.35))
		set(j, "LeftShoulder", A(-2.7 - 0.4 * s, 0, 0.35))
		set(j, "RightElbow", A(-0.5, 0, 0))
		set(j, "LeftElbow", A(-0.5, 0, 0))
		set(j, "Waist", A(0, 0.3 * s, 0.14 * s))
		set(j, "RightHip", A(0.35 * s, 0, 0))
		set(j, "LeftHip", A(-0.35 * s, 0, 0))
	end,
	warm = function(j, t)
		set(j, "RightShoulder", A(-1.25, 0, 0.12))
		set(j, "LeftShoulder", A(-1.25, 0, -0.12))
		set(j, "RightElbow", A(-0.5 + 0.03 * math.sin(t * 28), 0, 0))
		set(j, "LeftElbow", A(-0.5 - 0.03 * math.sin(t * 28), 0, 0))
		set(j, "Waist", A(0.12, 0, 0))
	end,
	stir = function(j, t)
		set(j, "RightShoulder", A(-1.0 + 0.2 * math.sin(t * 6), 0, 0.25 * math.cos(t * 6)))
		set(j, "RightElbow", A(-0.8, 0, 0))
		set(j, "LeftShoulder", A(-0.4, 0, -0.2))
		set(j, "Waist", A(0.2, 0, 0))
	end,
	throw = function(j, t, model)
		local k = workspace:GetServerTimeNow() - (model:GetAttribute("ThrowT") or -99)
		if k >= 0 and k < 1.2 then
			if k < 0.55 then -- wind-up: lean back, arm cocked behind
				local u = k / 0.55
				set(j, "RightShoulder", A(0.4 + 1.6 * u, 0, -0.3 * u))
				set(j, "RightElbow", A(-1.1 * u, 0, 0))
				set(j, "Waist", A(-0.35 * u, -0.5 * u, 0))
			elseif k < 0.8 then -- the heave
				local u = (k - 0.55) / 0.25
				set(j, "RightShoulder", A(2.0 - 4.1 * u, 0, -0.3 + 0.3 * u))
				set(j, "RightElbow", A(-1.1 + 1.0 * u, 0, 0))
				set(j, "Waist", A(-0.35 + 0.8 * u, -0.5 + 0.9 * u, 0))
			else
				set(j, "RightShoulder", A(-2.1 + 1.6 * (k - 0.8) / 0.4, 0, 0))
				set(j, "Waist", A(0.45 - 0.45 * (k - 0.8) / 0.4, 0.4 - 0.4 * (k - 0.8) / 0.4, 0))
			end
		else -- waiting for the next target: arms folded-ish, glancing around
			set(j, "RightShoulder", A(-0.5, 0, 0.1))
			set(j, "RightElbow", A(-1.2, 0, 0))
			set(j, "Neck", A(0, 0.5 * math.sin(t * 0.8), 0))
		end
	end,
	meditate = function(j, t) -- cross-legged, hands resting on the knees, slow breathing
		local b = math.sin(t * 1.1)
		set(j, "RightHip", A(-1.45, 0, -0.55))
		set(j, "LeftHip", A(-1.45, 0, 0.55))
		set(j, "RightKnee", A(2.0, 0, 0))
		set(j, "LeftKnee", A(2.0, 0, 0))
		set(j, "RightShoulder", A(-0.55, 0, -0.35))
		set(j, "LeftShoulder", A(-0.55, 0, 0.35))
		set(j, "RightElbow", A(-0.7, 0, 0))
		set(j, "LeftElbow", A(-0.7, 0, 0))
		set(j, "Waist", A(0.02 * b, 0, 0))
		set(j, "Neck", A(0.04, 0, 0))
	end,
	laundry = function(j, t)
		local s = math.sin(t * 1.8)
		set(j, "RightShoulder", A(-2.7 + 0.15 * s, 0, -0.2))
		set(j, "LeftShoulder", A(-2.6 - 0.15 * s, 0, 0.2))
		set(j, "RightElbow", A(-0.3 + 0.3 * math.sin(t * 3.6), 0, 0))
		set(j, "LeftElbow", A(-0.3, 0, 0))
		set(j, "Waist", A(-0.12 + 0.05 * s, 0, 0))
	end,
	wave = function(j, t) -- shouting at the street and waving
		set(j, "RightShoulder", A(-2.9, 0, -0.25))
		set(j, "RightElbow", A(-0.6 + 0.7 * math.sin(t * 8), 0, 0))
		set(j, "LeftShoulder", A(-0.4 + 0.3 * math.sin(t * 2), 0, 0.3))
		set(j, "Neck", A(-0.2 + 0.1 * math.sin(t * 8), 0, 0))
	end,
	chai = function(j, t) -- sip, pause, sip
		local c = (math.sin(t * 0.9) + 1) / 2
		c = c * c * (3 - 2 * c)
		set(j, "RightShoulder", A(-0.4 - 1.0 * c, 0, 0))
		set(j, "RightElbow", A(-0.5 - 1.2 * c, 0, 0))
		set(j, "Neck", A(-0.15 * c, 0, 0))
		set(j, "LeftShoulder", A(-0.9, 0, 0.1))
		set(j, "LeftElbow", A(-1.0, 0, 0))
	end,
	smoke = function(j, t)
		local c = (math.sin(t * 0.6) + 1) / 2
		c = c * c * (3 - 2 * c)
		set(j, "RightShoulder", A(-0.5 - 0.9 * c, 0, 0.2))
		set(j, "RightElbow", A(-0.6 - 1.3 * c, 0, 0))
		set(j, "Neck", A(0.2 * c, 0, 0))
	end,
	kite = function(j, t) -- tugging the string
		set(j, "RightShoulder", A(-2.3 + 0.25 * math.sin(t * 3), 0, -0.3))
		set(j, "RightElbow", A(-0.3 + 0.35 * math.sin(t * 3), 0, 0))
		set(j, "LeftShoulder", A(-1.6, 0, 0.25))
		set(j, "Neck", A(-0.55, 0, 0))
		set(j, "Waist", A(-0.12, 0, 0))
	end,
	chat = function(j, t) -- talking with their hands
		local a, b = math.sin(t * 2.3), math.sin(t * 3.1 + 1)
		set(j, "RightShoulder", A(-1.0 + 0.5 * a, 0, -0.2))
		set(j, "RightElbow", A(-0.9 + 0.4 * b, 0, 0))
		set(j, "LeftShoulder", A(-0.8 + 0.4 * b, 0, 0.2))
		set(j, "LeftElbow", A(-0.8 + 0.3 * a, 0, 0))
		set(j, "Neck", A(0.1 * a, 0.35 * math.sin(t * 0.7), 0))
	end,
	sweep = function(j, t)
		set(j, "RightShoulder", A(-0.9, 0, 0.3 * math.sin(t * 3)))
		set(j, "LeftShoulder", A(-0.9, 0, 0.3 * math.sin(t * 3)))
		set(j, "Waist", A(0.4, 0.2 * math.sin(t * 3), 0))
	end,
}

-- Spin show: the dealer channels power (arms raised and trembling), then throws the reveal.
POSES.channel = function(j, t, _, k)
	k = k or 1 -- intensity 0..2
	local sh = math.sin(t * (9 + 5 * k)) * 0.04 * k
	set(j, "RightShoulder", A(-2.55 + sh, 0, -0.55 - 0.15 * k))
	set(j, "LeftShoulder", A(-2.55 - sh, 0, 0.55 + 0.15 * k))
	set(j, "RightElbow", A(-0.25 + sh * 3, 0, 0))
	set(j, "LeftElbow", A(-0.25 - sh * 3, 0, 0))
	set(j, "Neck", A(-0.35, 0, sh))
	set(j, "Waist", A(-0.18 + sh, 0, 0))
end
POSES.reveal = function(j, t, _, k)
	-- k: 0..1 over the throw. Arms snap forward and down, then spread wide.
	local u = math.clamp(k or 0, 0, 1)
	set(j, "RightShoulder", A(-1.5 - 1.3 * u, 0, -0.2 - 0.9 * u))
	set(j, "LeftShoulder", A(-1.5 - 1.3 * u, 0, 0.2 + 0.9 * u))
	set(j, "RightElbow", A(-0.15, 0, 0))
	set(j, "LeftElbow", A(-0.15, 0, 0))
	set(j, "Neck", A(-0.4 * u, 0, 0))
	set(j, "Waist", A(0.25 - 0.45 * u, 0, 0))
end
POSES.celebrate = function(j, t)
	local s = math.sin(t * 7)
	set(j, "RightShoulder", A(-2.9 + 0.2 * s, 0, -0.35))
	set(j, "LeftShoulder", A(-2.9 - 0.2 * s, 0, 0.35))
	set(j, "RightElbow", A(-0.2, 0, 0))
	set(j, "LeftElbow", A(-0.2, 0, 0))
	set(j, "Waist", A(-0.1, 0.12 * s, 0))
end

-- Drive one pose by hand (used by the spin cinematic). Pass nil to clear nothing; the caller stops calling it.
function Anim.pose(model, name, t, k)
	local pose = POSES[name]
	if pose and model then
		pose(joints(model), t, model, k)
	end
end

function Anim.reset(model)
	for _, m in joints(model) do
		m.Transform = CFrame.new()
	end
end

function Anim.start()
	local cam = workspace.CurrentCamera
	-- cached NPC list (GetTagged builds a new table every call; doing that 60x a second is pure garbage)
	local npcs = {}
	for _, m in CollectionService:GetTagged("ActNpc") do
		npcs[m] = true
	end
	CollectionService:GetInstanceAddedSignal("ActNpc"):Connect(function(m)
		npcs[m] = true
	end)
	CollectionService:GetInstanceRemovedSignal("ActNpc"):Connect(function(m)
		npcs[m] = nil
	end)
	local frame, accum = 0, 0
	local activeList, nextScan = {}, 0
	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		local cpos = cam and cam.CFrame.Position
		if not cpos then
			return
		end
		frame += 1
		accum += dt
		-- rescan which NPCs are in range only twice a second (was a root lookup + distance for every NPC every frame)
		if t >= nextScan then
			nextScan = t + 0.5
			table.clear(activeList)
			local scanR = Quality.radius(90) + 12
			for model in npcs do
				local root = model:FindFirstChild("HumanoidRootPart")
				if root and (root.Position - cpos).Magnitude < scanR then
					activeList[model] = root
				end
			end
		end
		local far = frame % 3 == 0 -- distant NPCs only animate every 3rd frame, using the time since their last update
		local lowTier = Quality.tier == 1
		local radius = Quality.radius(90)
		local near = radius * 0.4
		for model, root in activeList do
			if root.Parent then
				local d = (root.Position - cpos).Magnitude
				if d < radius and (d < near and (not lowTier or frame % 2 == 0) or far) then
					local pose = POSES[model:GetAttribute("Activity")]
					if pose then
						table.clear(posed)
						local j = joints(model)
						pose(j, t + (model:GetAttribute("Phase") or 0), model)
						alive(j, t, model, root, cpos, d < near and dt or accum)
					end
				end
			end
		end
		if far then
			accum = 0
		end
	end)
end

return Anim
