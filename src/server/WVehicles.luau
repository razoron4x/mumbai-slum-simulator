-- Buyable scooters and mopeds (pick 10): five types, faster ones cost more. Zigzag past walkers for tips, spam H to honk.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local WR = require(ReplicatedStorage.Shared.WorldRemotes)
local WorldCfg = require(ReplicatedStorage.Shared.WorldCfg)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local WLib = require(script.Parent.WLib)

local WVehicles = {}
local C = WLib.C
local active = {} -- [Player] = { model, seat, def, lv, al, yaw, speed, owner }
local lastSpawn, lastHonk = {}, {}
local defs = {}
for _, d in WorldCfg.Vehicles do
	defs[d.id] = d
end

local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = a, b
	w.Parent = b
end

local function bit(model, seat, size, cf, color, material, extra)
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.Massless = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in extra or {} do
		p[k] = v
	end
	p.Parent = model
	weld(seat, p)
	return p
end

local function build(def, cf)
	local m = Instance.new("Model")
	m.Name = "Scooter_" .. def.id
	local seat = Instance.new("VehicleSeat")
	seat.Name = "Seat"
	seat.Size = Vector3.new(2, 0.8, 3.6)
	seat.CFrame = cf * CFrame.new(0, 2.2, 0)
	seat.Color = C(40, 36, 40)
	seat.Material = Enum.Material.Fabric
	seat.MaxSpeed = 0
	seat.Torque = 0
	seat.TurnSpeed = 0
	seat.CustomPhysicalProperties = PhysicalProperties.new(0.5, 0, 0, 100, 1)
	seat.Parent = m
	m.PrimaryPart = seat
	local col = def.color
	local o = function(x, y, z)
		return cf * CFrame.new(x, y, z)
	end
	-- skid (collision with the ground, zero friction)
	bit(m, seat, Vector3.new(1.4, 0.5, 4.2), o(0, 0.35, 0), C(60, 60, 60), nil, { CanCollide = true, Transparency = 1, Massless = false, CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 100, 1) })
	-- wheels
	for _, z in { -2.1, 2.0 } do
		bit(m, seat, Vector3.new(0.7, 2.2, 2.2), o(0, 1.1, z), C(30, 30, 34), Enum.Material.Rubber, { Shape = Enum.PartType.Cylinder })
		bit(m, seat, Vector3.new(0.75, 1.1, 1.1), o(0, 1.1, z), C(200, 200, 205), Enum.Material.Metal, { Shape = Enum.PartType.Cylinder })
	end
	-- body: floor, front cowl, rear cowl, leg shield
	bit(m, seat, Vector3.new(1.8, 0.5, 4.4), o(0, 1.6, 0.2), col, Enum.Material.Metal)
	bit(m, seat, Vector3.new(1.9, 2.2, 0.5), o(0, 2.9, -1.7), col, Enum.Material.Metal)
	bit(m, seat, Vector3.new(1.9, 1.6, 2), o(0, 2.4, 1.6), col, Enum.Material.Metal)
	bit(m, seat, Vector3.new(2.6, 0.3, 0.3), o(0, 4.2, -1.9), C(50, 50, 55), Enum.Material.Metal) -- handlebars
	bit(m, seat, Vector3.new(0.4, 0.4, 0.6), o(1.4, 4.2, -1.9), C(30, 30, 30))
	bit(m, seat, Vector3.new(0.4, 0.4, 0.6), o(-1.4, 4.2, -1.9), C(30, 30, 30))
	bit(m, seat, Vector3.new(0.9, 0.9, 0.5), o(0, 3.7, -2.2), C(255, 245, 190), Enum.Material.Neon, { Shape = Enum.PartType.Ball }) -- headlight
	bit(m, seat, Vector3.new(0.7, 0.4, 0.2), o(0, 2.8, 2.7), C(255, 40, 30), Enum.Material.Neon)
	-- mirror + exhaust
	bit(m, seat, Vector3.new(0.12, 0.8, 0.12), o(1.2, 4.7, -1.9), C(40, 40, 40), Enum.Material.Metal)
	bit(m, seat, Vector3.new(0.5, 0.5, 0.2), o(1.2, 5.2, -1.9), C(180, 190, 200), Enum.Material.Metal)
	bit(m, seat, Vector3.new(0.5, 0.5, 2), o(-1.1, 1.0, 2.4), C(150, 150, 156), Enum.Material.Metal, { Shape = Enum.PartType.Cylinder })
	if def.speed > 60 then
		bit(m, seat, Vector3.new(2, 0.2, 1.4), o(0, 4.4, 0.4), C(255, 255, 255), Enum.Material.Glass, { Transparency = 0.5 })
	end
	if def.id == "royal" then
		bit(m, seat, Vector3.new(0.6, 0.6, 0.6), o(0, 5.3, 2.6), C(255, 215, 0), Enum.Material.Neon, { Shape = Enum.PartType.Ball })
		local att = Instance.new("Attachment")
		att.Parent = seat
		local pe = Instance.new("ParticleEmitter")
		pe.Rate = 18
		pe.Lifetime = NumberRange.new(0.6, 1.1)
		pe.Speed = NumberRange.new(2, 4)
		pe.Color = ColorSequence.new(C(255, 220, 90))
		pe.LightEmission = 0.8
		pe.Size = NumberSequence.new(0.5, 0)
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Parent = att
	end
	-- physics: plane velocity + upright, yaw locked to our own angle
	local att = Instance.new("Attachment")
	att.Parent = seat
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	lv.PrimaryTangentAxis = Vector3.xAxis
	lv.SecondaryTangentAxis = Vector3.zAxis
	lv.PlaneVelocity = Vector2.zero
	lv.MaxForce = 60000
	lv.Parent = seat
	local al = Instance.new("AlignOrientation")
	al.Mode = Enum.OrientationAlignmentMode.OneAttachment
	al.Attachment0 = att
	al.RigidityEnabled = true
	al.CFrame = cf.Rotation
	al.Parent = seat
	return m, seat, lv, al
