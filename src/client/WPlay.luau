-- Player-facing input and mini UIs for the world features: pickpocket (Z), scooter honk (B), fishing reel bar,
-- lottery scratch card, train notices, and the loot catchphrases (82).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Config = require(ReplicatedStorage.Shared.Config)
local R = require(ReplicatedStorage.Shared.Remotes)
local WR = require(ReplicatedStorage.Shared.WorldRemotes)
local WorldCfg = require(ReplicatedStorage.Shared.WorldCfg)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)
local UI = require(script.Parent.UI)
local WHud = require(script.Parent.WHud)

local lp = Players.LocalPlayer
local C = Color3.fromRGB
local make = Kit.make
local WPlay = {}

local gui = make("ScreenGui", { Name = "WorldPlay", ResetOnSpawn = false, DisplayOrder = 40, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, lp:WaitForChild("PlayerGui"))
local scale = make("UIScale", { Scale = 1 }, gui)
local function fit()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scale.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.6, 1.1)
end
fit()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end

-- ===== pickpocket + honk =====
pcall(function()
	UI.addAction("Pickpocket (Z)", function()
		WR.Pickpocket:FireServer()
	end, "purple")
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.Z then
		WR.Pickpocket:FireServer()
	elseif input.KeyCode == Enum.KeyCode.B then
		WR.Honk:FireServer()
	end
end)

local function onScooter()
	local ch = lp.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	return seat ~= nil and seat.Parent ~= nil and string.sub(seat.Parent.Name, 1, 8) == "Scooter_"
end
local honkBtn = Kit.button(gui, "HONK (B)", UDim2.fromOffset(120, 64), "yellow", function()
	WR.Honk:FireServer()
end)
honkBtn.AnchorPoint = Vector2.new(1, 1)
honkBtn.Position = UDim2.new(1, -30, 1, -170)
honkBtn.Visible = false
task.spawn(function()
	while true do
		task.wait(0.5)
		honkBtn.Visible = onScooter()
	end
end)

-- ===== fishing reel bar =====
local fishFrame = make("Frame", { Size = UDim2.fromOffset(420, 90), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -150), BackgroundTransparency = 1, Visible = false }, gui)
local fishTitle = Kit.text(fishFrame, { Size = UDim2.new(1, 0, 0, 28), Text = "A BITE! Tap REEL in the green!", TextScaled = true, Outline = 3 })
Kit.fit(fishTitle, 24, 12)
local track = make("Frame", { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 34), BackgroundColor3 = C(16, 14, 34), BorderSizePixel = 0 }, fishFrame)
Kit.corner(track, 13)
Kit.stroke(track, 3)
local zone = make("Frame", { Size = UDim2.fromScale(0.22, 1), Position = UDim2.fromScale(0.4, 0), BackgroundColor3 = C(60, 220, 90), BorderSizePixel = 0 }, track)
Kit.corner(zone, 13)
local mid = make("Frame", { Size = UDim2.fromScale(0.07, 1), Position = UDim2.fromScale(0.5, 0), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = C(255, 240, 120), BorderSizePixel = 0 }, zone)
local marker = make("Frame", { Size = UDim2.fromOffset(8, 34), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = C(255, 255, 255), BorderSizePixel = 0 }, track)
Kit.corner(marker, 4)
Kit.stroke(marker, 2)
local reelBtn
local fishing = { active = false }
local function endFish(success, perfect)
	if not fishing.active then
		return
	end
	fishing.active = false
	fishFrame.Visible = false
	WR.FishReel:FireServer(success, perfect)
end
local function doReel()
	if not fishing.active then
		return
	end
	local x = marker.Position.X.Scale
	local z0 = zone.Position.X.Scale
	local z1 = z0 + zone.Size.X.Scale
	local ok = x >= z0 and x <= z1
	local perfect = ok and math.abs(x - (z0 + z1) / 2) < 0.04
	endFish(ok, perfect)
	WHud.toast(ok and (perfect and "PERFECT reel!" or "Reeled it in!") or "Too early or late!", ok and "green" or "red")
end
reelBtn = Kit.button(fishFrame, "REEL!", UDim2.fromOffset(140, 36), "green", doReel)
reelBtn.AnchorPoint = Vector2.new(0.5, 0)
reelBtn.Position = UDim2.new(0.5, 0, 0, 62)

UserInputService.InputBegan:Connect(function(input, processed)
	if fishing.active and not processed and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.E) then
		doReel()
	end
end)

WR.Fishing.OnClientEvent:Connect(function(kind, a)
	if kind == "cast" then
		WHud.toast("Line cast... wait for a bite.", "blue")
		Fx.sound("whoosh", 0.4, 1.2)
	elseif kind == "bite" then
		fishing.active = true
		fishFrame.Visible = true
		zone.Position = UDim2.fromScale(0.15 + math.random() * 0.55, 0)
		Fx.sound("ping", 0.5, 1.6)
		local t0 = os.clock()
		local window = a or 2.6
		task.spawn(function()
			while fishing.active and os.clock() - t0 < window + 0.5 do
				local k = ((os.clock() - t0) * 1.15) % 2
				marker.Position = UDim2.fromScale(k < 1 and k or 2 - k, 0.5)
				task.wait()
			end
			if fishing.active then
				fishing.active = false
				fishFrame.Visible = false
			end
		end)
	elseif kind == "result" then
		fishFrame.Visible = false
		fishing.active = false
	end
end)

