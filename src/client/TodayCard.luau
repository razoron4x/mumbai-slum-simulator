-- The "why stay / why come back" UI: a small tiffin countdown chip under the minimap, and a Today card that
-- shows the login streak, tomorrow's prize, daily quests, the current mission and the next tiffin box.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HustleCfg = require(ReplicatedStorage.Shared.HustleCfg)
local Net = require(ReplicatedStorage.Shared.Net)
local R = require(ReplicatedStorage.Shared.Remotes)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)
local LiveUI = require(script.Parent.LiveUI)

local lp = Players.LocalPlayer
local C = Color3.fromRGB
local TodayCard = {}

local data, gotAt = nil, 0
local objective = ""
local win, content

R.Objective.OnClientEvent:Connect(function(text)
	objective = Kit.clean(text)
end)

local function played()
	return data and data.secs + (os.clock() - gotAt) or 0
end

local function nextBox()
	return data and HustleCfg.TIFFINS[data.claimed + 1]
end

local function tiffinText()
	local box = nextBox()
	if not box then
		return "Tiffins done today", false
	end
	local left = box.min * 60 - played()
	if left <= 0 then
		return "OPEN TIFFIN!", true
	end
	return "Tiffin in " .. LiveUI.fmtTime(left), false
end

-- ===== the chip =====
local chip = Kit.button(LiveUI.gui, "", UDim2.fromOffset(190, 46), "orange", function()
	local _, ready = tiffinText()
	if ready then
		LiveUI.req("tiffin")
		Fx.sound("win", 0.35, 1.2)
	else
		TodayCard.open()
	end
end)
chip.Position = UDim2.fromOffset(10, 360)
chip.Visible = false
local chipLabel = Kit.text(chip, { Size = UDim2.new(1, -52, 1, -8), Position = UDim2.fromOffset(46, 3), Text = "", ZIndex = 5 })
Kit.fit(chipLabel, 18, 9)
Kit.art(chip, "ui:gift", nil, { Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(4, 2), ZIndex = 5 })
local chipScale = chip:FindFirstChildOfClass("UIScale") or Kit.make("UIScale", { Scale = 1 }, chip)

-- ===== the card =====
local function line(y, text, color, size)
	local l = Kit.text(content, { Size = UDim2.new(1, -8, 0, size or 28), Position = UDim2.fromOffset(4, y), Text = text, TextColor3 = color or C(255, 255, 255), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true })
	Kit.fit(l, math.min(22, (size or 28) - 6), 10)
	return l
end

local tiffinLine

local function render()
	Kit.clear(content)
	local day = math.max(data.streak, 1)
	local tomorrow = HustleCfg.streak(day + 1)
	line(0, ("DAY %d STREAK"):format(day), C(255, 214, 70), 36)
	line(38, "Come back tomorrow: rupees + " .. tomorrow.label .. ". Miss a day and Dada cries.", C(190, 230, 255), 44)
	line(90, "TODAY'S QUESTS", C(150, 255, 170))
	local daily = LiveUI.state and LiveUI.state.daily or {}
	local y = 118
	for _, q in daily do
		line(y, (q.done and "DONE  " or ("%d/%d  "):format(q.prog, q.need)) .. q.text, q.done and C(140, 150, 180) or nil)
		y += 28
	end
	if #daily == 0 then
		line(y, "Fresh quests are on the way...")
		y += 28
	end
	line(y + 8, "YOUR MOVE", C(255, 160, 220))
	line(y + 36, objective ~= "" and objective or "Go find Dhoom Dada.", nil, 48)
	tiffinLine = line(y + 90, "", C(255, 214, 70))

	local wheel = LiveUI.snap and LiveUI.snap.season_info and LiveUI.snap.season_info.dailyReady
	if wheel then
		local b = Kit.button(content, "FREE DAILY WHEEL", UDim2.fromOffset(220, 52), "green", function()
			win.Visible = false
			local ok, err = pcall(function()
				require(script.Parent.LiveSeason).openDaily()
			end)
			if not ok then
				warn("[TodayCard] " .. tostring(err))
			end
		end)
		b.Position = UDim2.new(0, 4, 1, -56)
		Kit.pulse(b)
	end
	local go = Kit.button(content, "LET'S GO", UDim2.fromOffset(160, 52), "orange", function()
		win.Visible = false
	end)
	go.Position = UDim2.new(1, -164, 1, -56)
end

function TodayCard.open()
	if not data then
		return
	end
	if not win then
		win, content = LiveUI.window({ size = Vector2.new(520, 500), title = "TODAY'S HUSTLE", color = "orange", icon = "ui:daily" })
	end
	render()
	win.Visible = true
end

LiveUI.on("hustle", function(d)
	data, gotAt = d, os.clock()
	chip.Visible = true
	if d.open then
		TodayCard.open()
	end
end)

task.spawn(function()
	local wasReady = false
	while true do
		task.wait(1)
		if data then
			local text, ready = tiffinText()
			chipLabel.Text = text
			if ready and not wasReady then
				Fx.sound("pop", 0.4, 1.3)
			end
			wasReady = ready
			chipScale.Scale = ready and (chipScale.Scale > 1 and 1 or 1.08) or 1
			if tiffinLine and win and win.Visible then
				tiffinLine.Text = ready and "A tiffin box is ready! Tap the orange button on the left." or text
			end
		end
	end
end)

-- once per visit, for returning players: show the card when nothing else is on screen
task.spawn(function()
	task.wait(9) -- after the loading screen and the login-streak payout
	for _ = 1, 40 do
		if not data then
			Net.Req:FireServer("today") -- the server side boots after the map, so keep asking
		end
		task.wait(2)
		local busy = lp:GetAttribute("Cinematic") or (LiveUI.snap and (LiveUI.snap.offline or 0) > 0)
		if data and not busy then
			if data.returning then
				TodayCard.open()
			end
			return
		end
	end
end)

return TodayCard
