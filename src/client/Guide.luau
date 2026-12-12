-- The new-player walkthrough, one-time tips and the objective arrow. All short on purpose: a walkthrough step is a
-- title and one or two lines, never a wall of text. Other systems plug in without touching this file:
--   Guide.addStep{ id, order, title, text, target = function() return guiObject end }   (a step of the walkthrough)
--   Guide.tip(id, title, text)   shows once (and only while "Show tips" is on in Settings)
--   Guide.start(true)            replays the walkthrough (Settings > Help)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local R = require(ReplicatedStorage.Shared.Remotes)
local Kit = require(script.Parent.Kit)
local Prefs = require(script.Parent.Prefs)
local UI = require(script.Parent.UI)

local lp = Players.LocalPlayer
local C = Color3.fromRGB
local make = Kit.make
local Guide = {}

local gui = make("ScreenGui", { Name = "TipsUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 12, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, lp:WaitForChild("PlayerGui"))
local scaleObj = make("UIScale", { Scale = 1 }, gui)
local function fit()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scaleObj.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.62, 1)
end
fit()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end

local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local pad = UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled

-- ===== one card used by both tips and walkthrough steps =====
local card = make("Frame", { Name = "Card", Size = UDim2.fromOffset(470, 120), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 100), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, BorderSizePixel = 0 }, gui)
Kit.corner(card, 14)
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(44, 48, 112), C(18, 16, 48)) }, card)
Kit.stroke(card, 4)
Kit.dots(card, 0.95, 12)
local cardScale = make("UIScale", { Scale = 1 }, card)
local cardTitle = Kit.text(card, { Size = UDim2.new(1, -24, 0, 28), Position = UDim2.fromOffset(14, 8), Text = "", TextColor3 = C(255, 214, 60), TextXAlignment = Enum.TextXAlignment.Left, Outline = 3 })
Kit.fit(cardTitle, 24, 12)
local cardText = Kit.text(card, { Size = UDim2.new(1, -28, 0, 44), Position = UDim2.fromOffset(14, 38), Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, TextSize = 19, Outline = 2 })
local okBtn = Kit.button(card, "GOT IT", UDim2.fromOffset(120, 34), "green")
okBtn.AnchorPoint = Vector2.new(1, 1)
okBtn.Position = UDim2.new(1, -10, 1, -8)
local hideBtn = Kit.button(card, "HIDE TIPS", UDim2.fromOffset(110, 30), "dark")
hideBtn.AnchorPoint = Vector2.new(0, 1)
hideBtn.Position = UDim2.new(0, 10, 1, -10)
hideBtn.TextSize = 14
local dots = Kit.text(card, { Size = UDim2.fromOffset(100, 20), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Text = "", TextSize = 16, TextColor3 = C(200, 206, 240), Outline = 2 })

-- highlight ring that hugs a target button
local ring = make("Frame", { Name = "Ring", BackgroundTransparency = 1, Visible = false, ZIndex = 30 }, gui)
Kit.corner(ring, 14)
local ringStroke = make("UIStroke", { Color = C(255, 214, 60), Thickness = 5 }, ring)
local ringTarget
RunService.RenderStepped:Connect(function()
	if ringTarget and ringTarget.Parent and ring.Visible then
		local p, s = ringTarget.AbsolutePosition, ringTarget.AbsoluteSize
		local k = scaleObj.Scale
		local wob = 4 + math.sin(os.clock() * 7) * 3
		ring.Position = UDim2.fromOffset(p.X / k - wob, p.Y / k - wob)
		ring.Size = UDim2.fromOffset(s.X / k + wob * 2, s.Y / k + wob * 2)
	end
end)

local queue, showing = {}, false
local pending -- callbacks of the card currently up

