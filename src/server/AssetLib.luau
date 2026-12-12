-- Loads public Creator Store / catalog models by ID at runtime (InsertService), strips every script
-- and anything that could run code, scales to a target size, and caches one template per asset.
-- Every call is safe: when an asset can't load (offline, removed, not allowed) place() returns nil and
-- callers keep their procedural fallback. IDs live in shared/Catalog.luau under Catalog.Props.
local InsertService = game:GetService("InsertService")
local ServerStorage = game:GetService("ServerStorage")

local AssetLib = {}
local templates = {} -- [id] = Model | false
local pending = {}

local BAD = { "Script", "LocalScript", "ModuleScript", "RemoteEvent", "RemoteFunction", "BindableEvent", "BindableFunction", "Sound", "Fire", "Smoke", "Sparkles", "ProximityPrompt", "ClickDetector", "Seat", "VehicleSeat" }

local function sanitize(model)
	for _, d in model:GetDescendants() do
		for _, cls in BAD do
			if d:IsA(cls) then
				d:Destroy()
				break
			end
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.Massless = true
		end
	end
end

-- Props you inserted by hand live in ServerStorage.Props as models named by their key (dumpster, ...).
local function fromStorage(name)
	local folder = ServerStorage:FindFirstChild("Props")
	local m = folder and name and folder:FindFirstChild(name)
	if m then
		local c = m:Clone()
		sanitize(c)
		if c:IsA("Model") and not c.PrimaryPart then
			c.PrimaryPart = c:FindFirstChildWhichIsA("BasePart", true)
		end
		return c
	end
	return nil
end

local function fetch(id, name)
	local manual = fromStorage(name)
	if manual then
		return manual
	end
	if templates[id] ~= nil then
		return templates[id] or nil
	end
	while pending[id] do
		task.wait()
	end
	if templates[id] ~= nil then
		return templates[id] or nil
	end
	pending[id] = true
	local ok, res = pcall(function()
		return InsertService:LoadAsset(id)
	end)
	local tpl
	if ok and res then
		local container = res
		local main = container:FindFirstChildWhichIsA("Model") or container
		if main == container then
			local m = Instance.new("Model")
			for _, c in container:GetChildren() do
				c.Parent = m
			end
			main = m
		else
			main.Parent = nil
		end
		sanitize(main)
		if main:FindFirstChildWhichIsA("BasePart", true) then
			if not main.PrimaryPart then
				main.PrimaryPart = main:FindFirstChildWhichIsA("BasePart", true)
			end
			tpl = main
			tpl.Parent = ServerStorage
		end
		container:Destroy()
	else
		warn("[AssetLib] could not load " .. tostring(id) .. ": " .. tostring(res))
	end
	templates[id] = tpl or false
	pending[id] = nil
	return tpl
end

-- Place a copy standing on the ground at `pos`. height = desired height in studs (scales the model).
function AssetLib.place(id, parent, pos, yaw, height, name)
	if name == "apartment" or id == 7963873283 then
		return nil
	end
	local tpl = fetch(id, name)
	if not tpl then
		return nil
	end
	local m = tpl:Clone()
	if height then
		local size = m:GetExtentsSize()
		if size.Y > 0.1 then
			m:ScaleTo(height / size.Y * m:GetScale())
		end
	end
	local cf, size = m:GetBoundingBox()
	local offset = m:GetPivot():ToObjectSpace(cf)
	local target = CFrame.new(pos.X, pos.Y + size.Y / 2, pos.Z) * CFrame.Angles(0, yaw or 0, 0)
	m:PivotTo(target * offset:Inverse())
	m.Parent = parent
	return m
end

return AssetLib
