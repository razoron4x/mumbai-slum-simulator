-- HUD bits for the world/story/humor features: toasts, combo counter, kettle chip, train warnings, comic speech bubbles
-- and the funny voice-line system (bubble + sticker + a cartoon babble of pitched blips).
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local WR = require(ReplicatedStorage.Shared.WorldRemotes)
local WorldCfg = require(ReplicatedStorage.Shared.WorldCfg)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)

local lp = Players.LocalPlayer
local C = Color3.fromRGB
local make = Kit.make
local WHud = {}

local gui = make("ScreenGui", { Name = "WorldHud", ResetOnSpawn = false, DisplayOrder = 30, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, IgnoreGuiInset = true }, lp:WaitForChild("PlayerGui"))
local scale = make("UIScale", { Scale = 1 }, gui)
local function fit()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scale.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.6, 1.1)
end
fit()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end
WHud.gui = gui

-- ===== toasts =====
local stack = make("Frame", { Size = UDim2.fromOffset(620, 200), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 78), BackgroundTransparency = 1 }, gui)
make("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, stack)
local toastN = 0
function WHud.toast(text, colorName)
	toastN += 1
	local f = make("Frame", { Size = UDim2.fromOffset(560, 46), BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = toastN, BorderSizePixel = 0 }, stack)
	Kit.corner(f, 12)
	Kit.fill(f, colorName or "yellow", true)
	Kit.stroke(f, 3.5)
	local l = Kit.text(f, { Size = UDim2.new(1, -20, 1, -6), Position = UDim2.fromOffset(10, 0), Text = Kit.clean(text), TextScaled = true, Outline = 2.5 })
	Kit.fit(l, 22, 11)
	f.Position = UDim2.fromOffset(0, -30)
	local s = make("UIScale", { Scale = 0.7 }, f)
	Kit.tween(s, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	Fx.sound("ping", 0.25, 1.3)
	task.delay(4.6, function()
		Kit.tween(s, 0.25, { Scale = 0 }).Completed:Wait()
		f:Destroy()
	end)
	-- never more than 4 at once
	local kids = {}
	for _, c in stack:GetChildren() do
		if c:IsA("Frame") then
			table.insert(kids, c)
		end
	end
	if #kids > 4 then
		table.sort(kids, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		kids[1]:Destroy()
	end
end

-- ===== combo counter =====
local comboFrame = make("Frame", { Size = UDim2.fromOffset(240, 90), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -20, 0.38, 0), BackgroundTransparency = 1, Visible = false }, gui)
local comboNum = Kit.text(comboFrame, { Size = UDim2.new(1, 0, 0, 60), Text = "x1", TextScaled = true, Outline = 4, TextColor3 = C(255, 220, 60) })
Kit.fit(comboNum, 62, 20)
local comboLabel = Kit.text(comboFrame, { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 60), Text = "", TextScaled = true, Outline = 3 })
Kit.fit(comboLabel, 22, 10)
local comboScale = make("UIScale", { Scale = 1 }, comboFrame)
local comboToken = 0
function WHud.combo(n, label)
	comboToken += 1
	local mine = comboToken
	comboFrame.Visible = true
	comboNum.Text = "x" .. n
	comboNum.TextColor3 = n >= 6 and C(255, 90, 90) or (n >= 3 and C(255, 160, 40) or C(255, 220, 60))
	comboLabel.Text = label or ""
	comboScale.Scale = 1.45
	Kit.tween(comboScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	Fx.sound("pop", 0.3, 0.9 + math.min(n, 8) * 0.07)
	task.delay(4, function()
		if mine == comboToken then
			comboFrame.Visible = false
		end
	end)
end

-- ===== kettle chip (train chai stock) =====
local kettleChip = make("Frame", { Size = UDim2.fromOffset(170, 40), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.62, 0), BackgroundColor3 = C(18, 16, 40), BackgroundTransparency = 0.1, Visible = false }, gui)
Kit.corner(kettleChip, 20)
Kit.stroke(kettleChip, 3)
local kettleText = Kit.text(kettleChip, { Size = UDim2.new(1, -12, 1, 0), Position = UDim2.fromOffset(6, 0), Text = "Chai cups: 0", TextScaled = true, Outline = 2.5 })
Kit.fit(kettleText, 20, 10)
function WHud.kettle(n)
	kettleChip.Visible = (n or 0) > 0
	kettleText.Text = "Chai cups: " .. tostring(n or 0)
end

-- ===== big red banner (train warning, etc.) =====
local banner = make("Frame", { Size = UDim2.fromOffset(520, 70), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 150), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false }, gui)
Kit.corner(banner, 12)
Kit.fill(banner, "red", true)
Kit.stroke(banner, 4)
local bannerText = Kit.text(banner, { Size = UDim2.new(1, -20, 1, -8), Position = UDim2.fromOffset(10, 2), Text = "", TextScaled = true, Outline = 3 })
Kit.fit(bannerText, 34, 12)
function WHud.banner(text, secs, flash)
	banner.Visible = true
	bannerText.Text = text
	local t0 = os.clock()
	task.spawn(function()
		while os.clock() - t0 < secs do
			banner.Position = UDim2.new(0.5, 0, 0, 150 + (flash and math.sin((os.clock() - t0) * 18) * 3 or 0))
			if flash then
				Fx.sound("ping", 0.4, 0.6 + 0.2 * ((math.floor((os.clock() - t0) * 4)) % 2))
			end
			task.wait(flash and 0.25 or 0.1)
		end
		banner.Visible = false
	end)
