-- Core of the Live UI: server snapshot, shared window/tile helpers, and the smartphone hub (apps for pets,
-- spins, season, shop, gang, trade, boards, codes, notes). Panels live in LivePets / LiveShop / LiveSeason /
-- LiveSocial / LiveTrade and register themselves as phone apps.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local PetDefs = require(ReplicatedStorage.Shared.PetDefs)
local Assets = require(ReplicatedStorage.Shared.Assets)
local Net = require(ReplicatedStorage.Shared.Net)
local Kit = require(script.Parent.Kit)
local UI = require(script.Parent.UI)

local lp = Players.LocalPlayer
local C = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local make = Kit.make

local LiveUI = {}
LiveUI.snap = nil
LiveUI.items = {}
LiveUI.apps = {} -- ordered { id, name, color, badge = fn(snap) -> bool|number, open = fn }
local topics = {}
local snapListeners = {}

local gui = make("ScreenGui", { Name = "LiveUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 7, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, lp:WaitForChild("PlayerGui"))
LiveUI.gui = gui
local scaleObj = make("UIScale", { Scale = 1 }, gui)
local function fit()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scaleObj.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.5, 1.1)
end
fit()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end

function LiveUI.req(topic, ...)
	Net.Req:FireServer(topic, ...)
end
function LiveUI.on(topic, fn)
	topics[topic] = topics[topic] or {}
	table.insert(topics[topic], fn)
end
function LiveUI.onSnap(fn)
	table.insert(snapListeners, fn)
	if LiveUI.snap then
		task.spawn(fn, LiveUI.snap)
	end
end
Net.Push.OnClientEvent:Connect(function(topic, payload)
	if topic == "snap" then
		LiveUI.snap = payload
		for _, fn in snapListeners do
			task.spawn(fn, payload)
		end
	end
	for _, fn in topics[topic] or {} do
		task.spawn(fn, payload)
	end
end)
local R = require(ReplicatedStorage.Shared.Remotes)
R.StateUpdate.OnClientEvent:Connect(function(s)
	LiveUI.items = s.items or {}
	LiveUI.rupees = s.rupees
	LiveUI.state = s
end)

-- ===== helpers
function LiveUI.commas(n)
	return UI.commas(n or 0)
end
function LiveUI.fmtTime(secs)
	secs = math.max(0, math.floor(secs))
	if secs >= 3600 then
		return string.format("%dh %02dm", secs // 3600, (secs % 3600) // 60)
	end
	return string.format("%d:%02d", secs // 60, secs % 60)
end
function LiveUI.rarity(def)
	return PetDefs.rarity(def.rarity)
end

-- window in the shared gui. Only one big window open at a time (UI.register).
function LiveUI.window(opts)
	local frame, content, title = Kit.window(gui, opts)
	UI.register(frame)
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		Kit.blur(frame.Visible)
	end)
	return frame, content, title
end

function LiveUI.label(parent, text, size, pos, props)
	props = props or {}
	props.Size, props.Position, props.Text = size, pos, text
	props.TextWrapped = props.TextWrapped ~= false
	return Kit.text(parent, props)
end

-- 3D preview of a pet (spins when spin = true). Returns the ViewportFrame.
function LiveUI.viewport(parent, def, size, spin)
	local PetRig = require(script.Parent.PetRig)
	local vp = make("ViewportFrame", { Size = size, BackgroundTransparency = 1, LightColor = C(255, 245, 230), Ambient = C(150, 150, 170), LightDirection = Vector3.new(-1, -1.2, 0.6) }, parent)
	local m = PetRig.build(def)
	m.Parent = vp
	local cf, ext = m:GetBoundingBox()
	local radius = math.max(ext.X, ext.Y, ext.Z)
	local cam = make("Camera", {}, vp)
	vp.CurrentCamera = cam
	local center = cf.Position
	local dist = radius * 1.65 + 1
	if spin then
		local t0 = math.random() * 6
		local conn
		conn = RunService.RenderStepped:Connect(function()
			if not vp.Parent then
				conn:Disconnect()
				return
			end
			if vp.Visible and vp:IsDescendantOf(gui) then
				local a = os.clock() * 0.9 + t0
				cam.CFrame = CFrame.lookAt(center + Vector3.new(math.sin(a) * dist * 0.9, radius * 0.45, math.cos(a) * dist * 0.9) , center)
			end
		end)
	else
		cam.CFrame = CFrame.lookAt(center + Vector3.new(-dist * 0.55, radius * 0.5, -dist * 0.85), center)
	end
	return vp, m
end

-- rarity tile: plate in the rarity colour with a 3D (or art) portrait. Returns the tile (a TextButton).
function LiveUI.petTile(parent, id, size, opts)
	opts = opts or {}
	local def = PetDefs.ById[id]
	local rar = PetDefs.rarity(def.rarity)
	local btn = make("TextButton", { Size = size, BackgroundColor3 = WHITE, Text = "", AutoButtonColor = false }, parent)
	Kit.corner(btn, 12)
	local dark = rar.color:Lerp(Color3.new(0, 0, 0), 0.62)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(rar.color:Lerp(dark, 0.35), dark) }, btn)
	local st = Kit.stroke(btn, opts.selected and 5 or 3)
	if opts.selected then
		st.Color = C(255, 240, 120)
	end
	make("ImageLabel", { Size = UDim2.fromScale(1.2, 1.2), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), BackgroundTransparency = 1, Image = Assets.get("glow_soft"), ImageColor3 = rar.color, ImageTransparency = 0.45, ZIndex = 1 }, btn)
	local art = Assets.icon("pet:" .. id)
	if art then
		make("ImageLabel", { Size = UDim2.fromScale(0.86, 0.7), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.04), BackgroundTransparency = 1, Image = art, ScaleType = Enum.ScaleType.Fit, ZIndex = 2 }, btn)
	elseif opts.flat then
		Kit.text(btn, { Size = UDim2.fromScale(0.9, 0.55), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.06), Text = def.emoji, TextScaled = true, ZIndex = 2 })
	else
		local vp = LiveUI.viewport(btn, def, UDim2.fromScale(1, 0.72), false)
		vp.Position = UDim2.fromScale(0, 0.02)
		vp.ZIndex = 2
	end
	if not opts.noName then
		Kit.fit(Kit.text(btn, { Size = UDim2.new(1, -6, 0.22, 0), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3), Text = def.name, ZIndex = 4, Outline = 2 }), 15, 8)
	end
	if opts.equipped then
		local dot = make("Frame", { Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, -20, 0, 4), BackgroundColor3 = C(80, 255, 120), ZIndex = 5 }, btn)
		Kit.corner(dot, UDim.new(0.5, 0))
		Kit.stroke(dot, 2)
	end
	if opts.fav then
		Kit.text(btn, { Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(4, 3), Text = "*", TextColor3 = C(255, 220, 60), TextScaled = true, ZIndex = 5 })
	end
	if opts.count then
		Kit.text(btn, { Size = UDim2.fromOffset(34, 20), Position = UDim2.new(1, -36, 1, -42), Text = "x" .. opts.count, TextScaled = true, ZIndex = 5 })
	end
	return btn, def, rar
