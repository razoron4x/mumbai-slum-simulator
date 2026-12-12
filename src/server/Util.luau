-- Small helpers for building the world and cartoon NPCs out of plain parts.
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local Util = {}

function Util.part(props, parent)
	local variant = props.variant
	props.variant = nil
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	if variant then
		require(script.Parent.Textures).apply(p, variant)
	end
	p.Parent = parent
	return p
end

-- Emoji inside world labels render clipped and smeared at small sizes. Strip them (a label that is nothing but an
-- emoji keeps it), and tidy the spacing.
function Util.cleanLabel(text)
	local out = {}
	for _, cp in utf8.codes(text) do
		local emoji = cp >= 0x1F000 or (cp >= 0x2600 and cp <= 0x27BF) or (cp >= 0x2B00 and cp <= 0x2BFF) or cp == 0xFE0F or cp == 0x200D or (cp >= 0x2190 and cp <= 0x21FF)
		if not emoji then
			table.insert(out, utf8.char(cp))
		end
	end
	local cleaned = table.concat(out):gsub("[ ]+\n", "\n"):gsub("\n[ ]+", "\n"):gsub("^%s+", ""):gsub("%s+$", ""):gsub("  +", " ")
	if cleaned == "" then
		return text
	end
	return cleaned
end

-- Labels are small and only visible up close. Landmarks (maxDist >= 120) stay readable from far away.
function Util.billboard(adornee, text, opts)
	opts = opts or {}
	local landmark = opts.maxDist and opts.maxDist >= 120
	local clean = Util.cleanLabel(text)
	local function styled(tl)
		tl.BackgroundTransparency = 1
		tl.Text = clean
		tl.TextScaled = true
		tl.TextWrapped = true
		tl.RichText = false
		tl.Font = Enum.Font.GothamBold
		tl.TextColor3 = opts.color or Color3.new(1, 1, 1)
		tl.TextStrokeTransparency = 1
		local stroke = Instance.new("UIStroke") -- clean outline (the built-in stroke smears on scaled text)
		stroke.Thickness = 1.5
		stroke.Transparency = 0.35
		stroke.Color = Color3.fromRGB(20, 14, 10)
		stroke.Parent = tl
	end
	-- Place names and big signs live ON a physical board (SurfaceGui), never floating in the air.
	if landmark and adornee:IsA("BasePart") and adornee.Name ~= "Head" and not opts.onTop and (opts.y or 3) <= 6 then
		if adornee.Transparency >= 1 then
			-- invisible anchor point: give it a real board with a post so the text has something to sit on
			adornee.Size = Vector3.new(math.max((opts.w or 240) / 12, 4), math.max((opts.h or 50) / 12, 1.4), 0.4)
			adornee.Transparency = 0
			adornee.Color = Color3.fromRGB(44, 34, 26)
			adornee.Material = Enum.Material.WoodPlanks
			adornee.CanCollide = false
			local gy = adornee.Position.Y - adornee.Size.Y / 2
			if gy > 2 then
				Util.part({ Name = "SignPost", Size = Vector3.new(0.5, gy, 0.5), Color = Color3.fromRGB(70, 54, 40), Material = Enum.Material.Wood, CFrame = CFrame.new(adornee.Position.X, gy / 2, adornee.Position.Z) }, adornee.Parent)
			end
		end
		local first, firstLabel
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local sg = Instance.new("SurfaceGui")
			sg.Face = face
			sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			sg.PixelsPerStud = 40
			sg.LightInfluence = 0.2
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(0.94, 0.86)
			tl.Position = UDim2.fromScale(0.03, 0.07)
			styled(tl)
			tl.Parent = sg
			sg.Parent = adornee
			first, firstLabel = first or sg, firstLabel or tl
		end
		return first, firstLabel
	end
	-- Everything else (NPC names, prompts, price tags): small, short range, never on top unless it is a pop-up.
	local scale = 0.55
	local bg = Instance.new("BillboardGui")
	bg.Size = UDim2.fromOffset((opts.w or 240) * scale, (opts.h or 50) * scale)
	bg.StudsOffset = Vector3.new(0, math.max(opts.y or 3, 1.5), 0)
	bg.AlwaysOnTop = opts.onTop or false
	bg.MaxDistance = math.min(opts.maxDist or 24, landmark and 60 or 24)
	bg.LightInfluence = 0
	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.fromScale(1, 1)
	styled(tl)
	tl.Parent = bg
	bg.Adornee = adornee
	bg.Parent = adornee
	return bg, tl
