-- Late world pass (runs after everything is built): duller bazaar, smoke, utility poles and live wires,
-- a trash-clogged river with runoff pipes, and NPCs chucking rubbish into the river.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Extras = require(script.Parent.Extras)
local Neighborhood = require(script.Parent.Neighborhood)
local Districts = require(script.Parent.Districts)
local Shops = require(script.Parent.Shops)
local Litter = require(script.Parent.Litter)

local WorldPass = {}
local C = Color3.fromRGB

local function step(name, fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		warn("[WorldPass] " .. name .. ": " .. tostring(err))
	end
end

-- ===== dull the colours (the bazaar was far too cheerful) =====
local function dull(root, amount)
	local n = 0
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and d.Material ~= Enum.Material.Neon and d.Transparency < 0.5 then
			local h, s, v = d.Color:ToHSV()
			d.Color = Color3.fromHSV(h, s * (1 - amount), v * 0.92)
			n += 1
			if n % 1500 == 0 then
				task.wait()
			end
		end
	end
end

-- ===== smoke / cooking fires: more in the cramped areas =====
local function smokeUp(root)
	local n = 0
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Roof" and math.random() < 0.14 then
			Util.smoke(d, math.random(3, 6), 0.32, C(110, 106, 100))
			n += 1
			if n % 40 == 0 then
				task.wait()
			end
		end
	end
end

-- ===== utility poles with sagging wires and live-wire hazards =====
local function wire(folder, a, b, sag)
	local mid = (a + b) / 2
	local m1, m2 = a:Lerp(mid, 0.5) , mid:Lerp(b, 0.5)
	local low = mid - Vector3.new(0, sag, 0)
	for _, seg in { { a, low }, { low, b } } do
		local p0, p1 = seg[1], seg[2]
		local len = (p1 - p0).Magnitude
		Util.part({ Name = "Wire", Size = Vector3.new(0.14, 0.14, len), Color = C(14, 14, 16), Material = Enum.Material.SmoothPlastic, CanCollide = false, CastShadow = false, CFrame = CFrame.lookAt((p0 + p1) / 2, p1) }, folder)
	end
end

local function poles(map)
	local rng = Random.new(31)
	local folder = Instance.new("Folder")
	folder.Name = "UtilityPoles"
	folder.Parent = map.world
	local count = 0
	local function pole(x, z, horizontal)
		Util.part({ Name = "Pole", Shape = Enum.PartType.Cylinder, Size = Vector3.new(18, 0.9, 0.9), Color = C(86, 70, 54), Material = Enum.Material.Wood, CFrame = CFrame.new(x, 9, z) * CFrame.Angles(0, 0, math.rad(90)) }, folder)
		local arm = Util.part({ Name = "Crossarm", Size = horizontal and Vector3.new(0.5, 0.5, 7) or Vector3.new(7, 0.5, 0.5), Color = C(70, 56, 42), Material = Enum.Material.Wood, CFrame = CFrame.new(x, 16.5, z) }, folder)
		if rng:NextNumber() < 0.5 then
			Util.part({ Name = "Transformer", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 2.2, 2.2), Color = C(96, 100, 98), Material = Enum.Material.Metal, CFrame = CFrame.new(x + 1.4, 13, z) * CFrame.Angles(0, 0, math.rad(90)) }, folder)
		end
		return arm
	end
	local prev
	for _, r in Neighborhood.roads do
		local horizontal = (r.x2 - r.x1) > (r.z2 - r.z1)
		local len = horizontal and (r.x2 - r.x1) or (r.z2 - r.z1)
		local list = {}
		for i = 0, math.floor(len / 15) do
			local t = i * 15 + rng:NextNumber(-2, 2)
			local x = horizontal and (r.x1 + t) or r.x1 - 1.5
			local z = horizontal and (r.z1 - 1.5) or (r.z1 + t)
			if not Neighborhood.inRect(x, z) then
				pole(x, z, not horizontal)
				table.insert(list, Vector3.new(x, 16.5, z))
				count += 1
				-- live wire dangling off every third pole
				if i % 4 == 1 and Districts.zapper then
					pcall(Districts.zapper, folder, rng, x + (horizontal and 0 or 3), z + (horizontal and 3 or 0), 0)
				end
			end
		end
		for i = 2, #list do
			for off = -2.4, 2.4, 1.6 do
				local o = horizontal and Vector3.new(0, 0, off) or Vector3.new(off, 0, 0)
				wire(folder, list[i - 1] + o, list[i] + o, rng:NextNumber(0.8, 2))
			end
		end
		if count % 6 == 0 then
			task.wait()
		end
	end
	-- poles scattered through the open districts with tangles hanging off them
	local placed, tries = 0, 0
	while placed < 90 and tries < 1500 do
		tries += 1
		local x, z = rng:NextNumber(-320, 320), rng:NextNumber(-430, 270)
		if not Neighborhood.inRect(x, z) and Extras.riverDist(x, z) > 24 and not Neighborhood.onRoad(x, z, 2) and x * x + z * z > 62 * 62 then
			pole(x, z, rng:NextNumber() < 0.5)
			if placed % 2 == 0 and Districts.zapper then
				pcall(Districts.zapper, folder, rng, x + 2.5, z, 0)
			end
			placed += 1
			if placed % 8 == 0 then
				task.wait()
			end
		end
	end
