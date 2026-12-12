-- Pet bag (equip, favourite, release, 3D preview) and the pet wheel (reel animation, reveal, pity bar).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local PetDefs = require(ReplicatedStorage.Shared.PetDefs)
local Assets = require(ReplicatedStorage.Shared.Assets)
local LiveUI = require(script.Parent.LiveUI)
local Kit = require(script.Parent.Kit)
local UI = require(script.Parent.UI)

local make = Kit.make
local C = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local PER_PAGE = 15

local LivePets = {}
local bag, bagContent
local wheel, wheelContent

local function snap()
	return LiveUI.snap or { pets = {}, equipped = {}, slots = 3, spins = 0, pity = { e = 0, l = 0 }, passes = {}, freeAt = 0 }
end

local function equippedSet(s)
	local set = {}
	for _, uid in s.equipped do
		set[tonumber(uid)] = true
	end
	return set
end

-- ===================== bag =====================
local selUid, page, sortMode = nil, 1, "rarity"
local bagSig = ""
local ui = {}

local function sortedPets(s)
	local list = table.clone(s.pets)
	local eq = equippedSet(s)
	table.sort(list, function(a, b)
		local da, db = PetDefs.ById[a.id], PetDefs.ById[b.id]
		if (eq[a.uid] or false) ~= (eq[b.uid] or false) then
			return eq[a.uid] == true
		end
		local ra, rb = PetDefs.RarityIndex[da.rarity], PetDefs.RarityIndex[db.rarity]
		if ra ~= rb then
			return ra > rb
		end
		if a.id ~= b.id then
			return a.id < b.id
		end
		return a.uid < b.uid
	end)
	return list
end

local function findPet(s, uid)
	for _, p in s.pets do
		if p.uid == uid then
			return p
		end
	end
end

local function renderDetail(s)
	local d = ui.detail
	Kit.clear(d)
	for _, c in d:GetChildren() do
		if c.Name == "VP" then
			c:Destroy()
		end
	end
	local pet = selUid and findPet(s, selUid)
	if not pet then
		Kit.fit(Kit.text(d, { Size = UDim2.new(1, -20, 0, 90), Position = UDim2.fromOffset(10, 150), Text = "Pick a pet to see its perks.\nSpin the pet wheel to get more!", TextWrapped = true }), 22, 12)
		return
	end
	local def = PetDefs.ById[pet.id]
	local rar = PetDefs.rarity(def.rarity)
	local vpHolder = make("Frame", { Name = "VP", Size = UDim2.new(1, -16, 0, 180), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, d)
	Kit.corner(vpHolder, 12)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(rar.color:Lerp(Color3.new(0, 0, 0), 0.3), rar.color:Lerp(Color3.new(0, 0, 0), 0.7)) }, vpHolder)
	Kit.stroke(vpHolder, 3)
	make("ImageLabel", { Size = UDim2.fromScale(1.3, 1.3), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Image = Assets.get("sunburst"), ImageColor3 = rar.color, ImageTransparency = 0.75 }, vpHolder)
	local vp = LiveUI.viewport(vpHolder, def, UDim2.fromScale(1, 1), true)
	vp.ZIndex = 3
	Kit.fit(Kit.text(d, { Size = UDim2.new(1, -12, 0, 34), Position = UDim2.fromOffset(6, 192), Text = def.name }), 28, 14)
	Kit.text(d, { Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(6, 224), Text = string.upper(rar.word), TextColor3 = rar.color, TextSize = 22 })
	local y = 254
	for _, line in PetDefs.perkLines(def) do
		local row = Kit.row(d, UDim2.new(1, -16, 0, 30))
		row.Position = UDim2.fromOffset(8, y)
		Kit.fit(Kit.text(row, { Size = UDim2.new(1, -10, 1, -4), Position = UDim2.fromOffset(6, 0), Text = line, TextColor3 = C(150, 255, 170), TextXAlignment = Enum.TextXAlignment.Left }), 20, 10)
		y += 34
	end
	local eq = equippedSet(s)[pet.uid]
	local b1 = Kit.button(d, eq and "UNEQUIP" or "EQUIP", UDim2.new(1, -16, 0, 40), eq and "grey" or "green", function()
		LiveUI.req("petequip", pet.uid)
	end)
	b1.Position = UDim2.new(0, 8, 1, -132)
	local b2 = Kit.button(d, pet.fav and "UNFAVORITE" or "FAVORITE", UDim2.new(0.5, -12, 0, 36), "yellow", function()
		LiveUI.req("petfav", pet.uid)
	end)
	b2.Position = UDim2.new(0, 8, 1, -86)
	local confirm = false
	local b3
	b3 = Kit.button(d, "RELEASE", UDim2.new(0.5, -12, 0, 36), "red", function()
		if pet.fav then
			return
		end
		if not confirm then
			confirm = true
			b3.Text = "SURE? +" .. math.floor(PetDefs.worth(def) * 0.5)
			task.delay(2.5, function()
				confirm = false
				if b3.Parent then
					b3.Text = "RELEASE"
				end
			end)
		else
			LiveUI.req("petrelease", { pet.uid })
			selUid = nil
		end
	end)
	b3.Position = UDim2.new(0.5, 4, 1, -86)
	Kit.fit(Kit.text(d, { Size = UDim2.new(1, -16, 0, 34), Position = UDim2.new(0, 8, 1, -44), Text = "Favorites can't be released or traded away by accident.", TextWrapped = true, TextSize = 13, NoOutline = true, TextColor3 = C(190, 196, 230) }), 13, 9)
