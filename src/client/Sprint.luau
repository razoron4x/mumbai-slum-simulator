-- Sprint (hold Shift, or toggle the Sprint button on mobile): stamina bar, a cartoonishly big running
-- pose (pumping arms, forward lean, bounce) and a dust trail. Purely visual; the server owns speed.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local R = require(ReplicatedStorage.Shared.Remotes)
local UI = require(script.Parent.UI)

local lp = Players.LocalPlayer
local C = Color3.fromRGB

local gui = Instance.new("ScreenGui")
gui.Name = "SprintUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 20
gui.Parent = lp:WaitForChild("PlayerGui")

local back = Instance.new("Frame")
back.AnchorPoint = Vector2.new(0.5, 1)
back.Size = UDim2.fromOffset(380, 10)
back.Position = UDim2.new(0.5, 0, 1, -48)
back.BackgroundColor3 = C(20, 16, 14)
back.BackgroundTransparency = 0.2
back.BorderSizePixel = 0
back.Parent = gui
Instance.new("UICorner", back).CornerRadius = UDim.new(0, 5)
local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(1, 1)
fill.BackgroundColor3 = C(80, 190, 255)
fill.BorderSizePixel = 0
fill.Parent = back
Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 5)
local hint = Instance.new("TextLabel")
hint.BackgroundTransparency = 1
hint.Size = UDim2.fromScale(1, 1)
hint.Font = Enum.Font.FredokaOne
hint.TextSize = 9
hint.TextColor3 = Color3.new(1, 1, 1)
hint.Text = "STAMINA  ·  hold Shift to sprint"
hint.Parent = back

local sprinting, stamina = false, 100
local want = false
local function setWant(on)
	if want == on then
		return
	end
	want = on
	R.Sprint:FireServer(on)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and (input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL3) then
		setWant(true)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if (input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL3) then
		setWant(false)
	end
end)
local btn
btn = UI.addAction("Sprint", function()
	setWant(not want)
	UI.setActive(btn, want)
end)

R.Stamina.OnClientEvent:Connect(function(value, on)
	stamina, sprinting = value, on
	fill.Size = UDim2.fromScale(math.clamp(value / 100, 0, 1), 1)
	fill.BackgroundColor3 = value < 20 and C(230, 80, 70) or C(80, 190, 255)
	if value <= 0 and want and UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		want = false
		UI.setActive(btn, false)
	end
end)

-- ===== run animation + dust =====
local dust
local function ensureDust(hrp)
	if dust and dust.Parent == hrp then
		return dust
	end
	dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Rate = 0
	dust.Lifetime = NumberRange.new(0.5, 0.9)
	dust.Speed = NumberRange.new(2, 5)
	dust.SpreadAngle = Vector2.new(25, 25)
	dust.Rotation = NumberRange.new(0, 360)
	dust.Color = ColorSequence.new(C(170, 150, 120))
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3.5) })
	dust.EmissionDirection = Enum.NormalId.Back
	dust.Parent = hrp
	return dust
end

local function joint(char, name)
	for _, d in char:GetDescendants() do
		if d:IsA("Motor6D") and d.Name == name then
			return d
		end
	end
end

RunService.PreRender:Connect(function()
	local char = lp.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then
		return
	end
	local emitter = ensureDust(hrp)
	local moving = sprinting and hum.MoveDirection.Magnitude > 0.1
	emitter.Rate = moving and 28 or 0
	if not moving then
		return
	end
	local t = os.clock() * 16
	local swing = math.sin(t)
	local rs = joint(char, "Right Shoulder") or joint(char, "RightShoulder")
	local ls = joint(char, "Left Shoulder") or joint(char, "LeftShoulder")
	if rs and ls then
		-- big cartoon pump: arms swing hard in opposite directions
		rs.Transform = CFrame.Angles(swing * 1.3, 0, 0.25)
		ls.Transform = CFrame.Angles(-swing * 1.3, 0, -0.25)
	end
	local rj = joint(char, "RootJoint")
	if rj then
		-- lean forward and bounce
		rj.Transform = CFrame.new(0, math.abs(math.sin(t)) * 0.35, 0) * CFrame.Angles(math.rad(-16), 0, math.sin(t) * 0.08)
	end
end)

return {}