end

local function despawn(player)
	local v = active[player]
	if v then
		active[player] = nil
		if v.model then
			v.model:Destroy()
		end
	end
end

local function spawnFor(player, id)
	local w = WLib.data(player)
	local def = defs[id]
	local root = WLib.rootOf(player)
	if not w or not def or not root or not w.vehicles[id] then
		return
	end
	if not WLib.cooldown(lastSpawn, player, 3) then
		return
	end
	despawn(player)
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.1 then
		look = Vector3.new(0, 0, -1)
	end
	look = look.Unit
	local pos = Vector3.new(root.Position.X, 0, root.Position.Z) + look * 6
	local yaw = math.atan2(-look.X, -look.Z)
	local cf = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
	local m, seat, lv, al = build(def, cf)
	m:SetAttribute("OwnerId", player.UserId)
	m.Parent = WLib.folder("Vehicles")
	pcall(function()
		seat:SetNetworkOwner(nil)
	end)
	local v = { model = m, seat = seat, def = def, lv = lv, al = al, yaw = yaw, speed = 0, owner = player, zig = 0, zigAt = 0, lastSeen = os.clock(), lastZig = {} }
	active[player] = v
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occ = seat.Occupant
		if occ then
			local pl = Players:GetPlayerFromCharacter(occ.Parent)
			if pl ~= player then
				task.defer(function()
					occ.Sit = false
					occ.Jump = true
				end)
			else
				WR.Voice:FireClient(player, "line", m, "cheer")
			end
		end
	end)
	local hum = WLib.humOf(player)
	if hum then
		task.wait(0.3)
		seat:Sit(hum)
	end
end

function WVehicles.buy(player, id)
	local w = WLib.data(player)
	local def = defs[id]
	if not w or not def then
		return
	end
	if w.vehicles[id] then
		WLib.note(player, "You already own the " .. def.name .. ". Spawn it from the Hustle Book.")
		return
	end
	local root = WLib.rootOf(player)
	if WVehicles.shop and root and (root.Position - WVehicles.shop).Magnitude > 60 then
		WLib.note(player, "Visit Scooter Seth near the plaza to buy a ride!", C(255, 190, 120))
		return
	end
	if not State.spend(player, def.cost) then
		WLib.note(player, ("The %s costs Rs %d."):format(def.name, def.cost), C(255, 150, 120))
		return
	end
	w.vehicles[id] = true
	WLib.note(player, "You bought the " .. def.name .. "! Spawn it from the Hustle Book (J).", C(150, 255, 170))
	WLib.pushBook(player)
end

