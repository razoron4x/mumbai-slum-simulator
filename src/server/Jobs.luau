-- Commercial jobs: a petrol-pump cashier shift (customers, then a comic robber: comply or disarm him),
-- the fictional McDhaba fast-food stall (no beef, ever), and recruitment billboards.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage.Shared.Config)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Pois = require(script.Parent.Pois)
local R = require(ReplicatedStorage.Shared.Remotes)

local Jobs = {}
local C = Color3.fromRGB
local Combat
local onShift = {} -- [Player] = true

local function sign(pos, w, h, text, bg, fg, ry)
	local part = Util.part({ Name = "Sign", Size = Vector3.new(w, h, 0.6), Color = bg, Material = Enum.Material.SmoothPlastic, CFrame = CFrame.new(pos) * CFrame.Angles(0, ry or 0, 0) }, workspace)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.CanvasSize = Vector2.new(w * 40, h * 40)
		g.Parent = part
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Text = text
		t.TextScaled = true
		t.Font = Enum.Font.FredokaOne
		t.TextColor3 = fg
		t.Parent = g
	end
	return part
end

local function post(pos, h)
	Util.part({ Name = "Post", Size = Vector3.new(0.8, h, 0.8), Color = C(70, 60, 55), Material = Enum.Material.Metal, CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) }, workspace)
end

-- ===== petrol pump cashier =====
local function shift(player, counter, clerk)
	if onShift[player] then
		return
	end
	local p = State.get(player)
	if not p then
		return
	end
	onShift[player] = true
	State.notify(player, "⛽ Shift started! Ring up customers (E). Watch out for robbers!", C(255, 230, 120))
	local earned = 0
	task.spawn(function()
		for round = 1, 6 do
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if not hrp or (hrp.Position - counter).Magnitude > 30 then
				State.notify(player, "You left the counter. Shift over.", C(255, 200, 120))
				break
			end
			local robber = round % 3 == 0
			local npc = Util.person(CFrame.lookAt(counter + Vector3.new(0, 0, 5), counter), { name = robber and "Masked Robber" or "Customer", role = robber and "thug" or "citizen" })
			npc:SetAttribute("Frozen", true)
			local done = false
			if robber then
				Util.say(npc, "THIS IS A ROBBERY! Hand over the cash! (...please?)", 6, true)
				local give = Util.prompt(npc.HumanoidRootPart, "Hand over ₹30", "Robber", { dist = 12 })
				local fight = Util.prompt(npc.HumanoidRootPart, "Disarm him!", "Robber", { dist = 12, hold = 1.2, key = Enum.KeyCode.F })
				give.Triggered:Connect(function(pl)
					if pl == player and not done then
						done = true
						State.spend(player, 30)
						Util.say(npc, "Ha! Thanks, boss!", 2, true)
					end
				end)
				fight.Triggered:Connect(function(pl)
					if pl == player and not done then
						done = true
						earned += 150
						State.pay(player, 150, "Hero bonus")
						Util.say(npc, "Aaah! Mummy!", 2, true)
						R.Announce:FireAllClients("🦸 " .. player.DisplayName .. " stopped a robbery at the petrol pump!", "funny")
						npc.HumanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 40, 30)
					end
				end)
			else
				Util.say(npc, ({ "Full tank, please!", "Two cigarettes... I mean chai.", "Air for the tyres?", "Petrol for my scooter!" })[math.random(4)], 5, true)
				local pp = Util.prompt(npc.HumanoidRootPart, "Ring up", "Customer", { dist = 12 })
				pp.Triggered:Connect(function(pl)
					if pl == player and not done then
						done = true
						earned += 40
						State.pay(player, 40, "Cashier")
						State.addXp(player, 6)
					end
				end)
			end
			local t0 = os.clock()
			while not done and os.clock() - t0 < 12 and player.Parent do
				task.wait(0.25)
			end
			if not done then
				Util.say(npc, "Too slow! I'm going elsewhere.", 2, true)
			end
			task.wait(0.8)
			npc:Destroy()
		end
		onShift[player] = nil
		State.notify(player, "⛽ Shift over! Earned ₹" .. earned, C(150, 255, 160))
	end)
end

