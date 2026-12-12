-- Health bar (bottom centre, always on top) and air-quality warning with a screen tint in polluted zones.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local R = require(ReplicatedStorage.Shared.Remotes)

local lp = Players.LocalPlayer
local C = Color3.fromRGB

-- hide Roblox's own health bar so there is only one
task.spawn(function()
	for _ = 1, 10 do
		if pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
		end) then
			break
		end
		task.wait(1)
	end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "VitalsUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true -- positions are measured from the true screen edge, below no topbar
gui.DisplayOrder = 20
gui.Parent = lp:WaitForChild("PlayerGui")
local sc = Instance.new("UIScale")
sc.Parent = gui
local function fit()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	sc.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.7, 1)
end
fit()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end

-- polluted-air tint over the whole screen (kept very light so you can still see)
local tint = Instance.new("Frame")
tint.Size = UDim2.fromScale(1, 1)
tint.BackgroundColor3 = C(150, 60, 160)
tint.BackgroundTransparency = 1
tint.BorderSizePixel = 0
tint.Active = false
tint.ZIndex = 0
tint.Parent = gui

local bar = Instance.new("Frame")
bar.AnchorPoint = Vector2.new(0.5, 1)
bar.Size = UDim2.fromOffset(380, 30)
bar.Position = UDim2.new(0.5, 0, 1, -14)
bar.BackgroundColor3 = C(20, 16, 14)
bar.BackgroundTransparency = 0.1
bar.ZIndex = 5
bar.Parent = gui
Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke")
stroke.Color = C(255, 255, 255)
stroke.Thickness = 2
stroke.Parent = bar

local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(1, 1)
fill.BackgroundColor3 = C(60, 200, 90)
fill.ZIndex = 6
fill.Parent = bar
Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 10)

local txt = Instance.new("TextLabel")
txt.Size = UDim2.fromScale(1, 1)
txt.BackgroundTransparency = 1
txt.Font = Enum.Font.FredokaOne
txt.TextSize = 18
txt.TextColor3 = Color3.new(1, 1, 1)
txt.TextStrokeTransparency = 0.3
txt.Text = "HP"
txt.ZIndex = 7
txt.Parent = bar

local zone = Instance.new("TextLabel")
zone.AnchorPoint = Vector2.new(0.5, 1)
zone.Size = UDim2.fromOffset(380, 22)
zone.Position = UDim2.new(0.5, 0, 1, -80)
zone.BackgroundColor3 = C(30, 25, 20)
zone.BackgroundTransparency = 0.15
zone.Font = Enum.Font.FredokaOne
zone.TextSize = 14
zone.TextColor3 = Color3.new(1, 1, 1)
zone.Text = ""
zone.Visible = false
zone.ZIndex = 5
zone.Parent = gui
Instance.new("UICorner", zone).CornerRadius = UDim.new(0, 8)

local safe = Instance.new("TextLabel")
safe.AnchorPoint = Vector2.new(0.5, 0)
safe.Size = UDim2.fromOffset(190, 26)
safe.Position = UDim2.new(0.5, 0, 0, 12)
safe.BackgroundColor3 = C(30, 120, 60)
safe.BackgroundTransparency = 0.15
safe.Font = Enum.Font.FredokaOne
safe.TextSize = 15
safe.TextColor3 = Color3.new(1, 1, 1)
safe.Text = "SAFE ZONE · no fighting"
safe.Visible = false
safe.ZIndex = 5
safe.Parent = gui
Instance.new("UICorner", safe).CornerRadius = UDim.new(0, 8)
R.Safe.OnClientEvent:Connect(function(inside)
	safe.Visible = inside == true
end)

local tier = "normal"
local zoneName = ""
local NEED = { hazardous = "RARE", dangerous = "UNCOMMON (green)" }
local function showZone()
	zone.Visible = tier ~= "normal"
	local safe = lp:GetAttribute("AuraSafe") == true
	if tier == "normal" or not safe and not NEED[tier] then
		zone.Text = zoneName
	elseif safe then
		zone.Text = "YOUR AURA PROTECTS YOU HERE"
	else
		zone.Text = zoneName .. "  ·  Get a " .. NEED[tier] .. " aura or better to survive here"
	end
	zone.BackgroundColor3 = safe and C(30, 120, 80) or tier == "hazardous" and C(120, 20, 120) or C(150, 90, 20)
end
R.Zone.OnClientEvent:Connect(function(t, name)
	tier = t
	zoneName = name or ""
	showZone()
end)
lp:GetAttributeChangedSignal("AuraSafe"):Connect(showZone)

local vAcc = 0
RunService.Heartbeat:Connect(function(dt)
	-- 20 updates a second is plenty for a health bar
	vAcc += dt
	if vAcc < 0.05 then
		return
	end
	vAcc = 0
	local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local f = math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1)
	fill.Size = UDim2.fromScale(f, 1)
	local base = f > 0.5 and C(60, 200, 90) or f > 0.25 and C(235, 190, 50) or C(225, 60, 60)
	if tier == "hazardous" then
		base = base:Lerp(C(190, 60, 200), 0.55)
	elseif tier == "dangerous" then
		base = base:Lerp(C(230, 140, 40), 0.45)
	end
	fill.BackgroundColor3 = base
	stroke.Color = tier == "normal" and C(255, 255, 255) or (tier == "hazardous" and C(220, 90, 230) or C(255, 170, 60))
	tint.BackgroundColor3 = tier == "hazardous" and C(150, 60, 160) or C(170, 120, 40)
	local want = tier == "normal" and 1 or (0.9 - 0.04 * math.sin(os.clock() * 3))
	tint.BackgroundTransparency += (want - tint.BackgroundTransparency) * 0.08
	txt.Text = ("HP %d / %d"):format(math.ceil(hum.Health), math.ceil(hum.MaxHealth))
end)

return {}
