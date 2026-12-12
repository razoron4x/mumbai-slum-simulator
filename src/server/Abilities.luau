-- Special abilities won from the Swami's spin. Max one equipped; use with key 1 / the ⚡ button.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)

local Abilities = {}
local Combat, Styles
local cooldowns = {} -- [Player] = os.clock() ready time
local C = Color3.fromRGB

local function say(part, text, color)
	Debris:AddItem(Util.billboard(part, text, { y = 2.5, w = 240, h = 46, color = color or C(255, 230, 120), onTop = true }), 1.3)
end

local function fartBomb(player, hrp)
	local pos = hrp.Position
	local cloud = Util.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(4, 4, 4), Color = C(170, 210, 70), Material = Enum.Material.Neon, Transparency = 0.3, CanCollide = false, CFrame = CFrame.new(pos) }, workspace)
	TweenService:Create(cloud, TweenInfo.new(0.7), { Size = Vector3.new(26, 26, 26), Transparency = 0.85 }):Play()
	Debris:AddItem(cloud, 2.5)
	say(cloud, "💨 FART BOMB!", C(190, 230, 90))
	Combat.strike(player, pos, 13, 22, { stun = 2.5, fling = 30, dir = hrp.CFrame.LookVector, text = "💨", noKnife = true })
	for _, other in Players:GetPlayers() do
		local oh = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if other ~= player and oh and not require(script.Parent.Safe).blocked(player, other) and (oh.Position - pos).Magnitude < 13 then
			Combat.tummyTrouble(other)
		end
	end
end

local function tiger(player, hrp)
	local look = hrp.CFrame.LookVector
	local t = Util.part({ Name = "VFXTiger", Size = Vector3.new(4, 3, 7), Color = C(255, 150, 30), Material = Enum.Material.Neon, Transparency = 0.25, CanCollide = false, CFrame = CFrame.lookAt(hrp.Position + look * 4, hrp.Position + look * 8) }, workspace)
	Debris:AddItem(t, 4)
	say(t, "🐯 ROAAAR!", C(255, 190, 80))
	task.spawn(function()
		for i = 1, 12 do
			if not t.Parent then
				return
			end
			t.CFrame = t.CFrame + look * 5
			Combat.strike(player, t.Position, 9, 30, { stun = 1.5, fling = 45, dir = look, text = "🐯", noKnife = true })
			task.wait(0.1)
		end
		t:Destroy()
	end)
end

local USE = {
	fart_bomb = fartBomb,
	tiger = tiger,
	fireball = function(player, hrp)
		Styles.cast(player, Config.Styles.vfx_editor, hrp.CFrame.LookVector, Combat.nearestTarget(player, 60))
	end,
	zoom_dash = function(player, hrp)
		say(hrp, "⚡ ZOOM!", C(120, 220, 255))
		Combat.applyBuff(player, { speed = 2.4, secs = 6 })
		Combat.strike(player, hrp.Position + hrp.CFrame.LookVector * 5, 8, 12, { stun = 1, fling = 25, dir = hrp.CFrame.LookVector, text = "⚡", noKnife = true })
	end,
	street_chef = function(player, hrp)
		say(hrp, "🍳 Chef time!", C(255, 200, 120))
		for _, id in { "samosa", "vada_pav", "samosa" } do
			State.addItem(player, id, 1)
		end
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.Health = h.MaxHealth
		end
	end,
	lucky_chai = function(player, hrp)
		local p = State.get(player)
		if p then
			p.luckUntil = math.max(p.luckUntil or 0, os.time()) + 60
			State.push(player)
		end
		say(hrp, "🍵 Lucky!", C(255, 230, 120))
	end,
}

local function use(player)
	local p = State.get(player)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not p or not hrp or Combat.isMeditating(player) or (p.ability or "") == "" then
		return
	end
	local id, def = p.ability, Config.Abilities[p.ability]
	if not def or not (p.abilities or {})[id] or not USE[id] then
		return
	end
	local now = os.clock()
	if (cooldowns[player] or 0) > now then
		State.notify(player, def.emoji .. " cooling down: " .. math.ceil(cooldowns[player] - now) .. "s", C(255, 200, 120))
		return
	end
	cooldowns[player] = now + def.cooldown * math.max(0.4, 1 - 0.03 * ((p.stats and p.stats.ability) or 0))
	USE[id](player, hrp)
end

function Abilities.init(combat, styles)
	Combat, Styles = combat, styles
	R.UseAbility.OnServerEvent:Connect(use)
	R.EquipAbility.OnServerEvent:Connect(function(player, id)
		local p = State.get(player)
		if p and type(id) == "string" and (p.abilities or {})[id] and Config.Abilities[id] then
			p.ability = id
			State.push(player)
			State.notify(player, Config.Abilities[id].emoji .. " Equipped " .. Config.Abilities[id].name, C(150, 255, 160))
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		cooldowns[p] = nil
	end)
end

return Abilities
