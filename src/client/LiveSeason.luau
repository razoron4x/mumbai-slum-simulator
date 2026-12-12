-- Season 1 pass, weekly challenges, daily wheel (7-day jackpot) and promo codes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local LC = require(ReplicatedStorage.Shared.LiveConfig)
local PetDefs = require(ReplicatedStorage.Shared.PetDefs)
local LiveUI = require(script.Parent.LiveUI)
local Kit = require(script.Parent.Kit)
local UI = require(script.Parent.UI)
local Assets = require(ReplicatedStorage.Shared.Assets)

local make = Kit.make
local C = Color3.fromRGB
local LiveSeason = {}

local function rewardText(r)
	if r.kind == "rupees" then
		return LiveUI.commas(r.amount)
	end
	return r.label
end
local function rewardIcon(r)
	if r.kind == "rupees" then
		return Assets.icon((r.amount or 0) >= 6000 and "product:rupees_m" or "product:rupees_s")
	elseif r.kind == "spins" then
		return Assets.icon((r.amount or 0) >= 5 and "product:spins_25" or "product:spins_5")
	elseif r.kind == "luck" then
		return Assets.icon("product:luck_potion")
	elseif r.kind == "pet" then
		return Assets.icon("pet:" .. r.id)
	elseif r.kind == "season" then
		return Assets.icon("product:season_tier")
	end
	return Assets.icon("cosmetic:" .. tostring(r.id))
end
local KIND_COLOR = { rupees = "yellow", spins = "purple", luck = "green", pet = "pink", cosmetic = "teal", season = "blue" }

-- ===================== season =====================
local win, content
local tabName = "rewards"
local body, hdr
local sv = {}

local function cell(parent, track, tier, s)
	local r = LC.seasonReward(track, tier)
	local reached = tier <= (s.season_info and s.season_info.tier or 0)
	local claimed = s.season[track][tostring(tier)]
	local locked = track == "paid" and not s.passes.season_pass
	local f = make("Frame", { Size = UDim2.new(1, 0, 0, 120), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, parent)
	Kit.corner(f, 10)
	Kit.fill(f, claimed and "grey" or KIND_COLOR[r.kind] or "blue", true)
	Kit.stroke(f, 3)
	local art = rewardIcon(r)
	if art then
		make("ImageLabel", { Size = UDim2.fromOffset(80, 80), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -2), BackgroundTransparency = 1, Image = Assets.get("glow_soft"), ImageColor3 = C(255, 240, 160), ImageTransparency = 0.55 }, f)
		make("ImageLabel", { Size = UDim2.fromOffset(58, 58), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), BackgroundTransparency = 1, Image = art, ScaleType = Enum.ScaleType.Fit, ZIndex = 2 }, f)
		Kit.fit(Kit.text(f, { Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(4, 62), Text = rewardText(r), ZIndex = 3 }), 16, 8)
	else
		Kit.fit(Kit.text(f, { Size = UDim2.new(1, -8, 0, 62), Position = UDim2.fromOffset(4, 4), Text = rewardText(r), TextWrapped = true }), 22, 10)
	end
	if claimed then
		Kit.text(f, { Size = UDim2.new(1, -8, 0, 36), Position = UDim2.new(0, 4, 1, -42), Text = "CLAIMED", TextSize = 18 })
	elseif locked then
		Kit.text(f, { Size = UDim2.new(1, -8, 0, 36), Position = UDim2.new(0, 4, 1, -42), Text = "LOCKED", TextSize = 18, TextColor3 = C(255, 200, 200) })
	elseif reached then
		local b = Kit.button(f, "CLAIM", UDim2.new(1, -12, 0, 36), "green", function()
			LiveUI.req("seasonclaim", track, tier)
		end)
		b.Position = UDim2.new(0, 6, 1, -42)
		Kit.pulse(b)
	else
		Kit.text(f, { Size = UDim2.new(1, -8, 0, 36), Position = UDim2.new(0, 4, 1, -42), Text = "TIER " .. tier, TextSize = 16, TextColor3 = C(210, 214, 240) })
	end
end

