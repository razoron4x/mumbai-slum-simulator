-- Meditation (press P): sit in lotus, float a little, wear a saffron robe, slowly heal. Press P again to stop.
-- The pose is drawn by the client Anim module (tag "ActNpc", Activity "meditate"); this module owns the robe,
-- the hover and the healing. Taking damage breaks the trance.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local R = require(game:GetService("ReplicatedStorage").Shared.Remotes)
local State = require(script.Parent.State)

local Meditate = {}
local C = Color3.fromRGB
local active = {}

local SAFFRON, SASH = C(255, 138, 28), C(150, 40, 28)

local function weldTo(target, size, color, offset, name, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.Fabric
	p.Shape = shape or Enum.PartType.Block
	p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
	p.CFrame = target.CFrame * offset
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = target, p
	w.Parent = p
	return p
end

local function dressRobe(char)
	local folder = Instance.new("Folder")
	folder.Name = "MeditationRobe"
	local function limb(name, size, color, off, pname)
		local t = char:FindFirstChild(name)
		if t then
			weldTo(t, size, color, off or CFrame.new(), pname).Parent = folder
		end
	end
	limb("UpperTorso", Vector3.new(2.25, 2.1, 1.3), SAFFRON, CFrame.new(), "RobeTop")
	limb("LowerTorso", Vector3.new(2.25, 2.7, 1.35), SAFFRON, CFrame.new(0, -0.9, 0), "RobeSkirt")
	limb("LowerTorso", Vector3.new(2.3, 0.35, 1.4), SASH, CFrame.new(0, 0.45, 0), "RobeSash")
	limb("RightUpperArm", Vector3.new(1.2, 1.4, 1.2), SAFFRON, CFrame.new(), "RobeSleeve")
	limb("LeftUpperArm", Vector3.new(1.2, 1.4, 1.2), SAFFRON, CFrame.new(), "RobeSleeve")
	limb("RightLowerArm", Vector3.new(1.15, 1.2, 1.15), SAFFRON, CFrame.new(), "RobeSleeve")
	limb("LeftLowerArm", Vector3.new(1.15, 1.2, 1.15), SAFFRON, CFrame.new(), "RobeSleeve")
	local head = char:FindFirstChild("Head")
	if head then
		local halo = weldTo(head, Vector3.new(0.12, 3, 3), C(255, 214, 90), CFrame.new(0, 0.35, 0.9) * CFrame.Angles(0, 0, math.rad(90)), "Halo", Enum.PartType.Cylinder)
		halo.Material = Enum.Material.Neon
		halo.Transparency = 0.45
		halo.Parent = folder
	end
	local torso = char:FindFirstChild("UpperTorso")
	if torso then
		local glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness = C(255, 200, 110), 9, 0.8
		glow.Parent = torso
		glow.Name = "MeditationGlow"
		local em = Instance.new("ParticleEmitter")
		em.Name = "MeditationSparks"
		em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		em.Color = ColorSequence.new(C(255, 224, 140))
		em.Size = NumberSequence.new(0.35, 0)
		em.Lifetime = NumberRange.new(1.2, 2)
		em.Rate = 5
		em.Speed = NumberRange.new(0.5, 1.2)
		em.Acceleration = Vector3.new(0, 1.5, 0)
		em.Parent = torso
	end
	folder.Parent = char
end

local function stop(pl, message)
	local a = active[pl]
	if not a then
		return
	end
	active[pl] = nil
	a.conn:Disconnect()
	local char = pl.Character
	if char then
		char:SetAttribute("Meditating", nil)
		char:SetAttribute("Activity", nil)
		CollectionService:RemoveTag(char, "ActNpc")
		for _, n in { "MeditationRobe" } do
			local f = char:FindFirstChild(n)
			if f then
				f:Destroy()
			end
		end
		local torso = char:FindFirstChild("UpperTorso")
		for _, n in { "MeditationGlow", "MeditationSparks" } do
			local o = torso and torso:FindFirstChild(n)
			if o then
				o:Destroy()
			end
		end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp then
			hrp.Anchored = false
			hrp.CFrame = a.rot + a.base + Vector3.new(0, 0.5, 0)
		end
	end
	if message then
		State.notify(pl, message, C(255, 220, 160))
	end
end

local function start(pl)
	local char = pl.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and hrp) or hum.Health <= 0 or hum.Sit then
		return
	end
	-- only from solid ground, so nobody hangs in the air over a pit or the river
	if hum.FloorMaterial == Enum.Material.Air then
		return
	end
	local a = { base = hrp.Position, rot = hrp.CFrame - hrp.CFrame.Position, t0 = os.clock(), last = hum.Health }
	a.conn = hum.HealthChanged:Connect(function(h)
		if h < a.last - 0.01 then
			stop(pl, "Something hit you. The trance is broken.")
		end
		a.last = h
	end)
	active[pl] = a
	dressRobe(char)
	char:SetAttribute("Meditating", true)
	char:SetAttribute("Activity", "meditate")
	CollectionService:AddTag(char, "ActNpc")
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.Anchored = true
	State.notify(pl, "You sit, breathe, and float a little. Press P to stand up.", C(255, 220, 160))
end

function Meditate.init()
	R.Meditate.OnServerEvent:Connect(function(pl)
		if active[pl] then
			stop(pl)
		else
			start(pl)
		end
	end)
	Players.PlayerRemoving:Connect(function(pl)
		active[pl] = nil
	end)
	-- hover and slow healing
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		for pl, a in active do
			local char = pl.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not (hrp and hum) or hum.Health <= 0 then
				stop(pl)
			else
				local t = now - a.t0
				local lift = math.min(t / 1.2, 1) * 2.4 + 0.25 * math.sin(t * 1.6)
				hrp.CFrame = CFrame.new(a.base + Vector3.new(0, lift, 0)) * a.rot
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			for pl, a in active do
				local hum = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 and hum.Health < hum.MaxHealth then
					local p = State.get(pl)
					local calm = (p and p.stats and p.stats.calm) or 0
					hum.Health = math.min(hum.MaxHealth, hum.Health + 1 + 0.6 * calm)
					a.last = hum.Health
				end
			end
		end
	end)
end

return Meditate
