-- Right-side hub (SHOP and SPINS, above the vault / shutter buttons) and the River Aura Spin.
-- The river dive is a local cinematic: whoever spins, wherever they stand, the green river surges in around them (or they
-- leap off the pier into the real one), they plunge in and climb out wearing the aura the server rolled.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Net = require(ReplicatedStorage.Shared.Net)
local Tiers = require(ReplicatedStorage.Shared.Tiers)
local Config = require(ReplicatedStorage.Shared.Config)
local Kit = require(script.Parent.Kit)
local UI = require(script.Parent.UI)
local LiveUI = require(script.Parent.LiveUI)
local Quality = require(script.Parent.Quality)

local lp = Players.LocalPlayer
local C = Color3.fromRGB
local make = Kit.make
local RiverHub = {}

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

-- ===================================================================== hub buttons
local gui = make("ScreenGui", { Name = "RightHub", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 7, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, lp:WaitForChild("PlayerGui"))
local hub = make("Frame", { Name = "Hub", Size = UDim2.fromOffset(150, 66), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -240), BackgroundTransparency = 1 }, gui)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, hub)
local hubScale = make("UIScale", { Scale = 1 }, hub)
local function hubButton(label, icon, color, order, onClick)
	local b = Kit.button(hub, "", UDim2.fromOffset(70, 66), color, onClick)
	b.LayoutOrder = order
	Kit.art(b, icon, nil, { Size = UDim2.fromOffset(44, 44), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 1), ZIndex = 6 })
	Kit.text(b, { Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 1, -19), Text = label, TextSize = 13, ZIndex = 7, Outline = 2 })
	return b
end

local function findApp(id)
	for _, app in LiveUI.apps do
		if app.id == id then
			return app
		end
	end
end

-- keep the hub just above the action bar (vault, shutter, ...) whatever its height
local function place()
	local bar = UI.actionBar
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	hubScale.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.7, 1)
	if bar and bar.Visible and bar.AbsoluteSize.Y > 0 then
		local top = bar.AbsolutePosition.Y
		hub.Position = UDim2.new(1, -10, 0, math.max(top - 8, 150))
	else
		hub.Position = UDim2.new(1, -10, 1, -60)
	end
end

-- ===================================================================== spins window
local win, content
local info = { tickets = 0, freeIn = 0, aura = 0, odds = {} }
local build

local function ensureWindow()
	if not win then
		win, content = LiveUI.window({ size = Vector2.new(600, 470), title = "SPINS", color = "purple" })
	end
end

local function openApp(id)
	win.Visible = false
	local app = findApp(id)
	if app then
		app.open()
	end
end

