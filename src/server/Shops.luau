-- Real shops: open-front buildings with a shopkeeper and goods on the counter. Some offer
-- "lucky dabba" mystery boxes (low trust, scammy-but-fun odds).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Extras = require(script.Parent.Extras)

local Shops = {}

local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local DEFS = {
	{ x = -200, z = -252, face = 1, name = "KIRANA GENERAL STORE", goods = { { "chai_glass", 10 }, { "cricket_ball", 14 }, { "samosa", 15 } }, wall = C(210, 180, 120) },
	{ x = -150, z = -252, face = 1, name = "LUCKY DABBA EMPORIUM", goods = { { "whoopee_cushion", 60 } }, mystery = 120, wall = C(200, 90, 130) },
	{ x = -110, z = -252, face = 1, name = "SPICY SNACKS CO.", goods = { { "masala_soda", 45 }, { "pani_puri_blaster", 1800 } }, wall = C(230, 140, 60) },
	{ x = -40, z = -252, face = 1, name = "HONEST RAVI (TOTALLY HONEST)", goods = { { "butter_chicken", 400 } }, mystery = 90, wall = C(100, 160, 120) },
	{ x = -180, z = -218, face = -1, name = "DABBAWALA DEPOT", goods = { { "tiffin_box", 160 }, { "vada_pav", 40 } }, wall = C(120, 150, 200) },
	{ x = -125, z = -218, face = -1, name = "SHARMA SWEETS & KITES", goods = { { "kite", 55 }, { "jalebi_tower", 200 } }, wall = C(235, 200, 110) },
}

local CHEAP = { "cricket_ball", "old_newspaper", "chai_glass", "samosa" }
local SCAM_LINES = { "Guaranteed! (Not guaranteed.)", "No refunds, only blessings!", "Everything inside is a surprise, even to me.", "Best dabba in town. Probably." }

local function mysteryBox(player, price, keeper)
	if not State.spend(player, price) then
		State.notify(player, "Lucky Dabba costs ₹" .. price, Color3.fromRGB(255, 120, 120))
		return
	end
	local roll = math.random()
	Util.say(keeper, SCAM_LINES[math.random(#SCAM_LINES)], 3, true)
	if roll < 0.65 then
		local id = CHEAP[math.random(#CHEAP)]
		State.addItem(player, id, 1)
		State.notify(player, "Lucky Dabba contained... " .. Config.Items[id].emoji .. " " .. Config.Items[id].name .. ". Oof.", Color3.fromRGB(255, 200, 150))
	elseif roll < 0.9 then
		Extras.giveLoot(player, 1)
	elseif roll < 0.99 then
		Extras.giveLoot(player, 2)
	else
		Extras.giveLoot(player, 4) -- the 1% jackpot
	end
end

Shops.defs = DEFS

function Shops.build(folder, rects)
	for _, def in DEFS do
		local pos = Vector3.new(def.x, 0, def.z)
		local cf = CFrame.lookAt(pos, pos + Vector3.new(0, 0, def.face)) -- front faces the lane
		local m = Instance.new("Model")
		m.Name = def.name
		local function P(props)
			props.CFrame = cf * props.CFrame
			return Util.part(props, m)
		end
		local w, d, h = 15, 10, 9
		P({ Size = Vector3.new(w, h, 0.8), Color = def.wall, Material = Enum.Material.Brick, CFrame = CFrame.new(0, h / 2, d / 2) }) -- back
		for _, sx in { -1, 1 } do
			P({ Size = Vector3.new(0.8, h, d), Color = def.wall, Material = Enum.Material.Brick, CFrame = CFrame.new(sx * w / 2, h / 2, 0) })
		end
		P({ Size = Vector3.new(w + 1, 0.6, d + 2), Color = C(90, 85, 80), Material = Enum.Material.CorrodedMetal, CFrame = CFrame.new(0, h + 0.3, -0.6) })
		P({ Size = Vector3.new(w - 1, 0.4, d - 1), Color = C(160, 135, 105), Material = Enum.Material.WoodPlanks, CFrame = CFrame.new(0, 0.3, 0) })
		-- shelves with colorful stock along the back wall
		for row = 1, 3 do
			P({ Size = Vector3.new(w - 3, 0.3, 1.2), Color = C(120, 85, 55), Material = Enum.Material.Wood, CFrame = CFrame.new(0, row * 2.3, d / 2 - 1) })
			for i = -3, 3 do
				P({ Size = Vector3.new(1.4, 1.3, 0.9), Color = Color3.fromHSV(math.random(), 0.6, 0.9), CanCollide = false, CFrame = CFrame.new(i * 1.8, row * 2.3 + 0.8, d / 2 - 1) })
			end
		end
		local counter = P({ Size = Vector3.new(w - 2, 3, 2.2), Color = C(150, 100, 60), Material = Enum.Material.WoodPlanks, CFrame = CFrame.new(0, 1.6, -2.5) })
		local sign = P({ Size = Vector3.new(w, 2.2, 0.5), Color = C(40, 30, 25), CFrame = CFrame.new(0, h + 1.8, -d / 2 - 0.6) })
		Util.billboard(sign, def.name, { y = 0, w = 320, h = 44, color = C(255, 230, 140), maxDist = 90 })
		local keeper = Util.person(cf * CFrame.new(0, 0, 0.5), { name = "Shopkeeper", role = "shopkeeper" })
		keeper.Parent = m

		-- goods on the counter, each with its own prompt
		local items = {}
		for _, g in def.goods do
			table.insert(items, g)
		end
		if def.mystery then
			table.insert(items, { "__mystery", def.mystery })
		end
		for i, g in items do
			local x = (i - (#items + 1) / 2) * 3.8
			local disp = P({ Size = Vector3.new(1.4, 1.4, 1.4), Color = C(255, 240, 200), Shape = Enum.PartType.Ball, CanCollide = false, CFrame = CFrame.new(x, 3.7, -2.5) })
			if g[1] == "__mystery" then
				Util.billboard(disp, "🎁 LUCKY DABBA ₹" .. g[2], { y = 1.6, w = 190, h = 24, color = C(255, 220, 120), maxDist = 40 })
				Util.prompt(disp, "Open Lucky Dabba (₹" .. g[2] .. ")", "Mystery box. No refunds.", { hold = 0.4, dist = 8 }).Triggered:Connect(function(player)
					mysteryBox(player, g[2], keeper)
				end)
			else
				local item = Config.Items[g[1]]
				Util.billboard(disp, item.emoji .. " " .. item.name .. " ₹" .. g[2], { y = 1.6, w = 210, h = 24, color = Config.Rarities[item.rarity].color, maxDist = 40 })
				Util.prompt(disp, "Buy " .. item.name .. " (₹" .. g[2] .. ")", def.name, { hold = 0.2, dist = 8 }).Triggered:Connect(function(player)
					if State.spend(player, g[2]) then
						State.addItem(player, g[1], 1)
						State.notify(player, "Bought " .. item.emoji .. " " .. item.name .. " for ₹" .. g[2], Color3.fromRGB(180, 255, 190))
						Util.say(keeper, "Thank you, come again!", 2, true)
					else
						State.notify(player, "Not enough rupees! (₹" .. g[2] .. ")", Color3.fromRGB(255, 120, 120))
					end
				end)
			end
		end
		m.Parent = folder
		table.insert(rects, { x1 = def.x - 10, x2 = def.x + 10, z1 = def.z - 8, z2 = def.z + 8 })
	end
end

return Shops
