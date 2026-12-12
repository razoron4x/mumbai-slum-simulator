-- Loading screen (runs first, from ReplicatedFirst): a slum guy next to a call-center guy, Indian loading music
-- and a Play button. Plays every time you join. /demo loading replays it for recording.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

pcall(function()
	ReplicatedFirst:RemoveDefaultLoadingScreen()
end)

local lp = Players.LocalPlayer
local C = Color3.fromRGB
local INK = C(14, 10, 28)

-- Loading music: Roblox audio asset ids (Creator Store, free to use in Roblox experiences), tried in order.
-- Leave empty to stay silent. Replace ids here only; nothing else needs to change.
local MUSIC = {
	1842275495, -- "Raga Bihag" (KPM 1000 LP Series, INDIA album, sitar), Creator Store audio
}
local MUSIC_VOLUME = 0.45
-- Optional painted art (Roblox image asset id, "rbxassetid://..."): shown instead of the built-in scene.
local ART_IMAGE = "rbxassetid://132265543180402" -- painted 16:9 loading art (Razoronblox upload)

local TIPS = {
	"Brewing chai for the whole neighbourhood...",
	"Haggling with Pappu over the price of a slipper...",
	"Warming up the call center. Please hold...",
	"Teaching the cows to use the zebra crossing...",
	"Counting rupees. Twice. Just to be sure...",
	"Your call is important to us. Please keep scrolling...",
	"Dusting off the rickshaw. It's still a rickshaw...",
}

local function make(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end
local function round(f, r)
	make("UICorner", { CornerRadius = r or UDim.new(0, 8) }, f)
	return f
end
local function box(parent, x, y, w, h, color, z, radius)
	local f = make("Frame", { Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z or 2 }, parent)
	if radius then
		round(f, radius)
	end
	return f
end
local function outline(label, thick)
	make("UIStroke", { Color = INK, Thickness = thick or 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round }, label)
end
local function text(parent, props, thick)
	props.BackgroundTransparency = 1
	props.Font = props.Font or Enum.Font.FredokaOne
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	local l = make("TextLabel", props, parent)
	outline(l, thick)
	return l
end

local gui
local music

local function stopMusic()
	if music then
		local m = music
		music = nil
		local t = TweenService:Create(m, TweenInfo.new(1.4), { Volume = 0 })
		t:Play()
		t.Completed:Connect(function()
			m:Destroy()
		end)
	end
end

local function startMusic()
	if #MUSIC == 0 then
		return
	end
	task.spawn(function()
		for _, id in MUSIC do
			local s = make("Sound", { SoundId = "rbxassetid://" .. tostring(id), Volume = MUSIC_VOLUME, Looped = true, Name = "LoadingMusic" }, SoundService)
			local t0 = os.clock()
			while not s.IsLoaded and os.clock() - t0 < 6 do
				task.wait(0.1)
			end
			if s.IsLoaded and s.TimeLength > 1 then
				music = s
				s:Play()
				return
			end
			s:Destroy()
		end
	end)
end

-- a blocky cartoon person made of frames. Returns the holder so it can bob.
local function person(parent, x, y, w, h, opts)
	local p = make("Frame", { Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h), BackgroundTransparency = 1, ZIndex = 6 }, parent)
	make("UIAspectRatioConstraint", { AspectRatio = 0.62 }, p)
	-- legs
	box(p, 0.22, 0.7, 0.22, 0.3, opts.pants, 6, UDim.new(0.2, 0))
	box(p, 0.56, 0.7, 0.22, 0.3, opts.pants, 6, UDim.new(0.2, 0))
	-- body
	local body = box(p, 0.1, 0.38, 0.8, 0.38, opts.shirt, 7, UDim.new(0.18, 0))
	make("UIStroke", { Color = INK, Thickness = 3 }, body)
	-- arms
	local a1 = box(p, -0.06, 0.4, 0.2, 0.3, opts.shirt, 7, UDim.new(0.4, 0))
	local a2 = box(p, 0.86, 0.4, 0.2, 0.3, opts.shirt, 7, UDim.new(0.4, 0))
	make("UIStroke", { Color = INK, Thickness = 2.5 }, a1)
	make("UIStroke", { Color = INK, Thickness = 2.5 }, a2)
	-- head
	local head = box(p, 0.2, 0.02, 0.6, 0.38, opts.skin, 8, UDim.new(0.45, 0))
	make("UIStroke", { Color = INK, Thickness = 3 }, head)
	box(head, 0.05, -0.05, 0.9, 0.34, opts.hair, 9, UDim.new(0.5, 0))
	box(head, 0.24, 0.46, 0.1, 0.12, INK, 9, UDim.new(1, 0)) -- eyes
	box(head, 0.66, 0.46, 0.1, 0.12, INK, 9, UDim.new(1, 0))
	if opts.mustache then
		box(head, 0.28, 0.66, 0.44, 0.1, INK, 9, UDim.new(0.5, 0))
	end
	box(head, 0.36, 0.8, 0.28, 0.07, C(150, 50, 50), 9, UDim.new(0.5, 0)) -- smile
	if opts.headset then
		local band = box(head, -0.02, 0.0, 1.04, 0.3, C(0, 0, 0), 10, UDim.new(0.5, 0))
		band.BackgroundTransparency = 1
		make("UIStroke", { Color = C(40, 40, 46), Thickness = 4 }, band)
		box(head, -0.08, 0.45, 0.14, 0.26, C(40, 40, 46), 10, UDim.new(0.3, 0))
		box(head, 0.1, 0.78, 0.4, 0.06, C(40, 40, 46), 10, UDim.new(0.5, 0)) -- mic
	end
	if opts.turban then
		box(head, 0.0, -0.1, 1.0, 0.4, opts.turban, 10, UDim.new(0.5, 0))
	end
	return p
