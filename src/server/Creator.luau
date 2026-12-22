-- Character creator (first join) + Fashion Tailor clothing shop. Changes only the player's
-- avatar look via Looks.dress; names come from preset lists.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Data = require(script.Parent.Data)
local Util = require(script.Parent.Util)
local Looks = require(script.Parent.Looks)
local Skins = require(script.Parent.Skins)

local Creator = {}
local C = Color3.fromRGB

local function validIndex(i, list)
	return type(i) == "number" and i == math.floor(i) and i >= 1 and i <= #list
end

local byId = {}
for _, w in Config.Wardrobe do
	byId[w.id] = w
end

local function lookConfig(p)
	local l = p.look
	if not l then
		return nil
	end
	local cfg = {
		skin = Config.SkinTones[l.skin],
		build = Config.Builds[l.build],
		hair = Config.Hairs[l.hair] ~= "bald" and Config.Hairs[l.hair] or "none",
		hairColor = C(30, 24, 20),
		beard = Config.Beards[l.beard],
		beardColor = C(30, 24, 20),
		top = "shirt",
		topColor = C(70, 120, 170),
		bottom = "trousers",
		bottomColor = C(45, 45, 60),
		head = "none",
		height = 1,
	}
	local face = Config.Faces[l.face]
	cfg.sunglasses = face == "sunglasses"
	cfg.glasses = face == "glasses"
	cfg.teeth = face:find("gap") ~= nil
	cfg.skins = {}
	for _, id in p.outfit or {} do
		local w = byId[id]
		if w then
			cfg.skins[w.slot] = id
			for k, v in w.cfg do
				cfg[k] = v
			end
		end
	end
	return cfg
end

function Creator.apply(player)
	local p = State.get(player)
	local char = player.Character
	if not p or not char or not p.look then
		return
	end
	local ok = pcall(function()
		Skins.clear(char)
		for _, d in char:GetChildren() do
			if d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") or d:IsA("Accessory") or d:IsA("BodyColors") then
				d:Destroy()
			end
		end
		local cfg = lookConfig(p)
		if not cfg then
			Looks.fallbackOutfit(char) -- not created yet: never leave the default avatar bare
		end
		if cfg then
			Looks.dress(char, cfg, true) -- body shape + small accents
			task.spawn(function()
				require(script.Parent.Avatars).dressPlayer(char, cfg, function()
					if char.Parent then
						Looks.dress(char, cfg)
					end
				end)
			end)
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum and p.name and p.name ~= "" then
			hum.DisplayName = p.name
		end
	end)
	if not ok then
		warn("Creator.apply failed")
	end
end

local function onCreate(player, nameFirst, nameLast, skin, build, hair, beard, face)
	local p = State.get(player)
	if not p or p.created then
		return
	end
	if not (validIndex(nameFirst, Config.FirstNames) and validIndex(nameLast, Config.LastNames) and validIndex(skin, Config.SkinTones) and validIndex(build, Config.Builds) and validIndex(hair, Config.Hairs) and validIndex(beard, Config.Beards) and validIndex(face, Config.Faces)) then
		return
	end
	p.created = true
	p.name = Config.FirstNames[nameFirst] .. " " .. Config.LastNames[nameLast]
	p.look = { skin = skin, build = build, hair = hair, beard = beard, face = face }
	p.outfit = p.outfit or {}
	State.push(player)
	Creator.apply(player)
	State.notify(player, "Welcome, " .. p.name .. "! Time to hustle.", C(255, 220, 120))
end

local function wardrobeData(player)
	local p = State.get(player)
	return { list = Config.Wardrobe, owned = p and p.wardrobe or {}, outfit = p and p.outfit or {}, rupees = p and p.rupees or 0 }
end

function Creator.onCharacter(player, char)
	local p = State.get(player)
	if not p then
		return
	end
	if not p.created then
		task.delay(1.5, function()
			if player.Parent and not p.created then
				R.ShowCreator:FireClient(player, { first = Config.FirstNames, last = Config.LastNames, builds = Config.Builds, hairs = Config.Hairs, beards = Config.Beards, faces = Config.Faces, skins = Config.SkinTones })
			end
		end)
	else
		task.delay(0.7, function()
			if player.Parent and player.Character == char then
				Creator.apply(player)
			end
		end)
	end
end

function Creator.init()
	R.CreateCharacter.OnServerEvent:Connect(onCreate)
	R.BuyClothes.OnServerEvent:Connect(function(player, id)
		local p, w = State.get(player), byId[id]
		if not p or not w or w.spinOnly or p.wardrobe[id] then
			return
		end
		if not State.spend(player, w.price) then
			State.notify(player, "Not enough rupees for the " .. w.label, C(255, 200, 120))
			return
		end
		p.wardrobe[id] = true
		State.notify(player, "👕 Bought: " .. w.label, C(150, 255, 160))
		R.Wardrobe:FireClient(player, wardrobeData(player))
	end)
	R.EquipClothes.OnServerEvent:Connect(function(player, id, slot)
		local p = State.get(player)
		if not p then
			return
		end
		p.outfit = p.outfit or {}
		if id == nil and type(slot) == "string" then
			local keep = {}
			for _, oid in p.outfit do
				if byId[oid] and byId[oid].slot ~= slot then
					table.insert(keep, oid)
				end
			end
			p.outfit = keep
		elseif type(id) == "string" and byId[id] and p.wardrobe[id] then
			local keep = { id }
			for _, oid in p.outfit do
				if byId[oid] and byId[oid].slot ~= byId[id].slot then
					table.insert(keep, oid)
				end
			end
			p.outfit = keep
		else
			return
		end
		State.push(player)
		Creator.apply(player)
		R.Wardrobe:FireClient(player, wardrobeData(player))
	end)
	Creator.openShop = function(player)
		R.OpenPanel:FireClient(player, "clothes", wardrobeData(player))
	end
	-- Fashion Tailor NPC
	local pos = Vector3.new(0, 0, 62)
	local npc = Util.person(CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)), { name = "Fashion Tailor", role = "shopkeeper" })
	Util.billboard(npc.Head, "🧵 FASHION TAILOR", { y = 2.6, w = 220, h = 28, color = C(255, 180, 230), maxDist = 70 })
	Util.prompt(npc.HumanoidRootPart, "Shop clothes", "Fashion Tailor", { hold = 0.3, dist = 10 }).Triggered:Connect(function(player)
		R.OpenPanel:FireClient(player, "clothes", wardrobeData(player))
	end)
end

return Creator