local function petrolPump(pos)
	local counter = Util.part({ Name = "PumpCounter", Size = Vector3.new(10, 3.4, 3), Color = C(200, 60, 50), Material = Enum.Material.Metal, CFrame = CFrame.new(pos + Vector3.new(0, 1.7, 0)) }, workspace)
	Util.part({ Name = "Canopy", Size = Vector3.new(22, 0.6, 14), Color = C(235, 235, 225), Material = Enum.Material.Metal, CFrame = CFrame.new(pos + Vector3.new(0, 11, 8)) }, workspace)
	for _, dx in { -9, 9 } do
		post(pos + Vector3.new(dx, 0, 14), 11)
		Util.part({ Name = "Pump", Size = Vector3.new(2, 5, 2), Color = C(230, 190, 40), Material = Enum.Material.Metal, CFrame = CFrame.new(pos + Vector3.new(dx / 2, 2.5, 8)) }, workspace)
	end
	sign(pos + Vector3.new(0, 14, 8), 16, 3, "⛽ BHARAT-ISH PETROL PUMP", C(30, 90, 50), C(255, 240, 150))
	local clerk = Util.person(CFrame.lookAt(pos + Vector3.new(0, 0, -2.5), pos + Vector3.new(0, 0, 5)), { name = "Pump Owner", role = "citizen" })
	Util.billboard(clerk.Head, "⛽ Pump Owner (job: cashier ₹40/customer)", { y = 2.6, w = 300, h = 26, color = C(255, 230, 140), maxDist = 60 })
	Util.prompt(clerk.HumanoidRootPart, "Start cashier shift", "Petrol Pump", { hold = 0.3, dist = 10 }).Triggered:Connect(function(player)
		shift(player, pos + Vector3.new(0, 0, 0), clerk)
	end)
	Pois.add("Petrol Pump (job)", "⛽", pos, "job")
	return counter
end

-- ===== McDhaba (fictional, no beef) =====
local function mcDhaba(pos)
	Util.part({ Name = "McDhabaCounter", Size = Vector3.new(12, 3.4, 4), Color = C(235, 190, 40), Material = Enum.Material.SmoothPlastic, CFrame = CFrame.new(pos + Vector3.new(0, 1.7, 0)) }, workspace)
	Util.part({ Name = "Roof", Size = Vector3.new(14, 0.8, 7), Color = C(200, 40, 40), Material = Enum.Material.SmoothPlastic, CFrame = CFrame.new(pos + Vector3.new(0, 9, 0)) }, workspace)
	for _, dx in { -6, 6 } do
		post(pos + Vector3.new(dx, 0, 3), 9)
	end
	sign(pos + Vector3.new(0, 11.5, 0), 14, 3.4, "🍟 McDHABA  ·  100% NO BEEF 🐄", C(200, 40, 40), C(255, 220, 60))
	local cook = Util.person(CFrame.lookAt(pos + Vector3.new(0, 0, -3.2), pos + Vector3.new(0, 0, 5)), { name = "McDhaba Cook", role = "vendor" })
	Util.billboard(cook.Head, "🍔 McDhaba: Maharaja Paneer Burger ₹45", { y = 2.6, w = 300, h = 26, color = C(255, 230, 140), maxDist = 60 })
	Util.prompt(cook.HumanoidRootPart, "Order Paneer Burger (₹45)", "McDhaba", { hold = 0.3, dist = 10 }).Triggered:Connect(function(player)
		if not State.spend(player, 45) then
			State.notify(player, "A burger costs ₹45.", C(255, 200, 120))
			return
		end
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.Health = h.MaxHealth
		end
		Combat.applyBuff(player, { speed = 1.4, secs = 15 })
		State.notify(player, "🍔 Yummy! Full health and a 15s speed boost. (No beef, promise.)", C(150, 255, 160))
		Util.say(cook, "Enjoy! Zero beef, 100% paneer!", 3, true)
	end)
	Pois.add("McDhaba", "🍟", pos, "food")
end

function Jobs.init(combat)
	Combat = combat
	petrolPump(Vector3.new(-90, 0, 105))
	mcDhaba(Vector3.new(95, 0, 100))
	local ads = {
		{ Vector3.new(0, 0, 60), "TIRED OF THE HUSTLE?\nMOVE TO THE UNITED STATES OF BLOXBURG!\n🏡 Lawns · Quiet · No cows" },
		{ Vector3.new(-140, 0, -20), "UNITED STATES OF BLOXBURG\nNow hiring. Free tiny car!\nApply today 🇺🇸" },
		{ Vector3.new(150, 0, 40), "BLOXBURG REALTY\nYour dream cul-de-sac awaits!\nCall 1-800-NO-COWS" },
	}
	for _, a in ads do
		post(a[1] + Vector3.new(-8, 0, 0), 14)
		post(a[1] + Vector3.new(8, 0, 0), 14)
		sign(a[1] + Vector3.new(0, 15, 0), 20, 6, a[2], C(30, 70, 140), C(255, 255, 255))
	end
	Players.PlayerRemoving:Connect(function(pl)
		onShift[pl] = nil
	end)
end

return Jobs
