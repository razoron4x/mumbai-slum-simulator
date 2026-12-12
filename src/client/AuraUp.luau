-- Aura evolution cutscene (about 2.6 seconds, tap SKIP to cut it short). Plays when your aura tier goes up:
-- rings burst out of your feet in the new tier colour, the camera swings round, a banner names the aura.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Tiers = require(ReplicatedStorage.Shared.Tiers)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)
local Quality = require(script.Parent.Quality)

local lp = Players.LocalPlayer
local cam = workspace.CurrentCamera
local last = lp:GetAttribute("AuraTier") or 0
local playing = false
local born = os.clock()

local function play(tier)
	local char = lp.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if playing or not root or lp:GetAttribute("Cinematic") then
		return
	end
	playing = true
	lp:SetAttribute("Cinematic", true)
	local main, hot = Tiers.main[tier], Tiers.hot[tier]
	local gui = Kit.make("ScreenGui", { Name = "AuraUpUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 40, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, lp.PlayerGui)
	local top = Kit.make("Frame", { Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, gui)
	local bottom = Kit.make("Frame", { Size = UDim2.new(1, 0, 0, 0), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, gui)
	Kit.tween(top, 0.3, { Size = UDim2.new(1, 0, 0.09, 0) })
	Kit.tween(bottom, 0.3, { Size = UDim2.new(1, 0, 0.09, 0) })
	local skipped = false
	local skip = Kit.button(gui, "SKIP", UDim2.fromOffset(90, 36), "dark", function()
		skipped = true
	end)
	skip.AnchorPoint = Vector2.new(1, 0)
	skip.Position = UDim2.new(1, -16, 0.09, 10)

	local banner = Kit.text(gui, { Size = UDim2.fromOffset(700, 70), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.78), Text = "", TextColor3 = hot, Outline = 4 })
	Kit.fit(banner, 52, 20)
	local sub = Kit.text(gui, { Size = UDim2.fromOffset(500, 30), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.78), Text = "" , TextSize = 24, TextColor3 = main, Outline = 3 })
	sub.Position = UDim2.new(0.5, 0, 0.78, 46)
	local bannerScale = Kit.make("UIScale", { Scale = 0 }, banner)

	local origType, origFov = cam.CameraType, cam.FieldOfView
	cam.CameraType = Enum.CameraType.Scriptable
	local base = root.Position
	local t0 = os.clock()
	local dur = 2.6
	local rings = 0
	local low = Quality.tier == 1
	Fx.sound("rise", 0.5, 1.1)
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - t0
		if skipped or t > dur or not root.Parent then
			conn:Disconnect()
			return
		end
		local a = t / dur
		local ang = math.rad(200 - 150 * a)
		local dist = 13 - 4 * math.sin(a * math.pi)
		local focus = root.Position + Vector3.new(0, 2.5, 0)
		local pos = focus + Vector3.new(math.sin(ang) * dist, 2 + 2 * a, math.cos(ang) * dist)
		cam.CFrame = CFrame.lookAt(pos, focus) * Fx.shakeCFrame(dt)
		cam.FieldOfView = 70 - 10 * math.sin(a * math.pi)
		-- three rings, then a big one with the flash
		if rings < 3 and t > rings * 0.35 then
			rings += 1
			Fx.shockwave(workspace, CFrame.new(root.Position - Vector3.new(0, 2.8, 0)), main, 3, 22 + rings * 8, 0.9, "ring_shock", 3)
			Fx.burst(workspace, CFrame.new(focus), "sparks", main, low and 8 or 20)
			Fx.shake(0.4 + rings * 0.2, 0.4)
		elseif rings == 3 and t > 1.1 then
			rings = 4
			Fx.flash(gui, hot, 0.55, 0.5)
			Fx.burst(workspace, CFrame.new(focus), "stars", hot, low and 10 or 28)
			Fx.sound("boom", 0.6, 1.2)
			banner.Text = string.upper(Tiers.names[tier]) .. " AURA!"
			sub.Text = "Your aura grew stronger"
			Kit.tween(bannerScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end)
	while conn.Connected do
		task.wait(0.05)
	end
	Kit.tween(top, 0.25, { Size = UDim2.new(1, 0, 0, 0) })
	Kit.tween(bottom, 0.25, { Size = UDim2.new(1, 0, 0, 0) })
	cam.CameraType = origType
	cam.FieldOfView = origFov
	lp:SetAttribute("Cinematic", nil)
	task.delay(skipped and 0.1 or 1.2, function()
		gui:Destroy()
		playing = false
	end)
end

lp:GetAttributeChangedSignal("AuraTier"):Connect(function()
	local t = lp:GetAttribute("AuraTier") or 0
	if t > last and t <= 5 and os.clock() - born > 25 then -- ignore the saved tier loading in at join
		task.delay(0.6, play, t) -- let any spin reveal finish first
	end
	last = t
end)

local R = require(ReplicatedStorage.Shared.Remotes)
R.Demo.OnClientEvent:Connect(function(what, tier)
	if what == "auraup" then
		play(math.clamp(math.floor(tier or 3), 1, 5))
	end
end)

return {}
