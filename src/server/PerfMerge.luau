-- Part merging for the finished world: runs of identical, axis-aligned, plain block parts that touch end to end are
-- fused into one bigger block (same shape, same collision, same look), exact duplicates are dropped, and parts too
-- small or too invisible to matter are removed. Parts with children, tags, attributes or special roles are never touched.
local PerfMerge = {}

local MAX_LEN = 64 -- keep merged blocks short enough that streaming and shadows still behave
local Q = 20 -- quantise to 0.05 studs

local function q(v)
	return math.floor(v * Q + 0.5)
end

local function axisAligned(cf)
	local x, y, z = cf.XVector, cf.YVector, cf.ZVector
	local function ok(v)
		local ax, ay, az = math.abs(v.X), math.abs(v.Y), math.abs(v.Z)
		local hi = math.max(ax, ay, az)
		return hi > 0.9995
	end
	return ok(x) and ok(y) and ok(z)
end

local function extents(p)
	local s, cf = p.Size, p.CFrame
	local x, y, z = cf.XVector, cf.YVector, cf.ZVector
	local hx = (math.abs(x.X) * s.X + math.abs(y.X) * s.Y + math.abs(z.X) * s.Z) / 2
	local hy = (math.abs(x.Y) * s.X + math.abs(y.Y) * s.Y + math.abs(z.Y) * s.Z) / 2
	local hz = (math.abs(x.Z) * s.X + math.abs(y.Z) * s.Y + math.abs(z.Z) * s.Z) / 2
	local c = cf.Position
	return { c.X - hx, c.Y - hy, c.Z - hz, c.X + hx, c.Y + hy, c.Z + hz }
end

-- Parent:FindFirstChildOfClass scans every child; cache the answer per parent (reset at the start of each run)
local humCache = {}
local function hasHumanoid(parent)
	local v = humCache[parent]
	if v == nil then
		v = parent:FindFirstChildOfClass("Humanoid") ~= nil
		humCache[parent] = v
	end
	return v
end

local function mergeable(p)
	if p.ClassName ~= "Part" or p.Shape ~= Enum.PartType.Block or not p.Anchored then
		return false
	end
	if p.Name == "Ground" or #p:GetChildren() > 0 or #p:GetTags() > 0 or next(p:GetAttributes()) ~= nil then
		return false
	end
	if p.MaterialVariant ~= "" then
		return false
	end
	local parent = p.Parent
	if not parent or not (parent:IsA("Folder") or parent:IsA("Model")) then
		return false
	end
	if parent:IsA("Model") and (parent.PrimaryPart == p or hasHumanoid(parent)) then
		return false
	end
	return axisAligned(p.CFrame)
end

local function keyOf(p)
	local c = p.Color
	return table.concat({
		p.Name, tostring(p.Material.Value), q(c.R * 50), q(c.G * 50), q(c.B * 50),
		q(p.Transparency * 100), q(p.Reflectance * 100), tostring(p.CanCollide), tostring(p.CanQuery), tostring(p.CanTouch),
		tostring(p.CastShadow), tostring(p.CollisionGroup),
	}, "|")
end

-- merge along one axis (1=X,2=Y,3=Z); returns how many parts disappeared
local function mergeAxis(list, a)
	local o1, o2 = a % 3 + 1, (a + 1) % 3 + 1
	local buckets = {}
	for _, e in list do
		if e.alive then
			local b = e.b
			local k = q(b[o1]) .. "," .. q(b[o1 + 3]) .. "," .. q(b[o2]) .. "," .. q(b[o2 + 3])
			local t = buckets[k]
			if not t then
				t = {}
				buckets[k] = t
			end
			table.insert(t, e)
		end
	end
	local gone = 0
	for _, t in buckets do
		if #t > 1 then
			table.sort(t, function(x, y)
				return x.b[a] < y.b[a]
			end)
			local cur = t[1]
			for i = 2, #t do
				local nx = t[i]
				local curMax, nxMin = cur.b[a + 3], nx.b[a]
				if nxMin <= curMax + 0.03 and (nx.b[a + 3] - cur.b[a]) <= MAX_LEN then
					-- touching (or overlapping) along the axis: fuse
					cur.b[a + 3] = math.max(curMax, nx.b[a + 3])
					nx.alive = false
					nx.part:Destroy()
					cur.dirty = true
					gone += 1
				else
					cur = nx
				end
			end
		end
	end
	return gone
end

function PerfMerge.run(world)
	local stats = { candidates = 0, merged = 0, tiny = 0, invisible = 0 }
	local groups = {}
	local n = 0
	humCache = {}
	local sliceStart = os.clock()
	for _, d in world:GetDescendants() do
		n += 1
		if n % 64 == 0 and os.clock() - sliceStart > 0.005 then -- time-sliced: ~5 ms of work per frame
			task.wait()
			sliceStart = os.clock()
		end
		if d:IsA("BasePart") and d.Parent and d.Anchored and not d:IsA("Terrain") then
			local s = d.Size
			-- specks nobody can see, and invisible decor with no collision/queries/children
			if #d:GetChildren() == 0 and #d:GetTags() == 0 and next(d:GetAttributes()) == nil and d.Name ~= "Ground" then
				if math.max(s.X, s.Y, s.Z) < 0.12 then
					d:Destroy()
					stats.tiny += 1
					continue
				elseif d.Transparency >= 1 and not d.CanCollide and not d.CanQuery and not d.CanTouch then
					d:Destroy()
					stats.invisible += 1
					continue
				end
			end
			if mergeable(d) then
				stats.candidates += 1
				local pg = groups[d.Parent]
				if not pg then
					pg = {}
					groups[d.Parent] = pg
				end
				local k = keyOf(d)
				local g = pg[k]
				if not g then
					g = {}
					pg[k] = g
				end
				table.insert(g, { part = d, b = extents(d), alive = true })
			end
		end
	end
	local gi = 0
	local all = {}
	for _, pg in groups do
		for _, list in pg do
			table.insert(all, list)
		end
	end
	for _, list in all do
		gi += 1
		if gi % 16 == 0 and os.clock() - sliceStart > 0.005 then
			task.wait()
			sliceStart = os.clock()
		end
		if #list > 1 then
			for _ = 1, 3 do
				local gone = mergeAxis(list, 1) + mergeAxis(list, 2) + mergeAxis(list, 3)
				stats.merged += gone
				if gone == 0 then
					break
				end
			end
			for _, e in list do
				if e.alive and e.dirty then
					local b = e.b
					local size = Vector3.new(b[4] - b[1], b[5] - b[2], b[6] - b[3])
					e.part.Size = size
					e.part.CFrame = CFrame.new((b[1] + b[4]) / 2, (b[2] + b[5]) / 2, (b[3] + b[6]) / 2)
				end
			end
		end
	end
	return stats
end

return PerfMerge