end

-- ===== river: clogged trash that doesn't move, runoff pipes, knives for the lucky =====
local TRASH = {
	function(rng) return { Shape = Enum.PartType.Ball, Size = Vector3.new(2.6, 1.9, 2.4), Color = C(24, 24, 27), Material = Enum.Material.SmoothPlastic, Reflectance = 0.08 } end,
	function(rng) return { Size = Vector3.new(0.5, 0.35, rng:NextNumber(4, 9)), Color = C(125, 90, 56), Material = Enum.Material.WoodPlanks } end,
	function(rng) return { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 3, 3), Color = C(28, 28, 30), Material = Enum.Material.Rubber } end,
	function(rng) return { Size = Vector3.new(3, 2.6, 3), Color = C(130, 96, 60), Material = Enum.Material.WoodPlanks } end,
	function(rng) return { Size = Vector3.new(3.4, 0.25, 2.6), Color = C(175, 140, 96), Material = Enum.Material.Fabric } end,
	function(rng) return { Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 1.4, 1.4), Color = C(60, 110, 190), Material = Enum.Material.SmoothPlastic } end,
	function(rng) return { Size = Vector3.new(2.2, 0.3, 1.8), Color = C(30, 30, 33), Material = Enum.Material.SmoothPlastic } end,
	function(rng) return { Size = Vector3.new(2.4, 0.2, 3), Color = C(150, 70, 60), Material = Enum.Material.Fabric } end, -- ragged cloth
	function(rng) return { Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.3, 0.6, 0.6), Color = C(100, 80, 40), Material = Enum.Material.Glass, Transparency = 0.3 } end,
}
local KNIFE_CHANCE = 0.05

