-- Overhead tags (name colour, gang tag, title, bounty), emote bubbles, trails and chai-cup style hats. All drawn locally
-- from player attributes the server sets, so nothing here costs the server anything.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local LC = require(ReplicatedStorage.Shared.LiveConfig)
local Kit = require(script.Parent.Kit)
local Quality = require(script.Parent.Quality)
local LiveUI = require(script.Parent.LiveUI)

local make = Kit.make
local C = Color3.fromRGB
local lp = Players.LocalPlayer
local Tags = {}
local rainbowLabels = setmetatable({}, { __mode = "k" })

local function applyColor(label, player)
	local def = LC.CosmeticById[player:GetAttribute("NameColor") or ""]
	if def and def.rainbow then
		rainbowLabels[label] = true
	else
		rainbowLabels[label] = nil
		label.TextColor3 = def and def.c1 or C(255, 255, 255)
	end
end

local function build(player)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not head then
		return
	end
	local bb = head:FindFirstChild("LiveTag")
	local name, sub
	if not bb then
		bb = make("BillboardGui", { Name = "LiveTag", Size = UDim2.fromOffset(260, 56), StudsOffset = Vector3.new(0, 2.5, 0), MaxDistance = Quality.tier == 1 and 45 or 80, LightInfluence = 0 }, head)
		name = Kit.text(bb, { Name = "NameLabel", Size = UDim2.new(1, 0, 0, 32), Text = "", TextScaled = true, Outline = 3 })
		sub = Kit.text(bb, { Name = "SubLabel", Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 33), Text = "", TextScaled = true, Outline = 2.5 })
	else
		name, sub = bb.NameLabel, bb.SubLabel
	end
	local gang = player:GetAttribute("GangTag")
	name.Text = (gang and ("[" .. gang .. "] ") or "") .. player.DisplayName
	applyColor(name, player)
	local bounty = player:GetAttribute("Bounty")
	local title = player:GetAttribute("Title")
	if bounty then
		sub.Text = "WANTED  " .. LiveUI.commas(bounty)
		sub.TextColor3 = C(255, 90, 90)
	elseif title then
		sub.Text = title
		sub.TextColor3 = C(255, 214, 60)
	else
		sub.Text = ""
	end
end

-- ===== hats
local function hatParts(id)
	local d = LC.CosmeticById[id]
	if not d then
		return nil
	end
	local m = Instance.new("Model")
	m.Name = "LiveHat"
	local function p(size, off, color, shape, mat)
		local x = Instance.new("Part")
		x.Size, x.Color, x.Material = size, color, mat or Enum.Material.SmoothPlastic
		x.Shape = shape or Enum.PartType.Block
		x.CanCollide, x.CanQuery, x.CanTouch, x.Massless, x.CastShadow = false, false, false, true, false
		x.CFrame = CFrame.new(off)
		x.Parent = m
		return x
	end
	if id == "hat_chai" then
		p(Vector3.new(1.0, 0.9, 1.0), Vector3.new(0, 0, 0), d.c1, Enum.PartType.Cylinder).CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(90))
		p(Vector3.new(0.12, 0.9, 0.9), Vector3.new(0, 0.5, 0), d.c2, Enum.PartType.Cylinder).CFrame = CFrame.new(0, 0.46, 0) * CFrame.Angles(0, 0, math.rad(90))
		p(Vector3.new(0.3, 0.5, 0.15), Vector3.new(0.65, 0, 0), d.c1)
	elseif id == "hat_tiffin" then
		for i = 0, 2 do
			p(Vector3.new(0.55, 1.1, 1.1), Vector3.new(0, i * 0.5, 0), i == 1 and d.c2 or d.c1, Enum.PartType.Cylinder, Enum.Material.Metal).CFrame = CFrame.new(0, i * 0.5, 0) * CFrame.Angles(0, 0, math.rad(90))
		end
		p(Vector3.new(0.12, 0.4, 0.12), Vector3.new(0, 1.35, 0), d.c2)
	elseif id == "hat_vada" then
		p(Vector3.new(1.8, 0.5, 1.2), Vector3.new(0, 0, 0), d.c1)
		p(Vector3.new(1.3, 0.5, 1.0), Vector3.new(0, 0.4, 0), Color3.fromRGB(250, 190, 40), Enum.PartType.Ball)
		p(Vector3.new(1.8, 0.4, 1.2), Vector3.new(0, 0.8, 0), d.c1)
		p(Vector3.new(0.4, 0.2, 0.5), Vector3.new(0.5, 0.56, -0.3), d.c2)
	elseif id == "hat_crown" then
		p(Vector3.new(0.5, 1.2, 1.2), Vector3.new(0, 0, 0), d.c1, Enum.PartType.Cylinder, Enum.Material.Neon).CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(90))
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2
			p(Vector3.new(0.22, 0.7, 0.22), Vector3.new(math.cos(a) * 0.5, 0.5, math.sin(a) * 0.5), d.c1, nil, Enum.Material.Neon)
			p(Vector3.new(0.2, 0.2, 0.2), Vector3.new(math.cos(a) * 0.5, 0.9, math.sin(a) * 0.5), d.c2, Enum.PartType.Ball, Enum.Material.Neon)
		end
	elseif id == "hat_season" then
		local r = p(Vector3.new(0.1, 1.8, 1.8), Vector3.new(0, 0.9, 0), d.c1, Enum.PartType.Cylinder, Enum.Material.Neon)
		r.CFrame = CFrame.new(0, 0.9, 0) * CFrame.Angles(0, 0, math.rad(90))
	else
		return nil
	end
	return m
end

