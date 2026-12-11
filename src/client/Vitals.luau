-- Health bar + air-quality zone warning (compact, top left under the HUD).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local R = require(ReplicatedStorage.Shared.Remotes)

local lp = Players.LocalPlayer
local C = Color3.fromRGB

local gui = Instance.new("ScreenGui")
gui.Name = "VitalsUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 3
gui.Parent = lp:WaitForChild("PlayerGui")
local sc = Instance.new("UIScale")
sc.Parent = gui
local function fit()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	sc.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.62, 1)
end
fit()

local bar = Instance.new("Frame")
bar.Size = UDim2.fromOffset(210, 18)
bar.Position = UDim2.fromOffset(10, 108)
bar.BackgroundColor3 = C(30, 25, 20)
bar.BackgroundTransparency = 0.15
bar.Parent = gui
Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 8)
local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(1, 1)
fill.BackgroundColor3 = C(220, 60, 60)
fill.Parent = bar
Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 8)
local txt = Instance.new("TextLabel")
txt.Size = UDim2.fromScale(1, 1)
txt.BackgroundTransparency = 1
txt.Font = Enum.Font.FredokaOne
txt.TextSize = 13
txt.TextColor3 = Color3.new(1, 1, 1)
txt.Text = "HP"
txt.Parent = bar

local zone = Instance.new("TextLabel")
zone.Size = UDim2.fromOffset(210, 20)
zone.Position = UDim2.fromOffset(10, 130)
zone.BackgroundColor3 = C(30, 25, 20)
zone.BackgroundTransparency = 0.2
zone.Font = Enum.Font.FredokaOne
zone.TextSize = 12
zone.TextColor3 = Color3.new(1, 1, 1)
zone.Text = ""
zone.Visible = false
zone.Parent = gui
Instance.new("UICorner", zone).CornerRadius = UDim.new(0, 8)

local tier = "normal"
R.Zone.OnClientEvent:Connect(function(t, name)
	tier = t
	zone.Visible = t ~= "normal"
	zone.Text = name or ""
	zone.BackgroundColor3 = t == "hazardous" and C(120, 20, 120) or C(150, 90, 20)
end)

RunService.Heartbeat:Connect(function()
	local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local f = math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1)
	fill.Size = UDim2.fromScale(f, 1)
	fill.BackgroundColor3 = tier == "hazardous" and C(190, 60, 200) or tier == "dangerous" and C(230, 140, 40) or C(220, 60, 60)
	txt.Text = ("❤ %d / %d"):format(math.ceil(hum.Health), hum.MaxHealth)
end)

return {}