end

function LiveUI.rarityWord(parent, def, size, pos, textSize)
	local rar = PetDefs.rarity(def.rarity)
	return Kit.text(parent, { Size = size, Position = pos, Text = string.upper(rar.word), TextColor3 = rar.color, TextSize = textSize or 20, Outline = 2.5, TextXAlignment = Enum.TextXAlignment.Left })
end

-- flash the whole screen in a colour (reveals)
function LiveUI.flash(color, alpha, secs)
	local f = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BackgroundTransparency = alpha or 0.4, BorderSizePixel = 0, ZIndex = 30 }, gui)
	Kit.tween(f, secs or 0.5, { BackgroundTransparency = 1 })
	task.delay((secs or 0.5) + 0.1, function()
		f:Destroy()
	end)
end

-- ===== small toast-style popups (offline, gift, starter): returns frame, content
function LiveUI.popup(title, color, size)
	local frame, content, t = LiveUI.window({ size = size or Vector2.new(520, 380), title = title, color = color or "orange", noClose = false })
	return frame, content, t
end

-- ===== phone hub
function LiveUI.addApp(app)
	table.insert(LiveUI.apps, app)
end

local phone, phoneContent
local appButtons = {}
local APP_ICON = {
	pets = "ui:paw", wheel = "ui:wheel", season = "pass:season_pass", daily = "ui:daily", shop = "ui:shop", inbox = "ui:gift", codes = "ui:quest",
	gang = "ui:fist", boards = "ui:trophy", dial = "ui:phone", emotes = "cosmetic:emote_rot", players = "ui:crown", notes = "ui:stash",
}
local function buildPhone()
	phone, phoneContent = LiveUI.window({ size = Vector2.new(560, 520), title = "PHONE", color = "teal" })
	local grid = Kit.scroller(phoneContent, UDim2.new(1, 0, 1, 0), UDim2.new(), Vector2.new(120, 112), 12)
	grid.Name = "Apps"
	LiveUI.phoneGrid = grid
