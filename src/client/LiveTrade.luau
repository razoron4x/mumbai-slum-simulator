-- Trade screen: both sides lay out pets / items / rupees, preview anything, press Ready, and a 10 second countdown
-- runs before the swap. Any change cancels the countdown. A fairness meter warns when you give far more than you get.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.Config)
local PetDefs = require(ReplicatedStorage.Shared.PetDefs)
local Assets = require(ReplicatedStorage.Shared.Assets)
local LiveUI = require(script.Parent.LiveUI)
local Kit = require(script.Parent.Kit)
local UI = require(script.Parent.UI)

local make = Kit.make
local C = Color3.fromRGB
local LiveTrade = {}

local win, content
local v = {}
local state
local recvAt = 0
local invTab = "pets"
local previewId
local rupeeBox

local function worthOf(side)
	local w = 0
	for _, p in side.pets do
		w += PetDefs.worth(PetDefs.ById[p.id])
	end
	for _, it in side.items do
		local d = Config.Items[it.id]
		w += (d and d.value or 0) * it.n
	end
	return w + side.rupees
end

local function previewPet(id)
	previewId = id
	if not v.preview then
		return
	end
	Kit.clear(v.preview)
	for _, c in v.preview:GetChildren() do
		if c:IsA("ViewportFrame") then
			c:Destroy()
		end
	end
	local def = PetDefs.ById[id]
	local rar = PetDefs.rarity(def.rarity)
	local vp = LiveUI.viewport(v.preview, def, UDim2.new(0, 120, 1, 0), true)
	vp.ZIndex = 3
	Kit.fit(Kit.text(v.preview, { Size = UDim2.new(1, -130, 0, 28), Position = UDim2.fromOffset(124, 6), Text = def.name, TextXAlignment = Enum.TextXAlignment.Left }), 24, 12)
	Kit.text(v.preview, { Size = UDim2.new(1, -130, 0, 22), Position = UDim2.fromOffset(124, 34), Text = string.upper(rar.word), TextColor3 = rar.color, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left })
	local lines = PetDefs.perkLines(def)
	Kit.fit(Kit.text(v.preview, { Size = UDim2.new(1, -130, 0, 40), Position = UDim2.fromOffset(124, 56), Text = table.concat(lines, "   "), TextColor3 = C(150, 255, 170), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true }), 16, 9)
end

