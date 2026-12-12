-- Monetization: game passes, developer products, receipts, cosmetics, starter pack, Diwali sale, gifts, offline popup.
-- Ids live in LiveConfig (0 = not created yet: shows "coming soon" in the live game, grants directly in Studio for testing).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local R = require(ReplicatedStorage.Shared.Remotes)
local LC = require(ReplicatedStorage.Shared.LiveConfig)
local PetDefs = require(ReplicatedStorage.Shared.PetDefs)
local Net = require(ReplicatedStorage.Shared.Net)
local State = require(script.Parent.State)
local LD = require(script.Parent.LiveData)

local Shop = {}
local GREEN, AMBER = Color3.fromRGB(180, 255, 190), Color3.fromRGB(255, 200, 120)
local pending = {} -- [Player] = { cosmetic = id, gift = userId }

local function cycle()
	return os.time() // (LC.DIWALI.cycleHours * 3600)
end

local function applyCosmetics(player)
	local l = LD.get(player)
	if not l then
		return
	end
	player:SetAttribute("Trail", l.cosm.trail ~= "" and l.cosm.trail or nil)
	player:SetAttribute("Hat", l.cosm.hat ~= "" and l.cosm.hat or nil)
	player:SetAttribute("NameColor", l.cosm.color ~= "" and l.cosm.color or nil)
end
Shop.applyCosmetics = applyCosmetics

local function applyAura(player)
	local p, l = State.get(player), LD.get(player)
	if not p or not l then
		return
	end
	local t = p.auraTier or 0
	if l.auraUntil > os.time() then
		t = math.min(5, t + 1)
	end
	player:SetAttribute("AuraTier", t)
end

