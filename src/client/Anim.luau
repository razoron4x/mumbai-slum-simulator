-- Poses for NPCs with a purpose (washing, scrubbing, bathing, dancing, warming hands, stirring, sweeping).
-- The server tags them "ActNpc" with an Activity attribute; we drive the joints locally, only near the camera.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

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
local function set(j, name, cf)
	local m = j[name]
	if m then
		m.Transform = cf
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
	sweep = function(j, t)
		set(j, "RightShoulder", A(-0.9, 0, 0.3 * math.sin(t * 3)))
		set(j, "LeftShoulder", A(-0.9, 0, 0.3 * math.sin(t * 3)))
		set(j, "Waist", A(0.4, 0.2 * math.sin(t * 3), 0))
	end,
}

function Anim.start()
	local cam = workspace.CurrentCamera
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		local cpos = cam and cam.CFrame.Position
		if not cpos then
			return
		end
		for _, model in CollectionService:GetTagged("ActNpc") do
			local root = model:FindFirstChild("HumanoidRootPart")
			if root and (root.Position - cpos).Magnitude < 90 then
				local pose = POSES[model:GetAttribute("Activity")]
				if pose then
					pose(joints(model), t + (model:GetAttribute("Phase") or 0))
				end
			end
		end
	end)
end

return Anim
