-- /demo commands for the world/story/humor features. Each one teleports you, triggers the feature and runs a short
-- cinematic orbit camera with the HUD hidden, so a clip can be filmed in one command. Returns true when it handled `what`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WR = require(ReplicatedStorage.Shared.WorldRemotes)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local WLib = require(script.Parent.WLib)

local WorldDemo = {}
WorldDemo.mods = {} -- filled by WorldInit: { train, weather, vehicles, pickpocket, stalls, zones, story }

local function tp(player, pos, look)
	local r = WLib.rootOf(player)
	if r then
		r.CFrame = look and CFrame.lookAt(pos, look) or CFrame.new(pos)
		r.AssemblyLinearVelocity = Vector3.zero
	end
end

-- orbit camera around a focus for `secs` (client hides the HUD)
local function cam(player, focus, secs, radius, height)
	WR.Cine:FireClient(player, "demoCam", focus, secs or 10, radius or 22, height or 7)
end

WorldDemo.list = "train | express | monsoon | night | day | smog | heat | scooter [id] | pickpocket | fish | lottery | rush | beach | artisans | secret | gala [1-4] | flashback | influencer | memes | voice | catch | items | lift"

function WorldDemo.run(player, what, args)
	local M = WorldDemo.mods
	local w = WLib.data(player)
	if what == "train" then
		if not M.train then
			return true
		end
		M.train.demoPlace(player, args[3])
		local st = M.train.stations[args[3] or "junction"]
		cam(player, Vector3.new(st.x, 6, 352), 14, 40, 12)
	elseif what == "express" then
		local st = M.train.stations.junction
		tp(player, Vector3.new(st.x, 6, 341), Vector3.new(st.x + 30, 4, 352))
		M.train.expressNow = true
		cam(player, Vector3.new(st.x, 4, 352), 16, 34, 6)
	elseif what == "monsoon" then
		tp(player, Vector3.new(0, 4, -30), Vector3.new(0, 4, -80))
		M.weather.startMonsoon()
		cam(player, Vector3.new(0, 4, -50), 18, 26, 8)
	elseif what == "night" then
		M.weather.hour = 20.3
		tp(player, Vector3.new(0, 4, 30), Vector3.new(0, 4, -40))
		cam(player, Vector3.new(0, 6, -20), 12, 40, 12)
	elseif what == "day" then
		M.weather.hour = 12
	elseif what == "smog" or what == "heat" then
		M.weather.set(what, what == "smog" and "Smog day (demo)" or "Heat wave (demo)")
	elseif what == "clear" then
		M.weather.set("clear", "Clear skies (demo)")
	elseif what == "scooter" then
		tp(player, Vector3.new(-30, 3, 60), Vector3.new(0, 3, 120))
		task.spawn(M.vehicles.demo, player, args[3])
	elseif what == "pickpocket" then
		M.pickpocket.demo(player)
	elseif what == "fish" then
		local m = M.stalls.nearestFishSpot(player)
		if m then
			local p = m:GetPivot().Position
			tp(player, p + Vector3.new(0, 4, 0), p + Vector3.new(0, 3, 10))
			cam(player, p + Vector3.new(0, 2, 0), 12, 18, 6)
		else
			State.notify(player, "No fishing spot yet", Color3.new(1, 1, 1))
		end
	elseif what == "lottery" then
		local m = workspace:FindFirstChild("LotteryStall", true)
		if m then
			local p = m:GetPivot().Position
			tp(player, p + Vector3.new(0, 4, -10), p)
			cam(player, p + Vector3.new(0, 3, 0), 10, 14, 5)
		end
	elseif what == "rush" then
		local Plots = require(script.Parent.Plots)
		M.stalls.demoRush(Plots)
	elseif what == "beach" then
		tp(player, Vector3.new(372, 4, 128), Vector3.new(520, 4, 128))
		cam(player, Vector3.new(420, 6, 140), 16, 55, 14)
	elseif what == "artisans" then
		tp(player, Vector3.new(78, 4, 418), Vector3.new(78, 4, 446))
		cam(player, Vector3.new(-40, 5, 446), 16, 40, 10)
	elseif what == "secret" then
		local s = require(script.Parent.WZones).secretSpots[1]
		if s then
			tp(player, Vector3.new(s.gap, 4, 446), Vector3.new(s.gap, 3, 490))
			cam(player, Vector3.new(s.gap, 3, 470), 12, 16, 6)
		end
	elseif what == "gala" then
		M.story.demoGala(player, args[3])
		if (tonumber(args[3]) or 1) <= 1 then
			cam(player, Vector3.new(0, 8, -560), 16, 60, 16)
		end
	elseif what == "flashback" then
		M.story.demoFlash(player)
	elseif what == "influencer" then
		M.story.demoInfluencer(player)
	elseif what == "memes" then
		local p = M.memes and M.memes.demo(player)
		if p then
			cam(player, p, 10, 18, 6)
		end
	elseif what == "voice" then
		WR.Voice:FireClient(player, "demo")
	elseif what == "catch" then
		for _, id in { "gold_bar", "golden_kukri" } do
			R.LootReveal:FireClient(player, id)
			task.wait(3.5)
		end
	elseif what == "lift" then
		-- /demo lift: four street walkers stand in a row just ahead of you so the Pickpocket (Z) lift can be filmed
		local r = WLib.rootOf(player)
		if r then
			local Util = require(script.Parent.Util)
			local look = (r.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
			local right = r.CFrame.RightVector
			for i = 1, 4 do
				local p = r.Position + look * 3.4 + right * ((i - 2.5) * 3.2)
				local hit = workspace:Raycast(p + Vector3.new(0, 6, 0), Vector3.new(0, -20, 0))
				local g = hit and hit.Position or Vector3.new(p.X, 0, p.Z)
				local npc = Util.person(CFrame.lookAt(g, g + look), { name = "Walker", role = "citizen" })
				local hum = npc and npc:FindFirstChildOfClass("Humanoid")
				if hum then
					hum.WalkSpeed = 0
				end
			end
		end
	elseif what == "items" then
		for _, id in { "jalebi_sword", "tiffin_shield", "chai_gun", "monsoon_umbrella", "golden_umbrella", "paper_boat", "rubber_duck" } do
			State.addItem(player, id, 1)
		end
		State.notify(player, "Absurd gear added: jalebi sword, tiffin shield, chai gun, umbrellas", Color3.fromRGB(255, 220, 90))
	else
		return false
	end
	if w then
		WLib.pushBook(player)
	end
	return true
end

return WorldDemo
