-- Builds all the on-screen UI in code (no Studio editing needed) and exposes effects.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)

local lp = Players.LocalPlayer
local UI = {}
UI.state = { rupees = 0, items = {}, tier = 1 }

local gui = Instance.new("ScreenGui")
gui.Name = "HustleUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = lp:WaitForChild("PlayerGui")

local function make(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end

local function corner(parent, r)
	make("UICorner", { CornerRadius = UDim.new(0, r or 10) }, parent)
	if (parent:IsA("Frame") or parent:IsA("TextButton")) and not parent:FindFirstChildOfClass("UIStroke") then
		make("UIStroke", { Color = Color3.fromRGB(14, 10, 28), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, parent)
	end
end

local function text(parent, props)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or Enum.Font.FredokaOne
	props.TextScaled = props.TextScaled == nil and true or props.TextScaled
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	local l = make("TextLabel", props, parent)
	make("UIStroke", { Color = Color3.fromRGB(14, 10, 28), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round }, l)
	return l
end

-- master SFX volume (0..1). Default is quiet; the Volume button cycles it.
UI.sfxVolume = 0.45
local function playSound(id, volume)
	if not id or id == "" or UI.sfxVolume <= 0 then
		return
	end
	local s = make("Sound", { SoundId = id, Volume = (volume or 0.8) * UI.sfxVolume }, gui)
	s:Play()
	Debris:AddItem(s, 6)
end
UI.playSound = playSound

-- ===== HUD =====
local hud = make("Frame", { Size = UDim2.fromOffset(210, 52), Position = UDim2.fromOffset(10, 10), BackgroundColor3 = Color3.fromRGB(30, 25, 20), BackgroundTransparency = 0.15 }, gui)
corner(hud, 14)
local rupeeLabel = text(hud, { Size = UDim2.new(1, -16, 0.62, 0), Position = UDim2.fromOffset(8, 2), Text = "₹ 0", TextColor3 = Color3.fromRGB(120, 255, 140), TextXAlignment = Enum.TextXAlignment.Left })
local titleLabel = text(hud, { Size = UDim2.new(1, -16, 0.3, 0), Position = UDim2.new(0, 8, 0.66, 0), Text = "", TextColor3 = Color3.fromRGB(255, 215, 90), TextXAlignment = Enum.TextXAlignment.Left })

local objFrame = make("Frame", { Size = UDim2.fromOffset(440, 40), Position = UDim2.new(0.5, -220, 0, 8), BackgroundColor3 = Color3.fromRGB(255, 160, 40), BackgroundTransparency = 0.1 }, gui)
corner(objFrame, 14)
local objLabel = text(objFrame, { Size = UDim2.new(1, -20, 1, -10), Position = UDim2.fromOffset(10, 5), Text = "", TextColor3 = Color3.fromRGB(40, 20, 0) })
objFrame.Visible = false

local toastHolder = make("Frame", { Size = UDim2.fromOffset(460, 160), Position = UDim2.new(0.5, -230, 1, -230), BackgroundTransparency = 1 }, gui)
make("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center }, toastHolder)

-- ===== Compact action bar (collapsible, bottom right) =====
local scaleObj = make("UIScale", { Scale = 1 }, gui)
local function fitScale()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scaleObj.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.62, 1)
end
fitScale()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitScale)
end
UI.fitScale = fitScale

local toggle = make("TextButton", { Size = UDim2.fromOffset(40, 28), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -8), BackgroundColor3 = Color3.fromRGB(40, 35, 30), Text = "☰", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.FredokaOne, TextSize = 18 }, gui)
corner(toggle, 8)
local actionBar = make("Frame", { Size = UDim2.fromOffset(212, 100), AutomaticSize = Enum.AutomaticSize.Y, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -42), BackgroundTransparency = 1 }, gui)
make("UIGridLayout", { CellSize = UDim2.fromOffset(66, 40), CellPadding = UDim2.fromOffset(4, 4), FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder }, actionBar)
toggle.Activated:Connect(function()
	actionBar.Visible = not actionBar.Visible
end)
local actionOrder = 0
function UI.addAction(label, onClick, color)
	actionOrder += 1
	local b = make("TextButton", { LayoutOrder = actionOrder, BackgroundColor3 = color or Color3.fromRGB(40, 35, 30), BackgroundTransparency = 0.1, Text = label, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.FredokaOne, TextScaled = true, AutoButtonColor = true }, actionBar)
	make("UITextSizeConstraint", { MaxTextSize = 15 }, b)
	corner(b, 9)
	b.Activated:Connect(onClick)
	return b
