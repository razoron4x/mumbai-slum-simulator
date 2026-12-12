-- Jugaad Auto fare ride: a cartoon rickshaw drives across a black screen while the fare meter ticks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local R = require(ReplicatedStorage.Shared.Remotes)
local Kit = require(script.Parent.Kit)

local lp = Players.LocalPlayer
local C = Color3.fromRGB

local gui = Instance.new("ScreenGui")
gui.Name = "RideUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 50
gui.Parent = lp:WaitForChild("PlayerGui")

local shade = Kit.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(16, 12, 30), BackgroundTransparency = 1, Visible = false, Active = true }, gui)
local road = Kit.make("Frame", { Size = UDim2.new(1, 0, 0, 10), Position = UDim2.fromScale(0, 0.64), BackgroundColor3 = C(255, 214, 90), BorderSizePixel = 0 }, shade)
local auto = Kit.make("Frame", { Size = UDim2.fromOffset(170, 100), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(-0.2, 0, 0.64, 4), BackgroundTransparency = 1 }, shade)
do
	local function blk(x, y, w, h, col, r)
		local f = Kit.make("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = col, BorderSizePixel = 0 }, auto)
		Kit.make("UICorner", { CornerRadius = UDim.new(0, r or 8) }, f)
		Kit.stroke(f, 3)
		return f
	end
	blk(18, 4, 120, 22, C(30, 30, 36), 10) -- canopy
	blk(8, 28, 150, 46, C(255, 206, 40), 12) -- body
	blk(26, 36, 50, 22, C(150, 220, 255), 6) -- window
	blk(112, 40, 30, 16, C(255, 244, 170), 8) -- lamp
	blk(22, 66, 34, 34, C(24, 22, 26), 17) -- wheels
	blk(112, 66, 34, 34, C(24, 22, 26), 17)
end
local title = Kit.text(shade, { Size = UDim2.new(0.8, 0, 0, 56), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.16), Text = "", TextScaled = true, Outline = 4 })
Kit.make("UITextSizeConstraint", { MaxTextSize = 44 }, title)
local meter = Kit.text(shade, { Size = UDim2.fromOffset(240, 58), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.3), Text = "", TextSize = 40, TextColor3 = C(255, 226, 90), Outline = 4 })
local quip = Kit.text(shade, { Size = UDim2.new(0.7, 0, 0, 60), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.72), Text = "", TextSize = 22, TextWrapped = true, Outline = 3 })

local token = 0
R.Ride.OnClientEvent:Connect(function(kind, name, fee, line)
	token += 1
	local mine = token
	if kind == "start" then
		shade.Visible = true
		auto.Visible = true
		TweenService:Create(shade, TweenInfo.new(0.35), { BackgroundTransparency = 0 }):Play()
		title.Text = "Auto to " .. tostring(name)
		quip.Text = tostring(line or "")
		meter.Text = "₹0"
		auto.Position = UDim2.new(-0.2, 0, 0.64, 4)
		TweenService:Create(auto, TweenInfo.new(3.2, Enum.EasingStyle.Sine), { Position = UDim2.new(1.2, 0, 0.64, 4) }):Play()
		task.spawn(function()
			local total = tonumber(fee) or 0
			for step = 1, 16 do
				if token ~= mine then
					return
				end
				meter.Text = "₹" .. math.floor(total * step / 16)
				auto.Rotation = (step % 2 == 0) and -2 or 2
				task.wait(0.2)
			end
		end)
	else
		auto.Rotation = 0
		auto.Visible = false
		local t = TweenService:Create(shade, TweenInfo.new(0.6), { BackgroundTransparency = 1 })
		for _, d in shade:GetDescendants() do
			if d:IsA("TextLabel") then
				TweenService:Create(d, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
			end
		end
		t:Play()
		task.delay(0.65, function()
			if token == mine then
				shade.Visible = false
				for _, d in shade:GetDescendants() do
					if d:IsA("TextLabel") then
						d.TextTransparency = 0
					end
				end
			end
		end)
	end
end)

return {}