local function river(map)
	local rng = Random.new(808)
	local folder = Instance.new("Folder")
	folder.Name = "RiverClogs"
	folder.Parent = map.world
	local pts = Extras.riverPath()
	local made = 0
	-- dams: dense rafts of rubbish that bridge the whole width and sit still
	for i = 3, #pts - 3, 3 do
		if rng:NextNumber() < 0.7 then
			local p = pts[i]
			local tan = (pts[i + 1] - pts[i - 1]).Unit
			local side = Vector3.new(-tan.Z, 0, tan.X)
			local pieces = rng:NextInteger(7, 16)
			for _ = 1, pieces do
				local def = TRASH[rng:NextInteger(1, #TRASH)](rng)
				def.CanCollide = false
				def.CastShadow = false
				local pos = p + side * rng:NextNumber(-15, 15) + tan * rng:NextNumber(-5, 5)
				def.CFrame = CFrame.new(pos.X, 0.35 + rng:NextNumber(0, 1.1), pos.Z) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, 6), rng:NextNumber(-0.2, 0.2) + ((def.Shape == Enum.PartType.Cylinder and math.rad(90)) or 0))
				local part = Util.part(def, folder)
				made += 1
				if rng:NextNumber() < KNIFE_CHANCE and Config.Items.rusty_knife then
					part:SetAttribute("Knife", true)
					Util.billboard(part, "🔪 something shiny...", { y = 2.2, w = 170, h = 24, color = C(230, 240, 255), maxDist = 30 })
					local pp = Util.prompt(part, "Grab", "Rusty knife", { hold = 0.6, dist = 12 })
					pp.Triggered:Connect(function(player)
						if not part.Parent then
							return
						end
						part:Destroy()
						State.addItem(player, "rusty_knife", 1)
						State.notify(player, "🔪 You fished a rusty knife out of the muck! (Lucky.)", C(255, 220, 140))
					end)
				end
			end
			if made % 40 == 0 then
				task.wait()
			end
		end
	end
	-- runoff pipes: homes dumping into the river, with a stream and a drip
	for i = 6, #pts - 6, 9 do
		local p = pts[i]
		local tan = (pts[i + 1] - pts[i - 1]).Unit
		local side = Vector3.new(-tan.Z, 0, tan.X)
		for _, s in { -1, 1 } do
			if rng:NextNumber() < 0.55 then
				local mouth = p + side * s * 13
				local origin = p + side * s * 20
				local cf = CFrame.lookAt(Vector3.new(origin.X, 3, origin.Z), Vector3.new(mouth.X, 2.4, mouth.Z))
				local len = (mouth - origin).Magnitude
				if not Neighborhood.inRect(origin.X, origin.Z) then
					Util.part({ Name = "WallStub", Size = Vector3.new(5, 7, 1.6), Color = C(112, 104, 94), Material = Enum.Material.Concrete, CFrame = CFrame.lookAt(Vector3.new(origin.X, 3.5, origin.Z), Vector3.new(mouth.X, 3.5, mouth.Z)) }, folder)
					local pipe = Util.part({ Name = "DrainPipe", Shape = Enum.PartType.Cylinder, Size = Vector3.new(len, 1.2, 1.2), Color = C(80, 82, 84), Material = Enum.Material.Metal, CanCollide = false, CFrame = CFrame.new((origin + mouth) / 2 + Vector3.new(0, 2.7, 0), mouth + Vector3.new(0, 2.4, 0)) * CFrame.Angles(0, math.rad(90), 0) }, folder)
					Util.part({ Name = "Stream", Size = Vector3.new(1.1, 0.25, 6), Color = C(92, 82, 54), Material = Enum.Material.Glass, Transparency = 0.25, CanCollide = false, CFrame = CFrame.lookAt(Vector3.new(mouth.X, 1.4, mouth.Z), Vector3.new(mouth.X + side.X * -s * 0, 0.2, mouth.Z)) * CFrame.Angles(math.rad(-80), 0, 0) }, folder)
					local att = Instance.new("Attachment")
					att.Position = Vector3.new(len / 2, 0, 0)
					att.Parent = pipe
					local em = Instance.new("ParticleEmitter")
					em.Texture = "rbxasset://textures/particles/smoke_main.dds"
					em.Color = ColorSequence.new(C(96, 86, 56))
					em.Size = NumberSequence.new(0.6, 1.4)
					em.Transparency = NumberSequence.new(0.4, 1)
					em.Lifetime = NumberRange.new(0.8, 1.4)
					em.Speed = NumberRange.new(3, 6)
					em.Acceleration = Vector3.new(0, -26, 0)
					em.Rate = 12
					em.Parent = att
				end
			end
		end
		if i % 18 == 0 then
			task.wait()
		end
	end
	-- NPCs near the river sometimes chuck a bag in; it lands and joins the clog
	task.spawn(function()
		while true do
			task.wait(5)
			local near = {}
			for _, pl in Players:GetPlayers() do
				local hrp = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
				if hrp then
					table.insert(near, hrp.Position)
				end
			end
			if #near > 0 then
				local tries = 0
				for model in Util.npcs do
					tries += 1
					if tries > 300 then
						break
					end
					if model.Parent and not model:GetAttribute("Fightable") then
						local pos = model:GetPivot().Position
						if Extras.riverDist(pos.X, pos.Z) < 34 then
							for _, q in near do
								if (q - pos).Magnitude < 70 then
									if math.random() < 0.15 then
										Util.say(model, ({ "Just throw it in the river!", "Nobody will notice...", "Ek, do, teen... SPLASH!", "The river takes everything." })[math.random(4)], 3)
										local bag = Util.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.8, 1.4, 1.6), Color = C(24, 24, 27), Material = Enum.Material.SmoothPlastic, CanCollide = false, CFrame = CFrame.new(pos + Vector3.new(0, 4, 0)) }, folder)
										local best, bp = 1e9, pos
										for k = 1, #pts, 2 do
											local d = (pts[k] - pos).Magnitude
											if d < best then
												best, bp = d, pts[k]
											end
										end
										local land = bp + Vector3.new(math.random(-6, 6), 0.5, math.random(-6, 6))
										TweenService:Create(bag, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(land) }):Play()
									end
									break
								end
							end
						end
					end
				end
			end
		end
	end)
