-- Flip-phone delivery: the player orders a vendor (spin machine, gangster, tailor) from the phone.
-- After Config.DELIVERY_WAIT seconds the NPC walks to the player, offers the service, then leaves.
-- Costs a fee on top of normal prices, with per-service cooldowns and one active order per player,
-- so it never replaces the Spin Bazaar. Reuses Spinners (spin panels) and Crew (hiring).
local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Spinners = require(script.Parent.Spinners)
local Crew = require(script.Parent.Crew)
local Creator = require(script.Parent.Creator)
local Pois = require(script.Parent.Pois)
local Walls = require(ReplicatedStorage.Shared.Walls)

local Delivery = {}
local C = Color3.fromRGB

local RIDE_QUIPS = {
	"Meter chalu, boss! Hold the rod, this auto has no seatbelts and no regrets.",
	"Traffic is a circus today, but I know a shortcut. (I do not.)",
	"Radio on, windows open, AQI free of charge!",
	"Sit tight! We are going over the pothole. Both of them.",
	"Rs per kilometre, smiles per minute: all included.",
	"Boss, you tip well. I can tell. Please prove me right.",
}
local RIDE_FIXED = {
	{ name = "Chai Chowk (home plaza)", emoji = "☕", pos = Vector3.new(0, 0, 14) },
	{ name = "Bazaar Lane", emoji = "🛍️", pos = Vector3.new(0, 0, -110) },
}
local rideBusy, rideCd = {}, {}

-- ===== Jugaad Auto: pay a few rupees, the rickshaw wala drives you to a place =====
local function rideFee(player, pos)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local d = hrp and (hrp.Position - pos).Magnitude or 100
	return math.clamp(5 + math.floor(d / 20), 5, 45)
end

function Delivery.rideList(player)
	local out, seen = {}, {}
	local function add(name, emoji, pos)
		if seen[name] then
			return
		end
		seen[name] = true
		table.insert(out, { name = name, emoji = emoji, pos = pos })
	end
	local slot = Pois.plots and Pois.plots.byPlayer[player]
	if slot then
		add("My home", "🏠", slot.cf.Position)
	end
	for _, f in RIDE_FIXED do
		add(f.name, f.emoji, f.pos)
	end
	for _, e in Pois.list do
		add(e.name, e.emoji, e.pos)
	end
	local list = {}
	for _, d in out do
		table.insert(list, { id = d.name, name = d.name, emoji = d.emoji, fee = rideFee(player, d.pos), pos = d.pos })
	end
	return list
end

-- standing spot near pos that is not inside a wall
local function landing(pos, char)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local function ground(x, z)
		local hit = workspace:Raycast(Vector3.new(x, pos.Y + 14, z), Vector3.new(0, -60, 0), params)
		return hit and hit.Position
	end
	local g = ground(pos.X, pos.Z)
	if g and not Walls.solidAt(g, { char }) then
		return g + Vector3.new(0, 3.5, 0)
	end
	for r = 5, 35, 5 do
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2 + r
			local gg = ground(pos.X + math.cos(a) * r, pos.Z + math.sin(a) * r)
			if gg and not Walls.solidAt(gg, { char }) then
				return gg + Vector3.new(0, 3.5, 0)
			end
		end
	end
	return pos + Vector3.new(0, 4, 0)
end

