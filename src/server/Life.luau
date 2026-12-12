-- Living-world touches: a drifting AQI (smog) reading, residents who live inside the enterable homes
-- (and are not thrilled when you walk in), and NPCs who toss litter into the Goods River.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local R = require(ReplicatedStorage.Shared.Remotes)
local Util = require(script.Parent.Util)
local Neighborhood = require(script.Parent.Neighborhood)
local Extras = require(script.Parent.Extras)

local Life = {}
local C = Color3.fromRGB

local CHORES = { "Cooking dal...", "Counting the day's coins.", "Mending a shirt.", "Is the chai ready yet?", "Quiet, the cricket match is on!", "Where did I put my glasses?", "These walls are so thin.", "Our place is not looking so good..." }
local ANGRY = { "What are you doing in my home?!", "Excuse me?! This is a HOME, not a bazaar!", "Out, out! Use the door like a normal person!", "Did anyone invite you in?!" }
local COMPLAINTS = { "Our place is not looking so good...", "The river is not looking so good...", "Someone should clean this up... not me though.", "One more bag won't matter, right?" }

-- ===== AQI =====
local function aqiLabel(v)
	return v < 150 and "Unhealthy for some" or v < 250 and "Unhealthy" or v < 350 and "Very Unhealthy" or "Hazardous"
end

local function startAqi()
	task.spawn(function()
		local t = 0
		while true do
			task.wait(6)
			t += 6
			local v = math.floor(math.clamp(250 + 140 * math.sin(t / 150) + 50 * math.sin(t / 37) + math.random(-12, 12), 90, 480))
			local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
			if atmo then
				TweenService:Create(atmo, TweenInfo.new(5), { Density = 0.22 + v / 1000 * 0.5 }):Play()
			end
			R.AQI:FireAllClients(v, aqiLabel(v))
		end
	end)
end

-- ===== residents =====
local function startResidents()
	local homes = Neighborhood.homes
	local residents = {}
	local rng = Random.new(91)
	local picks = math.min(90, #homes)
	for _ = 1, picks do
		local h = homes[rng:NextInteger(1, #homes)]
		local pos = h.pos + Vector3.new(rng:NextNumber(-h.w / 4, h.w / 4), 0.6, rng:NextNumber(0, h.d / 4))
		local role = rng:NextNumber() < 0.15 and "kid" or "citizen"
		local npc = Util.person(CFrame.lookAt(pos, pos + Vector3.new(0, 0, -1)), { name = "Resident", role = role })
		table.insert(residents, { npc = npc, home = h, seen = {} })
		task.wait(0.03)
	end
	task.spawn(function()
		while true do
			task.wait(1)
			for _, pl in Players:GetPlayers() do
				local hrp = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
				if hrp then
					for _, r in residents do
						local dx, dz = hrp.Position.X - r.home.pos.X, hrp.Position.Z - r.home.pos.Z
						if r.npc.Parent and math.abs(dx) < r.home.w / 2 - 0.5 and math.abs(dz) < r.home.d / 2 - 0.5 and hrp.Position.Y < 12 then
							if os.clock() - (r.seen[pl] or 0) > 25 then
								r.seen[pl] = os.clock()
								Util.say(r.npc, ANGRY[math.random(#ANGRY)], 3.5, true)
							end
						elseif r.npc.Parent and math.abs(dx) < 40 and math.abs(dz) < 40 and math.random() < 0.01 then
							Util.say(r.npc, CHORES[math.random(#CHORES)], 3)
						end
					end
				end
			end
		end
	end)
end

-- ===== NPCs toss litter into the river =====
local function trashPiece(from, to)
	local colors = { C(30, 30, 32), C(110, 80, 50), C(70, 90, 70), C(150, 150, 150) }
	local p = Util.part({ Name = "TossedTrash", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.2, 1.4), Color = colors[math.random(#colors)], Material = Enum.Material.SmoothPlastic, CanCollide = false, CFrame = CFrame.new(from + Vector3.new(0, 4, 0)) }, workspace)
	local cv = Instance.new("CFrameValue")
	cv.Value = p.CFrame
	cv.Changed:Connect(function(v)
		p.CFrame = v
	end)
	local mid = from:Lerp(to, 0.5) + Vector3.new(0, 11, 0)
	local t1 = TweenService:Create(cv, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Value = CFrame.new(mid) })
	local t2 = TweenService:Create(cv, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Value = CFrame.new(to + Vector3.new(0, 0.5, 0)) })
	t1:Play()
	t1.Completed:Wait()
	t2:Play()
	t2.Completed:Wait()
	cv:Destroy()
	Debris:AddItem(p, 150)
end

local function startRiverLitter()
	task.spawn(function()
		local path = Extras.riverPath()
		while true do
			task.wait(math.random(12, 22))
			local list = Players:GetPlayers()
			if #list > 0 and #path > 0 then
				local target = list[math.random(#list)]
				local hrp = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
				if hrp then
					-- the river point closest to this player
					local best, bd = nil, 140
					for i = 1, #path, 3 do
						local d = (path[i] - hrp.Position).Magnitude
						if d < bd then
							best, bd = path[i], d
						end
					end
					if best then
						-- a nearby citizen heads to the bank and tosses something in
						local npcModel
						for m in Util.npcs do
							if m.Parent and m.Name == "Walker" and (m:GetPivot().Position - best).Magnitude < 70 then
								npcModel = m
								break
							end
						end
						if npcModel then
							local from = npcModel:GetPivot().Position
							Util.say(npcModel, COMPLAINTS[math.random(#COMPLAINTS)], 3, true)
							task.wait(1)
							if npcModel.Parent then
								trashPiece(from, best + Vector3.new(math.random(-3, 3), 0, math.random(-3, 3)))
							end
						end
					end
				end
			end
		end
	end)
end

-- the foaming current shoves players back out of the river (wide, deep, no swimming)
local function startRiverPush()
	local lastMsg = {}
	task.spawn(function()
		while true do
			task.wait(0.25)
			local path = Extras.riverPath()
			for _, pl in Players:GetPlayers() do
				local hrp = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
				if hrp then
					local pos = hrp.Position
					local best, bp = math.huge, nil
					for _, q in path do
						local d = (q.X - pos.X) ^ 2 + (q.Z - pos.Z) ^ 2
						if d < best then
							best, bp = d, q
						end
					end
					if bp and math.sqrt(best) < (Extras.RIVER_HALF or 11) then
						local away = Vector3.new(pos.X - bp.X, 0, pos.Z - bp.Z)
						away = away.Magnitude > 0.1 and away.Unit or Vector3.new(1, 0, 0)
						hrp.AssemblyLinearVelocity = away * 60 + Vector3.new(0, 35, 0)
						if os.clock() - (lastMsg[pl] or 0) > 6 then
							lastMsg[pl] = os.clock()
							R.Announce:FireClient(pl, "🌊 The foaming Goods River shoves you back!", "funny")
						end
					end
				end
			end
		end
	end)
end

function Life.init(Combat)
	-- (river current lives in RiverLife + client River.luau)
	startAqi()
	task.spawn(startResidents)
	startRiverLitter()
end

return Life