function WVehicles.init()
	WR.VehicleBuy.OnServerEvent:Connect(function(player, id)
		if type(id) == "string" then
			WVehicles.buy(player, id)
		end
	end)
	WR.VehicleSpawn.OnServerEvent:Connect(function(player, id)
		if type(id) == "string" then
			task.spawn(spawnFor, player, id)
			task.delay(0.5, WLib.pushBook, player)
		end
	end)
	WR.Honk.OnServerEvent:Connect(function(player)
		local v = active[player]
		if not v or not WLib.cooldown(lastHonk, player, 0.35) then
			return
		end
		local s = Instance.new("Sound")
		s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
		s.Volume = 1
		s.PlaybackSpeed = 0.55
		s.RollOffMaxDistance = 140
		s.Parent = v.seat
		s:Play()
		game:GetService("Debris"):AddItem(s, 2)
		WR.Bubble:FireAllClients(v.seat, "BEEP BEEP!", "HONK")
		for npc in Util.npcs do
			if npc.Parent and npc.Name == "Walker" then
				local p = npc:GetPivot().Position
				if (p - v.seat.Position).Magnitude < 16 then
					Util.say(npc, ({ "Arre! Dekh ke!", "Honk honk, bas karo!", "Paidal chal raha hoon!", "Oye! Road mera bhi hai!" })[math.random(4)], 2.5)
					break
				end
			end
		end
	end)
	-- shop: Scooter Seth near the plaza
	local folder = WLib.folder("Vehicles")
	for _, spot in { Vector3.new(-56, 0, 52), Vector3.new(58, 0, 54), Vector3.new(-64, 0, -20), Vector3.new(64, 0, -22) } do
		if WLib.free(spot + Vector3.new(0, 4, 0), Vector3.new(10, 8, 8)) then
			WVehicles.shop = spot
			local base = WLib.box(folder, Vector3.new(14, 0.4, 9), CFrame.new(spot + Vector3.new(0, 0.2, 0)), C(60, 56, 60), Enum.Material.Concrete)
			base.Name = "ScooterShopFloor"
			local sign = WLib.box(folder, Vector3.new(11, 2.6, 0.4), CFrame.new(spot + Vector3.new(0, 7, 4.3)), C(30, 60, 120), Enum.Material.SmoothPlastic)
			WLib.sign(sign, "SCOOTER SETH\nZoom Zoom Motors", Enum.NormalId.Back, C(255, 230, 120), C(30, 60, 120), 24)
			WLib.sign(sign, "SCOOTER SETH\nZoom Zoom Motors", Enum.NormalId.Front, C(255, 230, 120), C(30, 60, 120), 24)
			for _, dx in { -5, 5 } do
				WLib.box(folder, Vector3.new(0.4, 7, 0.4), CFrame.new(spot + Vector3.new(dx, 3.5, 4.3)), C(60, 50, 40), Enum.Material.Wood)
			end
			-- display bikes
			for i, d in WorldCfg.Vehicles do
				if i <= 3 then
					local dm, dseat, dlv, dal = build(d, CFrame.new(spot + Vector3.new(-4.4 + (i - 1) * 4.4, 0.4, -0.4)) * CFrame.Angles(0, math.rad(90 + i * 8), 0))
					dseat.Anchored = true
					dseat.Disabled = true
					for _, p in dm:GetDescendants() do
						if p:IsA("BasePart") then
							p.Anchored = true
							p.CanCollide = false
						end
					end
					dlv:Destroy()
					dal:Destroy()
					dm.Parent = folder
				end
			end
			WLib.npc(folder, CFrame.lookAt(spot + Vector3.new(0, 0, 2.6), spot + Vector3.new(0, 0, 10)), "Scooter Seth", "vendor", {
				tag = "Scooter Seth (rides for sale)",
				action = "Browse Scooters",
				onTalk = function(player)
					WLib.pushBook(player)
					WR.Book:FireClient(player, "open", "garage")
				end,
			})
			break
		end
	end
	-- driving loop
	RunService.Heartbeat:Connect(function(dt)
		for player, v in active do
			if not v.model.Parent or not player.Parent then
				despawn(player)
			else
				local seat = v.seat
				local occ = seat.Occupant
				if occ then
					v.lastSeen = os.clock()
					local th = seat.ThrottleFloat
					local st = seat.SteerFloat
					local target = th > 0 and th * v.def.speed or th * v.def.speed * 0.35
					local rate = (math.abs(target) > math.abs(v.speed) and 14 * v.def.accel or 24)
					if th == 0 then
						rate = 12
					end
					v.speed = v.speed + math.clamp(target - v.speed, -rate * dt, rate * dt)
					local turn = 1.9 * math.clamp(math.abs(v.speed) / 14, 0.25, 1) * (v.speed >= 0 and 1 or -1)
					v.yaw -= st * turn * dt
					local rot = CFrame.Angles(0, v.yaw, 0)
					v.al.CFrame = rot
					local fwd = rot.LookVector * v.speed
					v.lv.PlaneVelocity = Vector2.new(fwd.X, fwd.Z)
					-- zigzag tips: close passes at speed
					if math.abs(v.speed) > 26 and os.clock() - v.zigAt > 0.4 then
						v.zigAt = os.clock()
						local sp = seat.Position
						for npc in Util.npcs do
							if npc.Parent and npc.Name == "Walker" then
								local p = npc:GetPivot().Position
								if (p.X - sp.X) ^ 2 + (p.Z - sp.Z) ^ 2 < 36 and not (v.lastZig[npc] and os.clock() - v.lastZig[npc] < 8) then
									v.lastZig[npc] = os.clock()
									v.zig += 1
									local tip = math.min(4 + v.zig, 20)
									State.pay(player, tip, "ZIGZAG x" .. v.zig)
									WR.Combo:FireClient(player, v.zig, "ZIGZAG")
									break
								end
							end
						end
					end
					if os.clock() - (v.zigStart or 0) > 12 then
						v.zig = 0
						v.zigStart = os.clock()
					end
				else
					v.speed = v.speed * 0.9
					v.lv.PlaneVelocity = Vector2.zero
					if os.clock() - v.lastSeen > 90 then
						despawn(player)
					end
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(despawn)
end

function WVehicles.demo(player, id)
	local w = WLib.data(player)
	if w then
		w.vehicles[id or "turbo"] = true
	end
	spawnFor(player, id or "turbo")
end

return WVehicles