end

local function scene(parent)
	local sky = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 1 }, parent)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(255, 140, 80)), ColorSequenceKeypoint.new(0.55, C(255, 190, 110)), ColorSequenceKeypoint.new(1, C(120, 64, 120)) }) }, sky)
	local sun = box(sky, 0.44, 0.34, 0.12, 0.2, C(255, 236, 160), 2, UDim.new(1, 0))
	make("UIAspectRatioConstraint", { AspectRatio = 1 }, sun)
	-- ground
	box(sky, 0, 0.86, 1, 0.14, C(86, 58, 50), 3)
	box(sky, 0, 0.855, 1, 0.012, C(40, 28, 30), 4)
	-- left: the slum (tin-roof shacks, clothesline, chai stall)
	local shackCols = { C(150, 96, 70), C(110, 120, 130), C(170, 120, 80), C(96, 110, 100) }
	for i, d in { { 0.02, 0.6, 0.15, 0.26 }, { 0.17, 0.66, 0.12, 0.2 }, { 0.3, 0.58, 0.14, 0.28 } } do
		local s = box(sky, d[1], d[2], d[3], d[4], shackCols[i], 4, UDim.new(0, 4))
		make("UIStroke", { Color = INK, Thickness = 3 }, s)
		local roof = box(sky, d[1] - 0.008, d[2] - 0.025, d[3] + 0.016, 0.03, C(70, 74, 82), 5, UDim.new(0, 3))
		make("UIStroke", { Color = INK, Thickness = 3 }, roof)
		box(s, 0.35, 0.5, 0.3, 0.5, C(40, 28, 24), 5)
	end
	local line = box(sky, 0.03, 0.55, 0.26, 0.004, INK, 5)
	for i = 0, 3 do
		box(line, 0.08 + i * 0.22, 0, 0.14, 12, ({ C(255, 90, 90), C(255, 220, 90), C(90, 200, 255), C(255, 150, 220) })[i + 1], 5, nil).Size = UDim2.new(0.14, 0, 0, 22)
	end
	-- right: call-center tower
	local tower = box(sky, 0.7, 0.14, 0.26, 0.72, C(58, 70, 130), 4, UDim.new(0, 6))
	make("UIStroke", { Color = INK, Thickness = 4 }, tower)
	local windows = {}
	for row = 0, 8 do
		for col = 0, 3 do
			local w = box(tower, 0.08 + col * 0.22, 0.2 + row * 0.085, 0.16, 0.05, C(255, 232, 150), 5, UDim.new(0, 3))
			table.insert(windows, w)
		end
	end
	local sign = box(tower, 0.05, 0.03, 0.9, 0.12, C(255, 70, 90), 6, UDim.new(0, 8))
	make("UIStroke", { Color = INK, Thickness = 3 }, sign)
	text(sign, { Size = UDim2.fromScale(1, 1), Text = "CALL CENTER", TextScaled = true, ZIndex = 7 }, 2)
	-- the two guys, middle ground
	local slum = person(sky, 0.31, 0.48, 0.11, 0.4, { skin = C(176, 118, 80), hair = C(24, 20, 24), shirt = C(236, 232, 220), pants = C(120, 82, 56), mustache = true })
	local call = person(sky, 0.57, 0.48, 0.11, 0.4, { skin = C(190, 132, 92), hair = C(20, 18, 22), shirt = C(80, 150, 230), pants = C(40, 44, 70), headset = true })
	-- chai glass in the slum guy's hand and a speech bubble from the call guy
	local chai = box(sky, 0.275, 0.66, 0.018, 0.05, C(255, 214, 120), 9, UDim.new(0.2, 0))
	make("UIStroke", { Color = INK, Thickness = 2 }, chai)
	local bubble = box(sky, 0.5, 0.4, 0.09, 0.07, Color3.new(1, 1, 1), 9, UDim.new(0.4, 0))
	make("UIStroke", { Color = INK, Thickness = 3 }, bubble)
	text(bubble, { Size = UDim2.fromScale(1, 1), Text = "Hello? 📞", TextScaled = true, TextColor3 = INK, ZIndex = 10 }, 0.01)
	-- idle motion
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not sky.Parent then
			conn:Disconnect()
			return
		end
		local t = os.clock()
		slum.Position = UDim2.fromScale(0.31, 0.48 + math.sin(t * 3) * 0.006)
		call.Position = UDim2.fromScale(0.57, 0.48 + math.sin(t * 3.6 + 1) * 0.006)
		bubble.Rotation = math.sin(t * 4) * 3
		for i, w in windows do
			w.BackgroundColor3 = (math.floor(t * 1.5 + i * 0.7) % 5 == 0) and C(255, 255, 255) or C(255, 232, 150)
		end
	end)
	return sky