end

-- server-side wall check for pickups: false when a wall sits between the player and the thing they grabbed
function Util.canGrab(player, target)
	local char = player.Character
	local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
	if not head then
		return false
	end
	local pos = target:IsA("BasePart") and target.Position or target:GetPivot().Position
	local Walls = require(game:GetService("ReplicatedStorage").Shared.Walls)
	local ignore = { char }
	local model = target:FindFirstAncestorOfClass("Model")
	if model then
		table.insert(ignore, model)
	end
	if Walls.blocked(head.Position, pos + Vector3.new(0, 1.2, 0), ignore) then
		local State = require(script.Parent.State)
		State.notify(player, "A wall is in the way, bhaiya!", Color3.fromRGB(255, 200, 120))
		return false
	end
	return true
end

function Util.prompt(parent, action, object, opts)
	opts = opts or {}
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = object or ""
	pp.HoldDuration = opts.hold or 0
	pp.MaxActivationDistance = opts.dist or 10
	pp.RequiresLineOfSight = false
	if opts.key then
		pp.KeyboardKeyCode = opts.key
	end
	if opts.pickup then
		-- junk, bags, bins: the client hides the prompt when a wall is in the way, and Util.canGrab re-checks on the server
		pp:SetAttribute("Pickup", true)
		pp:SetAttribute("Dist", pp.MaxActivationDistance)
	end
	-- The client reads these to hide owner-only / thief-only prompts
	if opts.role then
		pp:SetAttribute("Role", opts.role)
		pp:SetAttribute("OwnerId", opts.ownerId or 0)
	end
	pp.Parent = parent
	return pp
end

-- Fallback / monster body: a blocky person. Torso is named HumanoidRootPart for API parity.
function Util.blockPerson(cf, opts)
	opts = opts or {}
	local skin = opts.skin or Color3.fromRGB(196, 140, 98)
	local m = Instance.new("Model")
	m.Name = opts.name or "NPC"
	local legs = Util.part({ Name = "Legs", Size = Vector3.new(2, 2, 1), Color = opts.pants or Color3.fromRGB(50, 50, 80), CanCollide = false, CFrame = cf * CFrame.new(0, 1, 0) }, m)
	local torso = Util.part({ Name = "HumanoidRootPart", Size = Vector3.new(2, 2, 1), Color = opts.shirt or Color3.fromRGB(230, 120, 40), CanCollide = false, CFrame = cf * CFrame.new(0, 3, 0) }, m)
	local head = Util.part({ Name = "Head", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), Color = skin, CanCollide = false, CFrame = cf * CFrame.new(0, 4.5, 0) }, m)
	local face = Instance.new("Decal")
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = head
	if opts.hat then
		Util.part({ Name = "Hat", Size = Vector3.new(1.5, 0.5, 1.5), Color = opts.hat, CanCollide = false, CFrame = cf * CFrame.new(0, 5.3, 0) }, m)
	end
	if opts.mustache then
		Util.part({ Name = "Mustache", Size = Vector3.new(1, 0.25, 0.3), Color = Color3.fromRGB(25, 20, 20), CanCollide = false, CFrame = cf * CFrame.new(0, 4.25, -0.65) }, m)
	end
	m.WorldPivot = cf -- pivot at the feet so tweens/placement use ground positions
	m.Parent = workspace
	return m
end