end

-- ===== rubbish on rooftops and in front of businesses =====
local function litterUp(map)
	local rng = Random.new(5150)
	local folder = Instance.new("Folder")
	folder.Name = "RoofAndShopLitter"
	folder.Parent = map.world
	local hood = map.world:FindFirstChild("Neighborhood")
	local n = 0
	if hood then
		for _, d in hood:GetDescendants() do
			if d:IsA("BasePart") and d.Material == Enum.Material.CorrodedMetal and d.Size.Y < 0.7 and d.Size.X > 5 and d.Position.Y > 5 and rng:NextNumber() < 0.3 then
				for _ = 1, rng:NextInteger(1, 3) do
					local def = TRASH[rng:NextInteger(1, #TRASH)](rng)
					def.CanCollide = false
					def.CastShadow = false
					local half = Vector3.new(d.Size.X / 2 - 1, 0, d.Size.Z / 2 - 1)
					local pos = d.Position + Vector3.new(rng:NextNumber(-half.X, half.X), d.Size.Y / 2 + def.Size.Y / 2 + 0.6, rng:NextNumber(-half.Z, half.Z))
					def.CFrame = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 6), (def.Shape == Enum.PartType.Cylinder) and math.rad(90) or 0)
					Util.part(def, folder)
				end
				n += 1
				if n % 30 == 0 then
					task.wait()
				end
			end
		end
	end
	-- in front of every shop: bags, cardboard and a crate or two
	for _, def in Shops.defs do
		for k = 1, rng:NextInteger(2, 4) do
			local pos = Vector3.new(def.x + rng:NextNumber(-8, 8), 0, def.z + def.face * rng:NextNumber(7, 12))
			Litter.buildPile(folder, rng, pos, ({ "bags", "cardboard", "crates", "bags", "sacks" })[rng:NextInteger(1, 5)])
		end
	end
	-- and beside the market stalls
	for i, st in Neighborhood.stalls do
		if rng:NextNumber() < 0.35 then
			Litter.buildPile(folder, rng, st.pos + st.toLane * 4 + Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3)), ({ "bags", "cardboard", "scrap" })[rng:NextInteger(1, 3)])
		end
		if i % 12 == 0 then
			task.wait()
		end
	end
end

-- cheap perf win: tiny decor parts stop casting shadows (thousands of them across the slum)
local function trimShadows(root)
	local n = 0
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and d.CastShadow then
			local s = d.Size
			if math.max(s.X, s.Y, s.Z) < 1.6 then
				d.CastShadow = false
			end
			n += 1
			if n % 3000 == 0 then
				task.wait()
			end
		end
	end