-- ===== lottery scratch card =====
local cardFrame = make("Frame", { Size = UDim2.fromOffset(360, 220), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, Rotation = -3 }, gui)
Kit.corner(cardFrame, 16)
Kit.fill(cardFrame, "yellow", true)
Kit.stroke(cardFrame, 5)
Kit.dots(cardFrame, 0.9, 12)
local cardTitle = Kit.text(cardFrame, { Size = UDim2.new(1, -20, 0, 36), Position = UDim2.fromOffset(10, 8), Text = "LUCKY LALAJI LOTTERY", TextScaled = true, Outline = 3 })
Kit.fit(cardTitle, 26, 12)
local cardBody = Kit.text(cardFrame, { Size = UDim2.new(1, -30, 1, -90), Position = UDim2.fromOffset(15, 50), Text = "", TextScaled = true, TextWrapped = true, Outline = 3, TextColor3 = C(255, 255, 255) })
Kit.fit(cardBody, 44, 14)
local scratch = make("Frame", { Size = UDim2.new(1, -30, 1, -90), Position = UDim2.fromOffset(15, 50), BackgroundColor3 = C(170, 170, 180), ZIndex = 5 }, cardFrame)
Kit.corner(scratch, 10)
Kit.stroke(scratch, 3)
local scratchText = Kit.text(scratch, { Size = UDim2.fromScale(1, 1), Text = "SCRATCHING...", TextScaled = true, ZIndex = 6, Outline = 2.5 })
Kit.fit(scratchText, 30, 12)
local lotToken = 0
WR.Lottery.OnClientEvent:Connect(function(kind, amount, text)
	lotToken += 1
	local mine = lotToken
	if kind == "broke" then
		WHud.toast("Not enough rupees for a ticket!", "red")
		return
	end
	cardFrame.Visible = true
	scratch.Visible = true
	cardBody.Text = ""
	Fx.sound("tick", 0.4, 1.2)
	task.spawn(function()
		for i = 1, 8 do
			scratch.BackgroundTransparency = 0.12 * i
			scratchText.TextTransparency = 0.12 * i
			Fx.sound("tick", 0.2, 0.9 + i * 0.06)
			task.wait(0.14)
		end
		scratch.Visible = false
		if kind == "win" then
			cardBody.Text = "YOU WON Rs " .. UI.commas(amount) .. "!"
			cardBody.TextColor3 = C(60, 255, 120)
			Fx.sound("win", 0.6, 1)
			if amount >= 300 then
				pcall(UI.confetti, amount >= 2000 and 220 or 100)
			end
		else
			cardBody.Text = text or "Better luck next time!"
			cardBody.TextColor3 = C(255, 255, 255)
			Fx.sound("thump", 0.3, 1.4)
		end
		task.wait(4)
		if mine == lotToken then
			cardFrame.Visible = false
		end
	end)
end)

-- ===== train notices =====
local riding
WR.Train.OnClientEvent:Connect(function(kind, a, b)
	if kind == "board" then
		riding = a
		WHud.toast("Hop on! Press E on a passenger to sell chai. Grab a kettle at the platform.", "blue")
		if not b then
			task.delay(1.2, function()
				WHud.toast("No ticket! The TC may check. Buy one at a ticket machine (Rs 15).", "orange")
			end)
		end
	elseif kind == "leave" then
		riding = nil
	elseif kind == "tc" then
		WHud.banner("TICKET CHECKER ON BOARD! JUMP OFF OR HIDE!", 6, true)
	elseif kind == "caught" then
		WHud.toast(("The TC caught you! Fine Rs %d and thrown off at the next platform."):format(a or 0), "red")
		Fx.sound("thump", 0.7, 0.8)
	elseif kind == "hit" then
		WHud.toast("BONK! The train says: HAT JA! (Hospital chai fee Rs " .. (a or 0) .. ")", "red")
		pcall(Fx.shake, 1.6, 0.7, 24)
		Fx.sound("boom", 0.7, 1.3)
	elseif kind == "warn" then
		WHud.banner("TRAIN INCOMING on track " .. a .. "! Get off the tracks!", b or 6, true)
	elseif kind == "kettle" then
		WHud.kettle(a)
	elseif kind == "arrive" then
		if riding and b == riding then
			WHud.toast("Arriving: " .. a, "yellow")
		end
	elseif kind == "next" then
		if riding and a == riding then
			WHud.toast("Next stop: " .. b, "yellow")
		end
	end
end)

-- ===== loot catchphrases (82) =====
local catchGui = make("ScreenGui", { Name = "WorldCatch", ResetOnSpawn = false, DisplayOrder = 45, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, lp:WaitForChild("PlayerGui"))
R.LootReveal.OnClientEvent:Connect(function(itemId)
	local def = Config.Items[itemId]
	if not def then
		return
	end
	local lines = WorldCfg.Catch[def.rarity]
	if not lines then
		return
	end
	local line = lines[math.random(#lines)]
	local order = Config.Rarities[def.rarity].order
	local l = Kit.text(catchGui, {
		Size = UDim2.fromOffset(640, 70), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.86), Text = line, TextScaled = true,
		TextColor3 = order >= 5 and C(255, 230, 80) or (order >= 4 and C(220, 150, 255) or C(255, 255, 255)), Outline = 4, TextTransparency = 1,
	})
	Kit.fit(l, 24 + order * 6, 14)
	l.Rotation = (math.random() - 0.5) * 6
	local s = make("UIScale", { Scale = 0.3 }, l)
	task.delay(0.55, function()
		l.TextTransparency = 0
		Kit.tween(s, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		task.wait(2.1 + order * 0.15)
		Kit.tween(l, 0.4, { TextTransparency = 1 }).Completed:Wait()
		l:Destroy()
	end)
end)

return WPlay