end

-- ===== comic speech bubbles in the world =====
local live = {}
local STICKER_COL = { CHAI = C(255, 170, 50), WOW = C(255, 90, 160), HONK = C(255, 220, 40), TC = C(255, 80, 70), SNAP = C(255, 100, 220), YUM = C(120, 220, 120), NICE = C(90, 190, 255), POT = C(220, 130, 80), OOPS = C(255, 150, 60) }
function WHud.bubble(target, text, tag)
	local adornee
	if typeof(target) == "Instance" then
		adornee = target:IsA("Model") and (target:FindFirstChild("Head") or target.PrimaryPart) or (target:IsA("BasePart") and target or nil)
	elseif typeof(target) == "Vector3" then
		adornee = make("Part", { Anchored = true, CanCollide = false, CanQuery = false, Transparency = 1, Size = Vector3.one, CFrame = CFrame.new(target + Vector3.new(0, 4, 0)) }, workspace)
		Debris:AddItem(adornee, 5)
	end
	if not adornee or not adornee.Parent then
		return
	end
	local cam = workspace.CurrentCamera
	if (cam.CFrame.Position - adornee.Position).Magnitude > 90 or #live >= 8 then
		return
	end
	local bb = make("BillboardGui", { Size = UDim2.fromOffset(250, 78), StudsOffset = Vector3.new(0, 3.6, 0), AlwaysOnTop = false, MaxDistance = 90, LightInfluence = 0 }, adornee)
	local f = make("Frame", { Size = UDim2.new(1, 0, 1, -10), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, bb)
	Kit.corner(f, 16)
	Kit.stroke(f, 3.5)
	make("TextLabel", { Size = UDim2.new(1, -14, 1, -8), Position = UDim2.fromOffset(7, 4), BackgroundTransparency = 1, Text = Kit.clean(text), Font = Enum.Font.FredokaOne, TextColor3 = C(34, 24, 50), TextScaled = true, TextWrapped = true }, f)
	make("TextLabel", { Size = UDim2.fromOffset(10, 10), Position = UDim2.new(0.5, -5, 1, -6), BackgroundColor3 = Color3.new(1, 1, 1), Text = "", Rotation = 45, BorderSizePixel = 0 }, bb)
	if tag and tag ~= "" then
		local pill = make("Frame", { Size = UDim2.fromOffset(70, 24), Position = UDim2.new(1, -62, 0, -10), BackgroundColor3 = STICKER_COL[string.upper(tag)] or C(255, 120, 60), Rotation = 8 }, f)
		Kit.corner(pill, 12)
		Kit.stroke(pill, 2.5)
		local pl = Kit.text(pill, { Size = UDim2.fromScale(1, 1), Text = tag, TextScaled = true, Outline = 2 })
		Kit.fit(pl, 15, 8)
	end
	local sc = make("UIScale", { Scale = 0.2 }, f)
	Kit.tween(sc, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	table.insert(live, bb)
	task.delay(3.4, function()
		Kit.tween(sc, 0.2, { Scale = 0 }).Completed:Wait()
		bb:Destroy()
		table.remove(live, table.find(live, bb) or 1)
	end)
end

-- ===== funny voice lines =====
local spoke = setmetatable({}, { __mode = "k" })
local function babble(len)
	task.spawn(function()
		local n = math.clamp(math.floor(len / 3), 3, 9)
		local base = 0.8 + math.random() * 0.5
		for i = 1, n do
			Fx.sound("ping", 0.14, base + math.random() * 0.55 + (i % 3) * 0.08)
			task.wait(0.06 + math.random() * 0.04)
		end
	end)
end

function WHud.speak(model, kind)
	local lines = WorldCfg.Voice[kind]
	if not lines or not model or not model.Parent then
		return
	end
	local line = lines[math.random(#lines)]
	local snd = WorldCfg.VoiceSound and WorldCfg.VoiceSound[kind]
	if snd and #snd > 0 then
		Fx.sound(snd[math.random(#snd)], 0.9, 1, model:IsA("Model") and model.PrimaryPart or model)
	else
		babble(#line)
	end
	WHud.bubble(model, line, WorldCfg.Stickers[kind])
	spoke[model] = os.clock()
end

local tagged = {}
local function track(inst)
	tagged[inst] = true
end
for _, i in CollectionService:GetTagged("WVoice") do
	track(i)
end
CollectionService:GetInstanceAddedSignal("WVoice"):Connect(track)
CollectionService:GetInstanceRemovedSignal("WVoice"):Connect(function(i)
	tagged[i] = nil
end)
task.spawn(function()
	while true do
		task.wait(3.5)
		local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		if root then
			for m in tagged do
				if m.Parent then
					local ok, pivot = pcall(function()
						return m:GetPivot().Position
					end)
					if ok and (pivot - root.Position).Magnitude < 26 and os.clock() - (spoke[m] or 0) > 22 and math.random() < 0.25 then
						WHud.speak(m, m:GetAttribute("VoiceKind"))
						break
					end
				end
			end
		end
	end
end)

-- ===== remote wiring =====
WR.Toast.OnClientEvent:Connect(function(text, color)
	WHud.toast(text, color)
end)
WR.Combo.OnClientEvent:Connect(WHud.combo)
WR.Bubble.OnClientEvent:Connect(WHud.bubble)
WR.Voice.OnClientEvent:Connect(function(kind, a, b)
	if kind == "line" then
		WHud.speak(a, b)
	elseif kind == "demo" then
		local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		local k = 0
		for m in tagged do
			if m.Parent and root and (m:GetPivot().Position - root.Position).Magnitude < 60 then
				k += 1
				task.delay(k * 0.7, WHud.speak, m, m:GetAttribute("VoiceKind"))
				if k >= 4 then
					break
				end
			end
		end
	end
end)
WR.Pose.OnClientEvent:Connect(function(model)
	-- camera flash: a white blink plus a shutter sound, so poses feel filmed
	local f = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 50 }, gui)
	Kit.tween(f, 0.5, { BackgroundTransparency = 1 }).Completed:Connect(function()
		f:Destroy()
	end)
	Fx.sound("snap", 0.6, 1.2)
	if typeof(model) == "Instance" and model.Parent then
		pcall(function()
			Fx.burst(workspace, model:GetPivot().Position + Vector3.new(0, 3.5, 0), "stars", C(255, 220, 255), 10)
		end)
	end
end)

RunService.Heartbeat:Connect(function() end)
_ = TweenService
return WHud