end

local function renderBag(force)
	if not bag then
		return
	end
	local s = snap()
	local sig = #s.pets .. "|" .. table.concat(s.equipped, ",") .. "|" .. tostring(selUid) .. "|" .. page .. "|" .. s.slots
	for _, p in s.pets do
		sig ..= (p.fav and "f" or "n")
	end
	if sig == bagSig and not force then
		return
	end
	bagSig = sig
	local list = sortedPets(s)
	local pages = math.max(1, math.ceil(#list / PER_PAGE))
	page = math.clamp(page, 1, pages)
	Kit.clear(ui.grid)
	local eq = equippedSet(s)
	for i = (page - 1) * PER_PAGE + 1, math.min(#list, page * PER_PAGE) do
		local pet = list[i]
		local t = LiveUI.petTile(ui.grid, pet.id, UDim2.fromOffset(112, 128), { selected = pet.uid == selUid, equipped = eq[pet.uid], fav = pet.fav })
		t.LayoutOrder = i
		t.Activated:Connect(function()
			selUid = pet.uid
			renderBag(true)
		end)
	end
	if #list == 0 then
		Kit.fit(Kit.text(ui.grid.Parent, { Name = "Empty", Size = UDim2.new(1, -40, 0, 80), Position = UDim2.fromOffset(20, 140), Text = "No pets yet! Open the Pet Wheel from the phone." }), 26, 14)
	elseif ui.grid.Parent:FindFirstChild("Empty") then
		ui.grid.Parent.Empty:Destroy()
	end
	ui.pageLabel.Text = ("Page %d / %d"):format(page, pages)
	ui.slots.Text = ("Equipped %d / %d"):format(#s.equipped, s.slots)
	ui.count.Text = ("%d / %d pets"):format(#s.pets, PetDefs.MAX_PETS)
	renderDetail(s)
end

local function buildBag()
	bag, bagContent = LiveUI.window({ size = Vector2.new(920, 600), title = "MY PETS", color = "teal" })
	local left = make("Frame", { Size = UDim2.new(0, 610, 1, 0), BackgroundTransparency = 1 }, bagContent)
	ui.grid = make("Frame", { Size = UDim2.new(1, 0, 1, -100), Position = UDim2.fromOffset(0, 50), BackgroundTransparency = 1 }, left)
	make("UIGridLayout", { CellSize = UDim2.fromOffset(112, 128), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, ui.grid)
	ui.slots = Kit.text(left, { Size = UDim2.fromOffset(190, 36), Position = UDim2.fromOffset(4, 6), Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextSize = 24, TextColor3 = C(150, 255, 170) })
	ui.count = Kit.text(left, { Size = UDim2.fromOffset(150, 36), Position = UDim2.fromOffset(190, 6), Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextSize = 20, TextColor3 = C(200, 206, 240) })
	local best = Kit.button(left, "EQUIP BEST", UDim2.fromOffset(150, 38), "orange", function()
		LiveUI.req("petbest")
	end)
	best.Position = UDim2.new(1, -154, 0, 4)
	local prev = Kit.button(left, "<", UDim2.fromOffset(60, 40), "blue", function()
		page -= 1
		renderBag(true)
	end)
	prev.Position = UDim2.new(0, 150, 1, -46)
	local nxt = Kit.button(left, ">", UDim2.fromOffset(60, 40), "blue", function()
		page += 1
		renderBag(true)
	end)
	nxt.Position = UDim2.new(0, 400, 1, -46)
	ui.pageLabel = Kit.text(left, { Size = UDim2.fromOffset(170, 40), Position = UDim2.new(0, 220, 1, -46), Text = "", TextSize = 22 })
	ui.detail = make("Frame", { Size = UDim2.new(0, 262, 1, 0), Position = UDim2.new(1, -262, 0, 0), BackgroundColor3 = C(24, 24, 60), BorderSizePixel = 0 }, bagContent)
	Kit.corner(ui.detail, 12)
	Kit.stroke(ui.detail, 3)
	local wheelBtn = Kit.button(left, "PET WHEEL", UDim2.fromOffset(130, 40), "purple", function()
		bag.Visible = false
		LivePets.openWheel()
	end)
	wheelBtn.Position = UDim2.new(0, 4, 1, -46)
	bag:GetPropertyChangedSignal("Visible"):Connect(function()
		if bag.Visible then
			renderBag(true)
		end
	end)
end

function LivePets.openBag(pick)
	if not bag then
		buildBag()
	end
	if pick then
		selUid = pick
	end
	bag.Visible = true
	renderBag(true)
end

-- ===================== wheel =====================
local wheelId = 1
local busy = false
local wv = {}

local function oddsText(wid)
	local boost = PetDefs.Wheels[wid].boost
	local total = 0
	local w = {}
	for i, r in PetDefs.Rarities do
		w[i] = r.weight * (i >= 3 and boost or 1)
		total += w[i]
	end
	return w, total
end

local function refreshWheel()
	if not wheel then
		return
	end
	local s = snap()
	local def = PetDefs.Wheels[wheelId]
	wv.spins.Text = tostring(s.spins)
	wv.rupees.Text = LiveUI.commas(LiveUI.rupees or 0)
	local untilFree = (s.freeAt or 0) - os.time()
	wv.free.Text = untilFree <= 0 and "FREE SPIN!" or ("Free in " .. LiveUI.fmtTime(untilFree))
	Kit.recolor(wv.free, untilFree <= 0 and "green" or "grey")
	local useTicket = s.spins >= 1
	wv.one.Text = useTicket and "SPIN x1 (1 spin)" or ("SPIN x1 (" .. LiveUI.commas(def.cost) .. ")")
	wv.ten.Text = s.spins >= 10 and "SPIN x10 (10 spins)" or ("SPIN x10 (" .. LiveUI.commas(def.cost * 10) .. ")")
	local pe = PetDefs.PITY_EPIC - (s.pity.e or 0)
	local pl = PetDefs.PITY_LEGENDARY - (s.pity.l or 0)
	wv.pity.Text = ("Epic guaranteed in %d spins   |   Legendary in %d"):format(math.max(1, pe), math.max(1, pl))
	wv.pityBar.FillBar.Size = UDim2.fromScale(math.clamp((s.pity.e or 0) / PetDefs.PITY_EPIC, 0, 1), 1)
	for i, b in wv.tabs do
		b.Visible = true
	end
	local w, total = oddsText(wheelId)
	for i, r in PetDefs.Rarities do
		local chip = wv.odds[i]
		local pct = w[i] / total * 100
		chip.Text = ("%s %s%%"):format(r.word, pct >= 1 and string.format("%.0f", pct) or string.format("%.2f", pct))
	end
end

local function methodFor(count)
	local s = snap()
	if s.spins >= count then
		return "tickets"
	end
	return "rupees"
end

local function stripTile(parent, id, x)
	local t = LiveUI.petTile(parent, id, UDim2.fromOffset(112, 128), { flat = true })
	t.Position = UDim2.fromOffset(x, 0)
	t.Active = false
	return t
end

local function revealHero(result, after)
	local def = PetDefs.ById[result.id]
	local rar = PetDefs.rarity(def.rarity)
	local ov = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(8, 6, 24), BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = 40, Active = true }, wheel)
	Kit.corner(ov, 12)
	make("ImageLabel", { Size = UDim2.fromOffset(900, 900), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), BackgroundTransparency = 1, Image = Assets.get("sunburst"), ImageColor3 = rar.color, ImageTransparency = 0.45, ZIndex = 41 }, ov)
	local vp = LiveUI.viewport(ov, def, UDim2.fromOffset(380, 300), true)
	vp.AnchorPoint, vp.Position, vp.ZIndex = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 40), 43
	local nm = Kit.text(ov, { Size = UDim2.fromOffset(600, 56), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 350), Text = def.name, TextSize = 46, ZIndex = 44, Outline = 4 })
	Kit.text(ov, { Size = UDim2.fromOffset(500, 36), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 406), Text = string.upper(rar.word) .. " PET!", TextColor3 = rar.color, TextSize = 30, ZIndex = 44 })
	local y = 446
	for _, line in PetDefs.perkLines(def) do
		Kit.text(ov, { Size = UDim2.fromOffset(500, 28), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), Text = line, TextSize = 22, TextColor3 = C(150, 255, 170), ZIndex = 44 })
		y += 28
	end
	local ok = Kit.button(ov, "NICE!", UDim2.fromOffset(200, 50), "green", function()
		ov:Destroy()
		if after then
			after()
		end
	end)
	ok.AnchorPoint, ok.Position, ok.ZIndex = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -16), 44
	local idx = PetDefs.RarityIndex[def.rarity]
	local s = make("UIScale", { Scale = 0.6 }, nm)
	Kit.tween(s, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
	if idx >= 4 then
		LiveUI.flash(rar.color, 0.35, 0.8)
		UI.confetti(idx >= 6 and 160 or 80)
	end
	if idx >= 7 then
		task.spawn(function()
			for _ = 1, 4 do
				LiveUI.flash(PetDefs.Rarities[math.random(5, 8)].color, 0.5, 0.5)
				task.wait(0.35)
			end
		end)
	end
end

local function playSpin(res)
	local results = res.results
	if #results == 0 then
		return
	end
	-- the reel lands on the best result
	local best = results[1]
	for _, r in results do
		if PetDefs.RarityIndex[PetDefs.ById[r.id].rarity] > PetDefs.RarityIndex[PetDefs.ById[best.id].rarity] then
			best = r
		end
	end
	Kit.clear(wv.strip)
	local N, LAND = 40, 33
	for i = 1, N do
		local id = i == LAND and best.id or PetDefs.List[math.random(#PetDefs.List)].id
		stripTile(wv.strip, id, (i - 1) * 120)
	end
	wv.strip.Position = UDim2.fromOffset(0, 0)
	local target = -((LAND - 1) * 120 + 56) + 428
	local tw = TweenService:Create(wv.strip, TweenInfo.new(3.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(target, 0) })
	tw:Play()
	task.spawn(function()
		-- tick sounds while it slows down
		local t0 = os.clock()
		while os.clock() - t0 < 3.2 do
			UI.playSound("rbxassetid://9125402735", 0.15)
			task.wait(0.12 + (os.clock() - t0) * 0.06)
		end
	end)
	tw.Completed:Wait()
	if #results > 1 then
		-- show the whole batch as mini tiles first
		local grid = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(14, 12, 40), BackgroundTransparency = 0.05, ZIndex = 38, Active = true }, wheel)
		Kit.corner(grid, 12)
		Kit.text(grid, { Size = UDim2.new(1, 0, 0, 50), Position = UDim2.fromOffset(0, 14), Text = "YOU GOT", TextSize = 38, ZIndex = 39 })
		local holder = make("Frame", { Size = UDim2.fromOffset(640, 270), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 80), BackgroundTransparency = 1, ZIndex = 39 }, grid)
		make("UIGridLayout", { CellSize = UDim2.fromOffset(120, 128), CellPadding = UDim2.fromOffset(4, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }, holder)
		for _, r in results do
			local t = LiveUI.petTile(holder, r.id, UDim2.fromOffset(120, 128), { flat = true })
			t.ZIndex = 40
		end
		local b = Kit.button(grid, "SEE BEST PET", UDim2.fromOffset(240, 52), "green", function()
			grid:Destroy()
			revealHero(best, nil)
		end)
		b.AnchorPoint, b.Position, b.ZIndex = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -20), 40
	else
		revealHero(best, nil)
	end
