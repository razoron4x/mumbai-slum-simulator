-- Cartoon slapstick: snatching, padlocks, Guard Cows, chappal throws, stuns, eating buffs.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Plots = require(script.Parent.Plots)

local Combat = {}
local fx = {} -- [Player] = { stunUntil, boostUntil, boostMult, lastSnatch, lastThrow, chorUntil, chorOwner, chorItem }

local function S(player)
	if not fx[player] then
		fx[player] = { stunUntil = 0, speedUntil = 0, speedMult = 1, jumpUntil = 0, jumpMult = 1, powerUntil = 0, powerMult = 1, lastSnatch = 0, lastThrow = 0 }
	end
	return fx[player]
end

function Combat.refreshSpeed(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local s = S(player)
	local now = os.clock()
	hum.UseJumpPower = true
	if s.stunUntil > now then
		hum.WalkSpeed = 0
		hum.JumpPower = 0
	else
		hum.WalkSpeed = 16 * (s.speedUntil > now and s.speedMult or 1)
		hum.JumpPower = 50 * (s.jumpUntil > now and s.jumpMult or 1)
	end
end

local function power(player)
	local s = S(player)
	return s.powerUntil > os.clock() and s.powerMult or 1
end

local function isStunned(player)
	return S(player).stunUntil > os.clock()
end

function Combat.stun(player, seconds)
	local s = S(player)
	s.stunUntil = os.clock() + seconds
	Combat.refreshSpeed(player)
	R.Stunned:FireClient(player, seconds)
	task.delay(seconds + 0.05, function()
		if player.Parent then
			Combat.refreshSpeed(player)
		end
	end)
end

local FOODS = { "samosa", "samosa", "vada_pav", "masala_soda", "butter_chicken" }

function Combat.applyBuff(player, buff)
	local s, now = S(player), os.clock()
	local parts = {}
	if buff.speed then
		s.speedMult, s.speedUntil = buff.speed, now + buff.secs
		table.insert(parts, ("Speed x%.1f"):format(buff.speed))
	end
	if buff.jump then
		s.jumpMult, s.jumpUntil = buff.jump, now + buff.secs
		table.insert(parts, ("Jump x%.1f"):format(buff.jump))
	end
	if buff.power then
		s.powerMult, s.powerUntil = buff.power, now + buff.secs
		table.insert(parts, ("Power x%.1f"):format(buff.power))
	end
	Combat.refreshSpeed(player)
	task.delay(buff.secs + 0.05, function()
		if player.Parent then
			Combat.refreshSpeed(player)
		end
	end)
	return table.concat(parts, ", ") .. " for " .. buff.secs .. "s"
end

-- Area blast (Masala Bomb / Dhol): harmless slapstick stun + fling around the user
function Combat.blast(player, id, def)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp or not State.removeItem(player, id, 1) then
		return
	end
	local pw = power(player)
	local hit = 0
	for _, other in Players:GetPlayers() do
		local ohrp = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if other ~= player and ohrp and (ohrp.Position - hrp.Position).Magnitude <= def.aoe.radius * math.min(pw, 1.5) then
			hit += 1
			Combat.stun(other, def.aoe.stun * pw)
			local away = (ohrp.Position - hrp.Position)
			away = away.Magnitude > 0.1 and away.Unit or Vector3.new(0, 0, 1)
			ohrp.AssemblyLinearVelocity = away * 45 * pw + Vector3.new(0, 55, 0)
			local head = other.Character:FindFirstChild("Head")
			if head then
				local bg = Util.billboard(head, id == "masala_bomb" and "ACHOO!! 🤧" or "BOOM!! 🥁", { y = 2.5, w = 200, h = 40, color = Color3.fromRGB(255, 150, 60), onTop = true })
				Debris:AddItem(bg, 3)
			end
		end
	end
	local ring = Util.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(4, 4, 4), Color = id == "masala_bomb" and Color3.fromRGB(230, 90, 30) or Color3.fromRGB(255, 205, 40), Material = Enum.Material.Neon, Transparency = 0.4, CanCollide = false, CFrame = hrp.CFrame }, workspace)
	game:GetService("TweenService"):Create(ring, TweenInfo.new(0.5), { Size = Vector3.new(def.aoe.radius * 2, def.aoe.radius * 2, def.aoe.radius * 2), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.6)
	R.Announce:FireAllClients((id == "masala_bomb" and "💥 " .. player.DisplayName .. " dropped a MASALA BOMB! " or "🥁 " .. player.DisplayName .. " unleashed a DHOL BLAST! ") .. (hit > 0 and hit .. " people flew!" or "Nobody was near. Awkward."), "funny")
end

function Combat.openTiffin(player, id)
	if not State.removeItem(player, id, 1) then
		return
	end
	local got = {}
	for _ = 1, 3 do
		local f = FOODS[math.random(#FOODS)]
		State.addItem(player, f, 1)
		table.insert(got, Config.Items[f].emoji)
	end
	State.notify(player, "🍱 Tiffin opened! Inside: " .. table.concat(got, " "), Color3.fromRGB(255, 220, 140))
end

function Combat.eat(player, id)
	local def = Config.Items[id]
	if type(id) ~= "string" or not def then
		return
	end
	if def.gag then
		return Combat.useGag(player, id)
	end
	if def.aoe then
		return Combat.blast(player, id, def)
	end
	if def.opens then
		return Combat.openTiffin(player, id)
	end
	if not def.buff or not State.removeItem(player, id, 1) then
		return
	end
	local text = Combat.applyBuff(player, def.buff)
	State.notify(player, def.emoji .. " " .. def.name .. "! " .. text, Color3.fromRGB(255, 220, 120))
	if def.buff.speed and def.buff.speed >= 3 then
		R.Announce:FireAllClients(player.DisplayName .. " ate BUTTER CHICKEN and is ZOOMING through traffic! 🍗💨", "funny")
	end
end

-- Whoopee cushion: plant it, someone sits on it, PFFFT.
function Combat.useGag(player, id)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp or not State.removeItem(player, id, 1) then
		return
	end
	local pad = Util.part({ Name = "WhoopeeCushion", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 3, 3), Color = Color3.fromRGB(255, 120, 190), CanCollide = false, CFrame = CFrame.new(hrp.Position - Vector3.new(0, 2.9, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, workspace)
	Debris:AddItem(pad, 120)
	State.notify(player, "💨 Whoopee cushion planted. Be patient...", Color3.fromRGB(255, 160, 210))
	local armed = os.clock() + 3
	pad.Touched:Connect(function(other)
		local model = other:FindFirstAncestorOfClass("Model")
		local victim = model and Players:GetPlayerFromCharacter(model)
		if not victim or (victim == player and os.clock() < armed) or os.clock() < armed - 2 then
			return
		end
		if not pad.Parent then
			return
		end
		pad:Destroy()
		local vhrp = model:FindFirstChild("HumanoidRootPart")
		if vhrp then
			vhrp.AssemblyLinearVelocity = Vector3.new(0, 75, 0)
			local head = model:FindFirstChild("Head")
			if head then
				local bg = Util.billboard(head, "PFFFFT 💨", { y = 2.5, w = 200, h = 50, color = Color3.fromRGB(255, 160, 210), onTop = true })
				Debris:AddItem(bg, 3)
				local snd = Instance.new("Sound")
				snd.SoundId = Config.Sounds.fart
				snd.PlaybackSpeed = 0.55
				snd.Volume = 1.5
				snd.Parent = head
				snd:Play()
				Debris:AddItem(snd, 3)
			end
		end
		Combat.stun(victim, 1.5)
		R.Announce:FireAllClients("💨 " .. victim.DisplayName .. " sat on " .. player.DisplayName .. "'s whoopee cushion! PFFFT!", "funny")
	end)
end

-- A dropped item anyone can grab for a short time
local function dropPickup(position, id)
	local def = Config.Items[id]
	local color = Config.Rarities[def.rarity].color
	local part = Util.part({ Name = "DroppedItem", Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Color = color, Material = Enum.Material.Neon, CanCollide = false, CFrame = CFrame.new(position + Vector3.new(0, 2, 0)) }, workspace)
	Util.billboard(part, def.emoji .. " " .. def.name, { y = 2, w = 220, h = 36, color = color })
	local pp = Util.prompt(part, "Grab!", def.name, { dist = 10 })
	pp.Triggered:Connect(function(player)
		if part.Parent then
			part:Destroy()
			State.addItem(player, id, 1)
			State.notify(player, "Grabbed the dropped " .. def.name .. "! " .. def.emoji, Color3.fromRGB(180, 255, 190))
		end
	end)
	Debris:AddItem(part, 25)
end

local function pickLoot(player)
	-- one stolen item, random
	return State.randomItem(player)
end

-- A thief tried to snatch from `slot`'s stash
function Combat.snatch(thief, slot)
	local owner = slot.owner
	if not owner or owner == thief or not owner.Parent then
		return
	end
	local ts, now = S(thief), os.clock()
	if isStunned(thief) then
		return
	end
	if now - ts.lastSnatch < Config.SNATCH_COOLDOWN then
		return
	end
	local hrp = thief.Character and thief.Character:FindFirstChild("HumanoidRootPart")
	if not hrp or not slot.model or (hrp.Position - slot.model:GetPivot().Position).Magnitude > 22 then
		return
	end
	ts.lastSnatch = now
	local op = State.get(owner)
	if not op then
		return
	end
	if State.totalItems(owner) == 0 then
		State.notify(thief, "Their stash is empty. Embarrassing for everyone.", Color3.fromRGB(255, 200, 120))
		return
	end

	-- Guard Cow
	if op.guard and math.random() < Config.GUARD_BLOCK_CHANCE then
		if slot.cow then
			Util.say(slot.cow, "MOOOOO!", 2.5)
		end
		Combat.stun(thief, Config.STUN_SECONDS)
		if hrp then
			hrp.AssemblyLinearVelocity = Vector3.new(0, 55, 0) + hrp.CFrame.LookVector * -35
		end
		R.Announce:FireAllClients("🐄 The Guard Cow blocked " .. thief.DisplayName .. " from " .. owner.DisplayName .. "'s stash!", "funny")
		State.notify(owner, "🐄 Your Guard Cow blocked " .. thief.DisplayName .. "!", Color3.fromRGB(180, 255, 190))
		return
	end

	-- Padlock
	if op.lock then
		if slot.lastPick and now - slot.lastPick > Config.LOCK_PICK_RESET then
			slot.picks = 0
		end
		slot.lastPick = now
		slot.picks = (slot.picks or 0) + 1
		if slot.picks < Config.LOCK_PICKS then
			State.notify(thief, ("🔒 Picking the padlock... %d/%d"):format(slot.picks, Config.LOCK_PICKS), Color3.fromRGB(255, 230, 120))
			State.notify(owner, "🔒 Someone is picking your padlock! (" .. thief.DisplayName .. ")", Color3.fromRGB(255, 150, 120))
			return
		end
		slot.picks = 0
	end

	-- Success!
	local id = pickLoot(owner)
	if not id or not State.removeItem(owner, id, 1) then
		return
	end
	State.addItem(thief, id, 1)
	local def = Config.Items[id]
	ts.chorUntil = now + Config.CHOR_MARK_SECONDS
	ts.chorOwner = owner
	ts.chorItem = id
	R.Alarm:FireClient(owner, "STOP, CHOR! " .. thief.DisplayName .. " snatched your " .. def.name .. "! " .. def.emoji .. " Chase them! (F = chappal)")
	State.notify(thief, "You snatched a " .. def.name .. "! RUN! 🏃", Color3.fromRGB(255, 120, 120))
	-- mark the thief so everyone can see them
	local char = thief.Character
	if char then
		local hl = Instance.new("Highlight")
		hl.FillColor = Color3.fromRGB(255, 40, 40)
		hl.OutlineColor = Color3.new(1, 1, 1)
		hl.Parent = char
		Debris:AddItem(hl, Config.CHOR_MARK_SECONDS)
		local head = char:FindFirstChild("Head")
		if head then
			local bg = Util.billboard(head, "CHOR! 🏃", { y = 2.5, w = 160, h = 40, color = Color3.fromRGB(255, 70, 70), onTop = true })
			Debris:AddItem(bg, Config.CHOR_MARK_SECONDS)
		end
	end
end

-- Chappal throw: spawns a slipper that flies where the player aimed
function Combat.throwChappal(player, target, kind)
	if typeof(target) ~= "Vector3" or target.X ~= target.X then
		return
	end
	kind = kind == "puri" and "puri" or "chappal"
	local s, now = S(player), os.clock()
	local cooldown = kind == "puri" and 1.5 or Config.CHAPPAL_COOLDOWN
	if now - s.lastThrow < cooldown or isStunned(player) then
		return
	end
	if kind == "puri" and State.count(player, "pani_puri_blaster") < 1 then
		State.notify(player, "You need a Spicy Pani Puri Blaster! (Epic loot)", Color3.fromRGB(255, 200, 120))
		return
	end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	s.lastThrow = now
	local origin = hrp.Position + Vector3.new(0, 1.5, 0)
	local dir = target - origin
	if dir.Magnitude < 1 then
		dir = hrp.CFrame.LookVector
	end
	dir = dir.Unit
	local origin2 = origin + dir * 3

	local chappal = Instance.new("Part")
	chappal.Name = "Chappal"
	if kind == "puri" then
		chappal.Shape = Enum.PartType.Ball
		chappal.Size = Vector3.new(1.6, 1.6, 1.6)
		chappal.Color = Color3.fromRGB(120, 200, 60)
		chappal.Material = Enum.Material.Neon
	else
		chappal.Size = Vector3.new(1, 0.3, 2.4)
		chappal.Color = Color3.fromRGB(70, 130, 220)
	end
	chappal.CanCollide = false
	chappal.CFrame = CFrame.lookAt(origin2, origin2 + dir)
	chappal.Parent = workspace
	local att = Instance.new("Attachment")
	att.Parent = chappal
	local vf = Instance.new("VectorForce")
	vf.Attachment0 = att
	vf.RelativeTo = Enum.ActuatorRelativeTo.World
	vf.Force = Vector3.new(0, chappal.AssemblyMass * workspace.Gravity, 0) -- float flat
	vf.Parent = chappal
	chappal.AssemblyLinearVelocity = dir * Config.CHAPPAL_SPEED
	chappal.AssemblyAngularVelocity = Vector3.new(0, 25, 0)
	chappal:SetNetworkOwner(nil)
	Debris:AddItem(chappal, 1.6)

	local hit = false
	chappal.Touched:Connect(function(other)
		if hit then
			return
		end
		local model = other:FindFirstAncestorOfClass("Model")
		if model and model.Name == "RiverRaja" then
			hit = true
			chappal:Destroy()
			if Combat.onBossHit then
				Combat.onBossHit(player, kind)
			end
			return
		end
		if model and model:GetAttribute("Hittable") then
			hit = true
			chappal:Destroy()
			if Combat.onNpcHit then
				Combat.onNpcHit(player, model, kind)
			end
			return
		end
		local victim = model and Players:GetPlayerFromCharacter(model)
		if not victim or victim == player then
			return
		end
		hit = true
		chappal:Destroy()
		local vhrp = model:FindFirstChild("HumanoidRootPart")
		if kind == "puri" then
			Combat.spice(player, victim, model)
			return
		end
		local pw = power(player)
		Combat.stun(victim, Config.STUN_SECONDS * pw)
		if vhrp then
			vhrp.AssemblyLinearVelocity = dir * 55 * pw + Vector3.new(0, 50, 0)
		end
		-- drop one item unless the victim is hanging out at home
		local slot = Plots.byPlayer[victim]
		local home = slot and vhrp and (vhrp.Position - slot.cf.Position).Magnitude < Config.HOME_SAFE_RADIUS
		local vs = S(victim)
		if vs.chorUntil and vs.chorUntil > os.clock() and vs.chorOwner == player then
			-- revenge: the thief gets chappal'd and the owner takes the item back
			local id = vs.chorItem
			if id and State.removeItem(victim, id, 1) then
				State.addItem(player, id, 1)
				vs.chorUntil = 0
				R.Announce:FireAllClients("🩴 PERFECT CHAPPAL! " .. player.DisplayName .. " sent " .. victim.DisplayName .. " FLYING and got their " .. Config.Items[id].name .. " back!", "funny")
				return
			end
		end
		R.Announce:FireAllClients("🩴 " .. player.DisplayName .. " chappal'd " .. victim.DisplayName .. "!", "funny")
		if not home and vhrp then
			local id = State.randomItem(victim)
			if id and State.removeItem(victim, id, 1) then
				dropPickup(vhrp.Position, id)
				State.notify(victim, "You dropped your " .. Config.Items[id].name .. "! " .. Config.Items[id].emoji, Color3.fromRGB(255, 120, 120))
			end
		end
	end)
end

-- Spicy pani puri: funny burn. Never kills (health stays above 20).
function Combat.spice(shooter, victim, model)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local head = model:FindFirstChild("Head")
	local pw = power(shooter)
	Combat.stun(victim, 1.5 * pw)
	R.Announce:FireAllClients("🌶️ " .. shooter.DisplayName .. " blasted " .. victim.DisplayName .. " with SPICY PANI PURI! Mouth on fire!", "funny")
	if head then
		local bg = Util.billboard(head, "🔥 SPICYYY!! 🌶️", { y = 2.5, w = 240, h = 50, color = Color3.fromRGB(255, 120, 40), onTop = true })
		Debris:AddItem(bg, 4)
	end
	local hl = Instance.new("Highlight")
	hl.FillColor = Color3.fromRGB(255, 110, 0)
	hl.Parent = model
	Debris:AddItem(hl, 4)
	task.spawn(function()
		for _ = 1, 5 do
			task.wait(0.8)
			if hum and hum.Parent and hum.Health > 25 then
				hum:TakeDamage(4 * pw)
			end
		end
	end)
end

function Combat.onCharacter(player, char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then
		return
	end
	Combat.refreshSpeed(player)
	hum.Died:Connect(function()
		task.wait(Players.RespawnTime)
		if player.Parent then
			player:LoadCharacter()
		end
	end)
end

function Combat.init()
	R.ThrowChappal.OnServerEvent:Connect(Combat.throwChappal)
	R.Eat.OnServerEvent:Connect(Combat.eat)
	Players.PlayerRemoving:Connect(function(p)
		fx[p] = nil
	end)
end

return Combat
