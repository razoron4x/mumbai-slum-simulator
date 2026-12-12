-- Minimap (top right). Click to expand to the full map: shows every bazaar, shop, temple and more.
-- Click a place (or anywhere) to set a waypoint: a see-through beacon plus a dotted path to follow.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local R = require(ReplicatedStorage.Shared.Remotes)
local MapAreas = require(ReplicatedStorage.Shared.MapAreas)
local Kit = require(script.Parent.Kit)

local lp = Players.LocalPlayer
local C = Color3.fromRGB
local Minimap = {}

local gui = Instance.new("ScreenGui")
gui.Name = "MapUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 4
gui.Parent = lp:WaitForChild("PlayerGui")
local scaleObj = Instance.new("UIScale")
scaleObj.Parent = gui
local function fitScale()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scaleObj.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.62, 1)
end
fitScale()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitScale)
end

local function make(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end

-- world extents of the playable map
local X1, X2, Z1, Z2 = -390, 390, -450, 330

local pois, home = {}, nil
local riverPts = {}
local waypoint -- Vector3
local GROUND, WATER = C(86, 78, 62), C(70, 118, 150)

-- draws a line between two world points on a layer at the given px/stud scale (origin = world 0,0 plus offset)
local function line(parent, ax, az, bx, bz, scale, ox, oz, thick, color, z)
	local dx, dz = (bx - ax) * scale, (bz - az) * scale
	local len = math.sqrt(dx * dx + dz * dz)
	return make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(len + 1, thick), Position = UDim2.fromOffset(((ax + bx) / 2 - ox) * scale, ((az + bz) / 2 - oz) * scale), Rotation = math.deg(math.atan2(dz, dx)), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z or 1 }, parent)
end

