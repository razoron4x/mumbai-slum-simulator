-- Device quality tier: 1 = low (phones, weak laptops), 2 = medium, 3 = high. Sent to the server so it can scale
-- the number of active NPCs, and read locally to shrink how far we animate things. Re-checked every 15 seconds.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local R = require(ReplicatedStorage.Shared.Remotes)

local Quality = { tier = 2 }

local function graphicsLevel()
	local ok, lvl = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
	end)
	return ok and lvl or 0 -- 0 = automatic
end

function Quality.radius(base)
	return base * (Quality.tier == 1 and 0.55 or Quality.tier == 2 and 0.8 or 1)
end

function Quality.start()
	local frames, acc = 0, 0
	RunService.RenderStepped:Connect(function(dt)
		frames += 1
		acc += dt
	end)
	task.spawn(function()
		task.wait(8)
		local last
		while true do
			local fps = frames / math.max(acc, 0.01)
			frames, acc = 0, 0
			local tier = 3
			local lvl = graphicsLevel()
			if lvl > 0 and lvl <= 4 then
				tier = 1
			elseif lvl > 0 and lvl <= 7 then
				tier = 2
			end
			if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
				tier = math.min(tier, 2)
			end
			if fps < 28 then
				tier = 1
			elseif fps < 45 then
				tier = math.min(tier, 2)
			end
			if Quality.override then
				tier = Quality.override
			end
			Quality.tier = tier
			if tier ~= last then
				last = tier
				R.Quality:FireServer(tier)
			end
			task.wait(15)
		end
	end)
end

return Quality
