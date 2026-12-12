-- Small street props reused by the neighbourhood: parked mopeds and bicycles.
local Util = require(script.Parent.Util)
local Props = {}
local C = Color3.fromRGB
local MOPEDS = { C(190, 40, 40), C(40, 80, 170), C(30, 30, 34), C(225, 225, 220), C(40, 130, 80), C(230, 170, 30) }

function Props.moped(parent, rng, x, z, yaw)
	local m = Instance.new("Model")
	m.Name = "Moped"
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
	local body = MOPEDS[rng:NextInteger(1, #MOPEDS)]
	local function P(props, l)
		props.CFrame = cf * l
		return Util.part(props, m)
	end
	for _, zz in { -2, 2 } do
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.7, 2.2, 2.2), Color = C(24, 24, 26), Material = Enum.Material.Rubber }, CFrame.new(0, 1.1, zz) * CFrame.Angles(0, 0, math.rad(90)))
	end
	P({ Name = "Body", Size = Vector3.new(1.2, 1.2, 3.4), Color = body, Material = Enum.Material.Metal }, CFrame.new(0, 1.9, 0.3))
	P({ Size = Vector3.new(1.1, 0.4, 2), Color = C(30, 26, 24), Material = Enum.Material.Fabric }, CFrame.new(0, 2.7, 0.8))
	P({ Size = Vector3.new(2.2, 0.2, 0.2), Color = C(60, 60, 64), Material = Enum.Material.Metal }, CFrame.new(0, 3.2, -1.7))
	P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7), Color = C(255, 240, 180), Material = Enum.Material.Neon, CanCollide = false }, CFrame.new(0, 2.8, -2.1))
	P({ Size = Vector3.new(0.3, 1.5, 0.3), Color = C(60, 60, 64), Material = Enum.Material.Metal }, CFrame.new(0, 2, -1.8))
	m.Parent = parent
	return m
end

function Props.bicycle(parent, rng, x, z, yaw)
	local m = Instance.new("Model")
	m.Name = "Bicycle"
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, rng:NextNumber(-0.18, 0.18)) -- leaning on something
	local col = MOPEDS[rng:NextInteger(1, #MOPEDS)]
	local function P(props, l)
		props.CFrame = cf * l
		props.CanCollide = false
		return Util.part(props, m)
	end
	for _, zz in { -2.2, 2.2 } do
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 3.2, 3.2), Color = C(30, 30, 32), Material = Enum.Material.Rubber }, CFrame.new(0, 1.6, zz) * CFrame.Angles(0, 0, math.rad(90)))
	end
	P({ Size = Vector3.new(0.2, 0.2, 4.4), Color = col, Material = Enum.Material.Metal }, CFrame.new(0, 2.6, 0) * CFrame.Angles(0.15, 0, 0))
	P({ Size = Vector3.new(0.2, 2.2, 0.2), Color = col, Material = Enum.Material.Metal }, CFrame.new(0, 2.2, 1.4) * CFrame.Angles(0.35, 0, 0))
	P({ Size = Vector3.new(0.8, 0.2, 1.4), Color = C(30, 26, 24), Material = Enum.Material.Fabric }, CFrame.new(0, 3.5, 1.5))
	P({ Size = Vector3.new(2, 0.15, 0.15), Color = C(60, 60, 64), Material = Enum.Material.Metal }, CFrame.new(0, 3.6, -1.9))
	P({ Size = Vector3.new(1.6, 0.9, 1.1), Color = C(150, 110, 70), Material = Enum.Material.Wood }, CFrame.new(0, 2.7, 2.7)) -- carrier basket
	m.Parent = parent
	return m
end

return Props
