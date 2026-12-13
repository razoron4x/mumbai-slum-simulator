-- River aura spin: the Goods River gives you an aura. Stand on one of the piers along the river and jump in, or use the
-- Spins hub from anywhere (the client plays the same river dive wherever you are). Costs one Bazaar Ticket, or a free
-- dip every 15 minutes. Tickets are earned in game only; nothing here is sold for Robux.
-- /demo riverspin [tier] plays the dive for free without granting anything.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local R = require(ReplicatedStorage.Shared.Remotes)
local Net = require(ReplicatedStorage.Shared.Net)
local Config = require(ReplicatedStorage.Shared.Config)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Extras = require(script.Parent.Extras)

local RiverSpin = {}
local ODDS = { { tier = 1, w = 46 }, { tier = 2, w = 28 }, { tier = 3, w = 15 }, { tier = 4, w = 8 }, { tier = 5, w = 3 } }
local FREE_EVERY = 900
local DUP_CASH = 150 -- per tier, when you roll an aura you already have or better
local piers = {} -- { pos = Vector3 (deck), water = Vector3 }
local busyUntil = {}

local function roll()
	local total = 0
	for _, o in ODDS do
		total += o.w
	end
	local r = math.random() * total
	for _, o in ODDS do
		r -= o.w
		if r <= 0 then
			return o.tier
		end
	end
	return 1
end