end

-- ===== a more believable river: murky depth, mud bed, foam edges, reeds, rocks and slow-flowing scum =====
local function riverLook(map)
	local rng = Random.new(7070)
	local gr = map.world:FindFirstChild("GoodsRiver")
	if not gr then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "RiverDetail"
	folder.Parent = map.world
	local murks = { C(58, 66, 42), C(66, 62, 40), C(52, 60, 48), C(72, 66, 44) }
	local n = 0
	for _, d in gr:GetChildren() do
		if d.Name == "Water" and d:IsA("BasePart") then
			d.Color = murks[rng:NextInteger(1, #murks)]
			d.Transparency = 0.22
			d.Reflectance = 0.12
			n += 1
			-- dark bed underneath so the water reads as deep and murky
			Util.part({ Name = "RiverBed", Size = Vector3.new(d.Size.X + 3, 0.6, d.Size.Z), Color = C(34, 28, 20), Material = Enum.Material.Mud, CanCollide = false, CFrame = d.CFrame * CFrame.new(0, -1.6, 0) }, folder)
			if n % 2 == 0 then
				for _, side in { -1, 1 } do
					-- foam scum hugging each bank
					Util.part({ Name = "Foam", Size = Vector3.new(1.4, 0.06, d.Size.Z * rng:NextNumber(0.5, 0.9)), Color = C(200, 202, 190), Material = Enum.Material.SmoothPlastic, Transparency = 0.45, CanCollide = false, CFrame = d.CFrame * CFrame.new(side * (d.Size.X / 2 - 1.2), 0.55, rng:NextNumber(-3, 3)) }, folder)
				end
			end
			if n % 3 == 0 then
				for _, side in { -1, 1 } do
					local bx = side * (d.Size.X / 2 + rng:NextNumber(1.5, 4.5))
					-- rocks, snagged rubbish and reed tufts on the muddy banks
					for _ = 1, rng:NextInteger(1, 3) do
						local sz = rng:NextNumber(1, 3)
						Util.part({ Name = "BankRock", Shape = Enum.PartType.Ball, Size = Vector3.new(sz * 1.3, sz * 0.8, sz), Color = C(88, 84, 78), Material = Enum.Material.Slate, CFrame = d.CFrame * CFrame.new(bx + rng:NextNumber(-1, 1), 0.5, rng:NextNumber(-d.Size.Z / 2, d.Size.Z / 2)) * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0) }, folder)
					end
					for _ = 1, rng:NextInteger(0, 2) do
						local def = TRASH[rng:NextInteger(1, #TRASH)](rng)
						def.CanCollide = false
						def.CFrame = d.CFrame * CFrame.new(bx + rng:NextNumber(-1.5, 1.5), 0.6, rng:NextNumber(-d.Size.Z / 2, d.Size.Z / 2)) * CFrame.Angles(0, rng:NextNumber(0, 6), (def.Shape == Enum.PartType.Cylinder) and math.rad(90) or 0)
						Util.part(def, folder)
					end
					if rng:NextNumber() < 0.6 then
						local cx, cz = bx, rng:NextNumber(-d.Size.Z / 2, d.Size.Z / 2)
						for _ = 1, rng:NextInteger(4, 8) do
							local h = rng:NextNumber(3, 5.5)
							Util.part({ Name = "Reed", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 0.15, 0.15), Color = C(96, 112, 54), Material = Enum.Material.Grass, CanCollide = false, CastShadow = false, CFrame = d.CFrame * CFrame.new(cx + rng:NextNumber(-1.2, 1.2), h / 2, cz + rng:NextNumber(-1.2, 1.2)) * CFrame.Angles(rng:NextNumber(-0.25, 0.25), 0, math.rad(90) + rng:NextNumber(-0.25, 0.25)) }, folder)
						end
					end
				end
			end
			if n % 20 == 0 then
				task.wait()
			end
		end
	end
	-- slow-moving scum, foam and oil flowing downstream (about 36 parts, moved gently on the server)
	local pts = Extras.riverPath()
	local cum = { 0 }
	for i = 2, #pts do
		cum[i] = cum[i - 1] + (pts[i] - pts[i - 1]).Magnitude
	end
	local total = cum[#pts]
	local function pathAt(sv)
		sv = sv % total
		for i = 2, #pts do
			if cum[i] >= sv then
				local t = (sv - cum[i - 1]) / math.max(cum[i] - cum[i - 1], 0.001)
				return pts[i - 1]:Lerp(pts[i], t), (pts[i] - pts[i - 1]).Unit
			end
		end
		return pts[#pts], Vector3.new(0, 0, -1)
	end
	local flow = {}
	local cols = { C(214, 216, 200), C(120, 100, 150), C(90, 90, 70), C(206, 190, 150) }
	for _ = 1, 36 do
		local part = Util.part({ Name = "Scum", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, rng:NextNumber(2, 6), rng:NextNumber(2, 5)), Color = cols[rng:NextInteger(1, #cols)], Material = Enum.Material.SmoothPlastic, Transparency = 0.5, CanCollide = false, CastShadow = false }, folder)
		table.insert(flow, { part = part, s = rng:NextNumber(0, total), off = rng:NextNumber(-8, 8), v = rng:NextNumber(1.2, 2.6) })
	end
	task.spawn(function()
		while true do
			task.wait(0.15)
			for _, f in flow do
				f.s += f.v * 0.15
				local pos, tan = pathAt(f.s)
				local side = Vector3.new(-tan.Z, 0, tan.X)
				local wp = pos + side * f.off
				f.part.CFrame = CFrame.new(wp.X, 0.4, wp.Z) * CFrame.Angles(0, 0, math.rad(90))
			end
		end
	end)
end


-- random aerial cable tangles strung between buildings and poles through the slum core
local function cables(map)
	local rng = Random.new(4242)
	local folder = Instance.new("Folder")
	folder.Name = "CableTangles"
	folder.Parent = map.world
	local made, tries = 0, 0
	while made < 260 and tries < 3000 do
		tries += 1
		local x, z = rng:NextNumber(-300, 300), rng:NextNumber(-420, 270)
		if Neighborhood.inRect(x, z) and Extras.riverDist(x, z) > 28 then
			local ang = rng:NextNumber(0, math.pi)
			local len = rng:NextNumber(8, 15)
			local dx, dz = math.cos(ang) * len, math.sin(ang) * len
			if Neighborhood.inRect(x + dx, z + dz) then
				local y1, y2 = rng:NextNumber(8, 17), rng:NextNumber(8, 17)
				for k = 1, rng:NextInteger(2, 4) do
					wire(folder, Vector3.new(x, y1 + k * 0.25, z), Vector3.new(x + dx, y2 + k * 0.25, z + dz), rng:NextNumber(0.6, 2.6))
				end
				made += 1
				if made % 20 == 0 then
					task.wait()
				end
			end
		end
	end
end

function WorldPass.init(map)
	task.spawn(function()
		local hood = map.world:FindFirstChild("Neighborhood")
		if hood then
			step("dull", dull, hood, 0.42)
			step("smoke", smokeUp, hood)
		end
		local gully = map.world:FindFirstChild("BastiGully")
		if gully then
			step("dullGully", dull, gully, 0.2)
		end
		step("persist", function()
			local tower = map.world:FindFirstChild("RunDownTower")
			if tower and tower:IsA("Model") then
				tower.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- the client sway script looks it up at start
			end
		end)
		step("shadows", trimShadows, map.world)
		step("poles", poles, map)
		step("riverLook", riverLook, map)
		step("river", river, map)
		step("litter", litterUp, map)
		step("cables", cables, map)
		step("riverLife", function() require(script.Parent.RiverLife).init(map) end)
		step("streetlife", function() require(script.Parent.Streetlife).init(map) end)
		step("aqi", function() require(script.Parent.Aqi).init(map) end)
	end)
end

return WorldPass
