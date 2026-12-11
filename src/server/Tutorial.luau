-- The guided first 60 seconds: serve -> garbage bag -> sell -> snatcher -> guard.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)

local Tutorial = {}
Tutorial.plots = nil -- set by Main

local TEXT = {
	[1] = "👆 Serve your first customer! Click the glowing prompt on them.",
	[2] = "📣 \"Bhaiya, scrap pile!\" Run north through the rickshaw gate to the GARBAGE BAGS and open one.",
	[3] = "💰 Sell it to Pappu the Trader at the end of Bazaar Lane. Haggle for a big payout!",
	[4] = "🎒 Open another garbage bag. Watch your pockets...",
	[5] = "🐄 A cricket-ball kid snatched your stuff! Go home and hire the Guard Cow (or buy a padlock).",
	[6] = "🏆 You're a hustler now! Reach Market Mogul. Beware of thieves, and fling a chappal with F!",
}

local function setStep(player, n)
	local p = State.get(player)
	if not p then
		return
	end
	p.tutorial = n
	R.Objective:FireClient(player, TEXT[n] or TEXT[6])
end

function Tutorial.resume(player)
	if Tutorial.disabled then
		return
	end
	local p = State.get(player)
	if p then
		if p.tutorial == 4.5 then
			p.tutorial = 4
		end
		R.Objective:FireClient(player, TEXT[math.min(p.tutorial, 6)])
	end
end

-- The cheeky snatcher steals the cheapest thing you own.
local function snatcherEvent(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local cheapest, cheapestVal
	local p = State.get(player)
	for id in p.items do
		local def = Config.Items[id]
		if def.rarity == "Common" or def.rarity == "Uncommon" then
			if not cheapestVal or def.value < cheapestVal then
				cheapest, cheapestVal = id, def.value
			end
		end
	end
	local startPos = hrp.Position + Vector3.new(30, 0, 12)
	local kid = Util.person(CFrame.new(startPos.X, 0, startPos.Z), { name = "Snatcher", shirt = Color3.fromRGB(255, 220, 60), hat = Color3.fromRGB(30, 80, 200) })
	Util.billboard(kid.Head, "CRICKET BALL KID", { y = 3.2, w = 220, h = 30, color = Color3.fromRGB(255, 230, 120) })
	Util.say(kid, Config.SnatcherLines[math.random(#Config.SnatcherLines)], 3)
	local target = hrp.Position - Vector3.new(0, hrp.Position.Y, 0) + Vector3.new(3, 0, 0)
	Util.tweenModel(kid, CFrame.lookAt(target, hrp.Position * Vector3.new(1, 0, 1)), 1.2).Completed:Wait()
	if cheapest and State.removeItem(player, cheapest, 1) then
		local def = Config.Items[cheapest]
		R.Alarm:FireClient(player, "STOP, CHOR! A kid snatched your " .. def.name .. "! " .. def.emoji)
	else
		R.Alarm:FireClient(player, "STOP, CHOR! The kid tried to snatch... nothing. Nice.")
	end
	Util.tweenModel(kid, CFrame.new(startPos.X + 40, 0, startPos.Z + 10), 1.5).Completed:Wait()
	kid:Destroy()
	setStep(player, 5)
end

function Tutorial.event(player, name)
	if Tutorial.disabled then
		return
	end
	local p = State.get(player)
	if not p or p.tutorial >= 6 then
		return
	end
	local s = p.tutorial
	if s == 1 and name == "served" then
		setStep(player, 2)
	elseif s == 2 and name == "bag" then
		setStep(player, 3)
	elseif s == 3 and name == "sold" then
		setStep(player, 4)
	elseif s == 4 and name == "bag" then
		p.tutorial = 4.5 -- lock while the snatcher runs
		task.delay(2.5, function()
			if player.Parent then
				snatcherEvent(player)
			end
		end)
	elseif (s == 5 or s == 4.5) and name == "guard" then
		setStep(player, 6)
	end
end

return Tutorial
