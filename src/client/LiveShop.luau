-- Shop (boosts, passes, style), starter pack popup, Diwali sale timer, offline-earnings popup, gift popups.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LC = require(ReplicatedStorage.Shared.LiveConfig)
local PetDefs = require(ReplicatedStorage.Shared.PetDefs)
local LiveUI = require(script.Parent.LiveUI)
local Kit = require(script.Parent.Kit)
local UI = require(script.Parent.UI)
local Assets = require(ReplicatedStorage.Shared.Assets)

local make = Kit.make
local C = Color3.fromRGB

local LiveShop = {}
local shop, shopContent, list
local tab = "boost"
local sig = ""

local function snap()
	return LiveUI.snap
end

local function robux(n)
	return "R$ " .. n
end

local function row(title, desc, btnText, btnColor, onClick, opts)
	opts = opts or {}
	local h = opts.h or 66
	local r = Kit.row(list, UDim2.new(1, -12, 0, h))
	if opts.hot then
		Kit.stroke(r, 4).Color = C(255, 214, 60)
	end
	-- art plate: glossy icon on a glow, same look as the spin reveal tiles
	local art = opts.icon and Assets.icon(opts.icon)
	local x = 12
	if art then
		local pl = h - 12
		local plate = make("Frame", { Size = UDim2.fromOffset(pl, pl), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = opts.plate or C(70, 60, 130), BorderSizePixel = 0 }, r)
		Kit.corner(plate, 12)
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), C(150, 140, 190)) }, plate)
		Kit.stroke(plate, 2)
		make("ImageLabel", { Size = UDim2.fromScale(1.25, 1.25), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Image = Assets.get("glow_soft"), ImageColor3 = opts.glow or C(255, 214, 90), ImageTransparency = 0.55 }, plate)
		make("ImageLabel", { Size = UDim2.fromScale(0.9, 0.9), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Image = art, ScaleType = Enum.ScaleType.Fit, ZIndex = 2 }, plate)
		x = pl + 16
	end
	Kit.fit(Kit.text(r, { Size = UDim2.new(1, -(x + 218), 0, 28), Position = UDim2.fromOffset(x, 4), Text = title, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = opts.titleColor or Color3.new(1, 1, 1) }), 24, 12)
	Kit.fit(Kit.text(r, { Size = UDim2.new(1, -(x + 218), 0, h - 36), Position = UDim2.fromOffset(x, 32), Text = desc or "", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(200, 206, 240), NoOutline = true, TextWrapped = true }), 15, 9)
	local b = Kit.button(r, btnText, UDim2.fromOffset(200, 46), btnColor, onClick)
	b.AnchorPoint, b.Position = Vector2.new(1, 0.5), UDim2.new(1, -8, 0.5, 0)
	return r, b
end

local function buyProd(key, extra)
	return function()
		LiveUI.req("buyprod", key, extra)
	end
end

