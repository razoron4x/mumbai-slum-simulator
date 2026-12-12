-- Social apps: players list (trade / bounty / gang invite), gang, leaderboards, notes, and throw-rupees mode.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage.Shared.Config)
local LC = require(ReplicatedStorage.Shared.LiveConfig)
local LiveUI = require(script.Parent.LiveUI)
local Kit = require(script.Parent.Kit)
local UI = require(script.Parent.UI)

local make = Kit.make
local C = Color3.fromRGB
local lp = Players.LocalPlayer
local LiveSocial = {}

-- ===================== players =====================
local pwin, plist, bountyBox
function LiveSocial.openPlayers()
	if not pwin then
		local c
		pwin, c = LiveUI.window({ size = Vector2.new(720, 560), title = "PLAYERS", color = "blue" })
		Kit.text(c, { Size = UDim2.fromOffset(200, 36), Position = UDim2.fromOffset(4, 4), Text = "Bounty amount:", TextXAlignment = Enum.TextXAlignment.Left, TextSize = 20 })
		bountyBox = Kit.input(c, "e.g. 2000", UDim2.fromOffset(200, 40))
		bountyBox.Position = UDim2.fromOffset(190, 2)
		bountyBox.Text = "1000"
		plist = Kit.scroller(c, UDim2.new(1, 0, 1, -54), UDim2.fromOffset(0, 54), nil, 8)
	end
	pwin.Visible = true
	Kit.clear(plist)
	local mine = LiveUI.snap and LiveUI.snap.gang and LiveUI.snap.gang.id
	local any = false
	for _, pl in Players:GetPlayers() do
		if pl ~= lp then
			any = true
			local r = Kit.row(plist, UDim2.new(1, -12, 0, 60))
			Kit.fit(Kit.text(r, { Size = UDim2.new(1, -380, 1, -10), Position = UDim2.fromOffset(12, 4), Text = pl.DisplayName, TextXAlignment = Enum.TextXAlignment.Left }), 24, 11)
			local x = -8
			local function btn(text, color, fn, w)
				local b = Kit.button(r, text, UDim2.fromOffset(w, 42), color, fn)
				b.AnchorPoint, b.Position = Vector2.new(1, 0.5), UDim2.new(1, x, 0.5, 0)
				b.TextSize = 15
				b.Label.TextSize = 15
				x -= w + 6
			end
			btn("TRADE", "green", function()
				LiveUI.req("tradereq", pl.UserId)
				pwin.Visible = false
			end, 90)
			btn("BOUNTY", "red", function()
				LiveUI.req("bounty", pl.UserId, tonumber(bountyBox.Text) or 0)
			end, 100)
			if mine then
				btn("INVITE", "purple", function()
					LiveUI.req("ganginvite", pl.UserId)
				end, 90)
			end
		end
	end
	if not any then
		Kit.fit(Kit.text(plist, { Size = UDim2.new(1, -12, 0, 90), Text = "Nobody else is in this server yet." }), 24, 12)
	end
end

-- ===================== boards =====================
local bwin, blist, bkind = nil, nil, "rich"
local boardBtns = {}
function LiveSocial.openBoards(kind)
	if not bwin then
		local c
		bwin, c = LiveUI.window({ size = Vector2.new(640, 560), title = "LEADERBOARDS", color = "yellow" })
		for i, k in { { "rich", "Richest" }, { "stolen", "Most stolen" }, { "cows", "Cows petted" } } do
			local b = Kit.button(c, k[2], UDim2.fromOffset(200, 42), "blue", function()
				bkind = k[1]
				LiveUI.req("board", k[1])
				for _, bb in boardBtns do
					Kit.recolor(bb, "blue")
				end
				Kit.recolor(boardBtns[k[1]], "orange")
			end)
			b.Position = UDim2.fromOffset((i - 1) * 206 + 4, 0)
			boardBtns[k[1]] = b
		end
		blist = Kit.scroller(c, UDim2.new(1, 0, 1, -52), UDim2.fromOffset(0, 52), nil, 6)
	end
	bkind = kind or bkind
	for _, bb in boardBtns do
		Kit.recolor(bb, "blue")
	end
	Kit.recolor(boardBtns[bkind], "orange")
	bwin.Visible = true
	LiveUI.req("board", bkind)
