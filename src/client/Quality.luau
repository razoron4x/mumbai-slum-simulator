-- Device quality tier: 1 = low (phones, weak laptops), 2 = medium, 3 = high. Sent to the server so it can scale
-- the number of active NPCs, and read locally to shrink how far we animate things. Re-checked every 15 seconds.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local R = require(ReplicatedStorage.Shared.Remotes)

local Quality = { tier = 2, ultra = false, particleMul = 1 } -- particleMul: the player's Particles setting (0 = off .. 1 = full)

local function graphicsLevel()
	local ok, lvl = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
	end)
	return ok and lvl or 0 -- 0 = automatic
end

function Quality.radius(base)
	return base * (Quality.tier == 1 and 0.55 or Quality.tier == 2 and 0.8 or 1)
end

-- ===== per-tier graphics budget (applied locally; nothing here is replicated) =====
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local PARTICLE_SCALE = { [1] = 0.25, [2] = 0.6, [3] = 1 }
local trackedEmitters = {}
local pending = {}

local function applyEmitter(e)
	local base = e:GetAttribute("BaseRate")
	if not base then
		base = e.Rate
		e:SetAttribute("BaseRate", base)
	end
	local mul = Quality.particleMul
	if mul <= 0 then
		e.Rate = 0
		return
	end
	e.Rate = math.max(base > 0 and 1 or 0, math.floor(base * PARTICLE_SCALE[Quality.tier] * mul * (Quality.ultra and 1.3 or 1) + 0.5))
end

-- Other systems (pets, trains, rain, scooters) call this for their own particle counts / part counts:
-- Quality.budget(60) -> 21 on phones, 42 on mid devices, 60 on strong ones
function Quality.budget(base)
	return math.max(Quality.particleMul <= 0 and 0 or 1, math.floor(base * PARTICLE_SCALE[Quality.tier] * Quality.particleMul + 0.5))
end

local function applyTier()
	local tier = Quality.tier
	-- post-processing is the biggest per-frame cost on phones, after shadows
	for _, fx in Lighting:GetChildren() do
		if fx:IsA("DepthOfFieldEffect") and fx.Name == "FarBlur" then
			fx.Enabled = tier == 3
		elseif fx:IsA("SunRaysEffect") then
			fx.Enabled = tier >= 2
		elseif fx:IsA("BloomEffect") and fx.Name == "SmogBloom" then
			fx.Enabled = tier >= 2
		end
	end
	Lighting.ShadowSoftness = tier == 1 and 0.6 or Quality.ultra and 0.15 or 0.35
	Lighting.GlobalShadows = tier >= 2 -- Low: no dynamic shadows at all (the biggest single GPU saving)
	for e in trackedEmitters do
		if e.Parent then
			applyEmitter(e)
		else
			trackedEmitters[e] = nil
		end
	end
end

Quality.apply = function()
	pcall(applyTier)
end

local function watchEmitters()
	for _, d in Workspace:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			trackedEmitters[d] = true
			applyEmitter(d)
		end
	end
	-- new emitters (rain, pets, vehicles...) join the budget automatically; batched so streaming bursts stay cheap
	Workspace.DescendantAdded:Connect(function(d)
		if d:IsA("ParticleEmitter") then
			table.insert(pending, d)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			for i = #pending, 1, -1 do
				local e = pending[i]
				pending[i] = nil
				if e.Parent then
					trackedEmitters[e] = true
					applyEmitter(e)
				end
			end
		end
	end)
end

function Quality.start()
	task.spawn(watchEmitters)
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
				pcall(applyTier)
				R.Quality:FireServer(tier)
			end
			task.wait(15)
		end
	end)
end

return Quality
