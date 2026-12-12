-- Private recording helper. Chat commands, only for the game owner (or anyone in Studio).
-- /cash 5000000  /tier 5  /level 30  /give <itemId> [n]  /heal  /speed 40  /god
-- /tour (cinematic flythrough, /tour stop to cancel)
-- /demo loading | map | ride [place] | pickup | parkour | cloud (feature clips)
-- /demo spin <1-5> [guru|arms|weapons|fashion|ability]  /demo dialogue  /demo window [dealer]
-- /demo aura <1-5>  /demo pose <clip> [dealer]
-- /tp x y z  /tp <playerName>  /here (prints position)  /items (lists ids)  /help
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)
local ChatCmd = require(script.Parent.ChatCmd)
local State = require(script.Parent.State)
local Plots = require(script.Parent.Plots)
local R = require(ReplicatedStorage.Shared.Remotes)
local Extras = require(script.Parent.Extras)
local Districts = require(script.Parent.Districts)
local Story = require(script.Parent.Story)
local Spinners = require(script.Parent.Spinners)
local Delivery = require(script.Parent.Delivery)
local Pickups = require(script.Parent.Pickups)
local touring = {}

local function allowed(player)
	return RunService:IsStudio() or player.UserId == game.CreatorId
end

local function say(player, text)
	State.notify(player, text, Color3.fromRGB(255, 220, 90))
end