end
LiveUI.on("board", function(d)
	if not bwin or d.kind ~= bkind then
		return
	end
	Kit.clear(blist)
	for _, rw in d.rows do
		local r = Kit.row(blist, UDim2.new(1, -12, 0, 46))
		Kit.text(r, { Size = UDim2.fromOffset(60, 40), Position = UDim2.fromOffset(8, 3), Text = "#" .. rw.rank, TextColor3 = rw.rank <= 3 and C(255, 214, 60) or Color3.new(1, 1, 1), TextSize = 26 })
		Kit.fit(Kit.text(r, { Size = UDim2.new(1, -230, 0, 40), Position = UDim2.fromOffset(74, 3), Text = rw.name, TextXAlignment = Enum.TextXAlignment.Left }), 24, 11)
		Kit.fit(Kit.text(r, { Size = UDim2.fromOffset(150, 40), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 3), Text = LiveUI.commas(rw.value), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C(150, 255, 170) }), 24, 11)
	end
	if #d.rows == 0 then
		Kit.text(blist, { Size = UDim2.new(1, -12, 0, 80), Text = "No scores yet. Be the first!" })
	end
end)

-- ===================== notes =====================
local nwin, nlist, nbox
local function renderNotes()
	if not nwin or not nwin.Visible then
		return
	end
	Kit.clear(nlist)
	local notes = LiveUI.snap and LiveUI.snap.notes or {}
	for i, text in notes do
		local r = Kit.row(nlist, UDim2.new(1, -12, 0, 52))
		Kit.fit(Kit.text(r, { Size = UDim2.new(1, -90, 1, -6), Position = UDim2.fromOffset(10, 3), Text = text, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true }), 20, 10)
		local x = Kit.button(r, "X", UDim2.fromOffset(44, 38), "red", function()
			LiveUI.req("note", i, "")
		end)
		x.AnchorPoint, x.Position = Vector2.new(1, 0.5), UDim2.new(1, -8, 0.5, 0)
	end
	if #notes == 0 then
		Kit.fit(Kit.text(nlist, { Size = UDim2.new(1, -12, 0, 60), Text = "Notes are empty. Write your plans to become a billionaire." }), 22, 11)
	end