end

local function buildWheel()
	wheel, wheelContent = LiveUI.window({ size = Vector2.new(900, 620), title = "PET WHEEL", color = "purple" })
	wv.tabs = {}
	for i, w in PetDefs.Wheels do
		local b = Kit.button(wheelContent, w.name, UDim2.fromOffset(184, 44), w.color, function()
			wheelId = i
			refreshWheel()
			for j, tb in wv.tabs do
				tb.Size = UDim2.fromOffset(184, j == i and 50 or 40)
			end
		end)
		b.Position = UDim2.fromOffset((i - 1) * 194 + 4, 0)
		wv.tabs[i] = b
	end
	wv.spinsChip, wv.spins = Kit.chip(wheelContent, nil, "SPINS", "0", UDim2.fromOffset(130, 36))
	wv.spinsChip.Position = UDim2.new(1, -300, 0, 4)
	wv.rupChip, wv.rupees = Kit.chip(wheelContent, "item:rupees", "₹", "0", UDim2.fromOffset(160, 36))
	wv.rupChip.Position = UDim2.new(1, -170, 0, 4)
	wv.reel = make("Frame", { Size = UDim2.new(1, -16, 0, 140), Position = UDim2.fromOffset(8, 66), BackgroundColor3 = C(12, 10, 34), ClipsDescendants = true, BorderSizePixel = 0 }, wheelContent)
	Kit.corner(wv.reel, 12)
	Kit.stroke(wv.reel, 4)
	wv.strip = make("Frame", { Size = UDim2.fromOffset(40 * 120, 128), Position = UDim2.fromOffset(0, 6), BackgroundTransparency = 1 }, wv.reel)
	local marker = make("Frame", { Size = UDim2.new(0, 6, 1, 0), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), BackgroundColor3 = C(255, 230, 80), BorderSizePixel = 0, ZIndex = 6 }, wv.reel)
	Kit.stroke(marker, 2)
	-- idle strip so the reel is never empty
	for i = 1, 8 do
		stripTile(wv.strip, PetDefs.List[(i * 5) % #PetDefs.List + 1].id, (i - 1) * 120)
	end
	-- odds chips
	wv.odds = {}
	for i, r in PetDefs.Rarities do
		local chip = Kit.button(wheelContent, r.word, UDim2.fromOffset(100, 28), r.color, function() end)
		chip.AutoButtonColor = false
		chip.Position = UDim2.fromOffset(((i - 1) % 4) * 106 + 4, 224 + math.floor((i - 1) / 4) * 34)
		chip.TextSize = 12
		chip.Label.TextSize = 12
		wv.odds[i] = chip
	end
	wv.pity = Kit.text(wheelContent, { Size = UDim2.fromOffset(430, 28), Position = UDim2.fromOffset(440, 222), Text = "", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(255, 230, 150) })
	wv.pityBarBack, wv.pityBar = Kit.bar(wheelContent, UDim2.fromOffset(420, 20), "purple")
	wv.pityBar = wv.pityBarBack
	wv.pityBarBack.Position = UDim2.fromOffset(440, 254)
	local perks = Kit.text(wheelContent, { Size = UDim2.new(1, -16, 0, 90), Position = UDim2.fromOffset(8, 300), Text = "Pets give permanent perks: more rupees, luck, speed, XP and damage. Equip 3 pets (6 with the pass). Higher wheels have better odds for Rare and above. Duplicates are fine: extra copies trade well!", TextSize = 18, TextWrapped = true, TextColor3 = C(210, 214, 240), NoOutline = true })
	Kit.fit(perks, 18, 11)
	local function doSpin(count)
		if busy then
			return
		end
		busy = true
		LiveUI.req("petspin", wheelId, count, methodFor(count))
		task.delay(6, function()
			busy = false
		end)
	end
	wv.one = Kit.button(wheelContent, "", UDim2.fromOffset(250, 66), "green", function()
		doSpin(1)
	end)
	wv.one.Position = UDim2.new(0, 8, 1, -86)
	Kit.pulse(wv.one)
	wv.ten = Kit.button(wheelContent, "", UDim2.fromOffset(250, 66), "orange", function()
		doSpin(10)
	end)
	wv.ten.Position = UDim2.new(0, 268, 1, -86)
	wv.free = Kit.button(wheelContent, "", UDim2.fromOffset(250, 66), "grey", function()
		if busy then
			return
		end
		busy = true
		LiveUI.req("petspin", 1, 1, "free")
		task.delay(6, function()
			busy = false
		end)
	end)
	wv.free.Position = UDim2.new(1, -258, 1, -86)
	wheel:GetPropertyChangedSignal("Visible"):Connect(refreshWheel)
	task.spawn(function()
		while true do
			task.wait(1)
			if wheel and wheel.Visible then
				refreshWheel()
			end
		end
	end)
end

function LivePets.openWheel(id)
	if not wheel then
		buildWheel()
	end
	wheelId = id or wheelId
	wheel.Visible = true
	refreshWheel()
end

LiveUI.on("spinres", function(res)
	if not wheel then
		buildWheel()
	end
	wheel.Visible = true
	wheelId = res.wheel or wheelId
	task.spawn(function()
		playSpin(res)
		busy = false
		refreshWheel()
	end)
end)

LiveUI.onSnap(function()
	if bag and bag.Visible then
		renderBag(false)
	end
	if wheel and wheel.Visible then
		refreshWheel()
	end
end)

-- ===================== apps / HUD =====================
LiveUI.addApp({ id = "pets", name = "Pets", color = "teal", open = function()
	LivePets.openBag()
end, badge = function(s)
	return #s.pets > 0 and #s.equipped == 0
end })
LiveUI.addApp({ id = "wheel", name = "Pet Spin", color = "purple", open = function()
	LivePets.openWheel()
end, badge = function(s)
	return s.spins > 0 or (s.freeAt or 0) <= os.time()
end })

-- HUD button + key
local hud = UI.addAction("Pets (N)", function()
	if bag and bag.Visible then
		bag.Visible = false
	else
		LivePets.openBag()
	end
end, "teal")
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.N then
		if bag and bag.Visible then
			bag.Visible = false
		else
			LivePets.openBag()
		end
	end
end)

-- spin goal pill: "one more spin to Epic" nudges
local pill = make("Frame", { Name = "GoalPill", Size = UDim2.fromOffset(300, 30), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 74), BackgroundColor3 = C(24, 20, 60), BackgroundTransparency = 0.15, Visible = false, BorderSizePixel = 0 }, LiveUI.gui)
Kit.corner(pill, UDim.new(0.5, 0))
Kit.stroke(pill, 2.5)
local pillText = Kit.fit(Kit.text(pill, { Size = UDim2.new(1, -16, 1, -4), Position = UDim2.fromOffset(8, 0), Text = "" }), 17, 9)
LiveUI.onSnap(function(s)
	local left = PetDefs.PITY_EPIC - (s.pity.e or 0)
	local show = s.spins > 0 and left <= 3
	pill.Visible = show
	if show then
		pillText.Text = left <= 1 and "Your next pet spin is EPIC or better!" or ("%d more spins to a guaranteed EPIC pet"):format(left)
	end
end)

LiveUI.on("demo", function(d)
	LiveUI.hideHud(false) -- a new demo always brings the HUD (and the dealer windows) back first
	if d.what == "pets" then
		LiveUI.req("petbest")
		task.wait(0.6)
		LivePets.openBag()
		if d.show then
			task.wait(1)
			LiveUI.hideHud(true)
			task.delay(20, function()
				LiveUI.hideHud(false)
			end)
		end
	elseif d.what == "petspin" then
		LivePets.openWheel(2)
	end
end)

LivePets.hud = hud
return LivePets