-- Speech bubble above a model's head. Small, semi-transparent and RARE: at most 2 at a time,
-- and only when a player is close enough to see it (force = true skips both checks).
local liveBubbles = 0
function Util.say(model, text, seconds, force)
	-- Ambient chatter is OFF: only dialogue the player triggers (force = true) shows a bubble.
	if not force then
		return
	end
	local head = model:FindFirstChild("Head")
	if not head then
		return
	end
	if not force then
		if liveBubbles >= 2 then
			return
		end
		local near = false
		for _, p in Players:GetPlayers() do
			local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if hrp and (hrp.Position - head.Position).Magnitude < 45 then
				near = true
				break
			end
		end
		if not near then
			return
		end
	end
	local old = head:FindFirstChild("Speech")
	if old then
		old:Destroy()
	end
	seconds = seconds or 3
	local bg = Instance.new("BillboardGui")
	bg.Name = "Speech"
	bg.Size = UDim2.fromOffset(170, 34)
	bg.StudsOffset = Vector3.new(0, 2.2, 0)
	bg.MaxDistance = 60
	bg.Adornee = head
	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.fromScale(1, 1)
	tl.BackgroundColor3 = Color3.new(1, 1, 1)
	tl.BackgroundTransparency = 0.45
	tl.TextTransparency = 0.15
	tl.Text = text
	tl.TextScaled = true
	tl.Font = Enum.Font.Gotham
	tl.TextColor3 = Color3.fromRGB(30, 30, 30)
	tl.Parent = bg
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = tl
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)
	pad.Parent = tl
	bg.Parent = head
	liveBubbles += 1
	Debris:AddItem(bg, seconds)
	task.delay(seconds, function()
		liveBubbles -= 1
	end)
end

-- Smoothly move a whole anchored model. Returns the Tween (call :Wait() on it if needed).
function Util.tweenModel(model, cf, seconds)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		return Util.walkNpc(model, hum, cf, seconds)
	end
	local cv = Instance.new("CFrameValue")
	cv.Value = model:GetPivot()
	cv.Changed:Connect(function(v)
		model:PivotTo(v)
	end)
	local tw = TweenService:Create(cv, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Value = cf })
	tw.Completed:Connect(function()
		cv:Destroy()
	end)
	tw:Play()
	return tw
end

-- ===== R15 NPCs =====
local ANIMS = { walk = "rbxassetid://507777826", idle = "rbxassetid://507766666" } -- Roblox's own R15 animations
local tracks = setmetatable({}, { __mode = "k" })

local function getTracks(model)
	local t = tracks[model]
	if t then
		return t
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then
		return nil
	end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = hum
	end
	t = {}
	for name, id in ANIMS do
		local ok, track = pcall(function()
			local a = Instance.new("Animation")
			a.AnimationId = id
			local tr = animator:LoadAnimation(a)
			tr.Looped = true
			return tr
		end)
		if ok then
			t[name] = track
		end
	end
	tracks[model] = t
	return t
end

function Util.setMoving(model, moving)
	if model:GetAttribute("Activity") then
		return -- busy washing/dancing/etc: the client drives the pose
	end
	local t = getTracks(model)
	if not t then
		return
	end
	if moving then
		if t.idle then t.idle:Stop() end
		if t.walk then t.walk:Play() end
	else
		if t.walk then t.walk:Stop() end
		if t.idle then t.idle:Play() end
	end
end

local template, buildingTemplate, templateFailed
local function getTemplate()
	while buildingTemplate do
		task.wait()
	end
	if template then
		return template
	end
	if templateFailed then return nil end -- one failure (offline / HTTP blocked): block NPCs for the session, no per-NPC retry
	buildingTemplate = true
	-- Wait (briefly) for a player: we copy ONLY the body shape of a real avatar, so NPCs get the same
	-- smooth modern body parts as players. Clothes, accessories, face and colors are all stripped.
	local waited = 0
	while #Players:GetPlayers() == 0 and waited < 20 do
		task.wait(0.5)
		waited += 0.5
	end
	local ok, m, done = false, nil, false
	-- the avatar HTTP call can hang for minutes when Roblox web APIs are blocked/offline (Studio signed out):
	-- cap it so world init never stalls and the player can spawn
	task.spawn(function()
		ok, m = pcall(function()
		local desc
		local first = Players:GetPlayers()[1]
		if first then
			local okDesc, d = pcall(function()
				return Players:GetHumanoidDescriptionFromUserId(first.UserId)
			end)
			if okDesc and d then
				desc = d
			end
		end
		desc = desc or Instance.new("HumanoidDescription")
		for _, prop in { "HatAccessory", "HairAccessory", "FaceAccessory", "NeckAccessory", "ShouldersAccessory", "FrontAccessory", "BackAccessory", "WaistAccessory" } do
			desc[prop] = ""
		end
		desc.Shirt, desc.Pants, desc.GraphicTShirt, desc.Face = 0, 0, 0, 0
		desc:SetAccessories({}, true)
		for _, anim in { "ClimbAnimation", "FallAnimation", "IdleAnimation", "JumpAnimation", "RunAnimation", "SwimAnimation", "WalkAnimation" } do
			desc[anim] = 0
		end
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
		end)
		done = true
	end)
	local t0 = os.clock()
	while not done and os.clock() - t0 < 12 do
		task.wait(0.25)
	end
	if not done then
		ok, m = false, "timed out"
	end
	buildingTemplate = false
	if ok and m then
		template = m
	else
		templateFailed = true
		warn("[Util] R15 template failed, using block NPCs: " .. tostring(m))
	end
	return template
