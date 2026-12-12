-- Aura toggle + Aura bar. X (or the Aura button / R3 on a pad) switches your aura on and off; the bar sits right above
-- the stamina bar, drains while the aura is on and refills while it is off. The server owns all of it (AuraSys);
-- this only asks and shows. Max aura time is an upgrade (Vault > Skills > Aura Time).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Tiers = require(ReplicatedStorage.Shared.Tiers)
local Net = require(ReplicatedStorage.Shared.Net)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)
local UI = require(script.Parent.UI)

local lp = Players.LocalPlayer
local C = Color3.fromRGB
local make = Kit.make

local gui = make("ScreenGui", { Name = "AuraBarUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 20 }, lp:WaitForChild("PlayerGui"))

-- same width as the stamina bar (380x10 at 48px from the bottom); this one sits 14px higher
local back = make("Frame", { Name = "AuraBar", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(380, 12), Position = UDim2.new(0.5, 0, 1, -62), BackgroundColor3 = C(20, 16, 36), BackgroundTransparency = 0.2, BorderSizePixel = 0, Visible = false }, gui)
Kit.corner(back, 6)
local stroke = make("UIStroke", { Color = C(120, 90, 200), Thickness = 1.5, Transparency = 0.5 }, back)
local fill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(170, 110, 255), BorderSizePixel = 0 }, back)
Kit.corner(fill, 6)
local grad = make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(255, 255, 255), C(180, 180, 180)) }, fill)
local hint = make("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Enum.Font.FredokaOne, TextSize = 10, TextColor3 = Color3.new(1, 1, 1), Text = "AURA  ·  X to switch on", ZIndex = 3 }, back)
make("UIStroke", { Color = C(10, 6, 20), Thickness = 1 }, hint)
local scale = make("UIScale", { Scale = 1 }, gui)
local function fit()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scale.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.7, 1)
end
fit()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end

local function tierColor()
	local t = Tiers.clamp(lp:GetAttribute("AuraTier") or 1)
	return Tiers.main[t]
end

local function render()
	local tier = lp:GetAttribute("AuraTier") or 0
	back.Visible = tier >= 1
	if tier < 1 then
		return
	end
	local on = lp:GetAttribute("AuraOn") == true
	local e = lp:GetAttribute("AuraEnergy") or 100
	local mx = lp:GetAttribute("AuraMax") or 100
	local f = math.clamp(e / mx, 0, 1)
	Kit.tween(fill, 0.22, { Size = UDim2.fromScale(f, 1) }, Enum.EasingStyle.Linear)
	local col = tierColor()
	fill.BackgroundColor3 = on and (f < 0.2 and C(235, 90, 90) or col) or col:Lerp(C(60, 56, 90), 0.5)
	stroke.Color = on and col or C(120, 90, 200)
	stroke.Transparency = on and 0 or 0.5
	local secs = math.ceil((lp:GetAttribute("AuraDur") or 20) * f)
	hint.Text = on and ("AURA  ·  %ds  ·  X to switch off"):format(secs) or (f < 1 and "AURA  ·  recharging" or "AURA  ·  X to switch on")
end

local function ask(want)
	Net.Req:FireServer("auratoggle", want)
end

local btn
btn = UI.addAction("Aura (X)", function()
	ask()
end, C(110, 60, 170))

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.X or input.KeyCode == Enum.KeyCode.ButtonR3 then
		ask()
	end
end)

local lastOn = false
for _, name in { "AuraTier", "AuraOn", "AuraEnergy", "AuraMax", "AuraDur" } do
	lp:GetAttributeChangedSignal(name):Connect(render)
end
lp:GetAttributeChangedSignal("AuraOn"):Connect(function()
	local on = lp:GetAttribute("AuraOn") == true
	UI.setActive(btn, on)
	if on ~= lastOn then
		lastOn = on
		Fx.sound("whoosh", 0.18, on and 1.5 or 0.85)
		if on then
			Kit.tween(back, 0.12, { Size = UDim2.fromOffset(392, 14) }).Completed:Connect(function()
				Kit.tween(back, 0.2, { Size = UDim2.fromOffset(380, 12) })
			end)
		end
	end
end)
render()

return {}
