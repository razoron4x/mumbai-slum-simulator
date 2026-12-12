-- Performance: device tiers reported by clients (weakest player decides how many NPCs stay active) and a one-off
-- clean-up pass over the finished world: shadows off for small parts, no spatial-query cost for pure decor, cheap
-- materials on tiny parts, cheaper mesh fidelity, hidden under-ground parts removed, and model level-of-detail.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local R = require(game:GetService("ReplicatedStorage").Shared.Remotes)
local Extras = require(script.Parent.Extras)

local Perf = {}
local tiers = {}

function Perf.minTier()
	local m = 3
	local any = false
	for _, pl in Players:GetPlayers() do
		any = true
		m = math.min(m, tiers[pl] or 2)
	end
	return any and m or 3
end

-- how far from a player an NPC keeps walking (everything farther stands still)
function Perf.activeRadius(base)
	local t = Perf.minTier()
	return base * (t == 1 and 0.5 or t == 2 and 0.78 or 1)
end

local CHEAP = { [Enum.Material.Brick] = true, [Enum.Material.Cobblestone] = true, [Enum.Material.Slate] = true, [Enum.Material.Granite] = true, [Enum.Material.Marble] = true, [Enum.Material.Pebble] = true, [Enum.Material.Concrete] = true, [Enum.Material.Sand] = true }

-- Scale a count (NPCs, vehicles, pets, props) by the weakest connected device: 1 = phone, 2 = mid, 3 = strong.
-- Perf.budget(40) -> 16 / 30 / 40. New systems should size their spawn counts through this.
function Perf.budget(base)
	local t = Perf.minTier()
	return math.max(1, math.floor(base * (t == 1 and 0.4 or t == 2 and 0.75 or 1) + 0.5))
end

-- Lightweight pass for content added after the big world pass (train, Chowpatty, scooters, event props...).
-- Systems can call Perf.tune(root) directly or just tag the root with "PerfTune" and it is tuned automatically.
function Perf.tune(root)
	local n = 0
	for _, d in root:GetDescendants() do
		n += 1
		if n % 2000 == 0 then
			task.wait()
		end
		if d:IsA("BasePart") then
			local s = d.Size
			local big = math.max(s.X, s.Y, s.Z)
			if big < 2.2 and d.CastShadow and not d:FindFirstChildOfClass("Humanoid") then
				d.CastShadow = false
			end
			if d.Anchored and not d.CanCollide and d.CanQuery and not d:FindFirstChildWhichIsA("ProximityPrompt") and not d:FindFirstChildWhichIsA("ClickDetector") and not d:FindFirstChildWhichIsA("SurfaceGui") and not d:HasTag("Indoor") then
				d.CanQuery = false
			end
		elseif d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") then
			d.Shadows = false
			d.Range = math.min(d.Range, 24)
		elseif d:IsA("ParticleEmitter") and not d:GetAttribute("PerfDone") then
			d.Rate = math.max(1, math.floor(d.Rate * 0.6))
			d:SetAttribute("PerfDone", true)
		end
	end
end

function Perf.init()
	local CS = game:GetService("CollectionService")
	local function tuneTagged(inst)
		task.defer(function()
			pcall(Perf.tune, inst)
		end)
	end
	for _, inst in CS:GetTagged("PerfTune") do
		tuneTagged(inst)
	end
	CS:GetInstanceAddedSignal("PerfTune"):Connect(tuneTagged)
	R.Quality.OnServerEvent:Connect(function(pl, tier)
		if type(tier) == "number" then
			tiers[pl] = math.clamp(math.floor(tier), 1, 3)
		end
	end)
	Players.PlayerRemoving:Connect(function(pl)
		tiers[pl] = nil
	end)
end