local function renderSeason()
	if not win or not win.Visible then
		return
	end
	local s = LiveUI.snap
	if not s or not s.season_info then
		return
	end
	local info = s.season_info
	s.season_info = info
	local xpInto = s.season.xp - info.tier * LC.SEASON_XP
	sv.title.Text = ("%s   Tier %d / %d"):format(LC.SEASON_NAME, info.tier, LC.SEASON_TIERS)
	sv.bar.FillBar.Size = UDim2.fromScale(info.tier >= LC.SEASON_TIERS and 1 or math.clamp(xpInto / LC.SEASON_XP, 0, 1), 1)
	sv.barText.Text = info.tier >= LC.SEASON_TIERS and "MAX" or (xpInto .. " / " .. LC.SEASON_XP .. " XP")
	sv.pass.Text = s.passes.season_pass and "PASS OWNED" or ("GET PASS R$ " .. LC.Passes.season_pass.price)
	Kit.recolor(sv.pass, s.passes.season_pass and "grey" or "pink")
	Kit.clear(body)
	if tabName == "rewards" then
		local scroll = make("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollBarThickness = 8, ScrollingDirection = Enum.ScrollingDirection.X }, body)
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
		make("UIPadding", { PaddingLeft = UDim.new(0, 56), PaddingTop = UDim.new(0, 4) }, scroll)
		local lab1 = Kit.text(body, { Size = UDim2.fromOffset(52, 120), Position = UDim2.fromOffset(0, 34), Text = "FREE", TextSize = 18, ZIndex = 5 })
		local lab2 = Kit.text(body, { Size = UDim2.fromOffset(52, 120), Position = UDim2.fromOffset(0, 188), Text = "PAID", TextSize = 18, TextColor3 = C(255, 170, 230), ZIndex = 5 })
		for t = 1, LC.SEASON_TIERS do
			local col = make("Frame", { LayoutOrder = t, Size = UDim2.fromOffset(104, 330), BackgroundTransparency = 1 }, scroll)
			make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, col)
			local head = Kit.text(col, { LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 26), Text = tostring(t), TextSize = 22, TextColor3 = t <= info.tier and C(255, 230, 90) or Color3.new(1, 1, 1) })
			local a = make("Frame", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 120), BackgroundTransparency = 1 }, col)
			cell(a, "free", t, s)
			local b = make("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 120), BackgroundTransparency = 1 }, col)
			cell(b, "paid", t, s)
		end
	else
		local list = Kit.scroller(body, UDim2.fromScale(1, 1), UDim2.new(), nil, 8)
		local left = (info.weekEnd or 0) - os.time()
		Kit.fit(Kit.text(list, { Size = UDim2.new(1, -12, 0, 34), Text = "Weekly challenges reset in " .. LiveUI.fmtTime(left) .. (info.title and ("   Title: " .. info.title) or ""), TextColor3 = C(255, 230, 150) }), 22, 11)
		for _, ch in info.week do
			local r = Kit.row(list, UDim2.new(1, -12, 0, 72))
			Kit.fit(Kit.text(r, { Size = UDim2.new(1, -230, 0, 28), Position = UDim2.fromOffset(12, 4), Text = ch.text, TextXAlignment = Enum.TextXAlignment.Left }), 22, 11)
			local bar = Kit.bar(r, UDim2.new(1, -250, 0, 20), ch.done and "green" or "blue")
			bar.Position = UDim2.fromOffset(12, 40)
			bar.FillBar.Size = UDim2.fromScale(math.clamp(ch.prog / ch.need, 0, 1), 1)
			local rw = {}
			if ch.reward.rupees then
				table.insert(rw, LiveUI.commas(ch.reward.rupees) .. " rupees")
			end
			if ch.reward.spins then
				table.insert(rw, ch.reward.spins .. " spins")
			end
			if ch.reward.luck then
				table.insert(rw, "Luck Potion")
			end
			Kit.fit(Kit.text(r, { Size = UDim2.fromOffset(200, 50), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Text = ch.done and "DONE" or table.concat(rw, " + "), TextColor3 = ch.done and C(150, 255, 170) or C(255, 230, 150), TextWrapped = true }), 20, 10)
		end
		local lb = Kit.button(list, "WEEKLY EARNINGS: " .. LiveUI.commas(info.weekEnd and s.season_info.weekEarned or 0) .. "   (see boards)", UDim2.new(1, -12, 0, 44), "purple", function()
			win.Visible = false
			require(script.Parent.LiveSocial).openBoards("rich")
		end)
	end
end

local function build()
	win, content = LiveUI.window({ size = Vector2.new(940, 620), title = "SEASON", color = "pink" })
	sv.title = Kit.text(content, { Size = UDim2.fromOffset(430, 34), Position = UDim2.fromOffset(4, 0), Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextSize = 26 })
	sv.bar = Kit.bar(content, UDim2.fromOffset(430, 24), "green")
	sv.bar.Position = UDim2.fromOffset(4, 38)
	sv.barText = Kit.text(sv.bar, { Size = UDim2.fromScale(1, 1), Text = "", TextSize = 16, ZIndex = 6 })
	sv.pass = Kit.button(content, "", UDim2.fromOffset(210, 44), "pink", function()
		if not (LiveUI.snap and LiveUI.snap.passes.season_pass) then
			LiveUI.req("buypass", "season_pass")
		end
	end)
	sv.pass.Position = UDim2.new(1, -450, 0, 6)
	local skip = Kit.button(content, "SKIP TIER R$ " .. LC.Products.season_tier.price, UDim2.fromOffset(120, 44), "blue", function()
		LiveUI.req("buyprod", "season_tier")
	end)
	skip.Position = UDim2.new(1, -236, 0, 6)
	skip.TextSize = 14
	skip.Label.TextSize = 14
	local all = Kit.button(content, "CLAIM ALL", UDim2.fromOffset(106, 44), "green", function()
		LiveUI.req("seasonclaimall")
	end)
	all.Position = UDim2.new(1, -110, 0, 6)
	all.TextSize = 15
	all.Label.TextSize = 15
	for i, t in { { "rewards", "Rewards" }, { "weekly", "Weekly" } } do
		local b = Kit.button(content, t[2], UDim2.fromOffset(150, 38), "orange", function()
			tabName = t[1]
			renderSeason()
		end)
		b.Position = UDim2.fromOffset((i - 1) * 160 + 4, 74)
	end
	body = make("Frame", { Size = UDim2.new(1, 0, 1, -122), Position = UDim2.fromOffset(0, 120), BackgroundTransparency = 1 }, content)
	win:GetPropertyChangedSignal("Visible"):Connect(renderSeason)
end

function LiveSeason.open(which)
	if not win then
		build()
	end
	tabName = which or tabName
	win.Visible = true
	renderSeason()
end

-- the server sends season extras under snap.season (info) while snap.season is the raw record.
-- To avoid a name clash the client maps them: see below.
LiveUI.onSnap(function(s)
	-- server's extraSnap.season overwrote raw season; split via fields
	if win and win.Visible then
		renderSeason()
	end
end)

-- ===================== daily wheel =====================
local dwin, dcontent, dv = nil, nil, {}
local spinning = false

local function slotPos(i, r)
	local a = (i - 1) / #LC.DailyWheel * math.pi * 2 - math.pi / 2
	return UDim2.new(0.5, math.cos(a) * r, 0.5, math.sin(a) * r)
end

local function dailyRefresh()
	if not dwin then
		return
	end
	local s = LiveUI.snap
	local info = s and s.season_info
	if not info then
		return
	end
	local ready = info.dailyReady
	dv.spin.Text = ready and "SPIN!" or "Come back tomorrow"
	Kit.recolor(dv.spin, ready and "green" or "grey")
	for d = 1, 7 do
		local on = d <= (ready and info.streak or info.streak)
		dv.pips[d].BackgroundColor3 = on and C(255, 214, 60) or C(40, 44, 90)
		dv.pipText[d].TextColor3 = on and C(40, 24, 0) or Color3.new(1, 1, 1)
	end
	local nextDay = ready and ((info.streak % 7) + 1) or info.streak
	dv.hint.Text = nextDay >= 7 and "JACKPOT DAY! An Epic or better pet!" or ("Day %d of 7. Day 7 is a pet jackpot!"):format(nextDay)
end

local function buildDaily()
	dwin, dcontent = LiveUI.window({ size = Vector2.new(640, 600), title = "DAILY WHEEL", color = "green" })
	dv.pips, dv.pipText = {}, {}
	for d = 1, 7 do
		local p = make("Frame", { Size = UDim2.fromOffset(54, 44), Position = UDim2.new(0.5, (d - 4) * 62 - 27, 0, 0), BackgroundColor3 = C(40, 44, 90), BorderSizePixel = 0 }, dcontent)
		Kit.corner(p, 8)
		Kit.stroke(p, 3)
		dv.pips[d] = p
		dv.pipText[d] = Kit.text(p, { Size = UDim2.fromScale(1, 1), Text = d == 7 and "PET" or tostring(d), TextScaled = true, NoOutline = true })
	end
	dv.hint = Kit.text(dcontent, { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 52), Text = "", TextSize = 22, TextColor3 = C(255, 230, 150) })
	local ring = make("Frame", { Size = UDim2.fromOffset(440, 400), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 90), BackgroundTransparency = 1 }, dcontent)
	dv.slots = {}
	for i, r in LC.DailyWheel do
		local t = make("Frame", { Size = UDim2.fromOffset(110, 78), AnchorPoint = Vector2.new(0.5, 0.5), Position = slotPos(i, 150), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, ring)
		Kit.corner(t, 12)
		Kit.fill(t, KIND_COLOR[r.kind] or "blue", true)
		Kit.stroke(t, 3)
		Kit.fit(Kit.text(t, { Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 2), Text = r.label, TextWrapped = true }), 22, 10)
		-- the ring is wider than tall: squash vertical positions
		t.Position = UDim2.new(0.5, math.cos((i - 1) / 8 * math.pi * 2 - math.pi / 2) * 190, 0.5, math.sin((i - 1) / 8 * math.pi * 2 - math.pi / 2) * 140)
		dv.slots[i] = t
	end
	dv.center = Kit.text(ring, { Size = UDim2.fromOffset(200, 80), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Text = "", TextSize = 30 })
	dv.spin = Kit.button(dcontent, "", UDim2.fromOffset(300, 64), "green", function()
		if spinning then
			return
		end
		local info = LiveUI.snap and LiveUI.snap.season_info
		if info and info.dailyReady then
			spinning = true
			LiveUI.req("dailyspin")
		end
	end)
	dv.spin.AnchorPoint, dv.spin.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -6)
	dwin:GetPropertyChangedSignal("Visible"):Connect(dailyRefresh)