end
local volLevels = { 0.45, 0.25, 0, 0.9 }
local volNames = { [0.45] = "Medium", [0.25] = "Low", [0] = "Off", [0.9] = "High" }
local volIdx = 1
local volBtn
volBtn = UI.addAction("🔊\nSound: Medium", function()
	volIdx = volIdx % #volLevels + 1
	UI.sfxVolume = volLevels[volIdx]
	volBtn.Text = "🔊\nSound: " .. volNames[UI.sfxVolume]
end)
local function bigButton(label, _, onClick)
	return UI.addAction(label, onClick)
end

-- ===== Inventory panel =====
local invPanel = make("Frame", { Size = UDim2.fromOffset(340, 380), Position = UDim2.new(1, -360, 0.5, -250), BackgroundColor3 = Color3.fromRGB(30, 25, 20), Visible = false }, gui)
corner(invPanel, 14)
text(invPanel, { Size = UDim2.new(1, 0, 0, 40), Text = "🎒 Your Stash" })
local invList = make("ScrollingFrame", { Size = UDim2.new(1, -16, 1, -56), Position = UDim2.fromOffset(8, 48), BackgroundTransparency = 1, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6 }, invPanel)
make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, invList)

-- ===== Trade panel =====
local tradePanel = make("Frame", { Size = UDim2.fromOffset(420, 470), Position = UDim2.new(0.5, -210, 0.5, -235), BackgroundColor3 = Color3.fromRGB(30, 25, 20), Visible = false }, gui)
corner(tradePanel, 14)
text(tradePanel, { Size = UDim2.new(1, 0, 0, 36), Text = "🤝 Trade (5% bazaar tax)" })
local playerList = make("ScrollingFrame", { Size = UDim2.new(1, -16, 0, 100), Position = UDim2.fromOffset(8, 40), BackgroundTransparency = 0.8, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, tradePanel)
make("UIListLayout", { Padding = UDim.new(0, 3) }, playerList)
local priceBox = make("TextBox", { Size = UDim2.new(1, -16, 0, 34), Position = UDim2.fromOffset(8, 146), PlaceholderText = "Price in rupees (e.g. 100)", Text = "", Font = Enum.Font.FredokaOne, TextSize = 18, BackgroundColor3 = Color3.fromRGB(60, 55, 50), TextColor3 = Color3.new(1, 1, 1), ClearTextOnFocus = false }, tradePanel)
corner(priceBox, 8)
local tradeItems = make("ScrollingFrame", { Size = UDim2.new(1, -16, 1, -194), Position = UDim2.fromOffset(8, 186), BackgroundTransparency = 1, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, tradePanel)
make("UIListLayout", { Padding = UDim.new(0, 4) }, tradeItems)
local selectedUserId

local function refreshTrade()
	for _, c in playerList:GetChildren() do
		if c:IsA("TextButton") then
			c:Destroy()
		end
	end
	for _, other in Players:GetPlayers() do
		if other ~= lp then
			local b = make("TextButton", { Size = UDim2.new(1, -6, 0, 28), BackgroundColor3 = selectedUserId == other.UserId and Color3.fromRGB(90, 160, 90) or Color3.fromRGB(70, 65, 60), Text = other.DisplayName, Font = Enum.Font.FredokaOne, TextSize = 16, TextColor3 = Color3.new(1, 1, 1) }, playerList)
			corner(b, 6)
			b.Activated:Connect(function()
				selectedUserId = other.UserId
				refreshTrade()
			end)
		end
	end
	for _, c in tradeItems:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	for id, count in UI.state.items do
		local def = Config.Items[id]
		local row = make("Frame", { Size = UDim2.new(1, -6, 0, 34), BackgroundColor3 = Color3.fromRGB(55, 50, 45) }, tradeItems)
		corner(row, 8)
		text(row, { Size = UDim2.new(0.68, 0, 1, 0), Position = UDim2.fromOffset(6, 0), Text = ("%s %s x%d"):format(def.emoji, def.name, count), TextColor3 = Config.Rarities[def.rarity].color, TextXAlignment = Enum.TextXAlignment.Left })
		local b = make("TextButton", { Size = UDim2.new(0.3, -6, 0.8, 0), Position = UDim2.new(0.7, 0, 0.1, 0), Text = "Offer", BackgroundColor3 = Color3.fromRGB(70, 130, 220), Font = Enum.Font.FredokaOne, TextSize = 16, TextColor3 = Color3.new(1, 1, 1) }, row)
		corner(b, 6)
		b.Activated:Connect(function()
			local price = tonumber(priceBox.Text)
			if not selectedUserId or not price then
				UI.notify("Pick a player and type a price first!", Color3.fromRGB(255, 200, 120))
				return
			end
			R.TradeSend:FireServer(selectedUserId, id, price)
		end)
	end
end

-- ===== Inventory refresh =====
local function refreshInventory()
	for _, c in invList:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local ids = {}
	for id in UI.state.items do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		return Config.Items[a].value > Config.Items[b].value
	end)
	if #ids == 0 then
		local row = make("Frame", { Size = UDim2.new(1, -6, 0, 40), BackgroundTransparency = 1 }, invList)
		text(row, { Size = UDim2.fromScale(1, 1), Text = "Empty! Open garbage bags up north.", TextColor3 = Color3.fromRGB(200, 200, 200) })
	end
	for _, id in ids do
		local def = Config.Items[id]
		local count = UI.state.items[id]
		local row = make("Frame", { Size = UDim2.new(1, -6, 0, 40), BackgroundColor3 = Color3.fromRGB(55, 50, 45) }, invList)
		corner(row, 8)
		local sub = def.passive and ("  (+₹%d/min!)"):format(def.passive) or ("  ₹%d"):format(def.value)
		text(row, { Size = UDim2.new(0.55, 0, 1, 0), Position = UDim2.fromOffset(6, 0), Text = ("%s %s x%d%s"):format(def.emoji, def.name, count, sub), TextColor3 = Config.Rarities[def.rarity].color, TextXAlignment = Enum.TextXAlignment.Left })
		local x = 0.56
		if def.use then
			local eat = make("TextButton", { Size = UDim2.new(0.2, 0, 0.8, 0), Position = UDim2.new(x, 0, 0.1, 0), Text = def.use, BackgroundColor3 = Color3.fromRGB(230, 130, 40), Font = Enum.Font.FredokaOne, TextSize = 16, TextColor3 = Color3.new(1, 1, 1) }, row)
			corner(eat, 6)
			eat.Activated:Connect(function()
				R.Eat:FireServer(id)
			end)
		end
		local sell = make("TextButton", { Size = UDim2.new(0.2, 0, 0.8, 0), Position = UDim2.new(0.78, 0, 0.1, 0), Text = "Sell", BackgroundColor3 = Color3.fromRGB(60, 170, 90), Font = Enum.Font.FredokaOne, TextSize = 16, TextColor3 = Color3.new(1, 1, 1) }, row)
		corner(sell, 6)
		sell.Activated:Connect(function()
			R.SellItem:FireServer(id)
		end)
	end
end

function UI.setState(state)
	UI.state = state
	rupeeLabel.Text = "₹ " .. tostring(state.rupees)
	titleLabel.Text = Config.Tiers[state.tier].name
	if invPanel.Visible then
		refreshInventory()
	end
	if tradePanel.Visible then
		refreshTrade()
	end
end

bigButton("🎒\nStash", -330, function()
	invPanel.Visible = not invPanel.Visible
	tradePanel.Visible = false
	if invPanel.Visible then
		refreshInventory()
	end
end)
bigButton("🤝\nTrade", -272, function()
	tradePanel.Visible = not tradePanel.Visible
	invPanel.Visible = false
	if tradePanel.Visible then
		refreshTrade()
	end
end)
UI.chappalButton = bigButton("🩴\nF Chappal", -214, function() end)
UI.puriButton = bigButton("🌶️\nG Puri", -156, function() end)

-- ===== Toasts / banners =====
function UI.notify(msg, color)
	local l = text(toastHolder, { Size = UDim2.new(1, 0, 0, 30), Text = msg, TextColor3 = color or Color3.new(1, 1, 1), BackgroundTransparency = 0.35, BackgroundColor3 = Color3.fromRGB(20, 15, 10) })
	corner(l, 8)
	task.delay(3.5, function()
		TweenService:Create(l, TweenInfo.new(0.5), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		Debris:AddItem(l, 0.6)
	end)
end

function UI.setObjective(msg)
	objFrame.Visible = true
	objLabel.Text = msg
	objFrame.Size = UDim2.fromOffset(400, 34)
	TweenService:Create(objFrame, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(440, 40) }):Play()
end

local KIND_COLORS = {
	legendary = Color3.fromRGB(255, 205, 40),
	epic = Color3.fromRGB(190, 90, 255),
	funny = Color3.fromRGB(255, 120, 60),
	tier = Color3.fromRGB(60, 200, 120),
}

function UI.confetti(amount)
	local colors = { Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 205, 40), Color3.fromRGB(80, 220, 120), Color3.fromRGB(80, 160, 255), Color3.fromRGB(230, 100, 220) }
	for _ = 1, amount or 70 do
		local c = make("Frame", { Size = UDim2.fromOffset(math.random(8, 16), math.random(8, 16)), Position = UDim2.new(math.random(), 0, -0.1, 0), BackgroundColor3 = colors[math.random(#colors)], Rotation = math.random(0, 360), BorderSizePixel = 0 }, gui)
		local t = 1.5 + math.random() * 1.5
		TweenService:Create(c, TweenInfo.new(t, Enum.EasingStyle.Quad), { Position = UDim2.new(c.Position.X.Scale + (math.random() - 0.5) * 0.2, 0, 1.1, 0), Rotation = c.Rotation + math.random(-360, 360) }):Play()
		Debris:AddItem(c, t + 0.1)
	end
end

function UI.announce(msg, kind)
	local color = KIND_COLORS[kind] or Color3.new(1, 1, 1)
	local b = make("Frame", { Size = UDim2.fromOffset(760, 62), Position = UDim2.new(0.5, -380, 0, -80), BackgroundColor3 = Color3.fromRGB(25, 15, 35), BackgroundTransparency = 0.1 }, gui)
	corner(b, 14)
	make("UIStroke", { Color = color, Thickness = 3 }, b)
	text(b, { Size = UDim2.new(1, -20, 1, -10), Position = UDim2.fromOffset(10, 5), Text = msg, TextColor3 = color })
	TweenService:Create(b, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, -380, 0, 78) }):Play()
	task.delay(5, function()
		TweenService:Create(b, TweenInfo.new(0.4), { Position = UDim2.new(0.5, -380, 0, -80) }):Play()
		Debris:AddItem(b, 0.5)
	end)
	if kind == "legendary" then
		UI.confetti(120)
		playSound(Config.Sounds.reveal, 1)
	elseif kind == "epic" then
		playSound(Config.Sounds.epic, 0.6)
	end
end

function UI.payout(amount, label)
	playSound(Config.Sounds.coin, 0.7)
	local l = text(gui, { Size = UDim2.fromOffset(360, 60), Position = UDim2.new(0.5, -180, 0.55, 0), Text = "+₹" .. amount .. "  " .. (label or ""), TextColor3 = Color3.fromRGB(120, 255, 140), TextStrokeTransparency = 0 })
	l.Rotation = math.random(-6, 6)
	TweenService:Create(l, TweenInfo.new(1.4, Enum.EasingStyle.Quad), { Position = UDim2.new(0.5, -180, 0.35, 0), TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(l, 1.5)
	-- rupee shower
	for _ = 1, math.clamp(math.floor(amount / 8) + 4, 4, 22) do
		local coin = text(gui, { Size = UDim2.fromOffset(32, 32), Position = UDim2.new(0.4 + math.random() * 0.2, 0, 0.45, 0), Text = "🪙" })
		TweenService:Create(coin, TweenInfo.new(0.8 + math.random() * 0.6, Enum.EasingStyle.Quad), { Position = UDim2.new(0.3 + math.random() * 0.4, 0, 0.9, 0), TextTransparency = 1 }):Play()
		Debris:AddItem(coin, 1.5)
	end
end

local cam = workspace.CurrentCamera

local function shakeCamera(seconds, strength)
	local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < seconds do
			hum.CameraOffset = Vector3.new((math.random() - 0.5) * strength, (math.random() - 0.5) * strength, 0)
			task.wait()
		end
		hum.CameraOffset = Vector3.zero
	end)
end

function UI.reveal(itemId)
	local def = Config.Items[itemId]
	local rar = Config.Rarities[def.rarity]
	local order = rar.order
	local overlay = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rar.color, BackgroundTransparency = order >= 3 and 0.3 or 0.85, ZIndex = 5 }, gui)
	local emoji = text(overlay, { Size = UDim2.fromOffset(60, 60), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), Text = def.emoji, ZIndex = 6 })
	local name = text(overlay, { Size = UDim2.fromOffset(60, 12), Position = UDim2.fromScale(0.5, 0.62), AnchorPoint = Vector2.new(0.5, 0.5), Text = def.name, TextColor3 = rar.color, ZIndex = 6 })
	local sub = text(overlay, { Size = UDim2.fromOffset(60, 10), Position = UDim2.fromScale(0.5, 0.72), AnchorPoint = Vector2.new(0.5, 0.5), Text = string.upper(def.rarity) .. " - " .. rar.reveal, TextColor3 = Color3.new(1, 1, 1), ZIndex = 6 })
	local grow = TweenInfo.new(0.45 + order * 0.05, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	TweenService:Create(emoji, grow, { Size = UDim2.fromOffset(60 + order * 45, 60 + order * 45) }):Play()
	TweenService:Create(name, grow, { Size = UDim2.fromOffset(180 + order * 90, 30 + order * 12) }):Play()
	TweenService:Create(sub, grow, { Size = UDim2.fromOffset(200 + order * 80, 20 + order * 8) }):Play()
	if order >= 3 then
		TweenService:Create(cam, TweenInfo.new(0.25), { FieldOfView = 55 }):Play()
		task.delay(1.2, function()
			TweenService:Create(cam, TweenInfo.new(0.5), { FieldOfView = 70 }):Play()
		end)
	end
	if order >= 4 then
		shakeCamera(0.8, 0.8)
		playSound(Config.Sounds.epic, 1)
	end
	if order >= 5 then
		UI.confetti(150)
	end
	if order >= 2 then
		playSound(Config.Sounds.reveal, 0.4 + order * 0.1)
	else
		playSound(Config.Sounds.coin, 0.4)
	end
	local hold = 1.2 + order * 0.35
	task.delay(hold, function()
		TweenService:Create(overlay, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
		for _, l in { emoji, name, sub } do
			TweenService:Create(l, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
		Debris:AddItem(overlay, 0.5)
	end)
end

function UI.alarm(msg)
	playSound(Config.Sounds.alarm, 1)
	local flash = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 0, 0), BackgroundTransparency = 0.6, ZIndex = 4 }, gui)
	TweenService:Create(flash, TweenInfo.new(1.2), { BackgroundTransparency = 1 }):Play()
	Debris:AddItem(flash, 1.3)
	UI.announce("🚨 " .. msg, "funny")