end

local function attach(model, head, size, color, offset, shape, material)
	local p = Instance.new("Part")
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.CanCollide = false
	p.Massless = true
	p.CFrame = head.CFrame * offset
	local w = Instance.new("WeldConstraint")
	w.Part0 = head
	w.Part1 = p
	w.Parent = p
	p.Parent = model
	return p
end

-- A proper R15 character (humanoid, animated) with procedural colors and accessories.
function Util.person(cf, opts)
	opts = opts or {}
	local tpl = getTemplate()
	if not tpl then
		return Util.blockPerson(cf, opts)
	end
	local looks = require(script.Parent.Looks)
	local cfg = opts.role and looks.random(opts.role) or nil
	local catalogModel = cfg and require(script.Parent.Avatars).get(opts.role, cfg) or nil
	local m = catalogModel or tpl:Clone()
	m.Name = opts.name or "NPC"
	local skin = opts.skin or Color3.fromRGB(196, 140, 98)
	local shirt = opts.shirt or Color3.fromRGB(230, 120, 40)
	local pants = opts.pants or Color3.fromRGB(50, 50, 80)
	local scaleH = 1
	local function col(name, c)
		local p = m:FindFirstChild(name)
		if p then
			p.Color = c
		end
	end
	if not catalogModel then
	col("Head", skin)
	col("UpperTorso", shirt)
	col("LowerTorso", pants)
	for _, side in { "Left", "Right" } do
		col(side .. "UpperArm", shirt)
		col(side .. "LowerArm", shirt)
		col(side .. "Hand", skin)
		col(side .. "UpperLeg", pants)
		col(side .. "LowerLeg", pants)
		col(side .. "Foot", Color3.fromRGB(70, 50, 40))
	end
	end
	local head = m:FindFirstChild("Head")
	if cfg then
		scaleH = looks.dress(m, cfg, catalogModel ~= nil)
	end
	if head and not head:FindFirstChildOfClass("Decal") then
		local face = Instance.new("Decal")
		face.Texture = "rbxasset://textures/face.png"
		face.Face = Enum.NormalId.Front
		face.Parent = head
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.MaxHealth = 1e9
	hum.Health = 1e9
	hum.WalkSpeed = 8
	if cfg then
		m:ScaleTo(scaleH)
	end
	m:PivotTo(cf * CFrame.new(0, 3 * scaleH, 0))
	if not cfg and opts.hat then
		attach(m, head, Vector3.new(1.4, 0.5, 1.4), opts.hat, CFrame.new(0, 0.65, 0)) -- simple cap
		attach(m, head, Vector3.new(1.4, 0.15, 0.7), opts.hat, CFrame.new(0, 0.5, -0.9))
	end
	if not cfg and opts.mustache then
		attach(m, head, Vector3.new(0.8, 0.18, 0.2), Color3.fromRGB(25, 20, 20), CFrame.new(0, -0.2, -0.62))
	end
	-- Static NPCs never run the stock Animate script, ragdoll or avatar-rescale data. Each rig carried ~375 instances
	-- (1200+ NPCs = ~450k), so dropping the unused ones cuts the world's instance count by more than half.
	local function slim()
		-- mobile cut: each rig carries ~53 Attachments + 15 WrapTargets. Keep every attachment a constraint uses (the joints), the ones
		-- accessories snap onto, grip/face/hat/hair/root points and anything with children; WrapTargets only matter with layered clothing.
		local function bareAttachment(a) -- no children except the engine's size bookkeeping values (those are deleted below)
			for _, c in a:GetChildren() do
				if not (c:IsA("Vector3Value") and (c.Name == "OriginalPosition" or c.Name == "OriginalSize")) then
					return false
				end
			end
			return true
		end
		local layered = false
		local keep = {}
		for _, d in m:GetDescendants() do
			if d:IsA("WrapLayer") then
				layered = true
			elseif d:IsA("Accessory") then
				for _, a in d:GetDescendants() do
					if a:IsA("Attachment") then
						keep[a.Name] = true
					end
				end
			elseif d:IsA("Constraint") and not d:IsA("BallSocketConstraint") and not d:IsA("NoCollisionConstraint") then
				if d.Attachment0 then
					keep[d.Attachment0] = true
				end
				if d.Attachment1 then
					keep[d.Attachment1] = true
				end
			end
		end
		for _, d in m:GetDescendants() do
			if d:IsA("BallSocketConstraint") or d:IsA("NoCollisionConstraint") or (d:IsA("Vector3Value") and (d.Name == "OriginalSize" or d.Name == "OriginalPosition")) or (d:IsA("StringValue") and d.Name == "AvatarPartScaleType") then
				d:Destroy()
			elseif d:IsA("WrapTarget") then
				if not layered then
					d:Destroy()
				end
			elseif d:IsA("Attachment") and not keep[d] and not keep[d.Name] and bareAttachment(d) and not (d.Name:find("Grip") or d.Name:find("Face") or d.Name:find("Hat") or d.Name:find("Hair") or d.Name:find("Root")) then
				d:Destroy()
			elseif d:IsA("BasePart") and d.CastShadow and (d.Name:find("Arm") or d.Name:find("Leg") or d.Name:find("Hand") or d.Name:find("Foot")) then
				d.CastShadow = false -- mobile cut: limbs of 1200+ NPCs were ~15k shadow casters; head + torso keep their shadow
			end
		end
	end
	local animate = m:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end
	m.Parent = workspace
	-- the engine adds the rig constraints / original-size values when the rig first enters the world, so clean up after that
	task.delay(1.5, function()
		if m.Parent then
			slim()
		end
	end)
	local hrp = m.HumanoidRootPart
	hrp.Anchored = true -- NPCs are moved by tweens (no physics), so they stay cheap
	Util.npcs[m] = true
	Util.setMoving(m, false)
	return m