local function alive(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hrp and hum and hum.Health > 0 then
		return hrp
	end
	return nil
end

local function nearPier(pos)
	local best, bd = nil, 1e9
	for _, p in piers do
		local d = (p.pos - pos).Magnitude
		if d < bd then
			best, bd = p, d
		end
	end
	return best, bd
end

local function spin(player, mode)
	local p = State.get(player)
	local hrp = alive(player)
	if not p or not hrp then
		return
	end
	local now = os.clock()
	if (busyUntil[player] or 0) > now then
		return
	end
	if mode == "auto" then
		mode = os.time() >= (p.riverFreeAt or 0) and "free" or "ticket"
	end
	if mode == "free" then
		if os.time() < (p.riverFreeAt or 0) then
			State.notify(player, "The river needs a rest. Free dip in " .. math.ceil((p.riverFreeAt - os.time()) / 60) .. " min.", Color3.fromRGB(255, 200, 120))
			return
		end
		p.riverFreeAt = os.time() + FREE_EVERY
	else
		if not State.removeItem(player, "bazaar_ticket", 1) then
			State.notify(player, "You need a Bazaar Ticket (or wait for your free dip). Find tickets in garbage bags.", Color3.fromRGB(255, 200, 120))
			return
		end
	end
	busyUntil[player] = now + 9
	local tier = roll()
	local dup = not State.grantAura(player, tier)
	local cash = 0
	if dup then
		cash = DUP_CASH * tier
		State.addRupees(player, cash)
	end
	local pier, dist = nearPier(hrp.Position)
	local at = pier ~= nil and dist <= 20
	Net.push(player, "riverspin", { tier = tier, dup = dup, cash = cash, atRiver = at, water = at and pier.water or nil, mode = mode })
	if tier >= 5 then
		R.Announce:FireAllClients("The river blessed " .. player.DisplayName .. " with a LEGENDARY aura!", "funny")
	end
end

Net.on("riverspin", function(player, mode)
	spin(player, mode == "free" and "free" or mode == "auto" and "auto" or "ticket")
end)

Net.on("riverinfo", function(player)
	local p = State.get(player)
	if not p then
		return
	end
	local odds = {}
	local total = 0
	for _, o in ODDS do
		total += o.w
	end
	for _, o in ODDS do
		table.insert(odds, { tier = o.tier, pct = math.floor(o.w / total * 1000 + 0.5) / 10, name = Config.AURA_NAMES[o.tier] })
	end
	Net.push(player, "riverinfo", { tickets = State.count(player, "bazaar_ticket"), freeIn = math.max(0, (p.riverFreeAt or 0) - os.time()), odds = odds, aura = p.auraTier or 0 })
end)

function RiverSpin.demo(player, tier)
	tier = math.clamp(math.floor(tonumber(tier) or 4), 1, 5)
	local hrp = alive(player)
	if not hrp then
		return
	end
	local pier, dist = nearPier(hrp.Position)
	local at = pier ~= nil and dist <= 20
	Net.push(player, "riverspin", { tier = tier, dup = true, cash = 0, atRiver = at, water = at and pier.water or nil, demo = true })
end

function RiverSpin.firstPier()
	return piers[1]
end

-- ===== piers
local function groundAt(x, z, ignore)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(Vector3.new(x, 60, z), Vector3.new(0, -120, 0), params)
	return hit and hit.Position or nil
end

local function buildPier(folder, a, tan, side, ignore)
	local half = Extras.RIVER_HALF or 17
	local edge = a + side * (half + 2)
	local g = groundAt(edge.X, edge.Z, ignore)
	if not g or g.Y < -1.5 or g.Y > 4 then
		return nil
	end
	local deck = Vector3.new(g.X, g.Y + 0.35, g.Z)
	local cf = CFrame.lookAt(deck, deck - side) -- faces the river
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = ignore
	for _, hitPart in workspace:GetPartBoundsInBox(cf * CFrame.new(0, 3.5, 0), Vector3.new(8, 6, 12), op) do
		if hitPart.CanCollide and hitPart ~= workspace.Terrain then
			return nil
		end
	end
	local function box(size, off, color, mat, props)
		local part = Util.part({ Size = size, Color = color, Material = mat or Enum.Material.Wood, Anchored = true, CFrame = cf * CFrame.new(off) }, folder)
		for k, v in props or {} do
			part[k] = v
		end
		return part
	end
	local wood, dark = Color3.fromRGB(122, 86, 52), Color3.fromRGB(78, 54, 34)
	local deckPart = box(Vector3.new(6, 0.5, 11), Vector3.new(0, 0, 0), wood)
	deckPart.Name = "RiverPierDeck"
	for _, sx in { -2.7, 2.7 } do
		for _, sz in { -5, 0, 5 } do
			box(Vector3.new(0.5, 4.2, 0.5), Vector3.new(sx, -1.7, sz), dark)
		end
		box(Vector3.new(0.3, 0.3, 11), Vector3.new(sx, 1.1, 0), dark)
	end
	-- sign at the land end
	local post = box(Vector3.new(0.5, 10.5, 0.5), Vector3.new(0, 5.2, 5.2), dark)
	local board = box(Vector3.new(8, 2.8, 0.4), Vector3.new(0, 10.6, 5.2), Color3.fromRGB(24, 60, 30), Enum.Material.SmoothPlastic)
	Util.billboard(board, "RIVER AURA SPIN", { y = 0, w = 340, h = 44, color = Color3.fromRGB(150, 255, 140), maxDist = 160, onTop = true })
	pcall(function()
		require(script.Parent.Pois).add("River Aura Spin", "W", deck, "river")
	end)
	local lamp = Instance.new("PointLight")
	lamp.Color = Color3.fromRGB(140, 255, 130)
	lamp.Range = 16
	lamp.Brightness = 1.2
	lamp.Shadows = false
	lamp.Parent = board
	local water = Vector3.new(a.X, -3, a.Z)
	local anchor = box(Vector3.new(1, 1, 1), Vector3.new(0, 1, -2), wood, nil, { Transparency = 1, CanCollide = false })
	local prompt = Util.prompt(anchor, "Jump in!", "River Aura Spin", { hold = 0.4, dist = 10 })
	prompt.Triggered:Connect(function(player)
		spin(player, "auto")
	end)
	return { pos = deck, water = water }
end

function RiverSpin.init()
	local folder = Instance.new("Folder")
	folder.Name = "RiverAuraPiers"
	folder.Parent = workspace
	local pts = Extras.riverPath()
	local ignore = { folder }
	for _, n in { "GoodsRiver", "RiverDetail" } do
		local f = workspace:FindFirstChild(n, true)
		if f then
			table.insert(ignore, f)
		end
	end
	for _, pl in Players:GetPlayers() do
		if pl.Character then
			table.insert(ignore, pl.Character)
		end
	end
	local want, lastIdx = 3, -100
	local n = #pts
	for i = math.floor(n * 0.08), n - 3, 2 do
		if #piers >= want then
			break
		end
		if i - lastIdx >= math.max(8, n // 6) then
			local a, b = pts[i], pts[i + 1]
			local tan = (b - a)
			if tan.Magnitude > 0.1 then
				tan = tan.Unit
				local side = Vector3.new(-tan.Z, 0, tan.X)
				for _, s in { 1, -1 } do
					local pier = buildPier(folder, a, tan, side * s, ignore)
					if pier then
						table.insert(piers, pier)
						lastIdx = i
						break
					end
				end
			end
		end
	end
	if #piers == 0 then
		warn("[RiverSpin] no free bank found for a pier")
	end
	Players.PlayerRemoving:Connect(function(pl)
		busyUntil[pl] = nil
	end)
end

return RiverSpin