local function sideGrid(parent, side, mine)
	local grid = make("Frame", { Size = UDim2.new(1, -12, 0, 220), Position = UDim2.fromOffset(6, 40), BackgroundTransparency = 1 }, parent)
	make("UIGridLayout", { CellSize = UDim2.fromOffset(92, 104), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i, p in side.pets do
		local t = LiveUI.petTile(grid, p.id, UDim2.fromOffset(92, 104), {})
		t.LayoutOrder = i
		t.Activated:Connect(function()
			if mine and previewId == p.id then
				LiveUI.req("traderemove", "pet", p.uid)
			end
			previewPet(p.id)
		end)
	end
	for i, it in side.items do
		local d = Config.Items[it.id]
		local b = Kit.button(grid, (d and d.name or it.id) .. " x" .. it.n, UDim2.fromOffset(92, 104), "blue", function()
			if mine then
				LiveUI.req("traderemove", "item", it.id)
			end
		end)
		b.LayoutOrder = 100 + i
		b.TextSize = 14
		b.Label.TextSize = 14
	end
end

local function renderInventory()
	if not v.inv then
		return
	end
	Kit.clear(v.inv)
	if invTab == "pets" then
		local offered = {}
		for _, p in state.mine.pets do
			offered[p.uid] = true
		end
		local snap = LiveUI.snap
		for _, p in snap and snap.pets or {} do
			if not offered[p.uid] and not p.fav then
				local t = LiveUI.petTile(v.inv, p.id, UDim2.fromOffset(86, 98), { flat = true })
				t.LayoutOrder = p.uid
				t.Activated:Connect(function()
					previewPet(p.id)
					LiveUI.req("tradeadd", "pet", p.uid)
				end)
			end
		end
	else
		for id, n in LiveUI.items do
			local d = Config.Items[id]
			if d and n > 0 then
				local b = Kit.button(v.inv, d.name .. " x" .. n, UDim2.fromOffset(110, 98), "blue", function()
					LiveUI.req("tradeadd", "item", id, 1)
				end)
				b.TextSize = 14
				b.Label.TextSize = 14
			end
		end
	end
end

local function render()
	if not win or not state or not state.open then
		return
	end
	v.title.Text = "TRADE WITH " .. string.upper(state.partner.name)
	Kit.clear(v.mine)
	Kit.clear(v.theirs)
	Kit.fit(Kit.text(v.mine, { Size = UDim2.new(1, -12, 0, 34), Position = UDim2.fromOffset(6, 4), Text = "YOUR OFFER" .. (state.mine.ready and "   READY" or ""), TextColor3 = state.mine.ready and C(120, 255, 150) or Color3.new(1, 1, 1) }), 24, 12)
	Kit.fit(Kit.text(v.theirs, { Size = UDim2.new(1, -12, 0, 34), Position = UDim2.fromOffset(6, 4), Text = string.upper(state.partner.name) .. (state.theirs.ready and "   READY" or "   choosing..."), TextColor3 = state.theirs.ready and C(120, 255, 150) or C(200, 206, 240) }), 24, 12)
	sideGrid(v.mine, state.mine, true)
	sideGrid(v.theirs, state.theirs, false)
	Kit.fit(Kit.text(v.mine, { Size = UDim2.new(1, -12, 0, 28), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -4), Text = "Rupees: " .. LiveUI.commas(state.mine.rupees), TextColor3 = C(255, 230, 120), TextXAlignment = Enum.TextXAlignment.Left }), 22, 11)
	Kit.fit(Kit.text(v.theirs, { Size = UDim2.new(1, -12, 0, 28), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -4), Text = "Rupees: " .. LiveUI.commas(state.theirs.rupees), TextColor3 = C(255, 230, 120), TextXAlignment = Enum.TextXAlignment.Left }), 22, 11)
	-- fairness meter
	local give, get = worthOf(state.mine), worthOf(state.theirs)
	local total = math.max(1, give + get)
	v.meter.FillBar.Size = UDim2.fromScale(give / total, 1)
	local warn = ""
	if give > 0 and give > get * 2.5 then
		warn = "Careful! You are giving much more than you get."
	elseif give == 0 and get == 0 then
		warn = "Add something to trade."
	elseif give == 0 then
		warn = "You are getting a free gift."
	else
		warn = "Looks fair."
	end
	v.warn.Text = warn
	v.warn.TextColor3 = (give > get * 2.5 and give > 0) and C(255, 120, 110) or C(200, 230, 255)
	Kit.recolor(v.ready, state.mine.ready and "grey" or "green")
	v.ready.Text = state.mine.ready and "UNREADY" or "READY"
	renderInventory()
end

local function build()
	win, content, v.title = LiveUI.window({ size = Vector2.new(1000, 660), title = "TRADE", color = "green", onClose = function()
		LiveUI.req("tradecancel")
	end })
	v.mine = make("Frame", { Size = UDim2.new(0.5, -60, 0, 320), BackgroundColor3 = C(26, 26, 66), BorderSizePixel = 0 }, content)
	Kit.corner(v.mine, 12)
	Kit.stroke(v.mine, 3)
	v.theirs = make("Frame", { Size = UDim2.new(0.5, -60, 0, 320), Position = UDim2.new(0.5, 60, 0, 0), BackgroundColor3 = C(26, 26, 66), BorderSizePixel = 0 }, content)
	Kit.corner(v.theirs, 12)
	Kit.stroke(v.theirs, 3)
	-- centre: preview, arrows, countdown
	v.arrows = Kit.text(content, { Size = UDim2.fromOffset(100, 60), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 90), Text = "<>", TextSize = 50, TextColor3 = C(255, 214, 60) })
	v.count = Kit.text(content, { Size = UDim2.fromOffset(110, 90), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 160), Text = "", TextSize = 80, TextColor3 = C(255, 230, 90), Outline = 5 })
	-- preview strip under the panels
	v.preview = make("Frame", { Size = UDim2.new(1, -10, 0, 100), Position = UDim2.fromOffset(5, 326), BackgroundColor3 = C(20, 18, 54), BorderSizePixel = 0 }, content)
	Kit.corner(v.preview, 10)
	Kit.stroke(v.preview, 3)
	Kit.fit(Kit.text(v.preview, { Name = "Hint", Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(10, 0), Text = "Tap any pet to preview it. Tap one of your offered pets twice to take it back.", TextWrapped = true, TextColor3 = C(200, 206, 240), NoOutline = true }), 18, 10)
	-- fairness
	v.meter = Kit.bar(content, UDim2.new(0.5, 0, 0, 16), "green")
	v.meter.AnchorPoint, v.meter.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 432)
	v.warn = Kit.text(content, { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 452), Text = "", TextSize = 20 })
	-- inventory picker
	v.invTabs = {}
	for i, t in { { "pets", "My Pets" }, { "items", "My Items" } } do
		local b = Kit.button(content, t[2], UDim2.fromOffset(130, 34), "blue", function()
			invTab = t[1]
			renderInventory()
		end)
		b.Position = UDim2.fromOffset((i - 1) * 136 + 4, 482)
	end
	v.inv = Kit.scroller(content, UDim2.new(1, -330, 0, 112), UDim2.fromOffset(0, 520), Vector2.new(88, 100), 6)
	v.inv.ScrollingDirection = Enum.ScrollingDirection.X
	-- rupees + buttons
	rupeeBox = Kit.input(content, "rupees", UDim2.fromOffset(120, 38))
	rupeeBox.Position = UDim2.new(1, -310, 0, 484)
	local setBtn = Kit.button(content, "SET", UDim2.fromOffset(60, 38), "yellow", function()
		LiveUI.req("tradeadd", "rupees", nil, tonumber(rupeeBox.Text) or 0)
	end)
	setBtn.Position = UDim2.new(1, -184, 0, 484)
	v.ready = Kit.button(content, "READY", UDim2.fromOffset(150, 54), "green", function()
		LiveUI.req("tradeready", not (state and state.mine.ready))
	end)
	v.ready.Position = UDim2.new(1, -310, 1, -64)
	local cancel = Kit.button(content, "CANCEL", UDim2.fromOffset(150, 54), "red", function()
		LiveUI.req("tradecancel")
	end)
	cancel.Position = UDim2.new(1, -150, 1, -64)
	RunService.Heartbeat:Connect(function()
		if win.Visible and state and state.lockAt then
			local left = state.lockAt - (os.clock() - recvAt)
			v.count.Text = left > 0 and tostring(math.ceil(left)) or ""
			v.arrows.Visible = left <= 0
		elseif v.count then
			v.count.Text = ""
			v.arrows.Visible = true
		end
	end)