end
function LiveSocial.openNotes()
	if not nwin then
		local c
		nwin, c = LiveUI.window({ size = Vector2.new(620, 540), title = "NOTES", color = "yellow" })
		nbox = Kit.input(c, "Write a note (120 letters)", UDim2.new(1, -150, 0, 48))
		local add = Kit.button(c, "ADD", UDim2.fromOffset(130, 48), "green", function()
			if nbox.Text ~= "" and LiveUI.snap and #LiveUI.snap.notes < 8 then
				LiveUI.req("note", #LiveUI.snap.notes + 1, nbox.Text)
				nbox.Text = ""
			end
		end)
		add.Position = UDim2.new(1, -130, 0, 0)
		nlist = Kit.scroller(c, UDim2.new(1, 0, 1, -58), UDim2.fromOffset(0, 58), nil, 6)
	end
	nwin.Visible = true
	renderNotes()
end
LiveUI.onSnap(renderNotes)

-- ===================== gang =====================
local gwin, gcontent
local function renderGang()
	if not gwin or not gwin.Visible then
		return
	end
	Kit.clear(gcontent)
	local g = LiveUI.snap and LiveUI.snap.gang or {}
	if not g.id then
		if g.invite then
			local r = Kit.row(gcontent, UDim2.new(1, 0, 0, 70))
			Kit.fit(Kit.text(r, { Size = UDim2.new(1, -240, 1, -8), Position = UDim2.fromOffset(10, 2), Text = g.invite.from .. " invites you to " .. g.invite.name, TextXAlignment = Enum.TextXAlignment.Left }), 22, 11)
			local b = Kit.button(r, "JOIN", UDim2.fromOffset(100, 46), "green", function()
				LiveUI.req("gangaccept")
			end)
			b.AnchorPoint, b.Position = Vector2.new(1, 0.5), UDim2.new(1, -10, 0.5, 0)
		end
		Kit.fit(Kit.text(gcontent, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 90), Text = "Start your own gang (" .. LiveUI.commas(LC.GANG_COST) .. " rupees)" }), 26, 12)
		local name = Kit.input(gcontent, "Gang name", UDim2.fromOffset(320, 50))
		name.Position = UDim2.fromOffset(40, 150)
		local tag = Kit.input(gcontent, "TAG", UDim2.fromOffset(140, 50))
		tag.Position = UDim2.fromOffset(380, 150)
		local go = Kit.button(gcontent, "CREATE GANG", UDim2.fromOffset(280, 58), "green", function()
			LiveUI.req("gangcreate", name.Text, tag.Text)
		end)
		go.AnchorPoint, go.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 230)
		return
	end
	Kit.text(gcontent, { Size = UDim2.new(1, 0, 0, 40), Text = ("[%s]  %s"):format(g.tag, g.name), TextSize = 34, TextColor3 = C(255, 214, 60) })
	-- members
	local left = Kit.scroller(gcontent, UDim2.fromOffset(300, 300), UDim2.fromOffset(0, 50), nil, 5)
	for _, m in g.members do
		local r = Kit.row(left, UDim2.new(1, -10, 0, 40))
		Kit.fit(Kit.text(r, { Size = UDim2.new(1, -90, 1, -6), Position = UDim2.fromOffset(8, 2), Text = (m.leader and "* " or "") .. m.name, TextXAlignment = Enum.TextXAlignment.Left }), 20, 10)
		if g.mine and not m.leader then
			local k = Kit.button(r, "KICK", UDim2.fromOffset(64, 30), "red", function()
				LiveUI.req("gangkick", m.id)
			end)
			k.AnchorPoint, k.Position = Vector2.new(1, 0.5), UDim2.new(1, -4, 0.5, 0)
			k.TextSize = 13
			k.Label.TextSize = 13
		end
	end
	-- bank
	local bank = Kit.row(gcontent, UDim2.fromOffset(300, 120))
	bank.Position = UDim2.fromOffset(0, 360)
	Kit.text(bank, { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 4), Text = "Gang bank: " .. LiveUI.commas(g.bank), TextSize = 22, TextColor3 = C(150, 255, 170) })
	local amt = Kit.input(bank, "amount", UDim2.fromOffset(130, 36))
	amt.Position = UDim2.fromOffset(8, 40)
	amt.Text = "1000"
	local dep = Kit.button(bank, "ADD", UDim2.fromOffset(70, 36), "green", function()
		LiveUI.req("gangdeposit", "rupees", nil, tonumber(amt.Text) or 0)
	end)
	dep.Position = UDim2.fromOffset(144, 40)
	dep.TextSize = 14
	dep.Label.TextSize = 14
	if g.mine then
		local wd = Kit.button(bank, "TAKE", UDim2.fromOffset(70, 36), "orange", function()
			LiveUI.req("gangwithdraw", "rupees", nil, tonumber(amt.Text) or 0)
		end)
		wd.Position = UDim2.fromOffset(220, 40)
		wd.TextSize = 14
		wd.Label.TextSize = 14
	end
	Kit.fit(Kit.text(bank, { Size = UDim2.new(1, -12, 0, 34), Position = UDim2.fromOffset(6, 82), Text = "Invite friends from the Players app.", TextColor3 = C(200, 206, 240), NoOutline = true }), 15, 9)
	-- stash
	Kit.text(gcontent, { Size = UDim2.fromOffset(500, 30), Position = UDim2.fromOffset(318, 46), Text = "Shared stash (tap to take, leader only)  /  Your items (tap to add)", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left })
	local stash = Kit.scroller(gcontent, UDim2.fromOffset(240, 330), UDim2.fromOffset(318, 78), nil, 5)
	for id, n in g.stash do
		local def = Config.Items[id]
		if def then
			local b = Kit.button(stash, ("%s x%d"):format(def.name, n), UDim2.new(1, -8, 0, 38), g.mine and "orange" or "grey", function()
				LiveUI.req("gangwithdraw", "item", id, 1)
			end)
			b.TextSize = 14
			b.Label.TextSize = 14
		end
	end
	local mine = Kit.scroller(gcontent, UDim2.fromOffset(240, 330), UDim2.fromOffset(570, 78), nil, 5)
	for id, n in LiveUI.items do
		local def = Config.Items[id]
		if def and n > 0 then
			local b = Kit.button(mine, ("%s x%d"):format(def.name, n), UDim2.new(1, -8, 0, 38), "green", function()
				LiveUI.req("gangdeposit", "item", id, 1)
			end)
			b.TextSize = 14
			b.Label.TextSize = 14
		end
	end
	local leave = Kit.button(gcontent, "LEAVE GANG", UDim2.fromOffset(150, 38), "red", function()
		LiveUI.req("gangleave")
	end)
	leave.Position = UDim2.new(1, -150, 0, 4)