local function syncHat(player)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not head then
		return
	end
	local want = player:GetAttribute("Hat")
	local cur = char:FindFirstChild("LiveHat")
	if cur and cur:GetAttribute("Id") == want then
		return
	end
	if cur then
		cur:Destroy()
	end
	if not want then
		return
	end
	local m = hatParts(want)
	if not m then
		return
	end
	m:SetAttribute("Id", want)
	local base = CFrame.new(0, head.Size.Y / 2 + 0.45, 0)
	for _, part in m:GetChildren() do
		part.CFrame = head.CFrame * base * part.CFrame
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = head, part
		w.Parent = part
	end
	m.Parent = char
end

-- ===== trails
local function rainbowSeq()
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, C(255, 70, 70)), ColorSequenceKeypoint.new(0.25, C(255, 220, 40)), ColorSequenceKeypoint.new(0.5, C(80, 230, 90)),
		ColorSequenceKeypoint.new(0.75, C(60, 200, 255)), ColorSequenceKeypoint.new(1, C(200, 90, 255)),
	})
end
local function syncTrail(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local want = player:GetAttribute("Trail")
	local cur = root:FindFirstChild("LiveTrail")
	if cur and cur:GetAttribute("Id") == want then
		return
	end
	if cur then
		cur:Destroy()
	end
	for _, n in { "LiveTrailA", "LiveTrailB" } do
		if root:FindFirstChild(n) then
			root[n]:Destroy()
		end
	end
	local d = want and LC.CosmeticById[want]
	if not d then
		return
	end
	local a = make("Attachment", { Name = "LiveTrailA", Position = Vector3.new(0, 1.2, 0.4) }, root)
	local b = make("Attachment", { Name = "LiveTrailB", Position = Vector3.new(0, -1.5, 0.4) }, root)
	local t = make("Trail", {
		Name = "LiveTrail", Attachment0 = a, Attachment1 = b, Lifetime = Quality.tier == 1 and 0.4 or 0.8, LightEmission = 0.8, MinLength = 0.1,
		Color = d.rainbow and rainbowSeq() or ColorSequence.new(d.c1, d.c2 or d.c1),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) }),
		WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) }),
	}, root)
	t:SetAttribute("Id", want)
end

-- ===== emote bubbles
local function bubble(player, text)
	local head = player.Character and player.Character:FindFirstChild("Head")
	if not head then
		return
	end
	local bb = make("BillboardGui", { Size = UDim2.fromOffset(220, 60), StudsOffset = Vector3.new(0, 4.2, 0), AlwaysOnTop = true, MaxDistance = 90 }, head)
	local l = Kit.text(bb, { Size = UDim2.fromScale(1, 1), Text = text, TextScaled = true, TextColor3 = C(255, 240, 120), Outline = 4 })
	local s = make("UIScale", { Scale = 0.2 }, l)
	TweenService:Create(s, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(2, function()
		TweenService:Create(bb, TweenInfo.new(0.5), { StudsOffset = Vector3.new(0, 6.5, 0) }):Play()
		TweenService:Create(l, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)
	Debris:AddItem(bb, 2.6)
end

local function setup(player)
	local function all()
		build(player)
		syncHat(player)
		syncTrail(player)
	end
	player.CharacterAdded:Connect(function()
		task.wait(0.4)
		all()
	end)
	for _, attr in { "GangTag", "Bounty", "Title", "NameColor" } do
		player:GetAttributeChangedSignal(attr):Connect(function()
			build(player)
		end)
	end
	player:GetAttributeChangedSignal("Hat"):Connect(function()
		syncHat(player)
	end)
	player:GetAttributeChangedSignal("Trail"):Connect(function()
		syncTrail(player)
	end)
	player:GetAttributeChangedSignal("Emote"):Connect(function()
		local v = player:GetAttribute("Emote")
		if v then
			bubble(player, string.match(v, "^(.-)|") or v)
		end
	end)
	if player.Character then
		task.spawn(function()
			task.wait(0.4)
			all()
		end)
	end
end
for _, pl in Players:GetPlayers() do
	setup(pl)
end
Players.PlayerAdded:Connect(setup)

local rbAcc = 0
RunService.Heartbeat:Connect(function(dt)
	rbAcc += dt
	if rbAcc < 0.1 then
		return
	end
	rbAcc = 0
	local hue = (os.clock() * 0.3) % 1
	for l in rainbowLabels do
		if l.Parent then
			l.TextColor3 = Color3.fromHSV(hue, 0.7, 1)
		else
			rainbowLabels[l] = nil
		end
	end
end)

-- ===== emote app
local ewin, econtent
LiveUI.addApp({ id = "emotes", name = "Emotes", color = "orange", open = function()
	if not ewin then
		ewin, econtent = LiveUI.window({ size = Vector2.new(520, 400), title = "EMOTES", color = "orange" })
	end
	Kit.clear(econtent)
	local pack = LiveUI.snap and LC.CosmeticById[LiveUI.snap.cosm.emotes]
	if not pack then
		Kit.fit(Kit.text(econtent, { Size = UDim2.new(1, 0, 0, 120), Position = UDim2.fromOffset(0, 60), Text = "No emote pack worn. Buy one in the Style shop, then wear it!", TextWrapped = true }), 26, 12)
	else
		for i, line in pack.lines do
			local b = Kit.button(econtent, line, UDim2.fromOffset(230, 70), "orange", function()
				LiveUI.req("emote", i)
			end)
			b.Position = UDim2.fromOffset(((i - 1) % 2) * 244, math.floor((i - 1) / 2) * 82)
		end
	end
	ewin.Visible = true
end })

return Tags
