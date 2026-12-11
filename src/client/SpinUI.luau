-- Dealer window: featured prizes, rarity-sorted odds with art tiles, styled pay buttons.
-- The spin itself plays in the world (see SpinFx); this window hides while it runs.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local SpinFx = require(script.Parent.SpinFx)
local UI = require(script.Parent.UI)

local lp = Players.LocalPlayer
local C = Color3.fromRGB
local SpinUI = {}

local function make(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end
local function plain(s)
	return (tostring(s):gsub("^[^%w₹]+", ""))
end

local gui = make("ScreenGui", { Name = "SpinWindow", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6 }, lp:WaitForChild("PlayerGui"))
local scaleObj = make("UIScale", { Scale = 1 }, gui)
local function fit()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scaleObj.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.62, 1)
end
fit()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end

local win = make("Frame", { Size = UDim2.fromOffset(470, 600), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = C(24, 20, 34), Visible = false }, gui)
make("UICorner", { CornerRadius = UDim.new(0, 18) }, win)
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(40, 32, 62), C(18, 15, 26)) }, win)
local winStroke = make("UIStroke", { Color = C(255, 200, 70), Thickness = 3 }, win)
make("UIGradient", { Rotation = 45, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(255, 230, 130)), ColorSequenceKeypoint.new(0.5, C(200, 120, 30)), ColorSequenceKeypoint.new(1, C(255, 230, 130)) }) }, winStroke)
local winScale = make("UIScale", { Scale = 1 }, win)

local header = make("Frame", { Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = C(255, 255, 255), BorderSizePixel = 0 }, win)
make("UICorner", { CornerRadius = UDim.new(0, 18) }, header)
make("UIGradient", { Rotation = 0, Color = ColorSequence.new(C(130, 60, 200), C(220, 110, 40)) }, header)
local title = make("TextLabel", { Size = UDim2.new(1, -90, 1, 0), Position = UDim2.fromOffset(18, 0), BackgroundTransparency = 1, Text = "", TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.FredokaOne, TextSize = 30 }, header)
make("UIStroke", { Color = C(40, 10, 60), Thickness = 2, Transparency = 0.3 }, title)
local close = make("TextButton", { Size = UDim2.fromOffset(38, 38), Position = UDim2.new(1, -50, 0, 13), BackgroundColor3 = C(30, 18, 40), BackgroundTransparency = 0.2, Text = "✕", TextColor3 = Color3.new(1, 1, 1), TextSize = 18, Font = Enum.Font.GothamBold }, header)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, close)

local chip = make("TextLabel", { Size = UDim2.new(1, -28, 0, 30), Position = UDim2.fromOffset(14, 74), BackgroundColor3 = C(14, 12, 20), Text = "", TextColor3 = C(255, 225, 140), TextSize = 15, Font = Enum.Font.GothamBold }, win)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, chip)

make("TextLabel", { Size = UDim2.new(1, -28, 0, 18), Position = UDim2.fromOffset(14, 112), BackgroundTransparency = 1, Text = "TOP PRIZES", TextColor3 = C(190, 170, 240), TextSize = 13, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left }, win)
local featured = make("Frame", { Size = UDim2.new(1, -28, 0, 84), Position = UDim2.fromOffset(14, 132), BackgroundTransparency = 1 }, win)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center }, featured)

make("TextLabel", { Size = UDim2.new(1, -28, 0, 18), Position = UDim2.fromOffset(14, 226), BackgroundTransparency = 1, Text = "ALL PRIZES AND ODDS", TextColor3 = C(190, 170, 240), TextSize = 13, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left }, win)
local oddsList = make("ScrollingFrame", { Size = UDim2.new(1, -28, 0, 150), Position = UDim2.fromOffset(14, 246), BackgroundTransparency = 1, ScrollBarThickness = 5, ScrollBarImageColor3 = C(200, 160, 255), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0 }, win)
make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, oddsList)

