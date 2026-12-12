-- Cartoon slapstick: snatching, padlocks, Guard Cows, chappal throws, stuns, eating buffs.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local State = require(script.Parent.State)
local Util = require(script.Parent.Util)
local Plots = require(script.Parent.Plots)
local Safe = require(script.Parent.Safe)

local Combat = {}
local fx = {} -- [Player] = { stunUntil, boostUntil, boostMult, lastSnatch, lastThrow, chorUntil, chorOwner, chorItem }

local function S(player)
	if not fx[player] then
		fx[player] = { stunUntil = 0, speedUntil = 0, speedMult = 1, jumpUntil = 0, jumpMult = 1, powerUntil = 0, powerMult = 1, lastSnatch = 0, lastThrow = 0 }
	end
	return fx[player]
end

function Combat.setSprint(player, on)
	S(player).sprint = on or nil
	Combat.refreshSpeed(player)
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
	if s.stunUntil > now or s.meditating then
		hum.WalkSpeed = 0
		hum.JumpPower = 0
	else
		hum.WalkSpeed = 16 * (player:GetAttribute("PetSpeed") or 1) * (s.sprint and 1.6 or 1) * (s.speedUntil > now and s.speedMult or 1) * ((s.tummyUntil or 0) > now and s.tummySlow or 1)
		hum.JumpPower = 50 * (s.jumpUntil > now and s.jumpMult or 1)
	end
end

local function power(player)
	local s = S(player)
	local p = State.get(player)
	local statBonus = 1 + 0.04 * ((p and p.stats and p.stats.str) or 0)
	return (s.powerUntil > os.clock() and s.powerMult or 1) * statBonus * (player:GetAttribute("PetPower") or 1) * (1 + 0.04 * (player:GetAttribute("Audience") or 0))
end

local function isBlocking(player)
	local s = S(player)
	return s.blocking == true and (s.blockUntil or 0) > os.clock() and s.stunUntil <= os.clock()
end

function Combat.setBlock(player, on)
	local s = S(player)
	local char = player.Character
	if not char then
		return
	end
	if on then
		if s.blocking or os.clock() < (s.blockReady or 0) or s.stunUntil > os.clock() or s.meditating then
			return
		end
		s.blocking = true
		s.blockUntil = os.clock() + Config.BLOCK_MAX
		char:SetAttribute("Blocking", true)
		local mark = s.blockUntil
		task.delay(Config.BLOCK_MAX, function()
			if s.blocking and s.blockUntil == mark then
				Combat.setBlock(player, false)
			end
		end)
	elseif s.blocking then
		local held = os.clock() - (s.blockUntil - Config.BLOCK_MAX)
		s.blocking = false
		s.blockReady = os.clock() + (held >= Config.BLOCK_MAX - 0.1 and 2 or 0.4)
		char:SetAttribute("Blocking", nil)
	end
end

local function fxHit(player, pos, dir, power, victim, stop)
	R.CombatFx:FireAllClients("hit", pos, dir, power, victim, player.Character, stop or 0.05)
end

local function isStunned(player)
	local s = S(player)
	return s.stunUntil > os.clock() or s.meditating == true
end

function Combat.setMeditating(player, on)
	S(player).meditating = on or nil
	Combat.refreshSpeed(player)
