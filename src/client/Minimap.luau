-- Minimap (top right). Click to expand to the full map: shows every bazaar, shop, temple and more.
-- Click a place (or anywhere) to set a waypoint: a see-through beacon plus a dotted path to follow.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local R = require(ReplicatedStorage.Shared.Remotes)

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
local waypoint -- Vector3

-- ===== small map =====
local MINI = 190
local mini = make("TextButton", { Size = UDim2.fromOffset(MINI, MINI), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), BackgroundColor3 = C(28, 36, 30), BackgroundTransparency = 0.1, Text = "", AutoButtonColor = false, ClipsDescendants = true }, gui)
make("UICorner", { CornerRadius = UDim.new(0, 10) }, mini)
make("UIStroke", { Color = C(255, 200, 90), Thickness = 2 }, mini)
local miniLayer = make("Frame", { Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 1 }, mini)
local you = make("TextLabel", { Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Text = "🔵", TextScaled = true, ZIndex = 5 }, mini)
make("TextLabel", { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(6, 4), BackgroundTransparency = 1, Text = "N", Font = Enum.Font.FredokaOne, TextSize = 14, TextColor3 = C(255, 200, 90), ZIndex = 6 }, mini)
local wpDist = make("TextLabel", { Size = UDim2.fromOffset(80, 18), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 4), BackgroundTransparency = 1, Text = "", Font = Enum.Font.FredokaOne, TextSize = 13, TextColor3 = C(150, 240, 255), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 6 }, mini)
make("TextLabel", { Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 1, -14), BackgroundTransparency = 1, Text = "tap for full map", Font = Enum.Font.FredokaOne, TextSize = 10, TextColor3 = C(220, 220, 220), ZIndex = 6 }, mini)
local MINI_SCALE = 0.55 -- px per stud
for gx = -4, 4 do
	make("Frame", { Size = UDim2.new(0, 1, 0, 900), Position = UDim2.fromOffset(gx * 100 * MINI_SCALE, -450 * MINI_SCALE), BackgroundColor3 = C(70, 84, 70), BorderSizePixel = 0, BackgroundTransparency = 0.4 }, miniLayer)
	make("Frame", { Size = UDim2.new(0, 900, 0, 1), Position = UDim2.fromOffset(-450 * MINI_SCALE, gx * 100 * MINI_SCALE), BackgroundColor3 = C(70, 84, 70), BorderSizePixel = 0, BackgroundTransparency = 0.4 }, miniLayer)
end