end

-- Give an NPC a purposeful activity ("scrub","wash","bathe","dance","warm","stir","sweep"). The server just marks
-- it; the client (Anim.luau) animates the joints, so it costs the server nothing.
function Util.setActivity(model, kind)
	model:SetAttribute("Activity", kind)
	local t = getTracks(model)
	if t then
		if t.idle then
			t.idle:Stop()
		end
		if t.walk then
			t.walk:Stop()
		end
	end
	game:GetService("CollectionService"):AddTag(model, "ActNpc")
end

-- A walking stick held in the right hand (for the elderly)
function Util.addCane(model)
	local hand = model:FindFirstChild("RightHand") or model:FindFirstChild("Right Arm")
	if not hand then
		return
	end
	local cane = Instance.new("Part")
	cane.Name = "Cane"
	cane.Size = Vector3.new(0.22, 3.2, 0.22)
	cane.Color = Color3.fromRGB(95, 64, 40)
	cane.Material = Enum.Material.Wood
	cane.CanCollide = false
	cane.Massless = true
	cane.Anchored = false
	local hook = Instance.new("Part")
	hook.Size = Vector3.new(0.6, 0.22, 0.22)
	hook.Color = cane.Color
	hook.Material = Enum.Material.Wood
	hook.CanCollide = false
	hook.Massless = true
	hook.CFrame = cane.CFrame
	cane.CFrame = hand.CFrame * CFrame.new(0, -1.3, -0.1)
	hook.CFrame = cane.CFrame * CFrame.new(0.2, 1.6, 0)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = hand, cane
	w.Parent = cane
	local w2 = Instance.new("WeldConstraint")
	w2.Part0, w2.Part1 = cane, hook
	w2.Parent = hook
	cane.Parent = model
	hook.Parent = model
	model:SetAttribute("Cane", true)
