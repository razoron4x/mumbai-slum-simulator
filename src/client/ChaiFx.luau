-- Chai stalls come alive: steam off every kettle and a slow pour arc into the cups, on a loop.
-- Only the nearest few kettles animate (3 on medium devices, 5 on high, none on low) so it stays cheap.
local Players = game:GetService("Players")
local Quality = require(script.Parent.Quality)

local lp = Players.LocalPlayer
local kettles = {} -- part -> true
local live = {} -- part -> { anchor, steam, pour }

local function track(inst)
	if inst.Name == "Kettle" and inst:IsA("BasePart") then
		kettles[inst] = true
		inst.AncestryChanged:Connect(function()
			if not inst.Parent then
				kettles[inst] = nil
			end
		end)
	end
end
for _, d in workspace:GetDescendants() do
	track(d)
end
workspace.DescendantAdded:Connect(track)

local function attach(k)
	local a = Instance.new("Part")
	a.Anchored, a.CanCollide, a.CanQuery, a.CanTouch, a.CastShadow, a.Transparency, a.Size = true, false, false, false, false, 1, Vector3.new(0.4, 0.4, 0.4)
	a.CFrame = CFrame.new(k.Position + Vector3.new(0.9, 0.2, 0))
	a.Name = "ChaiFxAnchor"
	local steam = Instance.new("ParticleEmitter")
	steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	steam.Color = ColorSequence.new(Color3.fromRGB(235, 235, 240))
	steam.Lifetime = NumberRange.new(1.4, 2.2)
	steam.Speed = NumberRange.new(1.5, 2.5)
	steam.EmissionDirection = Enum.NormalId.Top
	steam.SpreadAngle = Vector2.new(15, 15)
	steam.Acceleration = Vector3.new(0.4, 0.6, 0)
	steam.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1.6) })
	steam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	steam.LightInfluence = 0.7
	steam.Rate = 5
	steam.Parent = a
	local pour = Instance.new("ParticleEmitter")
	pour.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pour.Color = ColorSequence.new(Color3.fromRGB(176, 108, 52))
	pour.Lifetime = NumberRange.new(0.5, 0.7)
	pour.Speed = NumberRange.new(4, 5)
	pour.EmissionDirection = Enum.NormalId.Right
	pour.SpreadAngle = Vector2.new(3, 3)
	pour.Acceleration = Vector3.new(0, -42, 0)
	pour.Size = NumberSequence.new(0.28)
	pour.Transparency = NumberSequence.new(0.1)
	pour.LightInfluence = 1
	pour.Rate = 0
	pour.Parent = a
	a.Parent = workspace
	live[k] = { a = a, steam = steam, pour = pour }
end

task.spawn(function()
	local n = 0
	while true do
		local tier = Quality.tier
		local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		local cap = tier == 1 and 0 or tier == 2 and 3 or 5
		local near = {}
		if hrp and cap > 0 then
			for k in kettles do
				local d = (k.Position - hrp.Position).Magnitude
				if d < 55 then
					table.insert(near, { k, d })
				end
			end
			table.sort(near, function(x, y)
				return x[2] < y[2]
			end)
		end
		local want = {}
		for i = 1, math.min(cap, #near) do
			local k = near[i][1]
			want[k] = true
			if not live[k] then
				attach(k)
			end
		end
		for k, fx in live do
			if not want[k] or not k.Parent then
				fx.a:Destroy()
				live[k] = nil
			end
		end
		n += 1
		-- pour for the first 1.4 seconds of every 4 second cycle, kettles out of step with each other
		for k, fx in live do
			local phase = (os.clock() + k.Position.X * 0.37) % 4
			fx.pour.Rate = phase < 1.4 and 38 or 0
		end
		task.wait(0.25)
	end
end)

return {}