-- ===== big map =====
local BIG = 560
local big = make("Frame", { Size = UDim2.fromOffset(BIG + 20, BIG + 52), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = C(24, 28, 26), Visible = false }, gui)
make("UICorner", { CornerRadius = UDim.new(0, 14) }, big)
make("UIStroke", { Color = C(255, 200, 90), Thickness = 2 }, big)
make("TextLabel", { Size = UDim2.new(1, -60, 0, 30), Position = UDim2.fromOffset(12, 6), BackgroundTransparency = 1, Text = "Mumbai map · tap a place to set a waypoint", Font = Enum.Font.FredokaOne, TextSize = 16, TextColor3 = C(255, 220, 140), TextXAlignment = Enum.TextXAlignment.Left }, big)
local closeBtn = make("TextButton", { Size = UDim2.fromOffset(34, 28), Position = UDim2.new(1, -44, 0, 6), BackgroundColor3 = C(170, 60, 60), Text = "X", Font = Enum.Font.FredokaOne, TextSize = 16, TextColor3 = Color3.new(1, 1, 1) }, big)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, closeBtn)
local bigMap = make("TextButton", { Size = UDim2.fromOffset(BIG, BIG), Position = UDim2.fromOffset(10, 40), BackgroundColor3 = C(52, 60, 50), Text = "", AutoButtonColor = false, ClipsDescendants = true }, big)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, bigMap)
local clearBtn = make("TextButton", { Size = UDim2.fromOffset(120, 24), Position = UDim2.new(1, -134, 1, -30), BackgroundColor3 = C(80, 70, 60), Text = "Clear waypoint", Font = Enum.Font.FredokaOne, TextSize = 13, TextColor3 = Color3.new(1, 1, 1) }, big)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, clearBtn)
local legend = make("TextLabel", { Size = UDim2.new(1, -160, 0, 24), Position = UDim2.new(0, 12, 1, -30), BackgroundTransparency = 1, Text = "", Font = Enum.Font.FredokaOne, TextSize = 14, TextColor3 = C(255, 255, 255), TextXAlignment = Enum.TextXAlignment.Left }, big)
local BIG_SCALE = BIG / (X2 - X1)
-- faint 100-stud grid so the big map reads as a map, not an empty box
for gx = 0, 7 do
	local o = gx * 100 * BIG_SCALE
	make("Frame", { Size = UDim2.new(0, 1, 1, 0), Position = UDim2.fromOffset(o, 0), BackgroundColor3 = C(80, 92, 78), BorderSizePixel = 0 }, bigMap)
	make("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromOffset(0, o), BackgroundColor3 = C(80, 92, 78), BorderSizePixel = 0 }, bigMap)
end
make("TextLabel", { Size = UDim2.fromOffset(24, 20), Position = UDim2.fromOffset(6, 4), BackgroundTransparency = 1, Text = "N ↑", Font = Enum.Font.FredokaOne, TextSize = 14, TextColor3 = C(255, 200, 90), ZIndex = 4 }, bigMap)

local function toBig(pos)
	return UDim2.fromOffset((pos.X - X1) * BIG_SCALE, (pos.Z - Z1) * BIG_SCALE)
end

local bigDots = {}
local function rebuildBig()
	for _, d in bigDots do
		d:Destroy()
	end
	table.clear(bigDots)
	for _, p in pois do
		local b = make("TextButton", { Size = UDim2.fromOffset(26, 26), AnchorPoint = Vector2.new(0.5, 0.5), Position = toBig(p.pos), BackgroundTransparency = 1, Text = p.emoji, TextScaled = true, ZIndex = 3 }, bigMap)
		b.MouseEnter:Connect(function()
			legend.Text = p.emoji .. " " .. p.name
		end)
		b.Activated:Connect(function()
			Minimap.setWaypoint(p.pos, p.name)
		end)
		table.insert(bigDots, b)
	end
	if home then
		local h = make("TextLabel", { Size = UDim2.fromOffset(22, 22), AnchorPoint = Vector2.new(0.5, 0.5), Position = toBig(home), BackgroundTransparency = 1, Text = "🏠", TextScaled = true, ZIndex = 3 }, bigMap)
		table.insert(bigDots, h)
	end
end

local bigYou = make("TextLabel", { Size = UDim2.fromOffset(18, 18), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Text = "🔵", TextScaled = true, ZIndex = 6 }, bigMap)
local bigWp = make("TextLabel", { Size = UDim2.fromOffset(24, 24), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Text = "📍", TextScaled = true, ZIndex = 7, Visible = false }, bigMap)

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
closeBtn.Activated:Connect(function()
	big.Visible = false
end)
mini.Activated:Connect(function()
	big.Visible = not big.Visible
	if big.Visible then
		rebuildBig()
	end
end)

-- ===== small-map dots =====
local miniDots = {}
local function rebuildMini()
	for _, d in miniDots do
		d:Destroy()
	end
	table.clear(miniDots)
	for _, p in pois do
		local l = make("TextLabel", { Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Text = p.emoji, TextScaled = true, ZIndex = 2 }, miniLayer)
		l:SetAttribute("X", p.pos.X)
		l:SetAttribute("Z", p.pos.Z)
		table.insert(miniDots, l)
	end
end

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
	make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "📍 " .. (name or "Waypoint"), Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = C(150, 240, 255), TextStrokeTransparency = 0 }, beaconGui)
	bigWp.Visible = true
	bigWp.Position = toBig(waypoint)
end

for i = 1, TRAIL_N do
	trail[i] = make("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Material = Enum.Material.Neon, Color = C(80, 220, 255), Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2), Transparency = 1 }, workspace)
end

R.MapData.OnClientEvent:Connect(function(list, homePos)
	pois = list
	home = homePos
	rebuildMini()
	if big.Visible then
		rebuildBig()
	end
end)

-- story objective star (set from the server pointer), clamped to the small map edge
local starMini = make("TextLabel", { Size = UDim2.fromOffset(18, 18), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Text = "⭐", TextScaled = true, ZIndex = 5, Visible = false }, mini)
local starBig = make("TextLabel", { Size = UDim2.fromOffset(24, 24), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Text = "⭐", TextScaled = true, ZIndex = 7, Visible = false }, bigMap)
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
	for _, d in miniDots do
		d.Position = UDim2.fromOffset(d:GetAttribute("X") * MINI_SCALE, d:GetAttribute("Z") * MINI_SCALE)
	end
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
	-- dotted path to the waypoint
	wpDist.Text = ""
	if waypoint then
		local flat = Vector3.new(waypoint.X - p.X, 0, waypoint.Z - p.Z)
		wpDist.Text = "📍 " .. math.floor(flat.Magnitude) .. "m"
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
