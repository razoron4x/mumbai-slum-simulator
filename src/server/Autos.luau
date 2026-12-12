-- Auto-rickshaws (yellow-green, tiny) zipping along the lanes, plus potholes that bounce them.
-- Getting bumped is pure slapstick: a short stun and a fling, no damage.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(script.Parent.Util)
local Neighborhood = require(script.Parent.Neighborhood)

local Autos = {}
local C = Color3.fromRGB
local autos = {}
local potholes = {}
local HONKS = { "BEEP BEEP!", "PEEP PEEP!", "Aaage hato!", "Brrrrm!" }

local function buildAuto()
	local m = Instance.new("Model")
	m.Name = "AutoRickshaw"
	local function p(size, color, off, mat, shape)
		local x = Util.part({ Size = size, Color = color, Material = mat or Enum.Material.SmoothPlastic, Shape = shape, CanCollide = false, CFrame = CFrame.new(off) }, m)
		return x
	end
	local body = p(Vector3.new(4.2, 2.2, 6), C(235, 200, 40), Vector3.new(0, 2.4, 0))
	p(Vector3.new(4.4, 0.5, 6.2), C(40, 120, 60), Vector3.new(0, 1.2, 0))
	p(Vector3.new(4.6, 0.3, 6.8), C(25, 100, 50), Vector3.new(0, 4.0, -0.2)) -- roof
	p(Vector3.new(3, 1.6, 0.3), C(150, 210, 230), Vector3.new(0, 2.9, 3.1), nil).Transparency = 0.4 -- windscreen
	for _, w in { { -2, 2 }, { 2, 2 }, { 0, -2.2 } } do
		local wheel = p(Vector3.new(1.4, 1.4, 1.4), C(25, 25, 28), Vector3.new(w[1], 0.9, w[2]), nil, Enum.PartType.Ball)
	end
	m.PrimaryPart = body
	m.Parent = workspace
	return m
end

function Autos.init()
	if not Config.AUTOS_ENABLED then
		return
	end
	local lanes = {}
	for _, r in Neighborhood.roads do
		local horizontal = (r.x2 - r.x1) > (r.z2 - r.z1)
		table.insert(lanes, { r = r, h = horizontal })
	end
	-- potholes: dark discs on the lanes
	for _, l in lanes do
		for _ = 1, 6 do
			local r = l.r
			local x = r.x1 + math.random() * (r.x2 - r.x1)
			local z = r.z1 + math.random() * (r.z2 - r.z1)
			local d = Util.part({ Name = "Pothole", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 4, 4), Color = C(18, 16, 14), Material = Enum.Material.Slate, CanCollide = false, CFrame = CFrame.new(x, 0.16, z) * CFrame.Angles(0, 0, math.rad(90)) }, workspace)
			d.Transparency = 1 -- the real pits are cut into the road by Streetlife; this disc only drives the rickshaw hop
			table.insert(potholes, d)
		end
	end
	-- autos
	local COUNT = 14
	for i = 1, COUNT do
		local l = lanes[(i - 1) % #lanes + 1]
		local r = l.r
		local model = buildAuto()
		local a = {
			model = model,
			l = l,
			t = math.random(),
			dir = (i % 2 == 0) and 1 or -1,
			speed = 22 + math.random() * 14,
			off = (math.random() - 0.5) * 6,
			cool = {},
			bounce = 0,
		}
		autos[i] = a
	end
	local last = os.clock()
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.05 then
			return
		end
		local step = acc
		acc = 0
		if #Players:GetPlayers() == 0 then
			return
		end
		local players = {}
		for _, pl in Players:GetPlayers() do
			local h = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
			if h then
				table.insert(players, { pl = pl, h = h })
			end
		end
		for _, a in autos do
			local r = a.l.r
			local len = a.l.h and (r.x2 - r.x1) or (r.z2 - r.z1)
			a.t += a.dir * a.speed * step / len
			if a.t > 1 or a.t < 0 then
				a.dir = -a.dir
				a.t = math.clamp(a.t, 0, 1)
			end
			local cx, cz = (r.x1 + r.x2) / 2, (r.z1 + r.z2) / 2
			local x, z, face
			if a.l.h then
				x = r.x1 + a.t * len
				z = cz + a.off * ((r.z2 - r.z1) / 12) * 0.5
				face = Vector3.new(a.dir, 0, 0)
			else
				z = r.z1 + a.t * len
				x = cx + a.off * ((r.x2 - r.x1) / 12) * 0.5
				face = Vector3.new(0, 0, a.dir)
			end
			-- pothole hop
			a.bounce = math.max(0, a.bounce - step * 6)
			for _, d in potholes do
				if math.abs(d.Position.X - x) < 3 and math.abs(d.Position.Z - z) < 3 then
					a.bounce = 1
					break
				end
			end
			local y = math.sin(a.bounce * math.pi) * 1.8
			a.model:PivotTo(CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(x, y, z) + face))
			-- bump players
			for _, e in players do
				local d = e.h.Position - Vector3.new(x, e.h.Position.Y, z)
				if d.Magnitude < 5 and (a.cool[e.pl] or 0) < os.clock() then
					a.cool[e.pl] = os.clock() + 3
					local CombatRef = Autos.Combat
					if CombatRef then
						CombatRef.stun(e.pl, 1.2)
					end
					e.h.AssemblyLinearVelocity = (d.Magnitude > 0.1 and d.Unit or face) * 45 + Vector3.new(0, 38, 0)
					local head = e.h.Parent:FindFirstChild("Head")
					if head then
						local bg = Util.billboard(head, "🛺 " .. HONKS[math.random(#HONKS)], { y = 2.8, w = 200, h = 34, color = C(255, 220, 90), onTop = true })
						game:GetService("Debris"):AddItem(bg, 2)
					end
				end
			end
		end
	end)
end

return Autos