-- free = true for the showcase demo (no fare, no cooldown)
function Delivery.ride(player, destId, free)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum or hum.Health <= 0 or rideBusy[player] then
		return
	end
	if not free and (rideCd[player] or 0) > os.clock() then
		State.notify(player, "🛺 The auto is still catching its breath. One moment!", C(255, 200, 120))
		return
	end
	local dest
	for _, d in Delivery.rideList(player) do
		if d.id == destId then
			dest = d
			break
		end
	end
	if not dest then
		return
	end
	local fee = free and 0 or dest.fee
	if fee > 0 and not State.spend(player, fee) then
		State.notify(player, "🛺 The fare to " .. dest.name .. " is ₹" .. fee .. ". Not enough rupees!", C(255, 200, 120))
		return
	end
	rideBusy[player] = true
	rideCd[player] = os.clock() + 12
	R.Ride:FireClient(player, "start", dest.name, fee, RIDE_QUIPS[math.random(#RIDE_QUIPS)])
	pcall(function()
		player:RequestStreamAroundAsync(dest.pos, 3)
	end)
	task.delay(3.6, function()
		rideBusy[player] = nil
		if not player.Parent then
			return
		end
		local c2 = player.Character
		local r2 = c2 and c2:FindFirstChild("HumanoidRootPart")
		if r2 then
			r2.AssemblyLinearVelocity = Vector3.zero
			r2.CFrame = CFrame.new(landing(dest.pos, c2)) * CFrame.Angles(0, math.random() * 6, 0)
		end
		R.Ride:FireClient(player, "arrive", dest.name)
	end)
end
local ROLE = { arms = "thug", guru = "sadhu", weapons = "thug", fashion = "vendor", ability = "sadhu", crew = "gangleader", tailor = "shopkeeper" }
local ARRIVE = { "Delivery for you, boss! No tip needed. (Tip needed.)", "Your order has arrived, hot and ready!", "Jugaad Dial reporting for duty!", "Sorry for the delay, traffic was a circus." }
local BYE = { "Five stars please, boss!", "Rate us on the phone! Bye!", "Off to the next customer!" }


local byService = {}
for _, s in Config.DELIVERY do
	byService[s.id] = s
end
local cooldowns = {} -- [Player] = { [serviceId] = os.clock() expiry }
local active = {} -- [Player] = { id, arriveAt (os.clock), model, leaving }

local function menuFor(player)
	local p = State.get(player)
	local cds = cooldowns[player] or {}
	local list = {}
	for _, s in Config.DELIVERY do
		table.insert(list, {
			id = s.id, emoji = s.emoji, name = s.name, fee = s.fee, desc = s.desc,
			cd = math.max(0, math.ceil((cds[s.id] or 0) - os.clock())),
		})
	end
	local a = active[player]
	local pending
	if a then
		pending = { name = byService[a.id].emoji .. " " .. byService[a.id].name, eta = math.max(0, math.ceil(a.arriveAt - os.clock())), here = a.model ~= nil }
	end
	return { rupees = p and p.rupees or 0, services = list, pending = pending, wait = Config.DELIVERY_WAIT, dests = Delivery.rideList(player) }
end

local function sendMenu(player)
	R.OpenPanel:FireClient(player, "phone", menuFor(player))
end

-- Find a clear spot ~50 studs away to start walking from.
local function startPoint(hrp)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { hrp.Parent }
	params.FilterType = Enum.RaycastFilterType.Exclude
	for _ = 1, 10 do
		local ang = math.random() * math.pi * 2
		local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
		local from = hrp.Position
		local to = from + dir * 50
		if not workspace:Raycast(from, to - from, params) then
			local down = workspace:Raycast(to + Vector3.new(0, 15, 0), Vector3.new(0, -40, 0), params)
			if down and math.abs(down.Position.Y - (hrp.Position.Y - 3)) < 6 then
				return Vector3.new(to.X, hrp.Position.Y, to.Z)
			end
		end
	end
	return hrp.Position + hrp.CFrame.LookVector * -14
end

-- Walk the model to `goal` along a PathfindingService route; falls back to a straight walk if no path.
local function walkTo(m, goal, speed)
	local pts = {}
	local okPath, path = pcall(function()
		local pth = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = false })
		pth:ComputeAsync(m:GetPivot().Position, goal)
		return pth
	end)
	if okPath and path.Status == Enum.PathStatus.Success then
		for _, w in path:GetWaypoints() do
			table.insert(pts, w.Position)
		end
	end
	if #pts == 0 then
		pts = { goal }
	end
	for _, pt in pts do
		if not m.Parent then
			return
		end
		local here = m:GetPivot().Position
		local tgt = Vector3.new(pt.X, here.Y, pt.Z)
		local d = (tgt - here).Magnitude
		if d > 0.5 then
			local tw = Util.tweenModel(m, CFrame.lookAt(tgt, tgt + (tgt - here)), math.max(0.15, d / speed))
			if tw then
				tw.Completed:Wait()
			end
		end
	end
end

local function finish(player, a, id, sayBye)
	if a.done then
		return
	end
	a.done = true
	local m = a.model
	if id then
		Spinners.removeDelivered(id)
	end
	if m and m.Parent then
		if sayBye then
			Util.say(m, BYE[math.random(#BYE)], 2.5, true)
			task.wait(1.2)
		end
		local pos = m:GetPivot().Position
		walkTo(m, pos + (a.leaveDir or Vector3.new(1, 0, 0)) * 45, 14)
		if m.Parent then
			m:Destroy()
		end
	end
	if active[player] == a then
		active[player] = nil
	end
	if player.Parent then
		sendMenu(player)
	end
end

local function deliver(player, a, s)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		State.addRupees(player, s.fee)
		State.notify(player, "Delivery cancelled, fee refunded.", C(255, 200, 120))
		active[player] = nil
		return
	end
	local from = startPoint(hrp)
	local m = Util.person(CFrame.lookAt(from, hrp.Position), { name = s.name, role = ROLE[s.id] })
	m:SetAttribute("Frozen", true)
	m.Parent = m.Parent or workspace
	a.model = m
	Util.billboard(m.Head, "📦 " .. s.emoji .. " " .. s.name .. " (for " .. player.DisplayName .. ")", { y = 2.6, w = 280, h = 26, color = C(150, 255, 160), maxDist = 90 })
	State.notify(player, "📱 " .. s.name .. " is nearby. Look for the 📦 tag!", C(150, 255, 160))
	local flat = from - hrp.Position
	a.leaveDir = flat.Magnitude > 1 and (flat * Vector3.new(1, 0, 1)).Unit or Vector3.new(1, 0, 0)
	local stop = hrp.Position + a.leaveDir * 5
	walkTo(m, Vector3.new(stop.X, from.Y, stop.Z), 14)
	if m.Parent then
		m:PivotTo(CFrame.lookAt(m:GetPivot().Position, Vector3.new(hrp.Position.X, m:GetPivot().Position.Y, hrp.Position.Z)))
	end
	if not m.Parent or not player.Parent then
		return finish(player, a, nil, false)
	end
	Util.say(m, ARRIVE[math.random(#ARRIVE)], 3, true)
	local id
	local function prompt(action)
		return Util.prompt(m.HumanoidRootPart, action, s.name, { hold = 0.3, dist = 12, role = "Owner", ownerId = player.UserId })
	end
	if s.kind == "spin" then
		id = Spinners.addDelivered(player, s.id, m)
		prompt("Browse").Triggered:Connect(function(who)
			if who == player and id then
				R.OpenPanel:FireClient(player, "spin", Spinners.panel(id, player))
			end
		end)
		R.OpenPanel:FireClient(player, "spin", Spinners.panel(id, player))
	elseif s.kind == "crew" then
		prompt("Hire (₹" .. Crew.cost(player) .. ")").Triggered:Connect(function(who)
			if who == player and Crew.hire(player, m) then
				a.leaveNow = true
			end
		end)
	elseif s.kind == "tailor" then
		prompt("Shop clothes").Triggered:Connect(function(who)
			if who == player then
				Creator.openShop(player)
			end
		end)
		Creator.openShop(player)
	end
	local t0 = os.clock()
	while os.clock() - t0 < Config.DELIVERY_STAY and m.Parent and player.Parent and not a.leaveNow do
		task.wait(0.5)
	end
	finish(player, a, id, true)
end

function Delivery.init()
	R.PhoneOrder.OnServerEvent:Connect(function(player, action, id)
		if action == "menu" then
			sendMenu(player)
			return
		end
		if action == "ride" then
			if type(id) == "string" then
				Delivery.ride(player, id, false)
				sendMenu(player)
			end
			return
		end
		if action ~= "order" or type(id) ~= "string" then
			return
		end
		local s = byService[id]
		local p = State.get(player)
		if not s or not p then
			return
		end
		if not (player.Character and player.Character:FindFirstChild("HumanoidRootPart")) then
			return
		end
		if active[player] then
			State.notify(player, "📱 You already have an order on the way.", C(255, 200, 120))
			return
		end
		local cds = cooldowns[player] or {}
		cooldowns[player] = cds
		if (cds[id] or 0) > os.clock() then
			State.notify(player, "📱 " .. s.name .. " is busy. Try again in " .. math.ceil(cds[id] - os.clock()) .. "s.", C(255, 200, 120))
			return
		end
		if not State.spend(player, s.fee) then
			State.notify(player, "📱 Delivery fee is ₹" .. s.fee, C(255, 200, 120))
			return
		end
		cds[id] = os.clock() + s.cd
		local a = { id = id, arriveAt = os.clock() + Config.DELIVERY_WAIT }
		active[player] = a
		State.notify(player, "📱 Order placed! " .. s.name .. " arrives in about " .. Config.DELIVERY_WAIT .. " seconds.", C(150, 255, 160))
		sendMenu(player)
		task.spawn(function()
			task.wait(Config.DELIVERY_WAIT)
			if player.Parent and active[player] == a then
				local ok, err = pcall(deliver, player, a, s)
				if not ok then
					warn("[Delivery] " .. tostring(err))
					if a.model then
						a.model:Destroy()
					end
					if active[player] == a then
						active[player] = nil
					end
				end
			end
		end)
	end)
	Players.PlayerRemoving:Connect(function(pl)
		local a = active[pl]
		if a and a.model then
			a.model:Destroy()
		end
		active[pl] = nil
		cooldowns[pl] = nil
		rideBusy[pl] = nil
		rideCd[pl] = nil
	end)
end

return Delivery