end

-- A real climbable ladder: two rails and rungs for looks, plus an invisible truss that does the climbing.
-- `base` is the bottom centre of the ladder; it faces along `look` (the climber stands in front of it).
function Util.ladder(parent, base, height, look)
	local cf = CFrame.lookAt(base, base + look)
	for _, sx in { -0.9, 0.9 } do
		Util.part({ Name = "LadderRail", Size = Vector3.new(0.25, height, 0.25), Color = Color3.fromRGB(110, 84, 56), Material = Enum.Material.Wood, CanCollide = false, CFrame = cf * CFrame.new(sx, height / 2, 0) }, parent)
	end
	for k = 1, math.floor(height / 1.2) do
		Util.part({ Name = "LadderRung", Size = Vector3.new(1.8, 0.2, 0.2), Color = Color3.fromRGB(130, 100, 66), Material = Enum.Material.Wood, CanCollide = false, CFrame = cf * CFrame.new(0, k * 1.2 - 0.4, 0) }, parent)
	end
	local truss = Instance.new("TrussPart")
	truss.Name = "LadderClimb"
	truss.Anchored = true
	truss.Size = Vector3.new(2, height, 2)
	truss.Transparency = 1
	truss.CFrame = cf * CFrame.new(0, height / 2, -0.6)
	truss.Parent = parent
	return truss
end

function Util.walkNpc(model, hum, cf, seconds)
	local ev = Instance.new("BindableEvent")
	local result = { Completed = ev.Event }
	task.spawn(function()
		local hrp = model:FindFirstChild("HumanoidRootPart")
		if not hrp then
			ev:Fire()
			return
		end
		local here = model:GetPivot().Position
		local target = Vector3.new(cf.Position.X, here.Y, cf.Position.Z)
		local flat = target - here
		if flat.Magnitude > 1 then
			model:PivotTo(CFrame.lookAt(here, here + Vector3.new(flat.X, 0, flat.Z)))
			Util.setMoving(model, true)
			-- ~20Hz stepping instead of every frame: cheap enough for hundreds of NPCs
			local startCf = model:GetPivot()
			local goal = CFrame.lookAt(target, target + Vector3.new(flat.X, 0, flat.Z))
			local t0, dur = os.clock(), math.max(seconds, 0.1)
			while model.Parent do
				if model:GetAttribute("Frozen") then
					t0 += 0.1 -- punched / busy: pause the walk
					task.wait(0.1)
				else
					local a = (os.clock() - t0) / dur
					if a >= 1 then
						break
					end
					model:PivotTo(startCf:Lerp(goal, a))
					task.wait(0.08)
				end
			end
			if model.Parent then
				model:PivotTo(goal)
			end
			Util.setMoving(model, false)
		end
		if model.Parent then
			local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
			if look.Magnitude > 0.01 then
				local p = model:GetPivot().Position
				model:PivotTo(CFrame.lookAt(p, p + look))
			end
		end
		ev:Fire()
	end)
	return result
end

-- Animations only run for NPCs near a player (keeps hundreds of NPCs cheap)
Util.npcs = {}
task.spawn(function()
	while true do
		task.wait(2)
		local positions = {}
		for _, p in Players:GetPlayers() do
			local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if hrp then
				table.insert(positions, hrp.Position)
			end
		end
		for model in Util.npcs do
			if not model.Parent then
				Util.npcs[model] = nil
			else
				local pos = model:GetPivot().Position
				local near = false
				for _, pp in positions do
					if (pp - pos).Magnitude < 130 then
						near = true
						break
					end
				end
				local t = tracks[model]
				if t and not near then
					if t.idle then t.idle:Stop() end
					if t.walk then t.walk:Stop() end
				elseif t and near and t.idle and not model:GetAttribute("Activity") and not (t.walk and t.walk.IsPlaying) and not t.idle.IsPlaying then
					t.idle:Play()
				end
			end
		end
	end
end)

-- Chimney / cooking smoke (visual only)
function Util.smoke(part, size, opacity, color)
	local sm = Instance.new("Smoke")
	sm.Size = size or 3
	sm.Opacity = opacity or 0.3
	sm.RiseVelocity = 4
	sm.Color = color or Color3.fromRGB(120, 115, 110)
	sm.Parent = part
	return sm
