-- Each player gets a plot in the ring around Chai Chowk: a cart that grows into a stall and a shop.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local Util = require(script.Parent.Util)
local State = require(script.Parent.State)

local Plots = {}
Plots.slots = {}
Plots.byPlayer = {}

-- Hooks set from Main.server.luau (avoids circular requires)
Plots.onSnatch = function(thief, slot) end
Plots.onServed = function(player) end
Plots.onGuardHired = function(player) end

function Plots.init(map)
	for i, cf in map.slotCFrames do
		Plots.slots[i] = { index = i, cf = cf, spawn = map.slotSpawns[i], owner = nil }
	end
end

local WOOD = Color3.fromRGB(150, 98, 55)

local function buildCart(slot, player, profile)
	if slot.model then
		slot.model:Destroy()
	end
	local cf = slot.cf
	local tier = profile.tier
	local m = Instance.new("Model")
	m.Name = "Plot_" .. player.Name
	local function P(props)
		props.CFrame = cf * props.CFrame
		return Util.part(props, m)
	end

	local counter = P({ Name = "Counter", Size = Vector3.new(8, 3, 4), Color = WOOD, Material = Enum.Material.Wood, CFrame = CFrame.new(0, 2.5, 0) })
	for _, sx in { -1, 1 } do
		P({ Name = "Wheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 2.6, 2.6), Color = Color3.fromRGB(35, 35, 35), CFrame = CFrame.new(sx * 4.3, 1.3, 0) })
	end
	P({ Name = "Kettle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 1.6, 1.6), Color = Color3.fromRGB(190, 190, 200), Material = Enum.Material.Metal, CFrame = CFrame.new(-2, 4.8, 0) * CFrame.Angles(0, 0, math.rad(90)) })

	local title = Config.Tiers[tier].name
	local awningColor = tier == 1 and Color3.fromRGB(235, 70, 60) or Color3.fromRGB(255, 153, 51)
	local signText = player.DisplayName .. "'s " .. (tier == 1 and "Chai Cart" or tier == 2 and "Chai Stall" or "Chai Empire")
	local signPart
	if tier == 1 then
		P({ Name = "Awning", Size = Vector3.new(9, 0.4, 5.5), Color = awningColor, CFrame = CFrame.new(0, 7, 0) })
		for _, sx in { -1, 1 } do
			P({ Size = Vector3.new(0.4, 4, 0.4), Color = WOOD, CFrame = CFrame.new(sx * 4, 5, 1.8) })
		end
		signPart = P({ Name = "Sign", Size = Vector3.new(7, 1.6, 0.3), Color = Color3.fromRGB(40, 30, 30), CFrame = CFrame.new(0, 8.4, -2.4) })
	elseif tier == 2 then
		P({ Name = "Awning", Size = Vector3.new(13, 0.5, 8), Color = awningColor, CFrame = CFrame.new(0, 8, -0.5) * CFrame.Angles(math.rad(-6), 0, 0) })
		for _, sx in { -1, 1 } do
			P({ Size = Vector3.new(0.5, 6, 0.5), Color = WOOD, CFrame = CFrame.new(sx * 6, 5, -3.6) })
		end
		P({ Name = "Speaker", Size = Vector3.new(2.5, 3.5, 2), Color = Color3.fromRGB(25, 25, 25), CFrame = CFrame.new(7.5, 1.75, 2) })
		P({ Size = Vector3.new(1.5, 1.5, 0.2), Shape = Enum.PartType.Cylinder, Color = Color3.fromRGB(255, 80, 120), Material = Enum.Material.Neon, CFrame = CFrame.new(7.5, 2.4, 0.95) * CFrame.Angles(0, math.rad(90), 0) })
		signPart = P({ Name = "Sign", Size = Vector3.new(9, 2, 0.3), Color = Color3.fromRGB(40, 30, 30), CFrame = CFrame.new(0, 10, -3.6) })
	else
		-- Tier 3: a proper shop with a neon sign
		P({ Name = "Building", Size = Vector3.new(16, 11, 9), Color = Color3.fromRGB(245, 235, 210), CFrame = CFrame.new(0, 5.5, 5) })
		P({ Name = "Awning", Size = Vector3.new(15, 0.6, 7), Color = awningColor, CFrame = CFrame.new(0, 9, -3) * CFrame.Angles(math.rad(-8), 0, 0) })
		P({ Name = "Roof", Size = Vector3.new(17, 1, 10), Color = Color3.fromRGB(60, 60, 70), CFrame = CFrame.new(0, 11.5, 5) })
		P({ Name = "Speaker", Size = Vector3.new(2.5, 3.5, 2), Color = Color3.fromRGB(25, 25, 25), CFrame = CFrame.new(9, 1.75, -1) })
		signPart = P({ Name = "Sign", Size = Vector3.new(12, 2.6, 0.5), Color = Color3.fromRGB(255, 60, 150), Material = Enum.Material.Neon, CFrame = CFrame.new(0, 13.5, 0.2) })
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 60, 150)
		light.Range = 30
		light.Parent = signPart
	end
	Util.billboard(signPart, signText, { y = 0, w = 320, h = 60, color = Color3.fromRGB(255, 240, 200), maxDist = 140 })
	Util.billboard(counter, title, { y = 4.2, w = 220, h = 26, color = Color3.fromRGB(255, 215, 90), maxDist = 70 })

	-- Stash crate (what thieves snatch from)
	local stash = P({ Name = "Stash", Size = Vector3.new(3.4, 2.6, 3.4), Color = Color3.fromRGB(175, 125, 70), Material = Enum.Material.WoodPlanks, CFrame = CFrame.new(-7.5, 1.3, -1) })
	Util.billboard(stash, "STASH", { y = 2.3, w = 120, h = 26, color = Color3.fromRGB(255, 255, 255), maxDist = 50 })
	Util.prompt(stash, "Snatch!", player.DisplayName .. "'s stash", { hold = 1, dist = 7, role = "Thief", ownerId = player.UserId, key = Enum.KeyCode.E }).Triggered:Connect(function(thief)
		Plots.onSnatch(thief, slot)
	end)
	if profile.lock then
		local lockPart = P({ Name = "Padlock", Size = Vector3.new(1, 1.2, 0.5), Color = Color3.fromRGB(255, 205, 40), Material = Enum.Material.Metal, CFrame = CFrame.new(-7.5, 1.4, -3) })
		Util.billboard(lockPart, "🔒", { y = 1.2, w = 50, h = 40 })
	end

	-- Upgrade board (owner only)
	local board = P({ Name = "UpgradeBoard", Size = Vector3.new(3, 4, 0.4), Color = Color3.fromRGB(50, 130, 80), CFrame = CFrame.new(7.5, 3, -2.5) })
	if tier < #Config.Tiers then
		local nxt = Config.Tiers[tier + 1]
		Util.billboard(board, "UPGRADE\n" .. nxt.name .. "\n₹" .. nxt.cost, { y = 3.6, w = 180, h = 70, color = Color3.fromRGB(180, 255, 190), maxDist = 40 })
		Util.prompt(board, "Upgrade (₹" .. nxt.cost .. ")", nxt.name, { hold = 0.6, dist = 8, role = "Owner", ownerId = player.UserId }).Triggered:Connect(function(who)
			Plots.tryUpgrade(who)
		end)
	else
		Util.billboard(board, "MAX TIER!\nBillionaire vibes", { y = 3.6, w = 180, h = 60, color = Color3.fromRGB(255, 220, 90), maxDist = 40 })
	end

	-- Padlock shop + guard post (owner only)
	if not profile.lock then
		local stand = P({ Name = "LockStand", Size = Vector3.new(1.6, 1.6, 1.6), Color = Color3.fromRGB(255, 205, 40), Material = Enum.Material.Metal, CFrame = CFrame.new(-7.5, 3.8, -1) })
		Util.billboard(stand, "🔒 ₹" .. Config.LOCK_COST, { y = 1.6, w = 110, h = 30, color = Color3.fromRGB(255, 230, 120), maxDist = 40 })
		Util.prompt(stand, "Buy Padlock (₹" .. Config.LOCK_COST .. ")", "Thieves need " .. Config.LOCK_PICKS .. " tries to pick it", { hold = 0.5, dist = 7, role = "Owner", ownerId = player.UserId }).Triggered:Connect(function(who)
			Plots.tryBuyLock(who)
		end)
	end
	if not profile.guard then
		local post = P({ Name = "GuardPost", Size = Vector3.new(5, 0.3, 4), Color = Color3.fromRGB(255, 255, 255), CFrame = CFrame.new(6.5, 0.2, -7) })
		Util.billboard(post, "🐄 Guard Cow ₹" .. Config.GUARD_COST, { y = 2.4, w = 220, h = 30, color = Color3.new(1, 1, 1), maxDist = 40 })
		Util.prompt(post, "Hire Guard Cow (₹" .. Config.GUARD_COST .. ")", "Blocks thieves. Very stubborn.", { hold = 0.5, dist = 8, role = "Owner", ownerId = player.UserId }).Triggered:Connect(function(who)
			Plots.tryHireGuard(who)
		end)
	else
		-- the Guard Cow itself
		local cow = Instance.new("Model")
		cow.Name = "GuardCow"
		local ccf = cf * CFrame.new(6.5, 0, -7) * CFrame.Angles(0, math.rad(200), 0)
		local body = Util.part({ Name = "Body", Size = Vector3.new(2.6, 2.6, 5), Color = Color3.new(1, 1, 1), CFrame = ccf * CFrame.new(0, 3, 0) }, cow)
		for _, off in { Vector3.new(0.5, 3.6, 1), Vector3.new(-0.7, 2.6, -1.2), Vector3.new(0.6, 3.2, -1.6) } do
			Util.part({ Size = Vector3.new(1.2, 1.2, 1.2), Color = Color3.fromRGB(30, 30, 30), CanCollide = false, CFrame = ccf * CFrame.new(off) * CFrame.new(1.28, 0, 0) }, cow)
		end
		local head = Util.part({ Name = "Head", Size = Vector3.new(1.8, 1.8, 1.8), Color = Color3.fromRGB(245, 245, 245), CFrame = ccf * CFrame.new(0, 3.8, -3.2) }, cow)
		local face = Instance.new("Decal")
		face.Texture = "rbxasset://textures/face.png"
		face.Face = Enum.NormalId.Front
		face.Parent = head
		for _, sx in { -1, 1 } do
			Util.part({ Size = Vector3.new(0.3, 1, 0.3), Color = Color3.fromRGB(240, 220, 160), CanCollide = false, CFrame = ccf * CFrame.new(sx * 1, 5, -3.2) }, cow)
			for _, sz in { -1.8, 1.8 } do
				Util.part({ Size = Vector3.new(0.7, 2, 0.7), Color = Color3.fromRGB(240, 240, 240), CFrame = ccf * CFrame.new(sx * 0.8, 1, sz) }, cow)
			end
		end
		Util.billboard(head, "GUARD COW 🐄", { y = 2, w = 200, h = 32, color = Color3.fromRGB(255, 255, 255) })
		cow.PrimaryPart = body
		cow.Parent = m
		slot.cow = cow
	end

	m.PrimaryPart = counter
	m.Parent = workspace
	slot.model = m
end

local function spawnCustomer(slot)
	local player = slot.owner
	if not player or not player.Parent or slot.customer then
		return
	end
	local profile = State.get(player)
	if not profile then
		return
	end
	local cf = slot.cf
	local standPos = (cf * CFrame.new(0, 0, -7)).Position
	local startPos = (cf * CFrame.new(28, 0, -9)).Position
	local colors = {
		Color3.fromRGB(70, 130, 220), Color3.fromRGB(220, 70, 110), Color3.fromRGB(90, 190, 120),
		Color3.fromRGB(240, 190, 60), Color3.fromRGB(150, 90, 210),
	}
	local lines = Config.CustomerLines
	local customer = Util.person(CFrame.lookAt(startPos, standPos), {
		name = "Customer",
		shirt = colors[math.random(#colors)],
		skin = Color3.fromRGB(math.random(150, 215), math.random(105, 160), math.random(70, 120)),
		hat = math.random() < 0.4 and Color3.fromRGB(240, 240, 240) or nil,
		mustache = math.random() < 0.5,
	})
	customer.Parent = slot.model
	slot.customer = customer
	local walk = Util.tweenModel(customer, CFrame.lookAt(standPos, (cf * CFrame.new(0, 0, 0)).Position), 1.6)
	walk.Completed:Wait()
	if not customer.Parent then
		return
	end
	Util.say(customer, lines[math.random(#lines)], 6)
	if profile.tutorial == 1 then
		Util.billboard(customer.Head, "👇 SERVE ME!", { y = 4, w = 200, h = 40, color = Color3.fromRGB(255, 255, 80), onTop = true })
	end
	local pp = Util.prompt(customer.Torso, "Serve Chai", "Customer", { hold = 0.2, dist = 11, role = "Owner", ownerId = player.UserId })
	local busy = false
	pp.Triggered:Connect(function(who)
		if busy or who ~= slot.owner or slot.customer ~= customer then
			return
		end
		busy = true
		pp:Destroy()
		local pay = Config.Tiers[profile.tier].serve
		local label = "Chai served!"
		if math.random() < 0.12 then
			pay *= 3
			label = "BIG TIP! 3x"
			Util.say(customer, "Keep the change, you legend!", 3)
		else
			Util.say(customer, "Wah, perfect chai!", 2)
		end
		State.pay(who, pay, label)
		Plots.onServed(who)
		task.wait(1.2)
		if customer.Parent then
			local away = Util.tweenModel(customer, CFrame.lookAt((cf * CFrame.new(-28, 0, -9)).Position, (cf * CFrame.new(-40, 0, -9)).Position), 2)
			away.Completed:Wait()
			customer:Destroy()
		end
		if slot.customer == customer then
			slot.customer = nil
		end
		task.wait(1.5)
		spawnCustomer(slot)
	end)
end

function Plots.claim(player)
	for _, slot in Plots.slots do
		if not slot.owner then
			slot.owner = player
			Plots.byPlayer[player] = slot
			local profile = State.get(player)
			buildCart(slot, player, profile)
			task.spawn(spawnCustomer, slot)
			return slot
		end
	end
	return nil
end

function Plots.release(player)
	local slot = Plots.byPlayer[player]
	if slot then
		if slot.model then
			slot.model:Destroy()
		end
		slot.model, slot.customer, slot.cow, slot.owner = nil, nil, nil, nil
		slot.picks, slot.lastPick = nil, nil
		Plots.byPlayer[player] = nil
	end
end

function Plots.rebuild(player)
	local slot = Plots.byPlayer[player]
	if slot then
		local customerGone = slot.customer
		buildCart(slot, player, State.get(player))
		-- the customer lives under the old model; respawn a fresh one
		if customerGone then
			slot.customer = nil
			task.spawn(spawnCustomer, slot)
		end
	end
end

function Plots.tryUpgrade(player)
	local slot = Plots.byPlayer[player]
	local p = State.get(player)
	if not slot or not p then
		return
	end
	local nxt = Config.Tiers[p.tier + 1]
	if not nxt then
		return
	end
	if not State.spend(player, nxt.cost) then
		State.notify(player, "Need ₹" .. nxt.cost .. " to become " .. nxt.name .. "!", Color3.fromRGB(255, 120, 120))
		return
	end
	p.tier += 1
	Plots.rebuild(player)
	State.push(player)
	R.Glowup:FireClient(player, nxt.name)
	R.Announce:FireAllClients(player.DisplayName .. " just became " .. string.upper(nxt.name) .. "!", "tier")
end

function Plots.tryBuyLock(player)
	local p = State.get(player)
	if not p or p.lock then
		return
	end
	if not State.spend(player, Config.LOCK_COST) then
		State.notify(player, "Padlock costs ₹" .. Config.LOCK_COST, Color3.fromRGB(255, 120, 120))
		return
	end
	p.lock = true
	Plots.rebuild(player)
	State.push(player)
	State.notify(player, "🔒 Padlock bought! Thieves need " .. Config.LOCK_PICKS .. " tries.", Color3.fromRGB(255, 230, 120))
end

function Plots.tryHireGuard(player)
	local p = State.get(player)
	if not p or p.guard then
		return
	end
	if not State.spend(player, Config.GUARD_COST) then
		State.notify(player, "Guard Cow costs ₹" .. Config.GUARD_COST, Color3.fromRGB(255, 120, 120))
		return
	end
	p.guard = true
	Plots.rebuild(player)
	State.push(player)
	State.notify(player, "🐄 Guard Cow hired! She refuses to move for thieves.", Color3.fromRGB(255, 255, 255))
	Plots.onGuardHired(player)
end

return Plots
