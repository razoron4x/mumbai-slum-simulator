-- Builds NPC bodies from REAL catalog items (hair, beards, turbans, clothes in shared/Catalog.luau)
-- instead of plain Parts. Each role keeps a small pool of "archetype" characters that are built once
-- via HumanoidDescription and then cloned, so hundreds of NPCs stay cheap and catalog calls are rare.
-- If a catalog call fails (offline Studio, bad ID) get() returns nil and Util falls back to Looks.dress.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Looks = require(script.Parent.Looks)
local Skins = require(script.Parent.Skins)

local Avatars = {}

local POOL_SIZE = 10 -- distinct archetypes per role; clones are then recolored/rescaled
local pools = {} -- [role] = { models }
local building = {} -- [role] = true while a build is in flight
local bodyDesc -- cached base HumanoidDescription (body only)
local failures = 0

local function pick(t)
	return t[math.random(#t)]
end
local function chance(p)
	return math.random() < p
end

local function baseDescription()
	if bodyDesc then
		return bodyDesc:Clone()
	end
	local desc
	local first = Players:GetPlayers()[1]
	if first then
		pcall(function()
			desc = Players:GetHumanoidDescriptionFromUserId(first.UserId)
		end)
	end
	desc = desc or Instance.new("HumanoidDescription")
	for _, prop in { "HatAccessory", "HairAccessory", "FaceAccessory", "NeckAccessory", "ShouldersAccessory", "FrontAccessory", "BackAccessory", "WaistAccessory" } do
		desc[prop] = ""
	end
	desc.Shirt, desc.Pants, desc.GraphicTShirt, desc.Face = 0, 0, 0, 0
	desc:SetAccessories({}, true)
	for _, anim in { "ClimbAnimation", "FallAnimation", "IdleAnimation", "JumpAnimation", "RunAnimation", "SwimAnimation", "WalkAnimation" } do
		desc[anim] = 0
	end
	bodyDesc = desc
	return desc:Clone()
end

-- Turn a Looks config into a list of accessory entries + classic clothes
local function chooseAssets(cfg)
	local acc = {}
	local function add(kind, id)
		if id then
			table.insert(acc, { AssetId = id, AccessoryType = kind, IsLayered = false })
		end
	end
	local old = cfg.hairColor and cfg.hairColor.R > 0.35 and cfg.hairColor.B > 0.35
	if cfg.hair == "short" then
		add(Enum.AccessoryType.Hair, old and pick(Catalog.HairOldGray) or pick(Catalog.HairShort))
	elseif cfg.hair == "long" then
		add(Enum.AccessoryType.Hair, pick(Catalog.HairLong))
	elseif cfg.hair == "bun" then
		add(Enum.AccessoryType.Hair, pick(Catalog.HairBun))
	elseif cfg.hair == "dreads" then
		add(Enum.AccessoryType.Hair, pick(Catalog.HairDreads))
	elseif cfg.hair == "bald" and chance(0.5) then
		add(Enum.AccessoryType.Hair, pick(Catalog.HairOldBlack)) -- balding uncle
	end
	if cfg.beard == "stubble" then
		add(Enum.AccessoryType.Face, pick(Catalog.BeardStubble))
	elseif cfg.beard == "mustache" then
		add(Enum.AccessoryType.Face, pick(Catalog.Mustache))
	elseif cfg.beard == "full" then
		add(Enum.AccessoryType.Face, pick(Catalog.BeardFull))
	elseif cfg.beard == "big" then
		add(Enum.AccessoryType.Face, pick(Catalog.BeardBig))
	elseif cfg.beard == "long" then
		add(Enum.AccessoryType.Face, pick(Catalog.BeardLong))
	end
	local skins = cfg.skins or {} -- equipped wardrobe items are built by Skins, not from random catalog items
	if skins.head then
		-- no random hat over the player's own headwear
	elseif cfg.head == "turban" then
		add(Enum.AccessoryType.Hat, pick(Catalog.Turbans))
	elseif cfg.head == "cap" then
		add(Enum.AccessoryType.Hat, pick(Catalog.Caps))
	end
	if Skins.hasGlasses(skins) then
		-- Skins draws the equipped glasses
	elseif cfg.sunglasses then
		add(Enum.AccessoryType.Face, pick(Catalog.Sunglasses))
	elseif cfg.glasses then
		add(Enum.AccessoryType.Face, pick(Catalog.Glasses))
	end
	return acc
end

local function buildOne(cfg)
	-- Catalog/avatar HTTP calls can hang for minutes when Roblox web APIs are blocked or offline (Studio signed out).
	-- Run the build off-thread with a deadline so world init can never stall; on timeout stay procedural.
	local ok, model, done = false, nil, false
	task.spawn(function()
	ok, model = pcall(function()
		local desc = baseDescription()
		local acc = chooseAssets(cfg)
		local classicPants
		if cfg.top == "sari" then
			classicPants = pick(Catalog.Sari)
		elseif cfg.bottom == "dhoti" then
			classicPants = pick(Catalog.Dhoti)
		elseif cfg.bottom == "trousers" and chance(0.4) then
			classicPants = pick(Catalog.Pants)
		end
		if cfg.top == "shirt" or cfg.top == "vest" or cfg.top == "kurta" then
			table.insert(acc, { AssetId = pick(Catalog.Tees), AccessoryType = Enum.AccessoryType.TShirt, Order = #acc + 1, IsLayered = true })
		end
		desc:SetAccessories(acc, true)
		if classicPants then
			desc.Pants = classicPants
		end
		local skin = cfg.skin
		for _, p in { "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" } do
			desc[p] = skin
		end
		local m = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
		-- remember which real clothes actually loaded; Looks.underlay covers whatever did not
		local hasShirt, hasPants = Looks.clothingState(m)
		m:SetAttribute("MSBShirt", hasShirt)
		m:SetAttribute("MSBPants", hasPants)
		return m
	end)
	done = true
	end)
	local t0 = os.clock()
	while not done and os.clock() - t0 < 10 do
		task.wait(0.25)
	end
	if not done then
		failures = 99 -- catalog unreachable: stop trying, NPCs/players use the procedural look
		warn("[Avatars] catalog build timed out, using procedural looks")
		return nil
	end
	if ok and model then
		return model
	end
	failures += 1
	warn("[Avatars] catalog build failed: " .. tostring(model))
	return nil
end

-- Returns a fresh clone styled like cfg, or nil when the catalog path is unavailable.
local function getUnsafe(role, cfg)
	if failures >= 4 then
		return nil -- catalog unreachable (e.g. offline test): stay procedural
	end
	local pool = pools[role]
	if not pool then
		pool = {}
		pools[role] = pool
	end
	if #pool < POOL_SIZE and not building[role] then
		building[role] = true
		local m = buildOne(cfg)
		building[role] = nil
		if m then
			table.insert(pool, m)
		end
	end
	if #pool == 0 then
		return nil
	end
	local model = pool[math.random(#pool)]:Clone()
	-- per-person variety on top of the archetype: build and skin tone
	local skin = cfg.skin
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			d.Color = skin
		end
	end
	for _, side in { "Left", "Right" } do
		local foot = model:FindFirstChild(side .. "Foot")
		if foot then
			foot.Color = Color3.fromRGB(70, 50, 40)
		end
	end
	return model
end

-- Dress a player's own character with the same catalog items NPCs use. Falls back to the procedural
-- look (Looks.dress) if anything fails, so the player is never left bare.
function Avatars.dressPlayer(char, cfg, fallback)
	local ok, err = pcall(function()
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum then
			error("no humanoid")
		end
		local desc = hum:GetAppliedDescription()
		for _, prop in { "HatAccessory", "HairAccessory", "FaceAccessory", "NeckAccessory", "ShouldersAccessory", "FrontAccessory", "BackAccessory", "WaistAccessory" } do
			desc[prop] = ""
		end
		desc.Shirt, desc.Pants, desc.GraphicTShirt = 0, 0, 0
		local acc = chooseAssets(cfg)
		local skins = cfg.skins or {}
		if cfg.top == "sari" then
			desc.Pants = not skins.top and pick(Catalog.Sari) or 0
		elseif cfg.bottom == "dhoti" then
			desc.Pants = not skins.bottom and pick(Catalog.Dhoti) or 0
		end
		if not skins.top and (cfg.top == "shirt" or cfg.top == "vest" or cfg.top == "kurta") then
			table.insert(acc, { AssetId = pick(Catalog.Tees), AccessoryType = Enum.AccessoryType.TShirt, Order = #acc + 1, IsLayered = true })
		end
		desc:SetAccessories(acc, true)
		for _, p in { "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" } do
			desc[p] = cfg.skin
		end
		hum:ApplyDescriptionReset(desc) -- also resets body colors, so re-add the guaranteed clothing below
		local hasShirt, hasPants = Looks.clothingState(char)
		Looks.underlay(char, cfg, hasShirt, hasPants)
		Skins.apply(char, cfg)
	end)
	if not ok then
		warn("[Avatars] player dress failed, using procedural look: " .. tostring(err))
		if fallback then
			fallback()
		end
	end
	return ok
end

function Avatars.get(role, cfg)
	local ok, res = pcall(getUnsafe, role, cfg)
	if ok then
		return res
	end
	failures += 1
	warn("[Avatars] " .. tostring(res))
	return nil
end

return Avatars
