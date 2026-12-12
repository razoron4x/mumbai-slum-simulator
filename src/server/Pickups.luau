-- Wall check for press-E pickups and junk piles. After the world is built, every pickup (bag, junk pile, bin,
-- stash crate, knife) and scenery pile that ended up inside a wall or building is moved to the nearest clear
-- ground, or removed if there is no room. Grabbing through walls is blocked by Util.canGrab (server) and
-- the client PickupGuard.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Walls = require(ReplicatedStorage.Shared.Walls)

local Pickups = {}
Pickups.stats = { checked = 0, moved = 0, removed = 0 }

local function rootOf(inst)
	local m = inst:FindFirstAncestorOfClass("Model")
	while m do
		if string.sub(m.Name, 1, 5) == "Pile_" or m.Name == "StreetBin" then
			return m
		end
		m = m:FindFirstAncestorOfClass("Model")
	end
	return inst
end

local function groundAt(x, z, y)
	local hit = workspace:Raycast(Vector3.new(x, y + 20, z), Vector3.new(0, -45, 0))
	if hit and math.abs(hit.Position.Y - y) < 1.6 then
		return hit.Position.Y
	end
	return nil
end

local function pivotOf(t)
	return t:IsA("Model") and t:GetPivot().Position or t.Position
end

local function fix(target)
	Pickups.stats.checked += 1
	local pos = pivotOf(target)
	local feet = Vector3.new(pos.X, math.floor(pos.Y * 2 + 0.5) / 2, pos.Z)
	if target:IsA("BasePart") then
		feet = Vector3.new(pos.X, pos.Y - target.Size.Y / 2, pos.Z)
	end
	if not Walls.solidAt(feet, { target }, 2.4) then
		return
	end
	for r = 4, 32, 4 do
		for i = 0, 9 do
			local a = (i / 10) * math.pi * 2 + r
			local x, z = feet.X + math.cos(a) * r, feet.Z + math.sin(a) * r
			local g = groundAt(x, z, feet.Y)
			if g then
				local cand = Vector3.new(x, g, z)
				if not Walls.solidAt(cand, { target }, 2.4) then
					local delta = cand - feet
					if target:IsA("Model") then
						target:PivotTo(target:GetPivot() + delta)
					else
						target.Position += delta
					end
					Pickups.stats.moved += 1
					return
				end
			end
		end
	end
	Pickups.stats.removed += 1
	target:Destroy()
end

function Pickups.sweep()
	local seen = {}
	local list = {}
	local function add(t)
		if t and t.Parent and not seen[t] then
			seen[t] = true
			table.insert(list, t)
		end
	end
	for i, d in workspace:GetDescendants() do
		if d:IsA("ProximityPrompt") and d:GetAttribute("Pickup") then
			add(rootOf(d.Parent))
		elseif d:IsA("Model") and (string.sub(d.Name, 1, 5) == "Pile_" or d.Name == "StreetBin") then
			add(d)
		end
		if i % 4000 == 0 then
			task.wait()
		end
	end
	for i, t in list do
		if t.Parent then
			fix(t)
		end
		if i % 60 == 0 then
			task.wait()
		end
	end
	print(("[Pickups] checked %d, moved %d, removed %d (inside walls)"):format(Pickups.stats.checked, Pickups.stats.moved, Pickups.stats.removed))
end

function Pickups.init()
	-- the world builds for a while after boot: sweep once it settles, then again after the perf pass
	task.delay(30, Pickups.sweep)
	task.delay(110, Pickups.sweep)
end

return Pickups