-- district rectangles, roads and the river, drawn into any layer. ox/oz = world point at the layer's top-left.
local function paintTerrain(layer, scale, ox, oz, labels, labelSize)
	for _, a in MapAreas.areas do
		local w, h = (a.x2 - a.x1) * scale, (a.z2 - a.z1) * scale
		local pos = UDim2.fromOffset((a.x1 - ox) * scale, (a.z1 - oz) * scale)
		if a.kind == "road" then
			make("Frame", { Size = UDim2.fromOffset(math.max(w, 3), math.max(h, 3)), Position = pos, BackgroundColor3 = C(196, 180, 150), BorderSizePixel = 0, ZIndex = 2 }, layer)
		else
			local f = make("Frame", { Size = UDim2.fromOffset(w, h), Position = pos, BackgroundColor3 = a.color, BackgroundTransparency = 0.18, BorderSizePixel = 0, ZIndex = 1 }, layer)
			make("UIStroke", { Color = a.color:Lerp(Color3.new(0, 0, 0), 0.45), Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
		end
		if labels and (a.kind ~= "road" or w > 60 or h > 60) then
			local t = Kit.text(layer, { Size = UDim2.fromOffset(math.max(w, 90), 18), Position = UDim2.fromOffset((a.x1 - ox) * scale + w / 2 - math.max(w, 90) / 2, (a.z1 - oz) * scale + (a.kind == "road" and h + 1 or h / 2 - 9)), Text = a.kind == "road" and a.name or string.upper(a.name), TextSize = a.kind == "road" and labelSize - 2 or labelSize, TextColor3 = a.kind == "road" and C(255, 240, 205) or C(255, 255, 255), TextTransparency = 0.1, ZIndex = 2, Outline = 2 })
			t.TextWrapped = true
		end
	end
	for k = 1, #riverPts - 1 do
		local a, b = riverPts[k], riverPts[k + 1]
		line(layer, a[1], a[2], b[1], b[2], scale, ox, oz, math.max(3, 34 * scale), WATER, 1)
	end
end

-- ===== clustering: icons that would overlap become one icon with a count; hover lists what's there =====
local function cluster(list, radiusStuds)
	local out = {}
	for _, p in list do
		local placed
		for _, c in out do
			local dx, dz = c.pos.X - p.pos.X, c.pos.Z - p.pos.Z
			if dx * dx + dz * dz < radiusStuds * radiusStuds then
				placed = c
				break
			end
		end
		if placed then
			table.insert(placed.items, p)
			local n = #placed.items
			placed.pos = Vector3.new((placed.pos.X * (n - 1) + p.pos.X) / n, 0, (placed.pos.Z * (n - 1) + p.pos.Z) / n)
		else
			table.insert(out, { pos = Vector3.new(p.pos.X, 0, p.pos.Z), items = { p } })
		end
	end
	return out
end

-- hover list (shared by both maps)
local tip = make("Frame", { AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), BackgroundColor3 = C(34, 30, 86), Visible = false, ZIndex = 30 }, gui)
make("UICorner", { CornerRadius = UDim.new(0, 10) }, tip)
Kit.stroke(tip, 3)
make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, tip)
make("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, tip)
local tipOwner
local function showTip(owner, c)
	for _, ch in tip:GetChildren() do
		if ch:IsA("TextLabel") then
			ch:Destroy()
		end
	end
	local lines = {}
	for _, it in c.items do
		table.insert(lines, Kit.clean(it.name))
	end
	for n, text in lines do
		local l = Kit.text(tip, { Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, Text = text, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = n, ZIndex = 31, Outline = 2 })
		l.TextWrapped = false
	end
	tipOwner = owner
	tip.Visible = true
end
local function hideTip(owner)
	if tipOwner == owner then
		tip.Visible = false
		tipOwner = nil
	end
end
RunService.RenderStepped:Connect(function()
	if tip.Visible and (UserInputService.KeyboardEnabled or not UserInputService.TouchEnabled) then
		local m = UserInputService:GetMouseLocation()
		tip.Position = UDim2.fromOffset((m.X + 16) / scaleObj.Scale, (m.Y - 8) / scaleObj.Scale)
	end
end)

-- ===== small map =====
local MINI = 190
local mini = make("TextButton", { Size = UDim2.fromOffset(MINI, MINI), Position = UDim2.fromOffset(10, 160), BackgroundColor3 = GROUND, Text = "", AutoButtonColor = false, ClipsDescendants = true }, gui)
make("UICorner", { CornerRadius = UDim.new(0, 14) }, mini)
Kit.stroke(mini, 4)
local miniLayer = make("Frame", { Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 1 }, mini)
local function youDot(parent, size, z, pos)
	local d = make("Frame", { Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0.5, 0.5), Position = pos or UDim2.fromScale(0.5, 0.5), BackgroundColor3 = C(60, 150, 255), ZIndex = z }, parent)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, d)
	make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2.5 }, d)
	return d
end
local you = youDot(mini, 13, 8)
Kit.text(mini, { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(6, 3), Text = "N", TextSize = 14, TextColor3 = C(255, 214, 90), ZIndex = 9 })
local wpDist = Kit.text(mini, { Size = UDim2.fromOffset(80, 18), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 3), Text = "", TextSize = 13, TextColor3 = C(150, 240, 255), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 9 })
local where = make("TextLabel", { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 1, -20), BackgroundColor3 = C(22, 20, 62), BackgroundTransparency = 0.25, BorderSizePixel = 0, Text = "", Font = Enum.Font.FredokaOne, TextSize = 12, TextColor3 = C(255, 235, 170), ZIndex = 9 }, mini)
local MINI_SCALE = 0.55 -- px per stud
local miniTerrain = make("Frame", { Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 1 }, miniLayer)