build = function()
	ensureWindow()
	Kit.clear(content)
	local list = Kit.scroller(content, UDim2.fromScale(1, 1), nil, nil, 10)
	-- river aura spin
	local row = Kit.row(list, UDim2.new(1, -8, 0, 220))
	row.LayoutOrder = 1
	Kit.text(row, { Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(12, 6), Text = "RIVER AURA SPIN", TextSize = 24, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(150, 255, 140), Outline = 3 })
	Kit.text(row, { Size = UDim2.new(1, -20, 0, 36), Position = UDim2.fromOffset(12, 38), Text = "Jump into the Goods River and climb out with an aura. Piers along the river put you right in it; anywhere else the river comes to you.", TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Outline = 2 })
	local oddsLine = {}
	for _, o in info.odds do
		table.insert(oddsLine, ("%s %s%%"):format(o.name or Tiers.names[o.tier], o.pct))
	end
	Kit.text(row, { Size = UDim2.new(1, -20, 0, 36), Position = UDim2.fromOffset(12, 76), Text = #oddsLine > 0 and table.concat(oddsLine, "  |  ") or "Odds loading...", TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, TextColor3 = C(255, 224, 110), Outline = 2 })
	local free = info.freeIn <= 0
	local fb = Kit.button(row, free and "FREE DIP" or ("FREE IN " .. math.ceil(info.freeIn / 60) .. " MIN"), UDim2.new(0.5, -18, 0, 52), free and "green" or "grey", function()
		if info.freeIn <= 0 then
			win.Visible = false
			Net.Req:FireServer("riverspin", "free")
		end
	end)
	fb.Position = UDim2.new(0, 12, 1, -64)
	local tb = Kit.button(row, "1 TICKET  (" .. info.tickets .. ")", UDim2.new(0.5, -18, 0, 52), info.tickets > 0 and "yellow" or "grey", function()
		if info.tickets > 0 then
			win.Visible = false
			Net.Req:FireServer("riverspin", "ticket")
		else
			UI.notify("You need a Bazaar Ticket. Find them in garbage bags.", C(255, 200, 120))
		end
	end)
	tb.AnchorPoint = Vector2.new(1, 0)
	tb.Position = UDim2.new(1, -12, 1, -64)
	if free then
		Kit.pulse(fb)
	end
	-- pets and daily wheel
	local r2 = Kit.row(list, UDim2.new(1, -8, 0, 70))
	r2.LayoutOrder = 2
	Kit.text(r2, { Size = UDim2.new(0.5, 0, 1, 0), Position = UDim2.fromOffset(12, 0), Text = "PET SPIN", TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left, Outline = 3 })
	local pb = Kit.button(r2, "OPEN", UDim2.fromOffset(130, 46), "purple", function()
		openApp("wheel")
	end)
	pb.AnchorPoint = Vector2.new(1, 0.5)
	pb.Position = UDim2.new(1, -12, 0.5, 0)
	local r3 = Kit.row(list, UDim2.new(1, -8, 0, 70))
	r3.LayoutOrder = 3
	Kit.text(r3, { Size = UDim2.new(0.5, 0, 1, 0), Position = UDim2.fromOffset(12, 0), Text = "DAILY WHEEL", TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left, Outline = 3 })
	local db = Kit.button(r3, "OPEN", UDim2.fromOffset(130, 46), "green", function()
		openApp("daily")
	end)
	db.AnchorPoint = Vector2.new(1, 0.5)
	db.Position = UDim2.new(1, -12, 0.5, 0)
end

function RiverHub.openSpins()
	ensureWindow()
	build()
	win.Visible = true
	Net.Req:FireServer("riverinfo")
end

LiveUI.on("riverinfo", function(payload)
	info = payload
	if win and win.Visible then
		build()
	end
end)

hubButton("SHOP", "ui:shop", "yellow", 1, function()
	local app = findApp("shop")
	if app then
		app.open()
	end
end)
hubButton("SPINS", "ui:wheel", "purple", 2, function()
	RiverHub.openSpins()
end)

place()
task.spawn(function()
	while true do
		task.wait(0.5)
		place()
	end
end)

-- ===================================================================== the river dive
local diving = false

local function ring(parent, center, y, color, startD, endD, secs, delay)
	task.delay(delay or 0, function()
		local r = Instance.new("Part")
		r.Shape = Enum.PartType.Cylinder
		r.Anchored, r.CanCollide, r.CanQuery, r.CastShadow = true, false, false, false
		r.Material = Enum.Material.Neon
		r.Color = color
		r.Transparency = 0.35
		r.Size = Vector3.new(0.15, startD, startD)
		r.CFrame = CFrame.new(center.X, y, center.Z) * CFrame.Angles(0, 0, math.pi / 2)
		r.Parent = parent
		TweenService:Create(r, TweenInfo.new(secs, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.15, endD, endD), Transparency = 1 }):Play()
		Debris:AddItem(r, secs + 0.2)
	end)
end

local function burst(parent, pos, color, count, size, speed, tex)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow, p.Transparency = true, false, false, false, 1
	p.Size = Vector3.one * 0.5
	p.Position = pos
	p.Parent = parent
	local e = Instance.new("ParticleEmitter")
	e.Texture = tex or SPARK
	e.Rate = 0
	e.Lifetime = NumberRange.new(0.7, 1.4)
	e.Speed = NumberRange.new(speed * 0.6, speed)
	e.SpreadAngle = Vector2.new(70, 70)
	e.Acceleration = Vector3.new(0, -26, 0)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	e.Color = ColorSequence.new(color)
	e.LightEmission = 0.5
	e.Parent = p
	e:Emit(Quality.budget(count))
	Debris:AddItem(p, 2)
end

local function hideChar(char, hidden)
	for _, d in char:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = hidden and 1 or 0
		end
	end
end

local function sound(id, vol, pitch)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = (vol or 0.7) * math.clamp(UI.sfxVolume * 2.2, 0, 1)
	s.PlaybackSpeed = pitch or 1
	s.Parent = workspace
	s:Play()
	Debris:AddItem(s, 4)
end

local function dive(res)
	if diving then
		return
	end
	local char = lp.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local cam = workspace.CurrentCamera
	if not hrp or not hum or hum.Health <= 0 or not cam then
		return
	end
	diving = true
	local oldType, oldSubject = cam.CameraType, cam.CameraSubject
	local fx = Instance.new("Folder")
	fx.Name = "RiverDiveFx"
	fx.Parent = workspace
	local overlayGui = make("ScreenGui", { Name = "RiverDiveUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 45 }, lp.PlayerGui)
	local tier = Tiers.clamp(res.tier)
	local col, hot = Tiers.main[tier], Tiers.hot[tier]
	local green = C(56, 98, 44)

	local function run()
		local start = hrp.CFrame
		local look = Vector3.new(start.LookVector.X, 0, start.LookVector.Z)
		look = look.Magnitude > 0.05 and look.Unit or Vector3.new(0, 0, -1)
		local ground = hrp.Position - Vector3.new(0, hum.HipHeight + hrp.Size.Y / 2, 0)
		local target, surfaceY
		local pool
		if res.atRiver and res.water then
			target = Vector3.new(res.water.X, res.water.Y, res.water.Z)
			surfaceY = target.Y
		else
			target = ground + look * 13
			surfaceY = ground.Y + 0.5
			-- the river surges in: a murky green pool with trash bobbing on it
			pool = Instance.new("Part")
			pool.Name = "RiverPool"
			pool.Shape = Enum.PartType.Cylinder
			pool.Anchored, pool.CanCollide, pool.CanQuery, pool.CastShadow = true, false, false, false
			pool.Material = Enum.Material.SmoothPlastic
			pool.Color = green
			pool.Size = Vector3.new(0.6, 1, 1)
			pool.CFrame = CFrame.new(target.X, surfaceY - 0.8, target.Z) * CFrame.Angles(0, 0, math.pi / 2)
			pool.Parent = fx
			TweenService:Create(pool, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.new(0.6, 30, 30), CFrame = CFrame.new(target.X, surfaceY, target.Z) * CFrame.Angles(0, 0, math.pi / 2) }):Play()
			local bits = { C(210, 210, 200), C(40, 40, 44), C(180, 120, 60), C(230, 200, 60) }
			for i = 1, 9 do
				local a = i / 9 * math.pi * 2
				local b = Instance.new("Part")
				b.Anchored, b.CanCollide, b.CanQuery, b.CastShadow = true, false, false, false
				b.Size = Vector3.new(0.9, 0.5, 0.7)
				b.Color = bits[i % #bits + 1]
				b.Material = Enum.Material.SmoothPlastic
				b.CFrame = CFrame.new(target.X + math.cos(a) * (5 + i % 3 * 3), surfaceY + 0.35, target.Z + math.sin(a) * (5 + i % 3 * 3)) * CFrame.Angles(0, a * 2, 0.2)
				b.Parent = fx
			end
			sound("rbxasset://sounds/impact_water.mp3", 0.5, 0.7)
		end
		-- camera: a low side angle that follows the jump
		cam.CameraType = Enum.CameraType.Scriptable
		local right = look:Cross(Vector3.yAxis)
		local focusP = (start.Position + target) / 2
		local camPos = focusP + right * 17 + Vector3.new(0, 7, 0) - look * 3
		local camConn = RunService.RenderStepped:Connect(function(dt)
			local f = hrp.Parent and hrp.Position or focusP
			local want = CFrame.lookAt(camPos, (f + focusP) / 2 + Vector3.new(0, 1, 0))
			cam.CFrame = cam.CFrame:Lerp(want, 1 - math.exp(-dt * 6))
		end)
		task.wait(res.atRiver and 0.2 or 0.6)

		-- leap
		hrp.Anchored = true
		local p0, p1 = start.Position, target + Vector3.new(0, 1.2, 0)
		local dir = Vector3.new(p1.X - p0.X, 0, p1.Z - p0.Z)
		dir = dir.Magnitude > 0.05 and dir.Unit or look
		local hop = 1.0
		local t0 = os.clock()
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
		sound("rbxasset://sounds/swoosh.wav", 0.4, 1)
		while true do
			local t = math.clamp((os.clock() - t0) / hop, 0, 1)
			if not hrp.Parent then
				return
			end
			local pos = p0:Lerp(p1, t) + Vector3.new(0, math.sin(math.pi * t) * 9, 0)
			local roll = t < 0.85 and t * math.pi * 2 or 0
			hrp.CFrame = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(-roll, 0, 0)
			if t >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
		-- splash
		sound("rbxasset://sounds/impact_water.mp3", 1, 1)
		burst(fx, Vector3.new(target.X, surfaceY + 0.5, target.Z), C(130, 190, 110), 70, 2.6, 34, SMOKE)
		burst(fx, Vector3.new(target.X, surfaceY + 0.5, target.Z), C(255, 255, 255), 40, 0.9, 40)
		ring(fx, target, surfaceY + 0.2, C(150, 235, 120), 2, 26, 1.2, 0)
		ring(fx, target, surfaceY + 0.2, C(120, 200, 100), 2, 36, 1.6, 0.25)
		local flash = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(70, 120, 50), BackgroundTransparency = 0.35, BorderSizePixel = 0 }, overlayGui)
		-- sink under
		local from = hrp.Position
		local sinkTo = Vector3.new(target.X, surfaceY - 4.5, target.Z)
		local t1 = os.clock()
		while true do
			local t = math.clamp((os.clock() - t1) / 0.6, 0, 1)
			if not hrp.Parent then
				return
			end
			hrp.CFrame = CFrame.new(from:Lerp(sinkTo, t)) * CFrame.Angles(0, 0, 0) * CFrame.lookAt(Vector3.zero, dir).Rotation
			flash.BackgroundTransparency = 0.35 - 0.25 * t
			if t > 0.4 then
				hideChar(char, true)
			end
			if t >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
		local label = Kit.text(overlayGui, { Size = UDim2.new(1, 0, 0, 60), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Text = "glug glug glug...", TextSize = 38, TextColor3 = C(190, 255, 170), Outline = 3 })
		task.wait(0.7)
		label.Text = "the river is deciding..."
		sound("rbxasset://sounds/impact_water.mp3", 0.35, 0.6)
		task.wait(0.8)
		label:Destroy()

		-- climb out wearing the aura
		hideChar(char, false)
		local out0, out1 = sinkTo, start.Position
		local t2 = os.clock()
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = col, 22, 5
		light.Parent = hrp
		burst(fx, Vector3.new(target.X, surfaceY + 0.5, target.Z), col, 90, 1.6, 46)
		ring(fx, target, surfaceY + 0.2, col, 2, 40, 1.3, 0)
		sound("rbxasset://sounds/swoosh.wav", 0.5, 1.4)
		while true do
			local t = math.clamp((os.clock() - t2) / 1.1, 0, 1)
			if not hrp.Parent then
				return
			end
			local pos = out0:Lerp(out1, t) + Vector3.new(0, math.sin(math.pi * t) * 11, 0)
			hrp.CFrame = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(t < 0.9 and -t * math.pi * 4 or 0, 0, 0)
			flash.BackgroundTransparency = 0.1 + 0.9 * t
			if t >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
		hrp.CFrame = CFrame.new(start.Position) * start.Rotation
		hrp.Anchored = false
		hrp.AssemblyLinearVelocity = Vector3.zero
		burst(fx, hrp.Position, hot, 60, 1.2, 30)
		if pool then
			TweenService:Create(pool, TweenInfo.new(0.9), { Size = Vector3.new(0.6, 1, 1), Transparency = 1 }):Play()
		end
		TweenService:Create(light, TweenInfo.new(2.2), { Brightness = 0 }):Play()
		flash:Destroy()

		-- the reveal
		local word = Tiers.words[tier] .. " AURA"
		local banner = Kit.text(overlayGui, { Size = UDim2.new(1, 0, 0, 80), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Text = word, TextSize = 64, TextColor3 = col, Outline = 4 })
		local sc = make("UIScale", { Scale = 0.2 }, banner)
		TweenService:Create(sc, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		local sub = res.dup and ("You already had this or better. +Rs " .. tostring(res.cash or 0)) or "NEW AURA! Press X to switch it on."
		local subl = Kit.text(overlayGui, { Size = UDim2.new(1, 0, 0, 36), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Text = sub, TextSize = 24, TextColor3 = C(255, 255, 255), Outline = 3 })
		subl.Position = UDim2.new(0.5, 0, 0.3, 58)
		task.wait(2.6)
		TweenService:Create(banner, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
		TweenService:Create(subl, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
		task.wait(0.5)
		camConn:Disconnect()
	end

	local ok, err = pcall(run)
	if not ok then
		warn("[RiverHub] dive failed: " .. tostring(err))
	end
	-- always put the player and camera back
	if hrp and hrp.Parent then
		hrp.Anchored = false
	end
	if char and char.Parent then
		hideChar(char, false)
	end
	cam.CameraType = oldType == Enum.CameraType.Scriptable and Enum.CameraType.Custom or oldType
	cam.CameraSubject = oldSubject
	overlayGui:Destroy()
	Debris:AddItem(fx, 2.5)
	diving = false
end

LiveUI.on("riverspin", function(res)
	task.spawn(dive, res)
end)

return RiverHub
