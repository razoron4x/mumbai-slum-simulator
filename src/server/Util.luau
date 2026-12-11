-- Small helpers for building the world and cartoon NPCs out of plain parts.
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Util = {}

function Util.part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	p.Parent = parent
	return p
end

function Util.billboard(adornee, text, opts)
	opts = opts or {}
	local bg = Instance.new("BillboardGui")
	bg.Size = UDim2.fromOffset(opts.w or 240, opts.h or 50)
	bg.StudsOffset = Vector3.new(0, opts.y or 3, 0)
	bg.AlwaysOnTop = opts.onTop or false
	bg.MaxDistance = opts.maxDist or 90
	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.fromScale(1, 1)
	tl.BackgroundTransparency = 1
	tl.Text = text
	tl.TextScaled = true
	tl.Font = Enum.Font.FredokaOne
	tl.TextColor3 = opts.color or Color3.new(1, 1, 1)
	tl.TextStrokeTransparency = 0
	tl.Parent = bg
	bg.Adornee = adornee
	bg.Parent = adornee
	return bg, tl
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
	-- The client reads these to hide owner-only / thief-only prompts
	if opts.role then
		pp:SetAttribute("Role", opts.role)
		pp:SetAttribute("OwnerId", opts.ownerId or 0)
	end
	pp.Parent = parent
	return pp
end

-- A funny blocky person. Returns a Model (PrimaryPart = Torso).
function Util.person(cf, opts)
	opts = opts or {}
	local skin = opts.skin or Color3.fromRGB(196, 140, 98)
	local m = Instance.new("Model")
	m.Name = opts.name or "NPC"
	local legs = Util.part({ Name = "Legs", Size = Vector3.new(2, 2, 1), Color = opts.pants or Color3.fromRGB(50, 50, 80), CanCollide = false, CFrame = cf * CFrame.new(0, 1, 0) }, m)
	local torso = Util.part({ Name = "Torso", Size = Vector3.new(2, 2, 1), Color = opts.shirt or Color3.fromRGB(230, 120, 40), CanCollide = false, CFrame = cf * CFrame.new(0, 3, 0) }, m)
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

-- Speech bubble above a model's head
function Util.say(model, text, seconds)
	local head = model:FindFirstChild("Head")
	if not head then
		return
	end
	local old = head:FindFirstChild("Speech")
	if old then
		old:Destroy()
	end
	local bg, tl = Util.billboard(head, text, { w = 300, h = 70, y = 2.2, color = Color3.fromRGB(30, 30, 30), maxDist = 70 })
	bg.Name = "Speech"
	tl.BackgroundTransparency = 0
	tl.BackgroundColor3 = Color3.new(1, 1, 1)
	tl.TextStrokeTransparency = 1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = tl
	Debris:AddItem(bg, seconds or 3)
end

-- Smoothly move a whole anchored model. Returns the Tween (call :Wait() on it if needed).
function Util.tweenModel(model, cf, seconds)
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

return Util