end
function Combat.isMeditating(player)
	return S(player).meditating == true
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
		if other ~= player and ohrp and not Safe.blocked(player, other) and (ohrp.Position - hrp.Position).Magnitude <= def.aoe.radius * math.min(pw, 1.5) then
			hit += 1
			Combat.stun(other, def.aoe.stun * pw)
			local away = (ohrp.Position - hrp.Position)
			away = away.Magnitude > 0.1 and away.Unit or Vector3.new(0, 0, 1)
			ohrp.AssemblyLinearVelocity = away * 45 * pw + Vector3.new(0, 55, 0)
			local head = other.Character:FindFirstChild("Head")
			if head then
				local bg = Util.billboard(head, id == "masala_bomb" and "ACHOO! 🤧" or "BOOM! 🥁", { y = 2.5, w = 200, h = 40, color = Color3.fromRGB(255, 150, 60), onTop = true })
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
	if def.ticket or def.scrap or not (def.buff or def.pouch or def.mystery) then
		return
	end
	if not State.removeItem(player, id, 1) then
		return
	end
	local col = Color3.fromRGB(255, 220, 120)
	if def.pouch then
		local amt = math.random(def.pouch[1], def.pouch[2])
		State.pay(player, amt, def.name)
		return
	end
	local buff = def.buff
	if def.mystery then
		local r = math.random()
		if r < 0.4 then
			buff = { speed = 3, jump = 3, power = 3, secs = 25 }
			R.Announce:FireAllClients("❓ " .. player.DisplayName .. " ate a MYSTERY CURRY and got SUPER POWERS! 🦸", "funny")
		elseif r < 0.7 then
			buff = { speed = 1.6, jump = 1.6, power = 1.6, secs = 15 }
		else
			State.notify(player, "❓ Mystery Curry... uh oh.", Color3.fromRGB(255, 160, 120))
			return Combat.tummyTrouble(player)
		end
	end
	if buff.luck then
		local Loot = require(script.Parent.Loot)
		Loot.lucky[player] = os.clock() + buff.secs
		State.notify(player, def.emoji .. " " .. def.name .. "! Better loot for " .. buff.secs .. "s", col)
		return
	end
	local text = Combat.applyBuff(player, buff)
	State.notify(player, def.emoji .. " " .. def.name .. "! " .. text, col)
	if buff.speed and buff.speed >= 3 and id == "butter_chicken" then
		R.Announce:FireAllClients(player.DisplayName .. " ate BUTTER CHICKEN and is ZOOMING through traffic! 🍗💨", "funny")
	end
	if def.tummy and math.random() < def.tummy then
		task.delay(1.2, function()
			if player.Parent then
				Combat.tummyTrouble(player)
			end
		end)
	end
end

-- Tummy Trouble: slower + a little comic damage over time. Never lethal.
function Combat.tummyTrouble(player)
	local s, T = S(player), Config.TUMMY
	local now = os.clock()
	if s.tummyUntil and s.tummyUntil > now then
		return
	end
	s.tummyUntil = now + T.secs
	s.tummySlow = T.speed
	Combat.refreshSpeed(player)
	R.Announce:FireAllClients("💩💨 " .. player.DisplayName .. " has TUMMY TROUBLE! Stay back!", "funny")
	State.notify(player, "🤢 Tummy Trouble! Slowed for " .. T.secs .. "s", Color3.fromRGB(190, 200, 90))
	task.spawn(function()
		for _ = 1, T.ticks do
			task.wait(T.secs / T.ticks)
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local head = char and char:FindFirstChild("Head")
			if not hum or hum.Health <= 0 then
				break
			end
			if hum.Health > T.damage + 15 then
				hum:TakeDamage(T.damage)
			end
			if head then
				local bg = Util.billboard(head, "💨 PFFT", { y = 2.5, w = 160, h = 40, color = Color3.fromRGB(190, 200, 90), onTop = true })
				Debris:AddItem(bg, 1.2)
				local snd = Instance.new("Sound")
				snd.SoundId = Config.Sounds.fart
				snd.PlaybackSpeed = 0.6 + math.random() * 0.2
				snd.Volume = 0.55
				snd.Parent = head
				snd:Play()
				Debris:AddItem(snd, 2)
			end
		end
		s.tummyUntil = 0
		s.tummySlow = nil
		if player.Parent then
			Combat.refreshSpeed(player)
		end
	end)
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
				snd.Volume = 0.7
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
local function dropPickup(position, id, count, life)
	count = count or 1
	local def = Config.Items[id]
	local color = Config.Rarities[def.rarity].color
	local part = Util.part({ Name = "DroppedItem", Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Color = color, Material = Enum.Material.Neon, CanCollide = false, CFrame = CFrame.new(position + Vector3.new(0, 2, 0)) }, workspace)
	Util.billboard(part, def.emoji .. " " .. def.name .. (count > 1 and (" x" .. count) or ""), { y = 2, w = 220, h = 36, color = color })
	local pp = Util.prompt(part, "Grab!", def.name, { dist = 10, pickup = true })
	pp.Triggered:Connect(function(player)
		if part.Parent and Util.canGrab(player, part) then
			part:Destroy()
			State.addItem(player, id, count)
			State.notify(player, "Grabbed the dropped " .. def.name .. "! " .. def.emoji, Color3.fromRGB(180, 255, 190))
		end
	end)
	Debris:AddItem(part, life or 25)
	return part