end

LiveUI.on("trade", function(s)
	if not win then
		build()
	end
	if s.open then
		state = s
		recvAt = os.clock()
		if not win.Visible then
			win.Visible = true
		end
		render()
	else
		state = nil
		win.Visible = false
		if s.why == "done" then
			UI.confetti(120)
			LiveUI.flash(C(120, 255, 160), 0.6, 0.7)
		elseif s.why then
			UI.notify(s.why, C(255, 200, 120))
		end
	end
end)
LiveUI.onSnap(function()
	if win and win.Visible and state then
		renderInventory()
	end
end)

-- ===== incoming request popup
LiveUI.on("tradeinv", function(d)
	local f, c = LiveUI.window({ size = Vector2.new(480, 260), title = "TRADE REQUEST", color = "green", noClose = true })
	Kit.fit(Kit.text(c, { Size = UDim2.new(1, 0, 0, 80), Position = UDim2.fromOffset(0, 10), Text = d.name .. " wants to trade with you.", TextWrapped = true }), 32, 14)
	local yes = Kit.button(c, "ACCEPT", UDim2.fromOffset(200, 56), "green", function()
		LiveUI.req("tradeaccept", true)
		f:Destroy()
	end)
	yes.Position = UDim2.new(0, 10, 1, -70)
	local no = Kit.button(c, "DECLINE", UDim2.fromOffset(200, 56), "red", function()
		LiveUI.req("tradeaccept", false)
		f:Destroy()
	end)
	no.Position = UDim2.new(1, -210, 1, -70)
	f.Visible = true
	task.delay(40, function()
		if f.Parent then
			f:Destroy()
		end
	end)
end)


-- demo: a mocked trade screen with a fake partner (no second player needed)
LiveUI.on("demo", function(d)
	if d.what ~= "trade" then
		return
	end
	if not win then
		build()
	end
	local snap = LiveUI.snap
	local mine, theirs = {}, {}
	for i = 1, math.min(2, snap and #snap.pets or 0) do
		table.insert(mine, { uid = snap.pets[i].uid, id = snap.pets[i].id })
	end
	for _, id in { "fiery_cow", "golden_monkey", "poop_emoji" } do
		table.insert(theirs, { uid = 900, id = id })
	end
	state = { open = true, partner = { id = 0, name = "Dhoom Dada" }, mine = { pets = mine, items = {}, rupees = 2500, ready = true }, theirs = { pets = theirs, items = {}, rupees = 0, ready = true }, lockAt = 7 }
	recvAt = os.clock()
	win.Visible = true
	render()
	previewPet("fiery_cow")
end)

return LiveTrade