end

local function build(demo)
	if gui then
		gui:Destroy()
	end
	gui = make("ScreenGui", { Name = "LoadingScreen", DisplayOrder = 1000, IgnoreGuiInset = true, ResetOnSpawn = false }, lp:WaitForChild("PlayerGui"))
	local root = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BorderSizePixel = 0, Active = true }, gui)
	scene(root) -- the drawn scene stays underneath as a fallback while the painting loads or is under review
	if ART_IMAGE ~= "" then
		make("ImageLabel", { Size = UDim2.fromScale(1, 1), Image = ART_IMAGE, ScaleType = Enum.ScaleType.Crop, BackgroundTransparency = 1, ZIndex = 12 }, root)
	end
	local title = text(root, { Size = UDim2.fromScale(0.8, 0.14), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.03), Text = "MUMBAI SLUMS TO RICHES", TextScaled = true, TextColor3 = C(255, 226, 90), ZIndex = 20 }, 5)
	make("UITextSizeConstraint", { MaxTextSize = 64 }, title)
	local sub = text(root, { Size = UDim2.fromScale(0.5, 0.05), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.165), Text = "from Mumbai Blocks", TextScaled = true, ZIndex = 20 }, 3)
	make("UITextSizeConstraint", { MaxTextSize = 24 }, sub)
	-- bar
	local barBack = make("Frame", { Size = UDim2.fromScale(0.46, 0.04), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.93), BackgroundColor3 = C(30, 24, 60), ZIndex = 20 }, root)
	round(barBack, UDim.new(1, 0))
	make("UIStroke", { Color = INK, Thickness = 4 }, barBack)
	local fill = make("Frame", { Size = UDim2.fromScale(0.02, 1), BackgroundColor3 = C(255, 190, 60), ZIndex = 21 }, barBack)
	round(fill, UDim.new(1, 0))
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(255, 236, 130), C(255, 150, 40)) }, fill)
	local tip = text(root, { Size = UDim2.fromScale(0.7, 0.04), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.835), Text = TIPS[1], TextScaled = true, ZIndex = 20 }, 2.5)
	make("UITextSizeConstraint", { MaxTextSize = 22 }, tip)
	-- play button
	local play = make("TextButton", { Size = UDim2.fromScale(0.22, 0.1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.93), BackgroundColor3 = Color3.new(1, 1, 1), Text = "PLAY", TextScaled = true, Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false, Visible = false, ZIndex = 30 }, root)
	round(play, UDim.new(0.3, 0))
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(150, 255, 120), C(40, 190, 70), C(20, 120, 50)) }, play)
	make("UIStroke", { Color = INK, Thickness = 5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, play)
	outline(play, 4)
	make("UITextSizeConstraint", { MaxTextSize = 54 }, play)
	local pscale = make("UIScale", { Scale = 1 }, play)
	local fadeParts = root

	-- progress: eases toward 90%, then completes when the world and your character are in
	local t0 = os.clock()
	local ready = false
	task.spawn(function()
		if not demo then
			if not game:IsLoaded() then
				game.Loaded:Wait()
			end
			local t1 = os.clock()
			while not (lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")) and os.clock() - t1 < 25 do
				task.wait(0.2)
			end
		end
		while os.clock() - t0 < (demo and 3 or 4.5) do
			task.wait(0.1)
		end
		ready = true
	end)
	local tipIdx = 1
	local nextTip = 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		if not root.Parent then
			conn:Disconnect()
			return
		end
		local t = os.clock() - t0
		if ready then
			fill.Size = fill.Size:Lerp(UDim2.fromScale(1, 1), math.min(1, dt * 8))
			if not play.Visible and fill.Size.X.Scale > 0.97 then
				play.Visible = true
				barBack.Visible = false
				tip.Text = "Ready when you are, boss!"
			end
		else
			fill.Size = UDim2.fromScale(0.02 + 0.88 * (1 - math.exp(-t / 5)), 1)
			if t > nextTip then
				nextTip = t + 2.2
				tipIdx = tipIdx % #TIPS + 1
				tip.Text = TIPS[tipIdx]
			end
		end
		pscale.Scale = 1 + math.sin(os.clock() * 5) * 0.035
	end)

	local function close()
		stopMusic()
		play.Active = false
		local tw = TweenService:Create(root, TweenInfo.new(0.7), { BackgroundTransparency = 1 })
		for _, d in root:GetDescendants() do
			if d:IsA("Frame") then
				TweenService:Create(d, TweenInfo.new(0.7), { BackgroundTransparency = 1 }):Play()
			elseif d:IsA("TextLabel") or d:IsA("TextButton") then
				TweenService:Create(d, TweenInfo.new(0.7), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
			elseif d:IsA("UIStroke") then
				TweenService:Create(d, TweenInfo.new(0.7), { Transparency = 1 }):Play()
			elseif d:IsA("ImageLabel") then
				TweenService:Create(d, TweenInfo.new(0.7), { ImageTransparency = 1 }):Play()
			end
		end
		tw:Play()
		task.delay(0.8, function()
			if gui then
				gui:Destroy()
				gui = nil
			end
		end)
	end
	play.Activated:Connect(close)
	if demo then
		task.delay(demo, close)
	end
end

build(nil)
startMusic()

-- /demo loading replays it (showcase only)
task.spawn(function()
	local remotes = ReplicatedStorage:WaitForChild("Remotes", 60)
	local demo = remotes and remotes:WaitForChild("Demo", 30)
	if demo then
		demo.OnClientEvent:Connect(function(kind, secs)
			if kind == "loading" then
				stopMusic()
				build(tonumber(secs) or 8)
				startMusic()
				task.delay((tonumber(secs) or 8) + 0.5, stopMusic)
			end
		end)
	end
end)
