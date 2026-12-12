-- Flip phone: HUD button (and H key) opens a cheap-phone "Jugaad Dial" delivery menu.
-- Orders go to the server (PhoneOrder); the vendor arrives about a minute later.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local R = require(ReplicatedStorage.Shared.Remotes)

local lp = Players.LocalPlayer
local C = Color3.fromRGB
local SCREEN, INK = C(150, 190, 120), C(28, 44, 24)

local gui = Instance.new("ScreenGui")
gui.Name = "PhoneUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
gui.Parent = lp:WaitForChild("PlayerGui")

local function make(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end
local function corner(p, r)
	make("UICorner", { CornerRadius = UDim.new(0, r) }, p)
end

local scale = make("UIScale", { Scale = 1 }, gui)
local function fit()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scale.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.62, 1)
end
fit()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end

-- HUD button
local UI = require(script.Parent.UI)
local hud = UI.addAction("Phone (H)", function() end)

-- Phone body
local body = make("Frame", { Size = UDim2.fromOffset(300, 470), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = C(55, 58, 70), Visible = false }, gui)
corner(body, 26)
make("UIStroke", { Color = C(20, 20, 26), Thickness = 4 }, body)
local screen = make("Frame", { Size = UDim2.new(1, -36, 0, 340), Position = UDim2.fromOffset(18, 18), BackgroundColor3 = SCREEN }, body)
corner(screen, 8)
make("UIStroke", { Color = C(20, 30, 20), Thickness = 3 }, screen)
make("TextLabel", { Size = UDim2.new(1, -10, 0, 22), Position = UDim2.fromOffset(6, 2), BackgroundTransparency = 1, Text = "▂▄▆ 2G   JUGAAD DIAL", Font = Enum.Font.Code, TextSize = 14, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left }, screen)
local cash = make("TextLabel", { Size = UDim2.new(1, -10, 0, 18), Position = UDim2.fromOffset(6, 22), BackgroundTransparency = 1, Text = "", Font = Enum.Font.Code, TextSize = 14, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left }, screen)
local status = make("TextLabel", { Size = UDim2.new(1, -12, 0, 36), Position = UDim2.fromOffset(6, 42), BackgroundColor3 = INK, BackgroundTransparency = 0.8, Text = "", Font = Enum.Font.Code, TextSize = 13, TextColor3 = INK, TextWrapped = true }, screen)
local mode = "order" -- "order" (deliveries) or "ride" (Jugaad Auto fare teleport)
local tabs = {}
for i, t in { { "order", "Delivery" }, { "ride", "Auto ride" } } do
	local b = make("TextButton", { Size = UDim2.new(0.5, -9, 0, 22), Position = UDim2.new((i - 1) * 0.5, i == 1 and 6 or 3, 0, 80), BackgroundColor3 = INK, BackgroundTransparency = 0.8, Text = t[2], Font = Enum.Font.Code, TextSize = 13, TextColor3 = INK, BorderSizePixel = 0 }, screen)
	corner(b, 4)
	tabs[t[1]] = b