local note = make("TextLabel", { Size = UDim2.new(1, -28, 0, 44), Position = UDim2.fromOffset(14, 404), BackgroundTransparency = 1, Text = "", TextColor3 = C(170, 165, 190), TextSize = 12, Font = Enum.Font.Gotham, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, win)
local actions = make("Frame", { Size = UDim2.new(1, -28, 0, 140), Position = UDim2.new(0, 14, 1, -150), BackgroundTransparency = 1 }, win)
make("UIListLayout", { Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Bottom }, actions)

local current, busy, token = nil, false, 0

local function styledButton(parent, text, h, c1, c2, onClick)
	local b = make("TextButton", { Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = Color3.new(1, 1, 1), Text = text, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.FredokaOne, TextSize = h > 44 and 28 or 15, AutoButtonColor = false }, parent)
	make("UICorner", { CornerRadius = UDim.new(0, h > 44 and 14 or 9) }, b)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(c1, c2) }, b)
	make("UIStroke", { Color = c2:Lerp(Color3.new(0, 0, 0), 0.4), Thickness = 2 }, b)
	make("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Transparency = 0.5 }, b)
	local s = make("UIScale", { Scale = 1 }, b)
	b.MouseEnter:Connect(function()
		TweenService:Create(s, TweenInfo.new(0.12), { Scale = 1.03 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(s, TweenInfo.new(0.12), { Scale = 1 }):Play()
	end)
	b.Activated:Connect(onClick)
	return b
end

local function fire(method)
	if not current or busy then
		return
	end
	busy = true
	token += 1
	local my = token
	R.Spin:FireServer(current.id, method)
	task.delay(2.5, function() -- no result came back (could not afford it, etc.)
		if token == my and busy and win.Visible then
			busy = false
		end
	end)
end

local function show(data)
	current = data
	title.Text = plain(data.title)
	local unit = data.currency == "tickets" and (data.cost > 1 and "Bazaar Tickets" or "Bazaar Ticket") or "rupees"
	chip.Text = ("Cost  %s %s     You have  %d%s"):format(data.cost, unit, data.have, data.stock and ("     Stock  " .. data.stock) or "")

	for _, c in featured:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	for _, c in oddsList:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local odds = table.clone(data.odds)
	table.sort(odds, function(a, b)
		if (a.tier or 1) ~= (b.tier or 1) then
			return (a.tier or 1) > (b.tier or 1)
		end
		return a.pct < b.pct
	end)
	for i = 1, math.min(5, #odds) do
		local o = odds[i]
		if o.emoji or o.tier then
			local holder = make("Frame", { Size = UDim2.fromOffset(78, 78), BackgroundTransparency = 1 }, featured)
			local tile = SpinFx.iconTile(holder, o.icon, o.emoji, o.tier or 1)
			TweenService:Create(tile, TweenInfo.new(1.2 + i * 0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromOffset(0, -5) }):Play()
		end
	end
	for i, o in odds do
		local tier = o.tier or 1
		local row = make("Frame", { Size = UDim2.new(1, -8, 0, 40), BackgroundColor3 = SpinFx.tierDark[tier], LayoutOrder = i, BorderSizePixel = 0 }, oddsList)
		make("UICorner", { CornerRadius = UDim.new(0, 8) }, row)
		make("UIGradient", { Rotation = 0, Color = ColorSequence.new(SpinFx.tierDark[tier]:Lerp(Color3.new(1, 1, 1), 0.1), C(26, 22, 34)) }, row)
		make("Frame", { Size = UDim2.new(0, 4, 1, -10), Position = UDim2.fromOffset(4, 5), BackgroundColor3 = SpinFx.tierColor[tier], BorderSizePixel = 0 }, row)
		if o.emoji then
			local tile = SpinFx.iconTile(row, o.icon, o.emoji, tier, UDim2.fromOffset(32, 32))
			tile.Position = UDim2.fromOffset(14, 4)
		end
		make("TextLabel", { Size = UDim2.new(1, -150, 1, 0), Position = UDim2.fromOffset(o.emoji and 54 or 16, 0), BackgroundTransparency = 1, Text = plain(o.label):gsub("^%s+", ""), TextColor3 = tier >= 3 and SpinFx.tierColor[tier] or C(235, 235, 240), TextSize = 14, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, row)
		make("TextLabel", { Size = UDim2.fromOffset(60, 40), Position = UDim2.new(1, -66, 0, 0), BackgroundTransparency = 1, Text = o.pct .. "%", TextColor3 = C(255, 225, 140), TextSize = 15, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right }, row)
	end

	note.Text = data.note or ""
	for _, c in actions:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	if data.methods then
		for i, m in data.methods do
			local first = i == 1
			local b = styledButton(actions, m.label, first and 50 or 34, first and C(90, 210, 120) or C(90, 140, 220), first and C(30, 140, 70) or C(40, 80, 160), function()
				fire(m.id)
			end)
			b.TextSize = first and 22 or 14
		end
	else
		styledButton(actions, "SPIN", 58, C(90, 210, 120), C(30, 140, 70), function()
			fire(nil)
		end)
	end
	if not win.Visible then
		win.Visible = true
		winScale.Scale = 0.85
		TweenService:Create(winScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end
SpinUI.show = show

close.Activated:Connect(function()
	win.Visible = false
end)

function SpinUI.register(register)
	register(win)
end

R.SpinResult.OnClientEvent:Connect(function(kind, labelText, emoji, symbols, data, strip, stripAt, meta)
	task.spawn(function()
		busy = true
		meta = meta or {}
		local cards = {}
		if strip then
			for _, c in strip do
				table.insert(cards, { emoji = c.emoji, icon = c.icon, tier = c.tier or 1 })
			end
		else
			for _, s in symbols or {} do
				table.insert(cards, { emoji = s, tier = 1 })
			end
		end
		local wasOpen = win.Visible
		win.Visible = false
		local info = {
			tier = meta.tier or 1, focus = meta.focus, name = meta.name, kind = kind,
			icon = meta.icon, emoji = emoji, cards = cards, demo = meta.demo, model = meta.model, id = meta.id,
			winner = { emoji = emoji, icon = meta.icon, tier = meta.tier or 1 },
		}
		if meta.focus then
			SpinFx.play(info, labelText)
		else
			UI.notify("🎰 You got: " .. labelText, C(255, 230, 120))
		end
		UI.playSound(Config.Sounds.reveal, 0.5)
		busy = false
		if data and wasOpen then
			show(data)
		end
	end)
end)

return SpinUI