local function revive(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	if hum.Health <= 0 then
		player:LoadCharacter()
		return
	end
	hum.Health = hum.MaxHealth
	local ok, Combat = pcall(require, script.Parent.Combat)
	if ok and Combat.stun then
		pcall(Combat.stun, player, 0)
	end
end

local function bundle(player, b)
	State.addRupees(player, b.rupees)
	LD.addSpins(player, b.spins)
	LD.addLuckPotion(player, b.luck)
	if b.pet then
		LD.addPet(player, b.pet, "bundle")
	end
end

function Shop.collectOffline(player, mult)
	local l = LD.get(player)
	if not l or l.offline <= 0 then
		return
	end
	local amt = l.offline * mult
	l.offline = 0
	State.addRupees(player, amt)
	if l.returnGift then
		l.returnGift = false
		State.addRupees(player, 5000)
		LD.addSpins(player, 3)
		LD.addLuckPotion(player, 1)
		State.notify(player, "Welcome back gift: 5,000 rupees, 3 pet spins and a Luck Potion!", GREEN)
	end
	State.notify(player, "Collected " .. amt .. " rupees of offline earnings" .. (mult > 1 and " (2x)!" or "."), GREEN)
	LD.dirty(player)
end

-- called by Main when a player joins with offline earnings
function Shop.offline(player, amount, awaySecs)
	local l = LD.get(player)
	if not l then
		return
	end
	l.offline += amount
	if awaySecs >= 3 * 86400 then
		l.returnGift = true
	end
	if (amount > 0 or l.returnGift) and LD.hasPass(player, "auto_collect") then
		Shop.collectOffline(player, 2)
	end
	LD.dirty(player)
end

local grants = {}
function grants.rupees(player, d)
	State.addRupees(player, d.rupees)
	State.notify(player, "+" .. d.rupees .. " rupees!", GREEN)
end
function grants.spins(player, d)
	LD.addSpins(player, d.spins)
	State.notify(player, "+" .. d.spins .. " pet spins!", GREEN)
end

local function grantProduct(player, key, ctx)
	local d = LC.Products[key]
	local l = LD.get(player)
	if not d or not l then
		return false
	end
	if d.rupees then
		grants.rupees(player, d)
	elseif d.spins then
		grants.spins(player, d)
	elseif key == "revive" then
		revive(player)
	elseif key == "aura_boost" then
		l.auraUntil = math.max(l.auraUntil, os.time()) + LC.AURA_BOOST_SECS
		applyAura(player)
		State.notify(player, "Aura Boost! +1 aura tier for 10 minutes.", GREEN)
	elseif key == "luck_potion" then
		LD.addLuckPotion(player, 1)
	elseif key == "starter_pack" then
		l.starter = 2
		bundle(player, LC.STARTER)
		R.Announce:FireAllClients(player.DisplayName .. " grabbed the Starter Pack!", "funny")
	elseif key == "diwali_bundle" then
		l.diwali = cycle()
		bundle(player, LC.DIWALI)
	elseif key == "offline_x2" then
		Shop.collectOffline(player, 2)
	elseif key == "gift_spin" then
		local target = ctx and ctx.gift and Players:GetPlayerByUserId(ctx.gift)
		if target and LD.get(target) then
			LD.addSpins(target, LC.GIFT_SPINS)
			Net.push(target, "gift", { from = player.DisplayName, n = LC.GIFT_SPINS })
			R.Announce:FireAllClients(("%s gifted %d pet spins to %s!"):format(player.DisplayName, LC.GIFT_SPINS, target.DisplayName), "funny")
			State.notify(player, "Gift delivered to " .. target.DisplayName .. "!", GREEN)
		else
			LD.addSpins(player, LC.GIFT_SPINS) -- friend left: keep the spins yourself
			State.notify(player, "Your friend left, so you kept the spins.", AMBER)
		end
	elseif key == "season_tier" then
		if LD.seasonSkip then
			LD.seasonSkip(player)
		end
	elseif string.sub(key, 1, 8) == "premium_" then
		local cid = ctx and ctx.cosmetic
		if cid and LC.CosmeticById[cid] then
			l.cosm.owned[cid] = true
			State.notify(player, "Unlocked " .. LC.CosmeticById[cid].name .. "!", GREEN)
		end
	end
	LD.recalc(player)
	LD.dirty(player)
	return true
end
Shop.grantProduct = grantProduct

local function buyProduct(player, key, ctx)
	local d = LC.Products[key]
	if not d then
		return
	end
	pending[player] = ctx
	if d.id == 0 then
		if RunService:IsStudio() then
			grantProduct(player, key, ctx)
		else
			State.notify(player, d.name .. " is coming soon!", AMBER)
		end
		return
	end
	MarketplaceService:PromptProductPurchase(player, d.id)
end

local function prodByIdNumber(id)
	for key, d in LC.Products do
		if d.id ~= 0 and d.id == id then
			return key
		end
	end
end

function Shop.init()
	-- passes owned at join
	local function check(player)
		task.spawn(function()
			local owned = {}
			for key, d in LC.Passes do
				if d.id ~= 0 then
					local ok, has = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, d.id)
					if ok and has then
						owned[key] = true
					end
				end
			end
			LD.passes[player] = owned
			-- friends in server
			LD.recalc(player)
			LD.dirty(player)
		end)
	end
	local function friendsScan(player)
		task.spawn(function()
			local n = 0
			for _, other in Players:GetPlayers() do
				if other ~= player then
					local ok, f = pcall(player.IsFriendsWith, player, other.UserId)
					if ok and f then
						n += 1
					end
				end
			end
			LD.friends[player] = n
			LD.recalc(player)
			LD.dirty(player)
		end)
	end
	Shop.onJoin = function(player)
		if not LD.ensure(player) then
			return
		end
		LD.passes[player] = LD.passes[player] or {}
		check(player)
		applyCosmetics(player)
		applyAura(player)
		LD.recalc(player)
		friendsScan(player)
		for _, other in Players:GetPlayers() do
			if other ~= player then
				friendsScan(other)
			end
		end
	end
	Players.PlayerRemoving:Connect(function(pl)
		pending[pl] = nil
		task.delay(1, function()
			for _, other in Players:GetPlayers() do
				friendsScan(other)
			end
		end)
	end)

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, id, purchased)
		if not purchased then
			return
		end
		for key, d in LC.Passes do
			if d.id == id then
				LD.passes[player] = LD.passes[player] or {}
				LD.passes[player][key] = true
				LD.recalc(player)
				LD.dirty(player)
				State.notify(player, "Thanks! " .. d.name .. " unlocked!", GREEN)
				if key == "season_pass" and LD.dirty then
					LD.dirty(player)
				end
			end
		end
	end)

	MarketplaceService.ProcessReceipt = function(info)
		local player = Players:GetPlayerByUserId(info.PlayerId)
		if not player then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local l = LD.get(player)
		if not l then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		l.receipts = l.receipts or {}
		local rid = tostring(info.PurchaseId)
		if table.find(l.receipts, rid) then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		local key = prodByIdNumber(info.ProductId)
		if not key then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local ok = pcall(grantProduct, player, key, pending[player])
		if not ok then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		table.insert(l.receipts, rid)
		if #l.receipts > 60 then
			table.remove(l.receipts, 1)
		end
		pending[player] = nil
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	Net.on("buypass", function(player, key)
		local d = type(key) == "string" and LC.Passes[key]
		if not d or LD.hasPass(player, key) then
			return
		end
		if d.id == 0 then
			if RunService:IsStudio() then
				LD.get(player).testPasses[key] = true
				LD.recalc(player)
				LD.dirty(player)
				State.notify(player, "Studio test: " .. d.name .. " granted.", GREEN)
			else
				State.notify(player, d.name .. " is coming soon!", AMBER)
			end
			return
		end
		MarketplaceService:PromptGamePassPurchase(player, d.id)
	end)

	Net.on("buyprod", function(player, key, extra)
		if type(key) ~= "string" then
			return
		end
		local l = LD.get(player)
		if key == "starter_pack" and l.starter == 2 then
			return
		end
		if key == "diwali_bundle" and l.diwali == cycle() then
			return
		end
		if key == "gift_spin" then
			local tid = tonumber(extra)
			local target = tid and Players:GetPlayerByUserId(tid)
			if not target or target == player then
				State.notify(player, "Pick a friend in this server to gift.", AMBER)
				return
			end
			buyProduct(player, key, { gift = tid })
		else
			buyProduct(player, key, nil)
		end
	end)

	Net.on("starterseen", function(player)
		local l = LD.get(player)
		if l and l.starter == 0 then
			l.starter = 1
			LD.dirty(player)
		end
	end)

	Net.on("offcollect", function(player)
		Shop.collectOffline(player, 1)
	end)

	Net.on("cosbuy", function(player, id)
		local def = type(id) == "string" and LC.CosmeticById[id]
		local l = LD.get(player)
		if not def or not l or l.cosm.owned[id] then
			return
		end
		if def.price.rupees then
			if State.spend(player, def.price.rupees) then
				l.cosm.owned[id] = true
				State.notify(player, "Bought " .. def.name .. "!", GREEN)
				LD.dirty(player)
			else
				State.notify(player, "Needs " .. def.price.rupees .. " rupees.", AMBER)
			end
		elseif def.price.tier then
			buyProduct(player, "premium_" .. string.lower(def.price.tier), { cosmetic = id })
		else
			State.notify(player, "Earned in the Season pass.", AMBER)
		end
	end)

	Net.on("cosequip", function(player, id, kind)
		local l = LD.get(player)
		if not l then
			return
		end
		if id == "" or id == nil then
			if kind == "trail" or kind == "hat" or kind == "color" or kind == "emotes" then
				l.cosm[kind] = ""
			end
		else
			local def = LC.CosmeticById[id]
			if not def or not l.cosm.owned[id] then
				return
			end
			l.cosm[def.kind] = id
		end
		applyCosmetics(player)
		LD.dirty(player)
	end)

	local lastEmote = {}
	Net.on("emote", function(player, idx)
		local l = LD.get(player)
		local pack = l and LC.CosmeticById[l.cosm.emotes]
		idx = math.floor(tonumber(idx) or 0)
		if not pack or not pack.lines[idx] or os.clock() - (lastEmote[player] or 0) < 2 then
			return
		end
		lastEmote[player] = os.clock()
		player:SetAttribute("Emote", pack.lines[idx] .. "|" .. math.floor(os.clock() * 10))
	end)

	LD.extraSnap.shop = function(player, p, l)
		return {
			diwaliEnd = (cycle() + 1) * LC.DIWALI.cycleHours * 3600,
			diwaliBought = l.diwali == cycle(),
			returnGift = l.returnGift == true,
			starterReady = (p.tutorial or 1) >= 6 and l.starter == 0,
			now = os.time(),
		}
	end

	-- aura boost expiry
	task.spawn(function()
		while true do
			task.wait(5)
			for _, pl in Players:GetPlayers() do
				local l = LD.get(pl)
				if l and l.auraUntil > 0 and l.auraUntil <= os.time() then
					l.auraUntil = 0
					applyAura(pl)
					LD.dirty(pl)
				end
				if l and l.luckUntil > 0 and l.luckUntil <= os.time() then
					l.luckUntil = 0
					LD.recalc(pl)
					LD.dirty(pl)
				end
			end
		end
	end)
end

return Shop