-- /tour : hides the UI and flies the camera past each landmark. /tour stop cancels.
local function stops()
	local river = Extras.riverPath()
	local rp = river[math.floor(#river * 0.6)]
	local cc = Districts.callCenter
	local mz = Districts.maze
	local list = {
		{ "Spawn plaza", Vector3.new(0, 6, 8) },
		{ "Bazaar road", Vector3.new(0, 6, -120) },
		{ "Maha Mandir", Vector3.new(-39, 6, -104) },
		{ "River", Vector3.new(rp.X - 20, 6, rp.Z) },
		{ "Slum maze", Vector3.new((mz.x1 + mz.x2) / 2, 6, mz.z1 - 8) },
		{ "Call center", Vector3.new((cc.x1 + cc.x2) / 2, 6, cc.z2 - 10) },
	}
	return list
end

local function runTour(player)
	if touring[player] then
		return
	end
	touring[player] = true
	R.Tour:FireClient(player, "begin")
	for _, s in stops() do
		if not touring[player] then
			break
		end
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not root then
			break
		end
		pcall(function()
			player:RequestStreamAroundAsync(s[2], 4)
		end)
		root.CFrame = CFrame.new(s[2] + Vector3.new(0, 3, 0))
		if hum then
			hum.Health = hum.MaxHealth
		end
		task.wait(2.5)
		R.Tour:FireClient(player, "shot", s[2], 7)
		for _ = 1, 70 do
			if not touring[player] then
				break
			end
			if hum then
				hum.Health = hum.MaxHealth
			end
			task.wait(0.1)
		end
	end
	touring[player] = nil
	R.Tour:FireClient(player, "end")
end

local function hook(player)
	if not allowed(player) then
		return
	end
	ChatCmd.hook(player, function(msg)
		local args = string.split(msg, " ")
		local cmd = string.lower(args[1] or "")
		if string.sub(cmd, 1, 1) ~= "/" then
			return
		end
		local p = Data.profiles[player]
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if cmd == "/cash" and p then
			State.addRupees(player, tonumber(args[2]) or 100000)
			say(player, "Cash added")
		elseif cmd == "/tier" and p then
			p.tier = math.max(1, math.floor(tonumber(args[2]) or p.tier))
			State.push(player)
			pcall(Plots.rebuild, player)
			say(player, "Tier " .. p.tier)
		elseif cmd == "/level" and p then
			p.level = math.max(1, math.floor(tonumber(args[2]) or p.level))
			State.push(player)
			say(player, "Level " .. p.level)
		elseif cmd == "/give" and p then
			local id = args[2]
			if id and Config.Items[id] then
				State.addItem(player, id, tonumber(args[3]) or 1)
				say(player, "Gave " .. id)
			else
				say(player, "Unknown item. Try /items")
			end
		elseif cmd == "/items" then
			local ids = {}
			for id in Config.Items do
				table.insert(ids, id)
			end
			table.sort(ids)
			print("[Showcase] items: " .. table.concat(ids, ", "))
			say(player, "Item ids printed in Output")
		elseif cmd == "/heal" and hum then
			hum.Health = hum.MaxHealth
		elseif cmd == "/god" and hum then
			hum.MaxHealth = 1e6
			hum.Health = 1e6
			say(player, "God on")
		elseif cmd == "/speed" and hum then
			hum.WalkSpeed = tonumber(args[2]) or 16
		elseif cmd == "/here" and root then
			local pos = root.Position
			print(string.format("[Showcase] pos %.0f %.0f %.0f", pos.X, pos.Y, pos.Z))
			say(player, string.format("%.0f %.0f %.0f", pos.X, pos.Y, pos.Z))
		elseif cmd == "/tp" and root then
			local x, y, z = tonumber(args[2]), tonumber(args[3]), tonumber(args[4])
			if x and y and z then
				root.CFrame = CFrame.new(x, y, z)
			elseif args[2] then
				local other = Players:FindFirstChild(args[2])
				local oroot = other and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
				if oroot then
					root.CFrame = oroot.CFrame * CFrame.new(0, 0, 4)
				end
			end
		elseif cmd == "/aura" and p then
			local t = math.clamp(math.floor(tonumber(args[2]) or 0), 0, 5)
			p.auraTier = t
			player:SetAttribute("AuraTier", t)
			State.push(player)
			say(player, "Aura tier " .. t)
		elseif cmd == "/tour" then
			if args[2] == "stop" then
				touring[player] = nil
			else
				task.spawn(runTour, player)
			end
		elseif cmd == "/demo" then
			-- /demo spin <1-5|common|uncommon|rare|epic|legendary> [guru|arms|weapons|fashion|ability]
			-- /demo dialogue
			local what = string.lower(args[2] or "")
			if what == "spin" then
				local names = { common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5 }
				local want = names[string.lower(args[3] or "")] or tonumber(args[3]) or 5
				task.spawn(Spinners.demo, player, args[4] or "guru", math.clamp(math.floor(want), 1, 5))
			elseif what == "dialogue" then
				task.spawn(Spinners.demoDialogue, player)
			elseif what == "intro" then
				-- /demo intro: the first-meeting welcome and sky tour, without touching story progress
				Story.intro(player, true)
			elseif what == "fight" then
				-- /demo fight [style]: a six-hit combo with a side camera
				R.Demo:FireClient(player, "fight", string.lower(args[3] or "kalari"))
			elseif what == "pose" or what == "aura" or what == "window" then
				-- /demo pose <clip> [dealer]   /demo aura <1-5>   /demo window [dealer]
				task.spawn(function()
					if what == "aura" then
						R.Demo:FireClient(player, "aura", tonumber(args[3]) or 5)
						return
					end
					local kind = what == "pose" and args[4] or args[3]
					local model, id = Spinners.demoVisit(player, kind or "guru", what == "pose" and 11 or 12)
					if not model then
						say(player, "No such dealer")
						return
					end
					task.wait(1)
					if what == "pose" then
						R.Demo:FireClient(player, "pose", model, args[3] or "guru_lotus")
					else
						R.OpenPanel:FireClient(player, "spin", Spinners.panel(id, player))
					end
				end)
			elseif what == "parkour" or what == "cloud" then
				-- /demo parkour: cinematic hop up the course checkpoints. /demo cloud: tour of the Cloud Island
				task.spawn(function()
					local ok, err = pcall(function()
						require(script.Parent.Sky).demo(player, what)
					end)
					if not ok then
						say(player, "Sky demo failed, see Output")
						warn("[Showcase] " .. tostring(err))
					end
				end)
			elseif what == "air" then
				-- /demo air [auraTier 0-5]: sets your aura and drops you at the edge of Call Center Row (hazardous air)
				local t = math.clamp(math.floor(tonumber(args[3]) or 0), 0, 5)
				if p then
					p.auraTier = t
					player:SetAttribute("AuraTier", t)
					player:SetAttribute("AuraOn", t > 0)
					State.push(player)
				end
				local cc = Districts.callCenter
				if root then
					root.CFrame = CFrame.new(cc.x1 + 12, 5, (cc.z1 + cc.z2) / 2)
				end
				say(player, "Aura tier " .. t .. " in hazardous air")
			elseif what == "cow" then
				-- stands you in front of the nearest cow (add "gold" for the golden one)
				local best, bd = nil, math.huge
				for _, m in workspace:GetDescendants() do
					if m:IsA("Model") and (m.Name == (args[3] == "gold" and "GoldenCow" or "Cow")) and root then
						local d = (m:GetPivot().Position - root.Position).Magnitude
						if d < bd then
							best, bd = m, d
						end
					end
				end
				if best and root then
					local cf = best:GetPivot()
					root.CFrame = CFrame.lookAt(cf.Position + cf.LookVector * 11 + Vector3.new(0, 3, 0), cf.Position + Vector3.new(0, 3, 0))
				else
					say(player, "No cow found")
				end
			elseif what == "bazaar" then
				-- the front of Bazaar Lane, looking down the road
				if root then
					root.CFrame = CFrame.lookAt(Vector3.new(0, 4, -40), Vector3.new(0, 2, -120))
				end
			elseif what == "parkour" or what == "cloud" then
				-- /demo parkour: cinematic hop up the course checkpoints. /demo cloud: tour of the Cloud Island
				task.spawn(function()
					local ok, err = pcall(function()
						require(script.Parent.Sky).demo(player, what)
					end)
					if not ok then
						say(player, "Sky demo failed, see Output")
						warn("[Showcase] " .. tostring(err))
					end
				end)
			elseif what == "menu" or what == "collection" or what == "guide" or what == "auraup" then
				-- /demo menu | collection | guide | auraup [tier 1-5]
				R.Demo:FireClient(player, what, tonumber(args[3]) or 3)
			elseif what == "rain" then
				-- /demo rain [seconds]: 0..1 downpour for a while
				workspace:SetAttribute("Rain", 1)
				task.delay(tonumber(args[3]) or 25, function()
					workspace:SetAttribute("Rain", 0)
				end)
			elseif what == "pets" or what == "petspin" or what == "season" or what == "shop" or what == "daily" or what == "trade" or what == "gang" or what == "phone" or what == "offline" or what == "throw" or what == "starter" or what == "inbox" then
				-- handled by Live.luau (pets, shop, season, social demos)
			elseif what == "loading" then
				R.Demo:FireClient(player, "loading", tonumber(args[3]) or 8)
			elseif what == "map" then
				R.Demo:FireClient(player, "map", tonumber(args[3]) or 8)
			elseif what == "ride" then
				-- /demo ride [place words], free ride; default Call Center Row
				local want = string.lower(table.concat(args, " ", 3))
				local pick
				for _, d in Delivery.rideList(player) do
					if want == "" and d.name == "Call Center Row" or want ~= "" and string.find(string.lower(d.name), want, 1, true) then
						pick = d
						break
					end
				end
				pick = pick or Delivery.rideList(player)[1]
				if pick then
					Delivery.ride(player, pick.id, true)
				end
			elseif what == "pickup" then
				-- stands you beside the first garbage bag, then prints the wall-sweep stats
				local bag = workspace:FindFirstChild("GarbageBags", true)
				local first = bag and bag:GetChildren()[1]
				if first and root then
					root.CFrame = CFrame.new(first:GetPivot().Position + Vector3.new(0, 4, 6))
				end
				Pickups.sweep()
				say(player, string.format("Pickups: checked %d, moved %d, removed %d", Pickups.stats.checked, Pickups.stats.moved, Pickups.stats.removed))
			elseif require(script.Parent.UxDemo).run(player, what, args) then
				-- handled by UxDemo (auratoggle, missiondismiss, toast, chappal)
				task.defer(function() end)
			elseif require(script.Parent.WorldDemo).run(player, what, args) then
				-- handled by WorldDemo (train, monsoon, scooter, gala, ...)
				task.defer(function() end)
			else
				say(player, "/demo ... | world: " .. require(script.Parent.WorldDemo).list)
				say(player, "/demo spin <1-5> [dealer] | dialogue | pose <clip> [dealer] | aura <1-5> | window [dealer] | fight [style] | intro | parkour | cloud | air [aura 0-5] | cow [gold] | bazaar | loading | map | ride | pickup")
			end
		elseif cmd == "/help" then
			say(player, "/cash /tier /level /give /items /heal /god /speed /tp /here /tour /demo")
		end
	end)
end

Players.PlayerAdded:Connect(hook)
for _, pl in Players:GetPlayers() do
	hook(pl)
end