end
local list = make("ScrollingFrame", { Size = UDim2.new(1, -12, 1, -112), Position = UDim2.fromOffset(6, 106), BackgroundTransparency = 1, ScrollBarThickness = 4, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, screen)
make("UIListLayout", { Padding = UDim.new(0, 3) }, list)
local endCall = make("TextButton", { Size = UDim2.fromOffset(120, 44), Position = UDim2.new(0.5, -60, 1, -64), BackgroundColor3 = C(190, 50, 50), Text = "End call", Font = Enum.Font.FredokaOne, TextSize = 18, TextColor3 = Color3.new(1, 1, 1) }, body)
corner(endCall, 22)
make("TextLabel", { Size = UDim2.fromOffset(150, 20), Position = UDim2.new(0.5, -75, 1, -16), BackgroundTransparency = 1, Text = "1 2 3  4 5 6  7 8 9", Font = Enum.Font.Code, TextSize = 12, TextColor3 = C(190, 190, 200) }, body)

local data
local shownAt = os.clock()
local function render()
	if not data then
		return
	end
	cash.Text = "Cash: Rs " .. data.rupees
	for _, c in list:GetChildren() do
		if c:IsA("TextButton") then
			c:Destroy()
		end
	end
	for k, b in tabs do
		b.BackgroundTransparency = k == mode and 0.45 or 0.85
	end
	if mode == "ride" then
		for _, d in data.dests or {} do
			local can = data.rupees >= d.fee
			local b = make("TextButton", { Size = UDim2.new(1, -6, 0, 34), BackgroundColor3 = can and C(120, 160, 95) or C(130, 150, 120), AutoButtonColor = can, Text = "", BorderSizePixel = 0 }, list)
			corner(b, 4)
			make("TextLabel", { Size = UDim2.new(0.72, 0, 1, 0), Position = UDim2.fromOffset(4, 0), BackgroundTransparency = 1, Text = d.name, Font = Enum.Font.Code, TextSize = 13, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, b)
			make("TextLabel", { Size = UDim2.new(0.28, -4, 1, 0), Position = UDim2.new(0.72, 0, 0, 0), BackgroundTransparency = 1, Text = "Rs " .. d.fee, Font = Enum.Font.Code, TextSize = 13, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Right }, b)
			b.Activated:Connect(function()
				if can then
					R.PhoneOrder:FireServer("ride", d.id)
					body.Visible = false
				end
			end)
		end
		return
	end
	local busy = data.pending ~= nil
	for _, s in data.services do
		local ready = s.cd <= 0 and not busy
		local sub = s.cd > 0 and ("cooldown " .. s.cd .. "s") or s.desc
		local b = make("TextButton", { Size = UDim2.new(1, -6, 0, 48), BackgroundColor3 = ready and C(120, 160, 95) or C(130, 150, 120), AutoButtonColor = ready, Text = "", BorderSizePixel = 0 }, list)
		corner(b, 4)
		make("TextLabel", { Size = UDim2.new(0.68, 0, 0, 22), Position = UDim2.fromOffset(4, 2), BackgroundTransparency = 1, Text = s.emoji .. " " .. s.name, Font = Enum.Font.Code, TextSize = 13, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, b)
		make("TextLabel", { Size = UDim2.new(0.3, -4, 0, 22), Position = UDim2.new(0.7, 0, 0, 2), BackgroundTransparency = 1, Text = "Rs " .. s.fee, Font = Enum.Font.Code, TextSize = 13, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Right }, b)
		make("TextLabel", { Size = UDim2.new(1, -8, 0, 22), Position = UDim2.fromOffset(4, 24), BackgroundTransparency = 1, Text = sub, Font = Enum.Font.Code, TextSize = 11, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, b)
		b.Activated:Connect(function()
			if ready then
				R.PhoneOrder:FireServer("order", s.id)
			end
		end)
	end
end

local function tickStatus()
	if not data or not body.Visible then
		return
	end
	local p = data.pending
	if mode == "ride" then
		status.Text = "Auto wala on speed dial. Pick where to go. Fare is paid now (a few rupees)."
	elseif not p then
		status.Text = "Pick a service. Fee is paid now, price extra on arrival."
	elseif p.here then
		status.Text = p.name .. " has ARRIVED. Go find them!"
	else
		local left = math.max(0, p.eta - math.floor(os.clock() - shownAt))
		status.Text = ("%s arriving in %ds..."):format(p.name, left)
	end
end
RunService.Heartbeat:Connect(tickStatus)

local function setOpen(open)
	body.Visible = open
	if open then
		R.PhoneOrder:FireServer("menu")
	end
end
for k, b in tabs do
	b.Activated:Connect(function()
		mode = k
		render()
	end)
end
-- The HUD button and H now open the smartphone hub (LiveUI); the flip phone is its "Jugaad Dial" app.
local function hub()
	if body.Visible then
		body.Visible = false
		return
	end
	local ok, LiveUI = pcall(function()
		return require(script.Parent.LiveUI)
	end)
	if ok and LiveUI.togglePhone then
		LiveUI.togglePhone()
	else
		setOpen(true)
	end
end
UI.onPress(hud, hub)
endCall.Activated:Connect(function()
	body.Visible = false
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and (input.KeyCode == Enum.KeyCode.H or input.KeyCode == Enum.KeyCode.DPadLeft) then
		hub()
	end
end)

R.OpenPanel.OnClientEvent:Connect(function(kind, d)
	if kind == "phone" then
		data = d
		shownAt = os.clock()
		render()
	else
		body.Visible = false -- another panel opened (spin shop, clothes...)
	end
end)

return { openDial = function()
	setOpen(true)
end }