local function render()
	if not shop then
		return
	end
	local s = snap()
	if not s then
		return
	end
	Kit.clear(list)
	local shopInfo = s.shop or {}
	if tab == "boost" then
		if s.offline and s.offline > 0 then
			row("Offline earnings waiting", LiveUI.commas(s.offline) .. " rupees from your gadgets", "COLLECT", "green", function()
				LiveUI.req("offcollect")
			end, { hot = true })
		end
		local dw = LC.DIWALI
		if not shopInfo.diwaliBought then
			local left = (shopInfo.diwaliEnd or 0) - os.time()
			row("DIWALI DHAMAKA  " .. LiveUI.fmtTime(left), ("%s rupees + %d pet spins + %d luck potions + Fiery Cow pet"):format(LiveUI.commas(dw.rupees), dw.spins, dw.luck), robux(LC.Products.diwali_bundle.price), "red", buyProd("diwali_bundle"), { hot = true, h = 84, icon = "product:diwali_bundle", titleColor = C(255, 220, 90) })
		end
		if s.starter ~= 2 then
			row("Starter Pack", ("%s rupees, %d pet spins, a Luck Potion and a Honey Monkey pet"):format(LiveUI.commas(LC.STARTER.rupees), LC.STARTER.spins), robux(LC.Products.starter_pack.price), "orange", buyProd("starter_pack"), { hot = true, h = 78, icon = "product:starter_pack" })
		end
		for _, k in { "luck_potion", "aura_boost", "revive", "spins_5", "spins_25", "rupees_s", "rupees_m", "rupees_l", "season_tier" } do
			local d = LC.Products[k]
			local desc = ({
				luck_potion = "Doubles rare luck for 10 minutes", aura_boost = "+1 aura tier for 10 minutes", revive = "Stand up instantly, full health",
				spins_5 = "Five spins on the pet wheel", spins_25 = "Twenty-five spins on the pet wheel", rupees_s = LiveUI.commas(d.rupees or 0) .. " rupees",
				rupees_m = LiveUI.commas(d.rupees or 0) .. " rupees", rupees_l = LiveUI.commas(d.rupees or 0) .. " rupees", season_tier = "Jump one tier on the Season pass",
			})[k]
			row(d.name, desc, robux(d.price), "blue", buyProd(k), { h = 72, icon = "product:" .. k })
		end
	elseif tab == "pass" then
		for _, key in { "double_cash", "season_pass", "pet_slots", "lucky_spin", "auto_collect", "vip_cart" } do
			local d = LC.Passes[key]
			local owned = s.passes[key]
			row(d.name, d.desc, owned and "OWNED" or robux(d.price), owned and "grey" or d.color, function()
				if not owned then
					LiveUI.req("buypass", key)
				end
			end, { h = 78, icon = "pass:" .. key })
		end
	elseif tab == "style" then
		local kinds = { trail = "Trails", color = "Name colors", hat = "Hats", emotes = "Emote packs" }
		for _, kind in { "trail", "color", "hat", "emotes" } do
			Kit.fit(Kit.text(list, { Size = UDim2.new(1, -12, 0, 30), Text = kinds[kind], TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(255, 214, 60) }), 24, 12)
			for _, d in LC.Cosmetics do
				if d.kind == kind then
					local owned = s.cosm.owned[d.id]
					local on = s.cosm[kind] == d.id
					local text, color
					if owned then
						text, color = on and "WEARING" or "WEAR", on and "grey" or "green"
					elseif d.price.rupees then
						text, color = LiveUI.commas(d.price.rupees), "yellow"
					elseif d.price.tier then
						text, color = robux(LC.Products["premium_" .. string.lower(d.price.tier)].price), "pink"
					else
						text, color = "SEASON", "purple"
					end
					row(d.name, d.lines and table.concat(d.lines, ", ") or "", text, color, function()
						if owned then
							LiveUI.req("cosequip", on and "" or d.id, kind)
						else
							LiveUI.req("cosbuy", d.id)
						end
					end, { h = 66, icon = "cosmetic:" .. d.id })
				end
			end
		end
	elseif tab == "gift" then
		local any = false
		for _, pl in game:GetService("Players"):GetPlayers() do
			if pl ~= game:GetService("Players").LocalPlayer then
				any = true
				row("Gift " .. LC.GIFT_SPINS .. " pet spins to " .. pl.DisplayName, "They get a big surprise pop-up!", robux(LC.Products.gift_spin.price), "pink", buyProd("gift_spin", pl.UserId))
			end
		end
		if not any then
			Kit.fit(Kit.text(list, { Size = UDim2.new(1, -12, 0, 80), Text = "Nobody else is here yet. Invite a friend!" }), 24, 12)
		end
	end
end

local function build()
	shop, shopContent = LiveUI.window({ size = Vector2.new(820, 600), title = "SHOP", color = "yellow" })
	local tabs = { { "boost", "Boosts" }, { "pass", "Passes" }, { "style", "Style" }, { "gift", "Gifts" } }
	local btns = {}
	for i, t in tabs do
		local b = Kit.button(shopContent, t[2], UDim2.fromOffset(190, 42), "blue", function()
			tab = t[1]
			for _, tb in btns do
				Kit.recolor(tb, "blue")
			end
			Kit.recolor(btns[t[1]], "orange")
			render()
		end)
		b.Position = UDim2.fromOffset((i - 1) * 200 + 4, 0)
		btns[t[1]] = b
	end
	Kit.recolor(btns.boost, "orange")
	list = Kit.scroller(shopContent, UDim2.new(1, 0, 1, -52), UDim2.fromOffset(0, 52), nil, 8)
	shop:GetPropertyChangedSignal("Visible"):Connect(function()
		if shop.Visible then
			render()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			if shop.Visible and tab == "boost" then
				local s = snap()
				if s and s.shop and not s.shop.diwaliBought then
					render()
				end
			end
		end
	end)
end

function LiveShop.open(which)
	if not shop then
		build()
	end
	tab = which or tab
	shop.Visible = true
	render()
end