end

function LiveSeason.openDaily()
	if not dwin then
		buildDaily()
	end
	dwin.Visible = true
	dailyRefresh()
end

LiveUI.on("dailyres", function(res)
	if not dwin then
		buildDaily()
	end
	dwin.Visible = true
	task.spawn(function()
		local target = res.slot > 0 and res.slot or math.random(8)
		local steps = 24 + target
		for i = 1, steps do
			local idx = (i - 1) % 8 + 1
			for j, t in dv.slots do
				t.UIStroke.Color = j == idx and C(255, 255, 120) or Kit.INK
				t.UIStroke.Thickness = j == idx and 7 or 3
			end
			task.wait(0.05 + 0.1 * (i / steps) ^ 3)
		end
		local reward = res.reward
		dv.center.Text = res.reward.kind == "pet" and ("JACKPOT!\n" .. reward.label) or ("+ " .. (reward.kind == "rupees" and LiveUI.commas(reward.amount) or reward.label))
		dv.center.TextScaled = true
		LiveUI.flash(Color3.fromRGB(255, 230, 120), 0.6, 0.6)
		UI.confetti(res.reward.kind == "pet" and 150 or 60)
		spinning = false
		dailyRefresh()
	end)
end)

-- ===================== codes =====================
local cwin
function LiveSeason.openCodes()
	if not cwin then
		local c
		cwin, c = LiveUI.window({ size = Vector2.new(520, 300), title = "PROMO CODES", color = "blue" })
		Kit.fit(Kit.text(c, { Size = UDim2.new(1, 0, 0, 40), Text = "Enter a code from TikTok, Reels or Shorts:" }), 22, 11)
		local box = Kit.input(c, "TYPE CODE", UDim2.new(1, -40, 0, 56))
		box.Position = UDim2.fromOffset(20, 60)
		local go = Kit.button(c, "REDEEM", UDim2.fromOffset(220, 56), "green", function()
			if box.Text ~= "" then
				LiveUI.req("code", box.Text)
				box.Text = ""
			end
		end)
		go.AnchorPoint, go.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 140)
	end
	cwin.Visible = true
end

-- ===================== apps =====================
LiveUI.addApp({ id = "season", name = "Season", color = "pink", open = function()
	LiveSeason.open("rewards")
end, badge = function(s)
	local info = s.season_info
	if not info then
		return false
	end
	local n = 0
	for t = 1, info.tier do
		if not s.season.free[tostring(t)] then
			n += 1
		end
		if s.passes.season_pass and not s.season.paid[tostring(t)] then
			n += 1
		end
	end
	return n
end })
LiveUI.addApp({ id = "daily", name = "Daily Wheel", color = "green", open = function()
	LiveSeason.openDaily()
end, badge = function(s)
	return s.season_info and s.season_info.dailyReady
end })
LiveUI.addApp({ id = "codes", name = "Codes", color = "blue", open = function()
	LiveSeason.openCodes()
end })

LiveUI.on("demo", function(d)
	if d.what == "season" then
		LiveSeason.open("rewards")
	elseif d.what == "daily" then
		LiveSeason.openDaily()
	end
end)

return LiveSeason