end
Combat.dropPickup = dropPickup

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
	if Safe.player(thief) or Safe.player(owner) then
		State.notify(thief, "Safe zone! No stealing here.", Color3.fromRGB(150, 255, 160))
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

	if (op.shutterUntil or 0) > os.time() then
		State.notify(thief, "🔒 The shutter is down! Come back later.", Color3.fromRGB(255, 200, 120))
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
	if Combat.onCrime then
		Combat.onCrime(thief, owner, "stealing")
	end
	ts.chorUntil = now + Config.CHOR_MARK_SECONDS
	ts.chorOwner = owner
	ts.chorItem = id
	R.Alarm:FireClient(owner, "STOP, CHOR! " .. thief.DisplayName .. " snatched your " .. def.name .. "! " .. def.emoji .. " Chase them! (F = chappal)")
	if Combat.onSteal then
		Combat.onSteal(thief, owner)
	end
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
	if kind == "butter" then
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
	local onTouch
	-- a chappal moves ~100 studs/s: Touched alone skips thin or tweened NPCs (the pickpocket), so also sweep for
	-- thieves / thugs around it every frame
	local sweep = OverlapParams.new()
	sweep.MaxParts = 200
	local sweepConn
	sweepConn = game:GetService("RunService").Heartbeat:Connect(function()
		if hit or not chappal.Parent then
			sweepConn:Disconnect()
			return
		end
		for _, part in workspace:GetPartBoundsInRadius(chappal.Position, 4, sweep) do
			local m = part.Parent
			if m and m:IsA("Model") and (m:GetAttribute("Hittable") or m:GetAttribute("Fightable")) and not part:IsDescendantOf(char) then
				onTouch(part)
				return
			end
		end
	end)
	onTouch = function(other)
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
		if model and (model:GetAttribute("Hittable") or model:GetAttribute("Fightable")) then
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
		if Safe.blocked(player, victim) then
			State.notify(player, "Safe zone! No fighting here.", Color3.fromRGB(150, 255, 160))
			return
		end
		if Combat.onCrime then
			Combat.onCrime(player, victim, "assault")
		end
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
	end
	chappal.Touched:Connect(onTouch)
end

-- Spicy pani puri: funny burn. Never kills (health stays above 20).
function Combat.spice(shooter, victim, model)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local head = model:FindFirstChild("Head")
	local pw = power(shooter)
	Combat.stun(victim, 1.5 * pw)
	R.Announce:FireAllClients("🌶️ " .. shooter.DisplayName .. " blasted " .. victim.DisplayName .. " with SPICY PANI PURI! Mouth on fire!", "funny")
	if head then
		local bg = Util.billboard(head, "🔥 SPICYYY! 🌶️", { y = 2.5, w = 240, h = 50, color = Color3.fromRGB(255, 120, 40), onTop = true })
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

-- A knife in your stash shows up in your hand
local function refreshKnife(player)
	local char = player.Character
	local hand = char and char:FindFirstChild("RightHand")
	if not hand then
		return
	end
	local existing = char:FindFirstChild("HeldKnife")
	local has = State.count(player, "knife") > 0
	if has and not existing then
		local k = Instance.new("Model")
		k.Name = "HeldKnife"
		local function piece(size, color, off, mat)
			local p = Instance.new("Part")
			p.Size = size
			p.Color = color
			p.Material = mat or Enum.Material.Metal
			p.CanCollide = false
			p.Massless = true
			p.CFrame = hand.CFrame * off
			local w = Instance.new("WeldConstraint")
			w.Part0 = hand
			w.Part1 = p
			w.Parent = p
			p.Parent = k
		end
		piece(Vector3.new(0.18, 0.18, 1.7), Color3.fromRGB(215, 220, 230), CFrame.new(0, -0.3, -1.3))
		piece(Vector3.new(0.3, 0.3, 0.7), Color3.fromRGB(80, 50, 30), CFrame.new(0, -0.3, -0.3), Enum.Material.Wood)
		k.Parent = char
	elseif not has and existing then
		existing:Destroy()
	end
end