local function hideCard(cb)
	Kit.tween(cardScale, 0.15, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.delay(0.17, function()
		card.Visible = false
		ring.Visible = false
		if cb then
			cb()
		end
	end)
end

-- generic card. opts: title, text, target, onOk, okText, dots, hideable
local function present(opts, done)
	cardTitle.Text = opts.title or ""
	cardText.Text = opts.text or ""
	okBtn.Text = opts.okText or "GOT IT"
	hideBtn.Visible = opts.hideable ~= false
	dots.Text = opts.dots or ""
	ringTarget = opts.target
	ring.Visible = ringTarget ~= nil
	-- sit above the target if it lives in the top half of the screen, otherwise below the objective bar
	card.Position = UDim2.new(0.5, 0, 0, 100)
	if ringTarget and ringTarget.AbsolutePosition.Y < 220 then
		card.Position = UDim2.new(0.5, 0, 0, 230)
	end
	card.Visible = true
	cardScale.Scale = 0.6
	Kit.tween(cardScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	pending = { done = done, ok = opts.onOk }
end

local function dismiss()
	local p = pending
	pending = nil
	if p then
		hideCard(function()
			if p.ok then
				p.ok()
			end
			p.done(false)
		end)
	end
end
okBtn.Activated:Connect(dismiss)
hideBtn.Activated:Connect(function()
	local p = pending
	pending = nil
	Prefs.set("tips", false)
	UI.notify("Tips off. Turn them on again in Menu > Settings.")
	if p then
		hideCard(function()
			p.done(true)
		end)
	end
end)

-- ===== one-time tips =====
local function pump()
	if showing or #queue == 0 then
		return
	end
	local t = table.remove(queue, 1)
	if Prefs.tips[t.id] or not Prefs.get("tips") then
		return pump()
	end
	showing = true
	Prefs.markTip(t.id)
	present({ title = t.title, text = t.text }, function()
		showing = false
		task.delay(0.4, pump)
	end)
	task.delay(14, function() -- tips never sit there forever
		if pending and showing and cardText.Text == t.text then
			dismiss()
		end
	end)
end

function Guide.tip(id, title, text)
	if Prefs.tips[id] or not Prefs.get("tips") then
		return
	end
	for _, q in queue do
		if q.id == id then
			return
		end
	end
	table.insert(queue, { id = id, title = title, text = text })
	pump()
end

-- ===== walkthrough =====
local steps = {}
function Guide.addStep(def)
	def.order = def.order or (#steps + 1) * 10
	table.insert(steps, def)
	table.sort(steps, function(a, b)
		return a.order < b.order
	end)
end

local running = false
function Guide.start(force)
	if running or (not force and Prefs.tips.guide) then
		return
	end
	running = true
	task.spawn(function()
		local list = {}
		for _, s in steps do
			table.insert(list, s)
		end
		for i, s in list do
			local target = s.target and s.target()
			local advanced, skipped = false, false
			present({
				title = s.title, text = s.text, target = target, okText = i == #list and "LET'S GO" or "NEXT", hideable = false,
				dots = string.rep("o ", i - 1) .. "O" .. string.rep(" o", #list - i),
			}, function(hid)
				advanced = true
				skipped = hid
			end)
			while not advanced do
				task.wait(0.1)
			end
			task.wait(0.2)
		end
		Prefs.markTip("guide")
		running = false
	end)
end

Guide.addStep({
	id = "move", order = 10, title = "WELCOME TO MUMBAI",
	text = touch and "Move with the left stick. Open garbage bags, sell them to Pappu, get rich." or pad and "Move with the left stick. Open garbage bags, sell them to Pappu, get rich." or "WASD to move, Shift to sprint. Open garbage bags, sell them to Pappu, get rich.",
})
local function dockButton(n)
	local ok, Settings = pcall(require, script.Parent.Settings)
	if not ok or not Settings.dock then
		return nil
	end
	local i = 0
	for _, c in Settings.dock:GetChildren() do
		if c:IsA("TextButton") then
			i += 1
			if i == n then
				return c
			end
		end
	end
end
Guide.addStep({
	id = "bag", order = 20, title = "YOUR BAG",
	text = "Everything you find is in here. Lock the good stuff so it never gets sold by accident.",
	target = function()
		return dockButton(1)
	end,
})
Guide.addStep({
	id = "menu", order = 30, title = "MENU AND SETTINGS",
	text = "Sound, graphics, your Collection and Help live here. You can switch tips off any time.",
	target = function()
		return dockButton(2)
	end,
})

-- first walkthrough: once the saved data arrives and no cinematic is running
Prefs.onMeta(function(first)
	if not first then
		return
	end
	task.spawn(function()
		task.wait(6)
		while lp:GetAttribute("Cinematic") do
			task.wait(1)
		end
		Guide.start(false)
	end)
end)

-- ===== objective arrow: a small compass pill under the objective banner =====
local arrow = make("Frame", { Name = "Arrow", Size = UDim2.fromOffset(120, 34), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 92), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Visible = false }, gui)
Kit.corner(arrow, UDim.new(0.5, 0))
Kit.fill(arrow, "orange", true)
Kit.stroke(arrow, 3)
local needle = Kit.text(arrow, { Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(6, 1), Text = "^", TextSize = 28, Outline = 2.5, ZIndex = 3 })
local distLabel = Kit.text(arrow, { Size = UDim2.new(1, -44, 1, -4), Position = UDim2.fromOffset(40, 0), Text = "", TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, Outline = 2, ZIndex = 3 })
local targetPos
R.Pointer.OnClientEvent:Connect(function(pos)
	targetPos = typeof(pos) == "Vector3" and pos or nil
end)
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.08 then
		return
	end
	acc = 0
	local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	local cam = workspace.CurrentCamera
	if not targetPos or not hrp or lp:GetAttribute("Cinematic") then
		arrow.Visible = false
		return
	end
	local off = targetPos - hrp.Position
	local flat = Vector3.new(off.X, 0, off.Z)
	local d = flat.Magnitude
	if d < 14 then
		arrow.Visible = false
		return
	end
	arrow.Visible = true
	arrow.Position = UDim2.new(0.5, 0, 0, UI.objectiveShown == false and 48 or 92) -- sit higher while the mission banner is tucked away
	local look = cam.CFrame.LookVector
	look = Vector3.new(look.X, 0, look.Z).Unit
	local right = Vector3.new(look.Z, 0, -look.X)
	local u = flat.Unit
	needle.Rotation = math.deg(math.atan2(u:Dot(right), u:Dot(look)))
	distLabel.Text = math.floor(d) .. " m"
end)

-- ===== built-in tips =====
UI.invPanel:GetPropertyChangedSignal("Visible"):Connect(function()
	if UI.invPanel.Visible then
		Guide.tip("bag", "BAG TIP", "Lock an item to keep it. SELL COMMONS dumps the junk in one tap at Pappu.")
	end
end)
local sawItem = false
UI.onState = function(state)
	if not sawItem and next(state.items or {}) then
		sawItem = true
		task.delay(1.5, function()
			Guide.tip("firstitem", "NICE FIND", "Sell stuff to Pappu at the end of Bazaar Lane. Rare things are worth keeping.")
		end)
	end
end

R.Demo.OnClientEvent:Connect(function(what)
	if what == "guide" then
		Guide.start(true)
	end
end)

return Guide
