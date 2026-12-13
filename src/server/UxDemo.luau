-- /demo commands for the HUD upgrades: aura toggle, mission dismiss, event toasts, chappal throw.
--   /demo auratoggle | missiondismiss | toast | chappal
-- Returns true when it handled the command.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local R = require(ReplicatedStorage.Shared.Remotes)
local WR = require(ReplicatedStorage.Shared.WorldRemotes)
local Data = require(script.Parent.Data)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)

local UxDemo = {}
UxDemo.list = "auratoggle | missiondismiss | toast | chappal | riverspin [tier 1-5]"

local function root(player)
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end

function UxDemo.run(player, what, args)
	if what == "auratoggle" then
		local p = Data.profiles[player]
		if p then
			p.auraTier = math.max(p.auraTier or 0, tonumber(args[3]) or 4)
			player:SetAttribute("AuraTier", p.auraTier)
			State.push(player)
		end
		local sys = _G.AuraSys
		if not sys then
			State.notify(player, "AuraSys is not running", Color3.fromRGB(255, 120, 120))
			return true
		end
		R.Demo:FireClient(player, "uxorbit", 26)
		task.spawn(function()
			sys.set(player, false, true)
			sys.fill(player)
			task.wait(2.5)
			sys.set(player, true)
			task.wait(9) -- bar drains
			sys.set(player, false)
			task.wait(6) -- bar refills
			sys.set(player, true)
			task.wait(3)
			sys.set(player, false)
		end)
	elseif what == "missiondismiss" then
		task.spawn(function()
			R.Objective:FireClient(player, "Mission 3/16: Sell 3 items to Pappu (0/3)")
			task.wait(3)
			R.Demo:FireClient(player, "uxdismiss") -- the player taps X
			task.wait(3)
			R.Objective:FireClient(player, "Mission 3/16: Sell 3 items to Pappu (1/3)") -- progress: stays tucked away
			task.wait(3)
			R.Demo:FireClient(player, "uxreopen") -- tap the tab: banner comes back
			task.wait(2.5)
			R.Demo:FireClient(player, "uxdismiss")
			task.wait(2.5)
			R.Objective:FireClient(player, "Mission 4/16: Find a Rare item") -- a NEW mission: pops back up on its own
		end)
	elseif what == "riverspin" then
		require(script.Parent.RiverSpin).demo(player, args[3])
	elseif what == "toast" then
		task.spawn(function()
			WR.Toast:FireClient(player, "Dark clouds are gathering... MONSOON in 30 seconds!", "blue")
			task.wait(1.2)
			WR.Toast:FireClient(player, "Night falls. Lanterns light the streets and night vendors open.", "purple")
			task.wait(1.2)
			R.Alarm:FireClient(player, "PICKPOCKET! Someone lifted ₹50! Catch them with a chappal (F)!")
			task.wait(1.2)
			WR.Toast:FireClient(player, "RUSH HOUR at the chai stalls! Combo tips are doubled.", "orange")
			task.wait(1.2)
			WR.Toast:FireClient(player, "CLOSE CALL! Express missed you by a hair. +Rs 12", "orange")
			task.wait(1.2)
			WR.Toast:FireClient(player, "Sunrise over Mumbai. Night vendors have gone home.", "yellow")
		end)
	elseif what == "chappal" then
		local r = root(player)
		if not r then
			return true
		end
		local p = Data.profiles[player]
		local ahead = r.CFrame.LookVector
		local pos = r.Position + ahead * 26
		local npc = Util.person(CFrame.lookAt(pos, pos + ahead), { name = "Pickpocket", role = "pickpocket" })
		npc:SetAttribute("StolenFrom", player.UserId)
		npc:SetAttribute("Amount", 50)
		npc:SetAttribute("Hittable", true)
		if npc:FindFirstChild("Head") then
			Util.billboard(npc.Head, "THIEF! ₹50", { y = 2.6, w = 200, h = 30, color = Color3.fromRGB(255, 80, 80), onTop = true })
		end
		if p then
			State.addRupees(player, 0)
		end
		task.delay(0.5, function()
			R.Alarm:FireClient(player, "PICKPOCKET! Someone lifted ₹50! Catch them with a chappal (F)!")
		end)
		task.delay(3.5, function()
			R.Demo:FireClient(player, "uxchappal") -- the client presses the chappal button exactly like a player would
		end)
		task.delay(25, function()
			if npc.Parent then
				npc:Destroy()
			end
		end)
	else
		return false
	end
	return true
end

return UxDemo