end
function LiveSocial.openGang()
	if not gwin then
		gwin, gcontent = LiveUI.window({ size = Vector2.new(850, 600), title = "GANG", color = "purple" })
		gwin:GetPropertyChangedSignal("Visible"):Connect(renderGang)
	end
	gwin.Visible = true
	renderGang()
end
local gsig = ""
LiveUI.onSnap(function(s)
	local g = s.gang or {}
	local sg = tostring(g.id) .. tostring(g.bank) .. tostring(g.members and #g.members) .. tostring(g.invite and g.invite.name)
	for id, n in g.stash or {} do
		sg ..= id .. n
	end
	if sg ~= gsig then
		gsig = sg
		renderGang()
	end
end)

-- ===================== apps =====================
LiveUI.addApp({ id = "players", name = "Players", color = "blue", open = LiveSocial.openPlayers })
LiveUI.addApp({ id = "gang", name = "Gang", color = "purple", open = LiveSocial.openGang, badge = function(s)
	return s.gang and s.gang.invite ~= nil
end })
LiveUI.addApp({ id = "boards", name = "Boards", color = "yellow", open = function()
	LiveSocial.openBoards("rich")
end })
LiveUI.addApp({ id = "notes", name = "Notes", color = "teal", open = LiveSocial.openNotes })
LiveUI.addApp({ id = "dial", name = "Jugaad Dial", color = "grey", open = function()
	local ok, Phone = pcall(function()
		return require(script.Parent.Phone)
	end)
	if ok and Phone.openDial then
		Phone.openDial()
	end
end })

-- ===================== throw rupees =====================
local amounts = LC.THROW_AMOUNTS
local ai = 2
local mode = false
local pill = make("Frame", { Name = "ThrowPill", Size = UDim2.fromOffset(330, 54), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -128), BackgroundColor3 = C(20, 18, 50), BackgroundTransparency = 0.1, Visible = false, BorderSizePixel = 0 }, LiveUI.gui)
Kit.corner(pill, UDim.new(0.5, 0))
Kit.stroke(pill, 3)
local amtLabel = Kit.text(pill, { Size = UDim2.fromOffset(110, 40), Position = UDim2.fromOffset(60, 7), Text = "", TextSize = 24, TextColor3 = C(150, 255, 170) })
local function setAmt(d)
	ai = (ai - 1 + d) % #amounts + 1
	amtLabel.Text = LiveUI.commas(amounts[ai])