end

function UI.stunned(seconds)
	playSound(Config.Sounds.oof, 1)
	local l = text(gui, { Size = UDim2.fromOffset(500, 90), Position = UDim2.fromScale(0.5, 0.3), AnchorPoint = Vector2.new(0.5, 0.5), Text = "🌀 CHAPPAL'D! 🌀", TextColor3 = Color3.fromRGB(255, 240, 80), TextStrokeTransparency = 0 })
	shakeCamera(seconds, 0.5)
	Debris:AddItem(l, seconds)
end

-- Incoming trade offer popup
function UI.tradeOffer(id, fromName, itemId, price)
	local def = Config.Items[itemId]
	local f = make("Frame", { Size = UDim2.fromOffset(420, 130), Position = UDim2.new(0.5, -210, 1, -420), BackgroundColor3 = Color3.fromRGB(30, 25, 20), ZIndex = 8 }, gui)
	corner(f, 14)
	make("UIStroke", { Color = Color3.fromRGB(90, 160, 255), Thickness = 3 }, f)
	text(f, { Size = UDim2.new(1, -16, 0.5, 0), Position = UDim2.fromOffset(8, 6), Text = ("%s offers %s %s for ₹%d"):format(fromName, def.emoji, def.name, price), ZIndex = 9 })
	local function btn(label, x, color, accept)
		local b = make("TextButton", { Size = UDim2.new(0.44, 0, 0.32, 0), Position = UDim2.new(x, 0, 0.58, 0), Text = label, BackgroundColor3 = color, Font = Enum.Font.FredokaOne, TextSize = 20, TextColor3 = Color3.new(1, 1, 1), ZIndex = 9 }, f)
		corner(b, 8)
		b.Activated:Connect(function()
			R.TradeReply:FireServer(id, accept)
			f:Destroy()
		end)
	end
	btn("Accept", 0.04, Color3.fromRGB(60, 170, 90), true)
	btn("Decline", 0.52, Color3.fromRGB(190, 70, 70), false)
	Debris:AddItem(f, 30)
end

-- Title splash
do
	local splash = text(gui, { Size = UDim2.fromOffset(900, 100), Position = UDim2.fromScale(0.5, 0.4), AnchorPoint = Vector2.new(0.5, 0.5), Text = Config.GAME_TITLE, TextColor3 = Color3.fromRGB(255, 205, 40), TextStrokeTransparency = 0 })
	task.delay(3, function()
		TweenService:Create(splash, TweenInfo.new(1), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		Debris:AddItem(splash, 1.1)
	end)
end

return UI
