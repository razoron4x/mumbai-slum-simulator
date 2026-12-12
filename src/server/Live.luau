-- Entry point for pets / shop / season / social. Main.server calls Live.init() once and Live.onJoin(player) per player.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PetDefs = require(ReplicatedStorage.Shared.PetDefs)
local LC = require(ReplicatedStorage.Shared.LiveConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local ChatCmd = require(script.Parent.ChatCmd)
local State = require(script.Parent.State)
local LD = require(script.Parent.LiveData)
local Pets = require(script.Parent.Pets)
local Shop = require(script.Parent.Shop)
local Season = require(script.Parent.Season)
local Social = require(script.Parent.Social)
local Gangs = require(script.Parent.Gangs)
local Trading = require(script.Parent.Trading)

local Live = {}
Live.offline = Shop.offline

function Live.init()
	LD.init()
	Pets.init()
	Shop.init()
	Season.init()
	Social.init()
	Gangs.init()
	Trading.init()
	-- hide default overhead names: the client draws name + gang tag + title + bounty itself
	Players.PlayerAdded:Connect(function(pl)
		pl.CharacterAdded:Connect(function(char)
			local hum = char:WaitForChild("Humanoid", 10)
			if hum then
				hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			end
		end)
	end)
end

function Live.onJoin(player)
	Shop.onJoin(player)
	Season.onJoin(player)
	Social.onJoin(player)
	Gangs.onJoin(player)
	LD.recalc(player)
	LD.dirty(player)
	-- demo / admin chat commands
	ChatCmd.hook(player, function(msg)
		if not (RunService:IsStudio() or player.UserId == game.CreatorId) then
			return
		end
		local args = string.split(msg, " ")
		local cmd = string.lower(args[1] or "")
		local l = LD.get(player)
		if not l then
			return
		end
		if cmd == "/demo" then
			local what = string.lower(args[2] or "")
			if what == "pets" then
				-- gives one pet of every rarity, equips the best ones and opens the pet bag (or all of one rarity)
				local want = args[3] and string.lower(args[3])
				for _, d in PetDefs.List do
					if not want or string.lower(d.rarity) == want or string.lower(d.id) == want then
						LD.addPet(player, d.id, "demo")
					end
				end
				Net.push(player, "demo", { what = "pets", show = args[3] == "show" })
			elseif what == "petspin" then
				LD.addSpins(player, 30)
				Net.push(player, "demo", { what = "petspin" })
			elseif what == "inbox" then
				Net.push(player, "demo", { what = "inbox" })
			elseif what == "season" then
				LD.seasonXp(player, 1800)
				Net.push(player, "demo", { what = "season" })
			elseif what == "shop" then
				Net.push(player, "demo", { what = "shop" })
			elseif what == "daily" then
				l.wheel = { day = 0, streak = tonumber(args[3]) and (tonumber(args[3]) - 1) or 0 }
				LD.dirty(player)
				Net.push(player, "demo", { what = "daily" })
			elseif what == "trade" then
				Net.push(player, "demo", { what = "trade" })
			elseif what == "gang" then
				Net.push(player, "demo", { what = "gang" })
			elseif what == "phone" then
				Net.push(player, "demo", { what = "phone" })
			elseif what == "offline" then
				l.offline = 12000
				l.returnGift = true
				LD.dirty(player)
				Net.push(player, "demo", { what = "offline" })
			elseif what == "throw" then
				State.addRupees(player, 20000)
				Net.push(player, "demo", { what = "throw" })
			elseif what == "starter" then
				l.starter = 0
				Net.push(player, "demo", { what = "starter" })
			end
		elseif cmd == "/pet" then
			LD.addPet(player, args[2] or "stray_dog", "cmd")
		elseif cmd == "/spins" then
			LD.addSpins(player, tonumber(args[2]) or 10)
		elseif cmd == "/season" then
			LD.seasonXp(player, tonumber(args[2]) or 120)
		end
	end)
end

return Live