local function dropAll(player, char)
	local p = State.get(player)
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not p or not hrp then
		return
	end
	local slot = Plots.byPlayer[player]
	if slot and (hrp.Position - slot.cf.Position).Magnitude < Config.HOME_SAFE_RADIUS then
		return
	end
	local list = {}
	for id, n in p.items do
		table.insert(list, { id = id, n = n })
	end
	if #list == 0 then
		return
	end
	table.sort(list, function(a, b)
		return Config.Items[a.id].value * a.n > Config.Items[b.id].value * b.n
	end)
	local dropped = 0
	for i, e in list do
		if i > Config.DEATH_DROP_CAP then
			break
		end
		if State.removeItem(player, e.id, e.n) then
			local ang = math.rad(i * 137)
			dropPickup(hrp.Position + Vector3.new(math.cos(ang) * 4, 0, math.sin(ang) * 4), e.id, e.n, 40)
			dropped += 1
		end
	end
	State.notify(player, "💀 You dropped your stuff! Rupees and your Vault are safe. Go grab it back!", Color3.fromRGB(255, 120, 120))
end

function Combat.onCharacter(player, char)
	local bs = S(player)
	bs.blocking = false
	bs.blockUntil = 0
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then
		return
	end
	do
		local p = State.get(player)
		hum.MaxHealth = 100 + 5 * ((p and p.stats and p.stats.hp) or 0)
		hum.Health = hum.MaxHealth
	end
	Combat.refreshSpeed(player)
	task.delay(1, function()
		refreshKnife(player)
	end)
	hum.Died:Connect(function()
		dropAll(player, char)
		task.wait(Players.RespawnTime)
		if player.Parent then
			player:LoadCharacter()
		end
	end)
end

-- Vault: totally safe storage at home
local function vaultMove(player, id, n, toVault)
	if type(id) ~= "string" or type(n) ~= "number" or not Config.Items[id] then
		return
	end
	n = math.floor(n)
	local p = State.get(player)
	local slot = Plots.byPlayer[player]
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not p or not slot or not hrp or n < 1 or (hrp.Position - slot.cf.Position).Magnitude > Config.VAULT_RADIUS then
		State.notify(player, "The Vault is at your home! Walk closer.", Color3.fromRGB(255, 200, 120))
		return
	end
	if toVault then
		n = math.min(n, p.items[id] or 0)
		if n > 0 and State.removeItem(player, id, n) then
			State.vaultAdd(player, id, n)
		end
	else
		n = math.min(n, p.vault[id] or 0)
		if n > 0 then
			p.vault[id] -= n
			if p.vault[id] <= 0 then
				p.vault[id] = nil
			end
			State.addItem(player, id, n)
		end
	end
	State.push(player)
end

-- ===== Fighting core =====
local function isSafeFromPvp(other, ohrp)
	local slot = Plots.byPlayer[other]
	return (slot and ohrp and (ohrp.Position - slot.cf.Position).Magnitude < Config.HOME_SAFE_RADIUS) or (ohrp ~= nil and Safe.at(ohrp.Position))
end

-- Nearest hittable target (players, fightable NPCs, boss) within range. Returns { pos, kind, ref }.
function Combat.nearestTarget(player, range, from)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return nil
	end
	local origin = from or hrp.Position
	local best, bd = nil, range
	local function consider(pos, kind, ref)
		local d = (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(origin.X, 0, origin.Z)).Magnitude
		if d < bd then
			best, bd = { pos = pos, kind = kind, ref = ref }, d
		end
	end
	for _, other in Players:GetPlayers() do
		local oh = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if other ~= player and oh and not isSafeFromPvp(other, oh) then
			consider(oh.Position, "player", other)
		end
	end
	for model in Util.npcs do
		if model.Parent and (model:GetAttribute("Fightable") or model:GetAttribute("Hittable")) then
			consider(model:GetPivot().Position, "npc", model)
		end
	end
	local raja = workspace:FindFirstChild("RiverRaja", true)
	if raja then
		consider(raja:GetPivot().Position, "boss", raja)
	end
	return best
end

-- the best melee weapon in your stash boosts your hits
function Combat.weaponMult(player)
	local best = 1
	for id, mult in Config.WeaponMult do
		if mult > best and State.count(player, id) > 0 then
			best = mult
		end
	end
	return best
end

