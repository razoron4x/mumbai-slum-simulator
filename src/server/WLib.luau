-- Shared helpers for the world/story/humor modules (WTrain, WWeather, WVehicles, ...).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)

local WLib = {}
local C = Color3.fromRGB
WLib.C = C

-- per-player saved table for everything in this file family (Data.load keeps unknown keys)
function WLib.data(player)
	local p = State.get(player)
	if not p then
		return nil
	end
	local w = p.world
	if type(w) ~= "table" then
		w = {}
		p.world = w
	end
	w.skillPts = w.skillPts or 0
	w.skills = type(w.skills) == "table" and w.skills or {}
	w.vehicles = type(w.vehicles) == "table" and w.vehicles or {}
	w.fish = type(w.fish) == "table" and w.fish or {}
	w.picked = w.picked or 0
	w.gala = w.gala or 0 -- 0 not started, 1.. steps, 99 done
	w.flash = type(w.flash) == "table" and w.flash or {}
	w.secrets = type(w.secrets) == "table" and w.secrets or {}
	return w
end

function WLib.note(player, text, color)
	State.notify(player, text, color or C(255, 230, 140))
end

function WLib.rootOf(player)
	local ch = player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart")
end

function WLib.humOf(player)
	local ch = player.Character
	return ch and ch:FindFirstChildOfClass("Humanoid")
end

-- nearest player within r of pos, or nil
function WLib.nearPlayer(pos, r)
	local best, bd = nil, r
	for _, pl in Players:GetPlayers() do
		local root = WLib.rootOf(pl)
		if root then
			local d = (root.Position - pos).Magnitude
			if d < bd then
				best, bd = pl, d
			end
		end
	end
	return best, bd
end

function WLib.anyNear(pos, r)
	return WLib.nearPlayer(pos, r) ~= nil
end

-- plain part (anchored by default), see Util.part
function WLib.box(parent, size, cf, color, material, extra)
	local props = { Size = size, CFrame = cf, Color = color or C(150, 150, 150), Material = material or Enum.Material.SmoothPlastic }
	if extra then
		for k, v in extra do
			props[k] = v
		end
	end
	return Util.part(props, parent)
end

function WLib.ball(parent, d, cf, color, material, extra)
	local props = { Shape = Enum.PartType.Ball, Size = Vector3.new(d, d, d), CFrame = cf, Color = color, Material = material or Enum.Material.SmoothPlastic }
	if extra then
		for k, v in extra do
			props[k] = v
		end
	end
	return Util.part(props, parent)
end

-- upright cylinder: height h, diameter d
function WLib.cyl(parent, h, d, cf, color, material, extra)
	local props = { Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, d, d), CFrame = cf * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = material or Enum.Material.SmoothPlastic }
	if extra then
		for k, v in extra do
			props[k] = v
		end
	end
	return Util.part(props, parent)
end

-- text painted on a face of a part
function WLib.sign(part, text, face, fg, bg, ppu)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face or Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = ppu or 30
	sg.LightInfluence = 0.15
	sg.MaxDistance = 140
	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.fromScale(1, 1)
	tl.BackgroundColor3 = bg or C(30, 24, 20)
	tl.BackgroundTransparency = bg == false and 1 or 0
	tl.Text = Util.cleanLabel(text)
	tl.TextColor3 = fg or C(255, 240, 200)
	tl.Font = Enum.Font.GothamBlack
	tl.TextScaled = true
	tl.TextWrapped = true
	tl.Parent = sg
	sg.Parent = part
	return sg
end

-- A named person with a floating name tag. onTalk(player) optional prompt.
function WLib.npc(parent, cf, name, role, opts)
	opts = opts or {}
	local m = Util.person(cf, { name = name, role = role or "citizen", shirt = opts.shirt, pants = opts.pants, skin = opts.skin, hat = opts.hat, mustache = opts.mustache })
	if parent and parent ~= workspace then
		m.Parent = parent
	end
	if opts.tag ~= false then
		Util.billboard(m:FindFirstChild("Head") or m.PrimaryPart, opts.tag or name, { y = 3.2, w = 260, h = 36, color = opts.tagColor or C(255, 232, 150), maxDist = opts.tagDist or 60 })
	end
	if opts.onTalk then
		local pp = Util.prompt(m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart, opts.action or "Talk", name, { hold = opts.hold or 0.15, dist = opts.dist or 12 })
		pp.Triggered:Connect(opts.onTalk)
	end
	if opts.activity then
		Util.setActivity(m, opts.activity)
	end
	return m