-- ===== big map =====
local BIG = 560
local big, bigContent = Kit.window(gui, { size = Vector2.new(BIG + 28, BIG + 126), title = "Mumbai map", color = "blue", icon = "ui:map", emoji = "🗺️" })
big.Visible = false
local bigMap = make("TextButton", { Size = UDim2.fromOffset(BIG, BIG), Position = UDim2.fromOffset(0, 0), BackgroundColor3 = GROUND, Text = "", AutoButtonColor = false, ClipsDescendants = true }, bigContent)
make("UICorner", { CornerRadius = UDim.new(0, 10) }, bigMap)
Kit.stroke(bigMap, 3)
local clearBtn = Kit.button(bigContent, "Clear waypoint", UDim2.fromOffset(160, 38), "purple", nil)
clearBtn.Position = UDim2.new(1, -160, 0, BIG + 6)
local legend = Kit.text(bigContent, { Size = UDim2.new(1, -176, 0, 38), Position = UDim2.fromOffset(0, BIG + 6), Text = "Hover icons to see what's there. Tap the map to set a waypoint.", TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Outline = 2 })
local BIG_SCALE = BIG / (X2 - X1)
local bigTerrain = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, bigMap)
-- faint 100-stud grid so the map reads as a map
for gx = 0, 7 do
	local o = gx * 100 * BIG_SCALE
	make("Frame", { Size = UDim2.new(0, 1, 1, 0), Position = UDim2.fromOffset(o, 0), BackgroundColor3 = C(255, 255, 255), BackgroundTransparency = 0.88, BorderSizePixel = 0, ZIndex = 1 }, bigMap)
	make("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromOffset(0, o), BackgroundColor3 = C(255, 255, 255), BackgroundTransparency = 0.88, BorderSizePixel = 0, ZIndex = 1 }, bigMap)
end
Kit.text(bigMap, { Size = UDim2.fromOffset(40, 20), Position = UDim2.fromOffset(6, 4), Text = "N ↑", TextSize = 16, TextColor3 = C(255, 214, 90), ZIndex = 20 })

local terrainBuilt = false
local function buildTerrain()
	if terrainBuilt then
		return
	end
	terrainBuilt = true
	paintTerrain(miniTerrain, MINI_SCALE, 0, 0, false, 10)
	paintTerrain(bigTerrain, BIG_SCALE, X1, Z1, true, 13)
end

local function toBig(pos)
	return UDim2.fromOffset((pos.X - X1) * BIG_SCALE, (pos.Z - Z1) * BIG_SCALE)
end

local function nearestMember(c)
	local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	local best, bd = c.items[1], math.huge
	if hrp then
		for _, it in c.items do
			local d = (it.pos - hrp.Position).Magnitude
			if d < bd then
				best, bd = it, d
			end
		end
	end
	return best
end

-- an icon (emoji + count badge + name underneath) for one cluster
local function makeIcon(parent, c, size, textSize, owner, onClick)
	local single = #c.items == 1
	local b = make("TextButton", { Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Text = "", ZIndex = 5, AutoButtonColor = false }, parent)
	Kit.art(b, "poi:" .. tostring(c.items[1].kind), c.items[1].emoji, { ZIndex = 5 })
	if not single then
		local badge = make("Frame", { Size = UDim2.fromOffset(textSize + 6, textSize + 4), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 4, 0, -3), BackgroundColor3 = C(235, 60, 70), ZIndex = 7 }, b)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, badge)
		Kit.stroke(badge, 2)
		Kit.text(badge, { Size = UDim2.fromScale(1, 1), Text = tostring(#c.items), TextScaled = true, ZIndex = 8, Outline = 1.5 })
	end
	local name = single and c.items[1].name or (#c.items .. " places")
	local lbl = Kit.text(b, { Size = UDim2.fromOffset(90, textSize + 2), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, -1), Text = name, TextSize = textSize, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6, Outline = 2 })
	lbl.TextColor3 = single and C(255, 255, 255) or C(255, 226, 120)
	b.MouseEnter:Connect(function()
		showTip(owner, c)
	end)
	b.MouseLeave:Connect(function()
		hideTip(owner)
	end)
	b.Activated:Connect(function()
		onClick(c)
	end)
	return b
end

local bigDots = {}
local function rebuildBig()
	for _, d in bigDots do
		d:Destroy()
	end
	table.clear(bigDots)
	-- 38 studs ≈ 27 px on this map: icons closer than that merge
	for _, c in cluster(pois, 38) do
		local b = makeIcon(bigMap, c, 26, 11, bigMap, function(cl)
			local it = nearestMember(cl)
			Minimap.setWaypoint(it.pos, it.name)
		end)
		b.Position = toBig(c.pos)
		table.insert(bigDots, b)
	end
	if home then
		local h = Kit.art(bigMap, "poi:home", "🏠", { Size = UDim2.fromOffset(24, 24), AnchorPoint = Vector2.new(0.5, 0.5), Position = toBig(home), ZIndex = 5 })
		Kit.text(h, { Size = UDim2.fromOffset(60, 13), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, -1), Text = "Home", TextSize = 11, ZIndex = 6, Outline = 2 })
		table.insert(bigDots, h)
	end
end

local bigYou = youDot(bigMap, 14, 9)
local bigWp = Kit.art(bigMap, "poi:waypoint", "📍", { Size = UDim2.fromOffset(24, 24), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 10, Visible = false })

bigMap.InputBegan:Connect(function(input)
	local t = input.UserInputType
	if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then
		return
	end
	local screen
	if t == Enum.UserInputType.Touch then
		screen = Vector2.new(input.Position.X, input.Position.Y) + GuiService:GetGuiInset()
	else
		screen = UserInputService:GetMouseLocation()
	end
	local rel = (screen - bigMap.AbsolutePosition) / scaleObj.Scale
	Minimap.setWaypoint(Vector3.new(X1 + rel.X / BIG_SCALE, 0, Z1 + rel.Y / BIG_SCALE), "Waypoint")
end)
mini.Activated:Connect(function()
	big.Visible = not big.Visible
	if big.Visible then
		buildTerrain()
		rebuildBig()
	end
end)

function Minimap.openBig(open)
	big.Visible = open ~= false
	if big.Visible then
		buildTerrain()
		rebuildBig()
	end
end

-- ===== small-map dots =====
local miniDots = {}
local function rebuildMini()
	for _, d in miniDots do
		d:Destroy()
	end
	table.clear(miniDots)
	-- 30 studs ≈ 16 px on the small map
	for _, c in cluster(pois, 30) do
		local b = makeIcon(miniLayer, c, 15, 9, mini, function()
			Minimap.openBig(true)
		end)
		b.ZIndex = 5
		b:SetAttribute("X", c.pos.X)
		b:SetAttribute("Z", c.pos.Z)
		table.insert(miniDots, b)
	end
end

-- showcase: /demo map opens the big map for a few seconds
R.Demo.OnClientEvent:Connect(function(kind, secs)
	if kind == "map" then
		Minimap.openBig(true)
		task.delay(tonumber(secs) or 8, function()
			big.Visible = false
		end)
	end
end)

-- ===== waypoint beacon + dotted path =====
local beacon, beaconGui
local trail = {}
local TRAIL_N = 24

function Minimap.clearWaypoint()
	waypoint = nil
	if beacon then
		beacon:Destroy()
		beacon = nil
	end
	for _, t in trail do
		t.Transparency = 1
	end
	bigWp.Visible = false
end
clearBtn.Activated:Connect(Minimap.clearWaypoint)

function Minimap.setWaypoint(pos, name)
	waypoint = Vector3.new(pos.X, 0, pos.Z)
	if beacon then
		beacon:Destroy()
	end
	beacon = make("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Material = Enum.Material.Neon, Color = C(80, 220, 255), Transparency = 0.6, Size = Vector3.new(5, 160, 5), Position = waypoint + Vector3.new(0, 80, 0), Shape = Enum.PartType.Cylinder }, workspace)
	beacon.CFrame = CFrame.new(waypoint + Vector3.new(0, 80, 0)) * CFrame.Angles(0, 0, math.rad(90))
	beacon.Size = Vector3.new(160, 5, 5)
	beaconGui = make("BillboardGui", { Size = UDim2.fromOffset(180, 40), AlwaysOnTop = true, MaxDistance = 6000, StudsOffset = Vector3.new(0, 30, 0) }, beacon)
	make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = Kit.clean(name or "Waypoint"), Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = C(150, 240, 255), TextStrokeTransparency = 0 }, beaconGui)
	bigWp.Visible = true
	bigWp.Position = toBig(waypoint)
end

for i = 1, TRAIL_N do
	trail[i] = make("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Material = Enum.Material.Neon, Color = C(80, 220, 255), Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2), Transparency = 1 }, workspace)
end

R.MapData.OnClientEvent:Connect(function(list, homePos, river)
	pois = list
	home = homePos
	if typeof(river) == "table" then
		riverPts = river
		terrainBuilt = false
		for _, f in { miniTerrain, bigTerrain } do
			f:ClearAllChildren()
		end
	end
	buildTerrain()
	rebuildMini()
	if big.Visible then
		rebuildBig()
	end
end)
buildTerrain() -- districts show even before the server sends places

-- story objective star (set from the server pointer), clamped to the small map edge
local starMini = Kit.art(mini, "poi:story", "⭐", { Size = UDim2.fromOffset(18, 18), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 5, Visible = false })
local starBig = Kit.art(bigMap, "poi:story", "⭐", { Size = UDim2.fromOffset(24, 24), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 7, Visible = false })
local storyPos
function Minimap.storyMark(pos)
	storyPos = typeof(pos) == "Vector3" and pos or nil
	starBig.Visible = storyPos ~= nil
	if storyPos then
		starBig.Position = toBig(storyPos)
	end
end
R.Pointer.OnClientEvent:Connect(function(pos)
	Minimap.storyMark(pos)
end)

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local p = hrp.Position
	-- mini map centered on you
	miniLayer.Position = UDim2.fromOffset(MINI / 2 - p.X * MINI_SCALE, MINI / 2 - p.Z * MINI_SCALE)
	bigYou.Position = toBig(p)
	if storyPos then
		local off = Vector2.new(storyPos.X - p.X, storyPos.Z - p.Z) * MINI_SCALE
		local lim = MINI / 2 - 10
		off = Vector2.new(math.clamp(off.X, -lim, lim), math.clamp(off.Y, -lim, lim))
		starMini.Position = UDim2.fromOffset(MINI / 2 + off.X, MINI / 2 + off.Y)
		starMini.Visible = true
	else
		starMini.Visible = false
	end
	acc += dt
	if acc < 0.25 then
		return
	end
	acc = 0
	-- dot positions are static, so the slow tick is enough
	for _, d in miniDots do
		d.Position = UDim2.fromOffset(d:GetAttribute("X") * MINI_SCALE, d:GetAttribute("Z") * MINI_SCALE)
	end
	local area = MapAreas.at(p.X, p.Z)
	where.Text = area and area.name or "Out in the open"
	-- dotted path to the waypoint
	wpDist.Text = ""
	if waypoint then
		local flat = Vector3.new(waypoint.X - p.X, 0, waypoint.Z - p.Z)
		wpDist.Text = math.floor(flat.Magnitude) .. "m"
		if flat.Magnitude < 8 then
			Minimap.clearWaypoint()
			return
		end
		local dir = flat.Unit
		for i, t in trail do
			local d = i * 7
			if d < flat.Magnitude - 4 then
				t.Position = Vector3.new(p.X + dir.X * d, p.Y - 2.6, p.Z + dir.Z * d)
				t.Transparency = 0.35
			else
				t.Transparency = 1
			end
		end
	end
end)

return Minimap
