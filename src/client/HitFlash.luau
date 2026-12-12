-- Screen-edge flash on every melee connect: warm white when you land a hit, red when you take one.
-- (Hit-stop and camera shake already live in Fighting.luau; this adds the edge flash on top.)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local R = require(ReplicatedStorage.Shared.Remotes)
local Assets = require(ReplicatedStorage.Shared.Assets)
local Kit = require(script.Parent.Kit)
local Prefs = require(script.Parent.Prefs)

local lp = Players.LocalPlayer
local gui = Kit.make("ScreenGui", { Name = "HitFlashUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, lp:WaitForChild("PlayerGui"))
local img = Kit.make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = Assets.get("vignette"), ImageTransparency = 1, ZIndex = 5 }, gui)

local function flash(color, alpha, secs)
	if not Prefs.get("shake") then -- the "Camera shake" setting also covers screen flashes
		return
	end
	img.ImageColor3 = color
	img.ImageTransparency = 1 - alpha
	Kit.tween(img, secs, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
end

R.CombatFx.OnClientEvent:Connect(function(kind, _pos, _dir, power, victim, attacker)
	if kind ~= "hit" then
		return
	end
	power = math.clamp(power or 1, 0.4, 2.5)
	if victim == lp.Character then
		flash(Color3.fromRGB(255, 40, 40), math.clamp(0.35 * power, 0.25, 0.7), 0.35)
	elseif attacker == lp.Character then
		flash(Color3.fromRGB(255, 240, 200), math.clamp(0.18 * power, 0.12, 0.4), 0.22)
	end
end)

return {}