end

-- A cartoon cow with hump, horns, ears, udder, tail and patches. Pivot is at the feet.
function Util.buildCow(cf, golden)
	-- Indian zebu cow: ellipsoid body, big hump and dewlap, long drooping ears, curved painted horns,
	-- marigold garland, brass bell, saffron blanket, kajal-rimmed eyes and a red tilak.
	local cow = Instance.new("Model")
	cow.Name = golden and "GoldenCow" or "Cow"
	local C = Color3.fromRGB
	local white = golden and C(255, 205, 40) or C(238, 234, 224)
	local shade = golden and C(255, 170, 20) or C(205, 190, 168) -- hump / belly shade
	local mat = golden and Enum.Material.Neon or Enum.Material.SmoothPlastic
	local patch = C(92, 66, 50)
	local pink = C(238, 168, 168)
	local dark = C(34, 28, 26)
	local gold = C(232, 178, 52)
	local ball, block, cyl = Enum.PartType.Ball, Enum.PartType.Block, Enum.PartType.Cylinder
	local function P(shape, size, color, offset, opts)
		opts = opts or {}
		local props = { Shape = shape, Size = size, Color = color, Material = opts.mat or mat, CanCollide = opts.collide or false, CastShadow = opts.shadow ~= false, CFrame = cf * offset }
		if opts.name then
			props.Name = opts.name
		end
		return Util.part(props, cow)
	end
	local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
	-- torso
	local body = P(ball, V(3.1, 3.1, 5.6), white, CF(0, 3.4, 0), { name = "Body", collide = true })
	P(ball, V(2.9, 2.9, 2.6), white, CF(0, 3.3, 1.9))
	P(ball, V(2.8, 3.0, 2.6), white, CF(0, 3.2, -1.7))
	P(ball, V(1.9, 1.9, 2.2), shade, CF(0, 4.85, -1.3)) -- hump
	P(ball, V(1.3, 1.7, 2.6), shade, CF(0, 2.35, -1.9)) -- dewlap
	P(ball, V(2.3, 1.2, 3.6), shade, CF(0, 2.3, 0.4)) -- belly
	-- neck and head
	P(ball, V(1.7, 1.9, 2.1), white, CF(0, 3.95, -2.8) * A(math.rad(-18), 0, 0))
	local head = P(ball, V(1.5, 1.6, 2.0), white, CF(0, 4.0, -3.75), { name = "Head" })
	P(ball, V(1.15, 0.95, 1.05), pink, CF(0, 3.6, -4.7)) -- muzzle
	P(ball, V(0.18, 0.14, 0.1), dark, CF(-0.28, 3.68, -5.2))
	P(ball, V(0.18, 0.14, 0.1), dark, CF(0.28, 3.68, -5.2))
	P(block, V(0.7, 0.05, 0.06), dark, CF(0, 3.32, -5.15)) -- mouth
	P(ball, V(0.28, 0.28, 0.12), C(220, 40, 40), CF(0, 4.62, -4.35), { mat = Enum.Material.SmoothPlastic }) -- tilak
	for _, sx in { -1, 1 } do
		-- eyes: kajal rim, white, pupil, shine
		P(ball, V(0.62, 0.52, 0.22), dark, CF(sx * 0.66, 4.25, -4.42), { mat = Enum.Material.SmoothPlastic })
		P(ball, V(0.5, 0.42, 0.22), C(250, 250, 245), CF(sx * 0.66, 4.25, -4.5), { mat = Enum.Material.SmoothPlastic })
		P(ball, V(0.26, 0.32, 0.18), dark, CF(sx * 0.62, 4.25, -4.6), { mat = Enum.Material.SmoothPlastic })
		P(ball, V(0.09, 0.09, 0.06), Color3.new(1, 1, 1), CF(sx * 0.58, 4.33, -4.68), { mat = Enum.Material.SmoothPlastic })
		-- long drooping ears with pink insides
		P(ball, V(1.3, 0.28, 0.75), white, CF(sx * 1.35, 4.2, -3.5) * A(0, 0, math.rad(sx * -28)))
		P(ball, V(0.9, 0.12, 0.5), pink, CF(sx * 1.36, 4.17, -3.47) * A(0, 0, math.rad(sx * -28)), { mat = Enum.Material.SmoothPlastic })
		-- curved horns painted saffron at the base, brass caps
		local pos = V(sx * 0.55, 4.75, -3.6)
		local angles = { 25, 55, 85 }
		local radii = { 0.36, 0.3, 0.22 }
		for i, ang in angles do
			local a = math.rad(ang)
			local dir = V(sx * math.cos(a), math.sin(a), 0)
			local col = i == 1 and C(255, 150, 40) or C(246, 238, 210)
			P(cyl, V(0.8, radii[i], radii[i]), col, CF(pos + dir * 0.4) * A(0, 0, sx * a), { mat = Enum.Material.SmoothPlastic })
			pos += dir * 0.78
		end
		P(ball, V(0.3, 0.3, 0.3), gold, CF(pos), { mat = Enum.Material.Metal })
		-- legs: thigh, shin, hoof (front pair and hind pair)
		for _, sz in { -1.9, 2.0 } do
			P(ball, V(1.0, 1.5, 1.1), white, CF(sx * 0.95, 2.1, sz))
			P(block, V(0.5, 1.5, 0.5), white, CF(sx * 0.95, 0.95, sz), { collide = true })
			P(block, V(0.68, 0.3, 0.74), dark, CF(sx * 0.95, 0.15, sz), { mat = Enum.Material.SmoothPlastic })
			P(cyl, V(0.14, 0.62, 0.62), gold, CF(sx * 0.95, 0.5, sz) * A(0, 0, math.rad(90)), { mat = Enum.Material.Metal }) -- anklet
		end
		if not golden then
			P(ball, V(0.16, 1.5, 1.7), patch, CF(sx * 1.53, 3.55, 0.7))
			P(ball, V(0.16, 1.0, 1.1), patch, CF(sx * 1.5, 4.1, -1.3))
		end
		-- blanket drape
		P(block, V(0.14, 1.7, 2.6), C(235, 110, 30), CF(sx * 1.52, 3.75, 1.0), { mat = Enum.Material.Fabric })
		P(block, V(0.16, 0.2, 2.6), C(255, 210, 60), CF(sx * 1.53, 2.95, 1.0), { mat = Enum.Material.Fabric })
	end
	P(block, V(2.7, 0.18, 2.6), C(235, 110, 30), CF(0, 4.72, 1.0) * A(math.rad(4), 0, 0), { mat = Enum.Material.Fabric })
	P(block, V(2.8, 0.2, 0.3), C(200, 30, 60), CF(0, 4.74, 0.1) * A(math.rad(4), 0, 0), { mat = Enum.Material.Fabric })
	P(block, V(2.8, 0.2, 0.3), C(255, 210, 60), CF(0, 4.72, 1.9) * A(math.rad(4), 0, 0), { mat = Enum.Material.Fabric })
	-- marigold garland around the neck, with a brass bell
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		local col = (i % 3 == 0) and C(255, 150, 20) or C(255, 196, 30)
		P(ball, V(0.46, 0.46, 0.46), col, CF(math.cos(a) * 1.0, 3.75 + math.sin(a) * 1.05, -3.0), { mat = Enum.Material.SmoothPlastic })
	end
	P(ball, V(0.55, 0.6, 0.55), gold, CF(0, 2.75, -3.1), { mat = Enum.Material.Metal })
	P(ball, V(0.12, 0.12, 0.12), dark, CF(0, 2.5, -3.1), { mat = Enum.Material.SmoothPlastic })
	-- udder, tail
	P(ball, V(1.1, 0.8, 1.2), pink, CF(0, 1.85, 1.4), { mat = Enum.Material.SmoothPlastic })
	P(block, V(0.2, 2.6, 0.2), white, CF(0, 3.2, 3.0) * A(math.rad(-12), 0, 0))
	P(ball, V(0.55, 0.9, 0.55), patch, CF(0, 1.8, 3.3), { mat = Enum.Material.SmoothPlastic })
	cow.WorldPivot = cf
	cow.Parent = workspace
	return cow, body, head
end

return Util