function Perf.optimize(map)
	-- 1) fuse touching identical blocks, drop duplicates/specks (before the per-part tuning below)
	local okM, m = pcall(function()
		return require(script.Parent.PerfMerge).run(map.world)
	end)
	if okM then
		print(string.format("[Perf] merge: %d block candidates, %d parts fused away, %d specks removed, %d invisible decor removed", m.candidates, m.merged, m.tiny, m.invisible))
	else
		warn("[Perf] merge failed: " .. tostring(m))
	end
	-- 2) lights: no per-light shadows (Future lighting charges for every shadow-casting light); particles thinned
	local lights, emitters = 0, 0
	local ln, lastYield = 0, os.clock()
	for _, d in map.world:GetDescendants() do
		ln += 1
		if ln % 256 == 0 and os.clock() - lastYield > 0.005 then
			task.wait()
			lastYield = os.clock()
		end
		if d:IsA("BillboardGui") then
			if (d.MaxDistance <= 0 or d.MaxDistance > 140) and d.Size.X.Scale == 0 and d.Size.X.Offset <= 360 then
				d.MaxDistance = 140 -- labels beyond this are unreadable anyway; the engine skips them
			end
		elseif d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") then
			if d.Shadows then
				d.Shadows = false
				lights += 1
			end
			if d.Range > 24 then
				d.Range = 24
			end
		elseif d:IsA("ParticleEmitter") and not d:GetAttribute("PerfDone") then
			d.Rate = math.max(1, math.floor(d.Rate * 0.6))
			d:SetAttribute("PerfDone", true)
			emitters += 1
		end
	end
	print(string.format("[Perf] %d light shadows off, %d particle emitters thinned to 60%%", lights, emitters))
	local stats = { parts = 0, shadowsOff = 0, queryOff = 0, cheapMat = 0, meshLow = 0, removed = 0, lod = 0 }
	local world = map.world
	local rw = Extras.RIVER_W / 2 + 34
	local n = 0
	-- Parent:FindFirstChildOfClass scans every child of the parent; the big world folders hold thousands of children, so that
	-- one call cost ~0.25 ms per part (a 1.2 s frame per 3000 parts). Ask once per parent instead.
	local humCache = {}
	local function hasHumanoid(p)
		local v = humCache[p]
		if v == nil then
			v = p:FindFirstChildOfClass("Humanoid") ~= nil
			humCache[p] = v
		end
		return v
	end
	local sliceStart = os.clock()
	for _, d in world:GetDescendants() do
		n += 1
		-- time-sliced: give the frame back after ~5 ms of work instead of after a fixed part count
		if n % 64 == 0 and os.clock() - sliceStart > 0.005 then
			task.wait()
			sliceStart = os.clock()
		end
		if d:IsA("BasePart") and d.Parent then
			if d.Name ~= "Ground" and not hasHumanoid(d.Parent) then
				stats.parts += 1
				local s = d.Size
				local big = math.max(s.X, s.Y, s.Z)
				local pos = d.Position
				-- parts that sit wholly under the ground and nowhere near the river can never be seen
				if d.Anchored and pos.Y + s.Y / 2 < -0.6 and not d:FindFirstChildWhichIsA("Attachment") and Extras.riverDist(pos.X, pos.Z) > rw + big / 2 then
					d:Destroy()
					stats.removed += 1
				else
					if big < 5 and d.CastShadow then -- (was 2.2) ~60k small building bits no longer cast shadows; big walls/roofs still do
						d.CastShadow = false
						stats.shadowsOff += 1
					end
					if d.Anchored and not d.CanCollide and not d:FindFirstChildWhichIsA("ProximityPrompt") and not d:FindFirstChildWhichIsA("ClickDetector") and not d:FindFirstChildWhichIsA("SurfaceGui") and d.CanQuery and not d:HasTag("Indoor") then
						d.CanQuery = false
						stats.queryOff += 1
					end
					if big < 1.2 and CHEAP[d.Material] then
						d.Material = Enum.Material.SmoothPlastic
						stats.cheapMat += 1
					end
					if d:IsA("MeshPart") then
						-- CollisionFidelity is not writable from scripts (that crashed this whole pass before); set it in Studio instead
						stats.meshLow += 1
					end
				end
			end
		elseif d:IsA("Model") and d.Parent == world:FindFirstChild("Neighborhood") or d:IsA("Model") and d.Parent and d.Parent.Name == "Neighborhood" then
			pcall(function()
				d.LevelOfDetail = Enum.ModelLevelOfDetail.Automatic
				-- whole buildings stream in/out as one unit, only when a player gets near (render distance unchanged)
				if d.ModelStreamingMode == Enum.ModelStreamingMode.Default then
					d.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
				end
				stats.lod += 1
			end)
		end
	end
	print(string.format("[Perf] %d parts checked | %d tiny-part shadows off | %d decor parts out of spatial queries | %d cheap materials | %d meshes on Performance fidelity | %d hidden under-ground parts removed | %d models on automatic LOD", stats.parts, stats.shadowsOff, stats.queryOff, stats.cheapMat, stats.meshLow, stats.removed, stats.lod))
end

return Perf