end

local function refreshPhone()
	if not phone then
		return
	end
	local grid = LiveUI.phoneGrid
	for i, app in LiveUI.apps do
		local b = appButtons[app.id]
		if not b then
			local cell = make("Frame", { Name = app.id, LayoutOrder = i, BackgroundTransparency = 1 }, grid)
			b = Kit.button(cell, app.name, UDim2.new(1, -4, 1, -4), app.color or "blue", function()
				phone.Visible = false
				app.open()
			end)
			b.TextSize = 20
			local art = Assets.icon(app.icon or APP_ICON[app.id])
			if art then
				b.Text = ""
				make("ImageLabel", { Size = UDim2.fromScale(1.1, 1.1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), BackgroundTransparency = 1, Image = Assets.get("glow_soft"), ImageColor3 = C(255, 240, 170), ImageTransparency = 0.6, ZIndex = 2 }, b)
				make("ImageLabel", { Size = UDim2.fromScale(0.62, 0.62), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.04), BackgroundTransparency = 1, Image = art, ScaleType = Enum.ScaleType.Fit, ZIndex = 3 }, b)
				Kit.fit(Kit.text(b, { Size = UDim2.new(1, -8, 0, 24), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Text = app.name, ZIndex = 4, Outline = 2 }), 18, 9)
			end
			local dot = make("Frame", { Name = "Dot", Size = UDim2.fromOffset(26, 26), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 2), BackgroundColor3 = C(255, 60, 70), Visible = false, ZIndex = 10 }, b)
			Kit.corner(dot, UDim.new(0.5, 0))
			Kit.stroke(dot, 2.5)
			Kit.text(dot, { Name = "N", Size = UDim2.fromScale(1, 1), Text = "!", TextScaled = true, ZIndex = 11, Outline = 2 })
			appButtons[app.id] = b
		end
		local badge = app.badge and LiveUI.snap and app.badge(LiveUI.snap)
		local dot = b:FindFirstChild("Dot")
		if dot then
			dot.Visible = badge and badge ~= 0 or false
			if type(badge) == "number" then
				dot.N.Text = tostring(badge)
			end
		end
	end
end

function LiveUI.togglePhone()
	if not phone then
		buildPhone()
	end
	phone.Visible = not phone.Visible
	if phone.Visible then
		refreshPhone()
	end
end
function LiveUI.badgeCount()
	local n = 0
	if LiveUI.snap then
		for _, app in LiveUI.apps do
			local b = app.badge and app.badge(LiveUI.snap)
			if b and b ~= 0 then
				n += 1
			end
		end
	end
	return n
end
LiveUI.onSnap(function()
	refreshPhone()
end)

-- ===== demo helper: hide HUD while a demo clip runs
function LiveUI.hideHud(on)
	local pg = lp:FindFirstChild("PlayerGui")
	if not pg then
		return
	end
	for _, g in pg:GetChildren() do
		if g:IsA("ScreenGui") and g.Name ~= "LiveUI" and g.Name ~= "Loading" and g.Name ~= "SpinWindow" and g.Name ~= "SpinShow" then
			if on then
				if g:GetAttribute("WasEnabled") == nil then
					g:SetAttribute("WasEnabled", g.Enabled)
				end
				g.Enabled = false
			else
				if g:GetAttribute("WasEnabled") ~= nil then
					g.Enabled = g:GetAttribute("WasEnabled")
					g:SetAttribute("WasEnabled", nil)
				end
			end
		end
	end
end

LiveUI.make = make
LiveUI.Kit = Kit
return LiveUI