LiveUI.onSnap(function(s)
	if shop and shop.Visible then
		local sg = tostring(#(s.cosm.owned and {} or {})) .. s.cosm.trail .. s.cosm.hat .. s.cosm.color .. s.cosm.emotes .. s.spins .. tostring(s.offline) .. tostring(s.starter)
		for k, v in s.passes do
			sg ..= k .. tostring(v)
		end
		for k in s.cosm.owned do
			sg ..= k
		end
		if sg ~= sig then
			sig = sg
			render()
		end
	end
end)

LiveUI.addApp({ id = "shop", name = "Shop", color = "yellow", open = function()
	LiveShop.open("boost")
end, badge = function(s)
	return (s.offline or 0) > 0 or (s.shop and not s.shop.diwaliBought)
end })

-- ===== starter pack popup (once, after the tutorial)
local starterShown = false
local function showStarter()
	do
		local f, content = LiveUI.window({ size = Vector2.new(560, 420), title = "STARTER PACK", color = "orange" })
		Kit.fit(Kit.text(content, { Size = UDim2.new(1, 0, 0, 40), Text = "Welcome, hustler! One-time deal:", TextColor3 = C(255, 230, 150) }), 26, 12)
		local lines = {
			LiveUI.commas(LC.STARTER.rupees) .. " rupees",
			LC.STARTER.spins .. " pet spins",
			"1 Luck Potion",
			"Honey Monkey pet (Rare)",
		}
		for i, l in lines do
			local r = Kit.row(content, UDim2.new(1, -40, 0, 40))
			r.Position = UDim2.fromOffset(20, 50 + (i - 1) * 46)
			Kit.fit(Kit.text(r, { Size = UDim2.new(1, -20, 1, -4), Position = UDim2.fromOffset(10, 0), Text = l, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C(150, 255, 170) }), 24, 12)
		end
		local buy = Kit.button(content, "GET IT  " .. robux(LC.Products.starter_pack.price), UDim2.fromOffset(300, 56), "green", function()
			LiveUI.req("buyprod", "starter_pack")
			f.Visible = false
		end)
		buy.AnchorPoint, buy.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -50)
		Kit.pulse(buy)
		local no = Kit.button(content, "Maybe later", UDim2.fromOffset(160, 36), "grey", function()
			f.Visible = false
		end)
		no.AnchorPoint, no.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, 0)
		f.Visible = true
		LiveUI.req("starterseen")
	end
end
LiveUI.onSnap(function(s)
	if starterShown or not s.shop or not s.shop.starterReady then
		return
	end
	starterShown = true
	task.delay(3, showStarter)
end)

-- ===== offline earnings popup
local offlineShown = false
local function offlinePopup(s)
	local f, content = LiveUI.window({ size = Vector2.new(560, 440), title = "WELCOME BACK!", color = "green" })
	Kit.fit(Kit.text(content, { Size = UDim2.new(1, 0, 0, 44), Text = "Your gadgets kept earning while you were away:", TextWrapped = true }), 24, 12)
	Kit.text(content, { Size = UDim2.new(1, 0, 0, 80), Position = UDim2.fromOffset(0, 56), Text = LiveUI.commas(s.offline), TextSize = 70, TextColor3 = C(255, 230, 90), Outline = 4 })
	if s.shop and s.shop.returnGift then
		Kit.fit(Kit.text(content, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 140), Text = "Missed you! Bonus: 5,000 rupees, 3 pet spins, Luck Potion", TextColor3 = C(255, 170, 230), TextWrapped = true }), 22, 11)
	end
	local one = Kit.button(content, "COLLECT", UDim2.fromOffset(240, 60), "green", function()
		LiveUI.req("offcollect")
		f.Visible = false
	end)
	one.Position = UDim2.new(0, 10, 1, -150)
	local two = Kit.button(content, "COLLECT 2x  " .. robux(LC.Products.offline_x2.price), UDim2.fromOffset(250, 60), "orange", function()
		LiveUI.req("buyprod", "offline_x2")
		f.Visible = false
	end)
	two.Position = UDim2.new(1, -260, 1, -150)
	Kit.pulse(two)
	if s.passes.auto_collect then
		Kit.fit(Kit.text(content, { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 1, -76), Text = "Auto-Collect pass: always paid 2x" }), 18, 10)
	end
	f.Visible = true
end
LiveUI.onSnap(function(s)
	if not offlineShown and (s.offline or 0) > 0 and not s.passes.auto_collect then
		offlineShown = true
		task.delay(4, function()
			offlinePopup(LiveUI.snap)
		end)
	end
end)

-- ===== gift received
LiveUI.on("gift", function(d)
	local f, content = LiveUI.window({ size = Vector2.new(480, 320), title = "A GIFT!", color = "pink" })
	Kit.fit(Kit.text(content, { Size = UDim2.new(1, 0, 0, 70), Position = UDim2.fromOffset(0, 10), Text = d.from .. " sent you " .. d.n .. " pet spins!", TextWrapped = true }), 34, 14)
	local b = Kit.button(content, "YAY!", UDim2.fromOffset(200, 56), "green", function()
		f.Visible = false
	end)
	b.AnchorPoint, b.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -10)
	f.Visible = true
	UI.confetti(90)
end)

LiveUI.on("demo", function(d)
	if d.what == "shop" then
		LiveShop.open("boost")
	elseif d.what == "starter" then
		showStarter()
	elseif d.what == "offline" then
		offlinePopup(LiveUI.snap or { offline = 12000, passes = {}, shop = { returnGift = true } })
	end
end)

return LiveShop