local PUNCH_LINES = { "Ow! Hey!", "What was that for?!", "Arre! Why?!", "I'm calling the police!", "Ouch, my chai!" }
function Combat.punchCivilian(player, model, dir)
	model:SetAttribute("Frozen", true)
	Util.say(model, PUNCH_LINES[math.random(#PUNCH_LINES)], 2.5, true)
	local at = model:GetPivot()
	model:PivotTo(at * CFrame.Angles(math.rad(-80), 0, 0) * CFrame.new(0, 0, 1))
	task.delay(1.4, function()
		if model.Parent then
			model:PivotTo(at)
			model:SetAttribute("Frozen", nil)
		end
	end)
	local s = S(player)
	if os.clock() - (s.lastPunchReport or 0) > 8 and Combat.onCrime then
		s.lastPunchReport = os.clock()
		Combat.onCrime(player, nil, "assault")
	end
end

-- Damage everything hostile around `center`. opts: stun, fling, dir, tag
function Combat.strike(player, center, radius, dmg, opts)
	opts = opts or {}
	local pw = power(player)
	if not opts.noKnife then
		dmg *= Combat.weaponMult(player)
	end
	local dir = opts.dir or Vector3.new(0, 0, 1)
	local hits = 0
	local function puff(pos, text)
		local p = Util.part({ Size = Vector3.new(0.5, 0.5, 0.5), Transparency = 1, CanCollide = false, CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) }, workspace)
		local bg = Util.billboard(p, text or "💥", { y = 0, w = 120, h = 40, color = Color3.fromRGB(255, 220, 80), onTop = true })
		Debris:AddItem(p, 0.7)
	end
	for _, other in Players:GetPlayers() do
		local oc = other.Character
		local ohrp = oc and oc:FindFirstChild("HumanoidRootPart")
		local ohum = oc and oc:FindFirstChildOfClass("Humanoid")
		if other ~= player and ohrp and ohum and ohum.Health > 0 and not isSafeFromPvp(other, ohrp) and not Safe.player(player) then
			local d = ohrp.Position - center
			if Vector3.new(d.X, 0, d.Z).Magnitude <= radius and math.abs(d.Y) < 9 then
				hits += 1
				if Combat.onCrime and not (Combat.inDuel and Combat.inDuel(player, other)) then
					Combat.onCrime(player, other, "assault")
				end
				local blocked = isBlocking(other)
				local bm = blocked and Config.BLOCK_DAMAGE or 1
				ohum:TakeDamage(dmg * pw * State.damageTaken(other) * bm)
				Combat.lastHitBy = Combat.lastHitBy or {}
				Combat.lastHitBy[other] = { by = player, t = os.clock() }
				Combat.stun(other, (opts.stun or 1) * pw * (blocked and 0.15 or 1))
				ohrp.AssemblyLinearVelocity = dir * (opts.fling or 40) * pw * (blocked and 0.25 or 1) + Vector3.new(0, blocked and 4 or 38, 0)
				puff(ohrp.Position, blocked and "🛡️ BLOCKED" or opts.text)
				fxHit(player, ohrp.Position, dir, math.clamp(dmg / 12, 0.5, 2.5) * (blocked and 0.4 or 1), other.Character, opts.hitstop)
			end
		end
	end
	for model in Util.npcs do
		if model.Parent and (model:GetAttribute("Fightable") or model:GetAttribute("Hittable")) then
			local d = model:GetPivot().Position - center
			if Vector3.new(d.X, 0, d.Z).Magnitude <= radius and math.abs(d.Y) < 9 then
				hits += 1
				if Combat.onNpcHit then
					Combat.onNpcHit(player, model, opts.tag or "melee", dmg * pw)
				end
				puff(model:GetPivot().Position, opts.text)
				fxHit(player, model:GetPivot().Position, dir, math.clamp(dmg / 12, 0.5, 2.5), model, opts.hitstop)
			end
		end
	end
	-- ordinary NPCs can be punched too: they flop over, complain, and bystanders may call the cops
	for model in Util.npcs do
		if model.Parent and not model:GetAttribute("Fightable") and not model:GetAttribute("Hittable") and not model:GetAttribute("Frozen") then
			local d = model:GetPivot().Position - center
			if Vector3.new(d.X, 0, d.Z).Magnitude <= radius and math.abs(d.Y) < 9 then
				hits += 1
				Combat.punchCivilian(player, model, dir)
				puff(model:GetPivot().Position, opts.text)
				fxHit(player, model:GetPivot().Position, dir, math.clamp(dmg / 12, 0.5, 2.5), model, opts.hitstop)
			end
		end
	end
	local raja = workspace:FindFirstChild("RiverRaja", true)
	if raja and Combat.onBossHit then
		local d = raja:GetPivot().Position - center
		if Vector3.new(d.X, 0, d.Z).Magnitude <= radius + 6 then
			hits += 1
			Combat.onBossHit(player, "melee")
		end
	end
	return hits
end

-- Melee (Q): auto-aims at the nearest target, 3-hit combos, style specials (see Styles.luau)
local function meleeSwing(player, aim)
	local s, now = S(player), os.clock()
	local p = State.get(player)
	local style = Config.Styles[p and p.style or "brawl"] or Config.Styles.brawl
	if now - (s.lastMelee or 0) < style.cooldown or isStunned(player) or s.blocking then
		return
	end
	s.lastMelee = now
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	-- face the target: nearest enemy in reach, else toward the mouse
	local reach = math.max(style.range * 1.6, 14)
	local target = Combat.nearestTarget(player, reach)
	local look = hrp.CFrame.LookVector
	if target then
		local d = Vector3.new(target.pos.X - hrp.Position.X, 0, target.pos.Z - hrp.Position.Z)
		if d.Magnitude > 0.5 then
			look = d.Unit
		end
	elseif typeof(aim) == "Vector3" and aim.X == aim.X then
		local d = Vector3.new(aim.X - hrp.Position.X, 0, aim.Z - hrp.Position.Z)
		if d.Magnitude > 0.5 then
			look = d.Unit
		end
	end
	hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + Vector3.new(look.X, 0, look.Z))
	local styleKey = p and p.style or "brawl"
	if style.special and Combat.styles then
		if style.anim then
			R.CombatFx:FireAllClients("anim", char, style.anim, styleKey, 1)
		end
		return Combat.styles.cast(player, style, look, target)
	end
	-- basic styles: combo of three, third hit lands harder. The hit lands after a short wind-up
	-- (anticipation), then a recovery pause after the finisher so strings have rhythm.
	s.combo = (now - (s.lastMeleeAt or 0) < 1.0) and ((s.combo or 0) % 3 + 1) or 1
	s.lastMeleeAt = now
	local combo = s.combo
	local finisher = combo == 3
	local moveKey = style.anims and style.anims[combo] or "jab"
	local mv = Config.Moves[moveKey] or Config.Moves.jab
	if finisher then
		s.lastMelee = now + 0.3
	end
	R.CombatFx:FireAllClients("anim", char, moveKey, styleKey, 1)
	task.delay(mv.windup, function()
		local h = char.Parent and char:FindFirstChild("HumanoidRootPart")
		if not h or not player.Parent or isStunned(player) or isBlocking(player) then
			return
		end
		local knife = Combat.weaponMult(player) > 1
		if finisher then
			local bg = Util.billboard(h, (knife and "🔪" or style.emoji) .. " COMBO!", { y = 0.5, w = 140, h = 40, onTop = true })
			Debris:AddItem(bg, 0.3)
		end
		-- step into the hit
		h.AssemblyLinearVelocity = look * mv.lunge + Vector3.new(0, 2, 0)
		local dmg = style.damage * (finisher and 1.7 or 1)
		local hits = Combat.strike(player, h.Position + look * (style.range * 0.45), style.range * 0.75, dmg, {
			stun = style.stun * (finisher and 1.4 or 0.6),
			fling = style.fling * (finisher and 1.6 or 0.5),
			dir = look,
			text = finisher and "💥 BAM!" or "👊",
			hitstop = mv.hitstop,
		})
		if hits == 0 then
			local miss = Util.billboard(h, "whiff", { y = 3.2, w = 80, h = 22, color = Color3.fromRGB(200, 200, 200), onTop = true })
			Debris:AddItem(miss, 0.4)
		else
			local snd = Instance.new("Sound")
			snd.SoundId = Config.Sounds.oof
			snd.Volume = 0.4
			snd.PlaybackSpeed = finisher and 0.8 or 1.2
			snd.Parent = h
			snd:Play()
			Debris:AddItem(snd, 1.5)
		end
	end)
end

-- Butter Chicken Launcher (T): fires a butter chicken, stuns, big damage to thugs
local function fireButter(player, target)
	if typeof(target) ~= "Vector3" or target.X ~= target.X then
		return
	end
	local s, now = S(player), os.clock()
	if now - (s.lastButter or 0) < 1.2 or isStunned(player) then
		return
	end
	if State.count(player, "butter_launcher") < 1 then
		State.notify(player, "You need the Butter Chicken Launcher! (Arms Dealer spin)", Color3.fromRGB(255, 200, 120))
		return
	end
	if not State.removeItem(player, "butter_chicken", 1) then
		State.notify(player, "No Butter Chicken to load! 🍗", Color3.fromRGB(255, 200, 120))
		return
	end
	s.lastButter = now
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local origin = hrp.Position + Vector3.new(0, 1.5, 0)
	local dir = target - origin
	dir = dir.Magnitude > 1 and dir.Unit or hrp.CFrame.LookVector
	local blob = Util.part({ Name = "ButterChicken", Shape = Enum.PartType.Ball, Size = Vector3.new(2.4, 2.4, 2.4), Color = Color3.fromRGB(255, 160, 40), Material = Enum.Material.SmoothPlastic, CanCollide = false, CFrame = CFrame.new(origin + dir * 3) }, workspace)
	local att = Instance.new("Attachment")
	att.Parent = blob
	local vf = Instance.new("VectorForce")
	vf.Attachment0 = att
	vf.RelativeTo = Enum.ActuatorRelativeTo.World
	vf.Force = Vector3.new(0, blob.AssemblyMass * workspace.Gravity, 0)
	vf.Parent = blob
	blob.AssemblyLinearVelocity = dir * 120
	blob:SetNetworkOwner(nil)
	Util.billboard(blob, "🍗", { y = 0, w = 60, h = 40, onTop = true })
	Debris:AddItem(blob, 1.8)
	local hit = false
	blob.Touched:Connect(function(other)
		if hit or other:IsDescendantOf(player.Character) then
			return
		end
		local model = other:FindFirstAncestorOfClass("Model")
		if not model then
			if other.CanCollide then
				hit = true
				blob:Destroy()
			end
			return
		end
		if model.Name == "RiverRaja" then
			hit = true
			blob:Destroy()
			if Combat.onBossHit then
				Combat.onBossHit(player, "butter")
			end
		elseif model:GetAttribute("Hittable") or model:GetAttribute("Fightable") then
			hit = true
			blob:Destroy()
			if Combat.onNpcHit then
				Combat.onNpcHit(player, model, "butter", 30 * power(player))
			end
		else
			local victim = Players:GetPlayerFromCharacter(model)
			if victim and victim ~= player and Safe.blocked(player, victim) then
				hit = true
				blob:Destroy()
			elseif victim and victim ~= player then
				hit = true
				blob:Destroy()
				Combat.stun(victim, 2.5)
				R.Announce:FireAllClients("🍗 " .. player.DisplayName .. " launched BUTTER CHICKEN into " .. victim.DisplayName .. "!", "funny")
			end
		end
	end)
end

function Combat.init()
	R.ThrowChappal.OnServerEvent:Connect(Combat.throwChappal)
	R.Eat.OnServerEvent:Connect(Combat.eat)
	R.VaultMove.OnServerEvent:Connect(function(player, id, n, toVault)
		vaultMove(player, id, n, toVault == true)
	end)
	R.Melee.OnServerEvent:Connect(meleeSwing)
	R.Block.OnServerEvent:Connect(function(player, on)
		Combat.setBlock(player, on == true)
	end)
	State.onPush = refreshKnife
	Combat.styles = require(script.Parent.Styles)
	Combat.styles.init(Combat)
	R.EquipStyle.OnServerEvent:Connect(function(player, name)
		local p = State.get(player)
		if p and type(name) == "string" and p.styles[name] and Config.Styles[name] then
			p.style = name
			State.push(player)
		end
	end)
	-- butter launcher shares the chappal remote with kind "butter"
	R.ThrowChappal.OnServerEvent:Connect(function(player, target, kind)
		if kind == "butter" then
			fireButter(player, target)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		fx[p] = nil
	end)
end

return Combat