end

-- tag a model so the client plays funny voice lines near it (kind = key of WorldCfg.Voice)
function WLib.voice(model, kind)
	model:SetAttribute("VoiceKind", kind)
	game:GetService("CollectionService"):AddTag(model, "WVoice")
end

-- weighted pick from { {id=..., w=...} }
function WLib.pickW(list)
	local total = 0
	for _, e in list do
		total += e.w
	end
	local r = math.random() * total
	for _, e in list do
		r -= e.w
		if r <= 0 then
			return e
		end
	end
	return list[#list]
end

-- give an item with the standard reveal-less note
function WLib.give(player, id, n, why)
	local def = Config.Items[id]
	if not def then
		return false
	end
	State.addItem(player, id, n or 1)
	WLib.note(player, ("%s %s x%d%s"):format(def.emoji or "", def.name, n or 1, why and (" (" .. why .. ")") or ""), Config.Rarities[def.rarity] and Config.Rarities[def.rarity].color or C(255, 255, 255))
	return true
end

-- keeps a table of last-use times, returns true when `secs` have passed
function WLib.cooldown(store, key, secs)
	local now = os.clock()
	if store[key] and now - store[key] < secs then
		return false
	end
	store[key] = now
	return true
end

-- A ground slab on the extension areas. Everything the original map did not cover lives on slabs like this.
function WLib.slab(parent, x1, x2, z1, z2, color, material, y)
	y = y or -1
	return Util.part({
		Name = "WSlab", Size = Vector3.new(x2 - x1, 2, z2 - z1), Color = color or C(150, 128, 98), Material = material or Enum.Material.Mud,
		CFrame = CFrame.new((x1 + x2) / 2, y, (z1 + z2) / 2),
	}, parent)
end

-- folder under workspace.World to keep the new content tidy
function WLib.folder(name)
	local world = workspace:FindFirstChild("World") or workspace
	local f = world:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = world
	end
	return f
end

-- tell whether a point is free of existing parts (used before placing optional extras)
function WLib.free(pos, size)
	local params = OverlapParams.new()
	return #workspace:GetPartBoundsInBox(CFrame.new(pos), size, params) == 0
end

-- ===== Plots hooks. Main.server assigns Plots.onServed / onSnatch late, so we re-wrap whenever it is replaced.
local servedHandlers = {}
WLib.lockLevel = nil -- set by WPickpocket: function(player) -> levels of Lock Wizard
function WLib.onServed(fn)
	table.insert(servedHandlers, fn)
end

function WLib.installPlotHooks(Plots)
	local wrapServed, wrapSnatch
	local Config2 = Config
	task.spawn(function()
		while true do
			if Plots.onServed ~= wrapServed then
				local orig = Plots.onServed
				wrapServed = function(player, ...)
					orig(player, ...)
					for _, f in servedHandlers do
						task.spawn(f, player)
					end
				end
				Plots.onServed = wrapServed
			end
			if Plots.onSnatch ~= wrapSnatch then
				local orig = Plots.onSnatch
				wrapSnatch = function(thief, slot)
					local lv = WLib.lockLevel and WLib.lockLevel(thief) or 0
					local base = Config2.LOCK_PICKS
					Config2.LOCK_PICKS = math.max(1, base - lv)
					local ok, err = pcall(orig, thief, slot)
					Config2.LOCK_PICKS = base
					if not ok then
						warn("[World] snatch hook: " .. tostring(err))
					end
				end
				Plots.onSnatch = wrapSnatch
			end
			task.wait(2)
		end
	end)
end

-- Hustle Book contents (skills, garage, journal). The client draws it from this.
function WLib.pushBook(player)
	local w = WLib.data(player)
	local p = State.get(player)
	if not w or not p then
		return
	end
	local WR = require(ReplicatedStorage.Shared.WorldRemotes)
	WR.Book:FireClient(player, {
		pts = w.skillPts, skills = w.skills, vehicles = w.vehicles, fish = w.fish, picked = w.picked, chai = w.trainChai or 0,
		gala = w.gala, rupees = p.rupees, weather = workspace:GetAttribute("Weather") or "clear", hour = workspace:GetAttribute("Hour") or 12,
		secrets = #(function()
			local n = {}
			for k in w.secrets do
				table.insert(n, k)
			end
			return n
		end)(),
	})
end

return WLib
