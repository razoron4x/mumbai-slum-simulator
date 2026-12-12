-- Street economy jobs: search bins for scavenged food (sell to the Chaat Wala at x3), cows leave
-- dung patties you can collect and sell to the Dung-Cake Wala (dung cakes are real cooking fuel),
-- and rare finds like knives. Cartoony and kind: hustle, never mockery.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Neighborhood = require(script.Parent.Neighborhood)
local Story = require(script.Parent.Story)

local Economy = {}
local C = Color3.fromRGB
local FOODS = { "stale_roti", "bruised_banana", "dayold_samosa", "dayold_samosa", "stale_roti", "spilled_biryani" }
local SCRAPS = { "scrap_metal", "bottle_bundle", "cardboard_bundle", "old_newspaper" }

local function bin(folder, pos)
	local m = Instance.new("Model")
	m.Name = "StreetBin"
	m.Parent = folder
	local body = Util.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 2.4, 2.4), Color = C(52, 76, 60), Material = Enum.Material.Metal, CFrame = CFrame.new(pos + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, m)
	Util.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 2.7, 2.7), Color = C(35, 52, 42), Material = Enum.Material.Metal, CFrame = CFrame.new(pos + Vector3.new(0, 3.1, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, m)
	Util.part({ Size = Vector3.new(1.2, 0.8, 1.2), Color = C(110, 90, 60), CanCollide = false, CFrame = CFrame.new(pos + Vector3.new(0.8, 3.6, 0.3)) * CFrame.Angles(0.3, 0.5, 0.2) }, m) -- spilling junk
	local cd = {}
	local ready = true
	local pp = Util.prompt(body, "Search bin", "Maybe some edible leftovers?", { hold = 0.8, dist = 8, pickup = true })
	pp.Triggered:Connect(function(player)
		if not ready or (cd[player] and os.clock() - cd[player] < 15) or not Util.canGrab(player, body) then
			return
		end
		cd[player] = os.clock()
		ready = false
		pp.Enabled = false
		task.delay(30, function()
			ready = true
			pp.Enabled = true
		end)
		Story.event(player, "bin")
		State.addXp(player, 3)
		local roll = math.random()
		local id
		if roll < 0.6 then
			id = FOODS[math.random(#FOODS)]
		elseif roll < 0.85 then
			id = SCRAPS[math.random(#SCRAPS)]
		elseif roll < 0.93 then
			State.pay(player, math.random(5, 25), "Coins in the bin!")
			return
		elseif roll < 0.98 then
			id = "bazaar_ticket"
		else
			id = "knife"
		end
		State.addItem(player, id, 1)
		local def = Config.Items[id]
		State.notify(player, "🗑️ Found " .. def.emoji .. " " .. def.name .. (id == "knife" and " (melee boost!)" or ""), C(190, 235, 170))
	end)
end

local function buyer(pos, name, billboard, test, mult, eventName, lines)
	local npc = Util.person(CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)), { name = name, role = "vendor" })
	Util.billboard(npc.Head, billboard, { y = 2.6, w = 240, h = 28, color = C(255, 230, 140), maxDist = 70 })
	Util.prompt(npc.HumanoidRootPart, "Sell", billboard, { hold = 0.3, dist = 10 }).Triggered:Connect(function(player)
		local p = State.get(player)
		if not p then
			return
		end
		local total, count = 0, 0
		for id, n in p.items do
			local def = Config.Items[id]
			if def and test(def) then
				total += math.floor(def.value * mult) * n
				count += n
				State.removeItem(player, id, n)
			end
		end
		if count == 0 then
			Util.say(npc, lines[1], 3, true)
			return
		end
		State.pay(player, total, name .. " x" .. count)
		State.addXp(player, 3 * count)
		Story.event(player, eventName, count)
		Util.say(npc, lines[2], 3, true)
	end)
	return npc
end

-- Glowing knife pickups lying around: obvious, respawn after a while
local function knifeSpot(folder, pos)
	local def = Config.Items.knife
	local base = Util.part({ Name = "KnifePickup", Size = Vector3.new(0.4, 0.4, 2.6), Color = C(225, 230, 240), Material = Enum.Material.Neon, CanCollide = false, CFrame = CFrame.new(pos + Vector3.new(0, 1.6, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, folder)
	local glow = Instance.new("PointLight")
	glow.Color = C(190, 220, 255)
	glow.Range = 14
	glow.Brightness = 2
	glow.Parent = base
	local bg = Util.billboard(base, "🔪 KNIFE", { y = 2.5, w = 160, h = 30, color = C(255, 230, 120), maxDist = 60, onTop = true })
	local pp = Util.prompt(base, "Pick up knife", "Melee damage boost", { hold = 0.3, dist = 9, pickup = true })
	pp.Triggered:Connect(function(player)
		if not pp.Enabled or not Util.canGrab(player, base) then
			return
		end
		State.addItem(player, "knife", 1)
		State.notify(player, "🔪 You picked up a Rusty Knife! It's in your hand now: stronger melee (Q).", C(255, 230, 120))
		pp.Enabled = false
		base.Transparency = 1
		bg.Enabled = false
		task.delay(120, function()
			if base.Parent then
				pp.Enabled = true
				base.Transparency = 0
				bg.Enabled = true
			end
		end)
	end)
	task.spawn(function()
		local y0 = base.Position.Y
		while base.Parent do
			base.CFrame = base.CFrame * CFrame.Angles(0, 0, math.rad(6))
			task.wait(0.1)
		end
	end)
end

function Economy.init(map, Combat)
	local folder = Instance.new("Folder")
	folder.Name = "StreetBins"
	folder.Parent = map.world
	-- bins along the lanes
	local first
	for _, r in Neighborhood.roads do
		local horizontal = (r.x2 - r.x1) > (r.z2 - r.z1)
		local n = 6
		for i = 1, n do
			local t = (i - 0.5) / n
			local pos
			if horizontal then
				pos = Vector3.new(r.x1 + t * (r.x2 - r.x1), 0, i % 2 == 0 and r.z1 + 1.5 or r.z2 - 1.5)
			else
				pos = Vector3.new(i % 2 == 0 and r.x1 + 1.5 or r.x2 - 1.5, 0, r.z1 + t * (r.z2 - r.z1))
			end
			bin(folder, pos)
			first = first or pos
		end
	end
	-- a couple of bins near home so the first quest is easy
	for _, p in { Vector3.new(30, 0, 24), Vector3.new(-30, 0, 28), Vector3.new(8, 0, -30) } do
		bin(folder, p)
		first = first or p
	end
	Story.targets.bin = Vector3.new(30, 0, 24)
	for _, kp in { Vector3.new(14, 0, 22), Vector3.new(-96, 0, -70), Vector3.new(-210, 0, 205), Vector3.new(250, 0, -110), Vector3.new(210, 0, -250), Vector3.new(-250, 0, -230) } do
		knifeSpot(folder, kp)
	end

	local foodPos = Vector3.new(24, 0, -130)
	buyer(foodPos, "Chaat Wala", "🥟 Buys scavenged food (x" .. Config.FOOD_BONUS .. ")", function(d)
		return d.food
	end, Config.FOOD_BONUS, "foodsold", { "Bring me food, friend! Roti, banana, samosa, biryani...", "Waste not! I'll make it into chaat. Fair price!" })
	Story.targets.foodbuyer = foodPos

	local dungPos = Vector3.new(-24, 0, -34)
	buyer(dungPos, "Dung-Cake Wala", "🟤 Buys dung patties for fuel cakes", function(d)
		return d.dung
	end, Config.DUNG_BONUS, "dungsold", { "Dung patties! Dried cakes burn all night. Bring me some!", "Perfect fuel. The whole lane will cook on these." })
	Story.targets.dungseller = dungPos

	-- cows leave patties now and then (never golden ones)
	task.spawn(function()
		while true do
			task.wait(40)
			local cows = {}
			for _, m in workspace:GetDescendants() do
				if m:IsA("Model") and m.Name == "Cow" then
					table.insert(cows, m)
				end
			end
			for _ = 1, math.min(3, #cows) do
				local cow = cows[math.random(#cows)]
				local pos = cow:GetPivot().Position
				local near = false
				for _, pl in Players:GetPlayers() do
					local h = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
					if h and (h.Position - pos).Magnitude < 160 then
						near = true
					end
				end
				if near then
					Util.say(cow, "Moo.", 2)
					local at = Vector3.new(pos.X, 0, pos.Z) + Vector3.new(math.random(-2, 2), 0, math.random(-2, 2))
					local patty = Combat.dropPickup(at, "dung_patty", 1, 150)
					Economy.dungReact(patty, at)
				end
			end
		end
	end)
end

-- a nearby civilian either gets splatted (slapstick) or hurries over to collect the patty
function Economy.dungReact(patty, at)
	local pick, bd = nil, 22
	for model in Util.npcs do
		if model.Parent and not model:GetAttribute("Frozen") and model:FindFirstChild("HumanoidRootPart") then
			local d = (model:GetPivot().Position - at).Magnitude
			if d < bd then
				pick, bd = model, d
			end
		end
	end
	if not pick then
		return
	end
	pick:SetAttribute("Frozen", true)
	local hrp = pick.HumanoidRootPart
	if math.random() < 0.4 then
		Util.say(pick, "SPLAT! Oh no, a cow!", 2.5)
		task.delay(2.5, function()
			pick:SetAttribute("Frozen", nil)
		end)
		return
	end
	Util.say(pick, "Free fuel for my stove!", 2)
	task.spawn(function()
		local goal = CFrame.lookAt(Vector3.new(at.X, hrp.Position.Y, at.Z), Vector3.new(at.X, hrp.Position.Y, at.Z) + hrp.CFrame.LookVector)
		local tw = game:GetService("TweenService"):Create(hrp, TweenInfo.new(math.max(1, bd / 8), Enum.EasingStyle.Linear), { CFrame = goal })
		tw:Play()
		tw.Completed:Wait()
		if patty and patty.Parent then
			patty:Destroy()
			Util.say(pick, "Mine now! 🟤", 1.5)
		end
		task.wait(1.5)
		pick:SetAttribute("Frozen", nil)
	end)
end

return Economy