end
setAmt(0)
local minus = Kit.button(pill, "-", UDim2.fromOffset(44, 40), "grey", function()
	setAmt(-1)
end)
minus.Position = UDim2.fromOffset(8, 7)
local plus = Kit.button(pill, "+", UDim2.fromOffset(44, 40), "grey", function()
	setAmt(1)
end)
plus.Position = UDim2.fromOffset(174, 7)
local throwBtn = Kit.button(pill, "THROW", UDim2.fromOffset(100, 40), "green", function() end)
throwBtn.Position = UDim2.fromOffset(222, 7)

local function throwNow()
	local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if root then
		LiveUI.req("throw", ai, root.CFrame.LookVector)
	end
end
local holding = false
throwBtn.MouseButton1Down:Connect(function()
	holding = true
	task.spawn(function()
		while holding do
			throwNow()
			task.wait(0.35)
		end
	end)
end)
for _, ev in { throwBtn.MouseButton1Up, throwBtn.MouseLeave } do
	ev:Connect(function()
		holding = false
	end)
end
local function toggleMode()
	mode = not mode
	pill.Visible = mode
	holding = false
end
UI.addAction("Throw (B)", toggleMode, "green")
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.B then
		toggleMode()
	elseif mode and input.UserInputType == Enum.UserInputType.MouseButton1 and not UserInputService.TouchEnabled then
		throwNow()
	end
end)

-- flying notes
LiveUI.on("throwfx", function(d)
	for i = 1, 5 do
		task.delay(i * 0.04, function()
			local p = Instance.new("Part")
			p.Size = Vector3.new(0.9, 0.06, 0.5)
			p.Color = d.win and Color3.fromRGB(255, 220, 60) or Color3.fromRGB(110, 200, 120)
			p.Material = Enum.Material.Neon
			p.Anchored, p.CanCollide, p.CanQuery = true, false, false
			p.CFrame = CFrame.new(d.from)
			p.Parent = workspace
			local mid = (d.from + d.to) / 2 + Vector3.new(math.random(-2, 2), 4 + math.random() * 2, math.random(-2, 2))
			local t = 0.45
			TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { CFrame = CFrame.new(mid) * CFrame.Angles(math.random() * 3, math.random() * 3, 0) }):Play()
			task.delay(t, function()
				local land = d.win and (d.to + Vector3.new(0, 4, 0)) or (d.to - Vector3.new(math.random(-1, 1), 1.6, math.random(-1, 1)))
				TweenService:Create(p, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(land) * CFrame.Angles(math.random() * 3, 0, math.random() * 3), Transparency = d.win and 1 or 0.4 }):Play()
			end)
			Debris:AddItem(p, 1.1)
		end)
	end
	if d.win then
		local a = make("Part", { Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CFrame = CFrame.new(d.to + Vector3.new(0, 2, 0)) }, workspace)
		local bb = make("BillboardGui", { Size = UDim2.fromOffset(160, 50), AlwaysOnTop = true, StudsOffset = Vector3.new(0, 2, 0) }, a)
		Kit.text(bb, { Size = UDim2.fromScale(1, 1), Text = "x2!", TextScaled = true, TextColor3 = C(255, 230, 80) })
		TweenService:Create(bb, TweenInfo.new(1.1), { StudsOffset = Vector3.new(0, 6, 0) }):Play()
		Debris:AddItem(a, 1.3)
	end
end)

LiveUI.on("demo", function(d)
	if d.what == "gang" then
		LiveSocial.openGang()
	elseif d.what == "throw" then
		mode = true
		pill.Visible = true
	elseif d.what == "phone" then
		LiveUI.togglePhone()
	end
end)

return LiveSocial
