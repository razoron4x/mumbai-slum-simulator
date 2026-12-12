-- The Hustle Book (J): one simple window with three tabs. Skills (pickpocket tree), Garage (scooters) and Journal.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Config = require(ReplicatedStorage.Shared.Config)
local WR = require(ReplicatedStorage.Shared.WorldRemotes)
local WorldCfg = require(ReplicatedStorage.Shared.WorldCfg)
local Kit = require(script.Parent.Kit)
local UI = require(script.Parent.UI)

local lp = Players.LocalPlayer
local C = Color3.fromRGB
local make = Kit.make
local WBook = {}

local gui = make("ScreenGui", { Name = "HustleBook", ResetOnSpawn = false, DisplayOrder = 12, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, lp:WaitForChild("PlayerGui"))
local frame, content = Kit.window(gui, { size = Vector2.new(640, 470), title = "HUSTLE BOOK", color = "orange", emoji = "📒" })
UI.register(frame)
local scaleObj = make("UIScale", { Scale = 1 }, gui)
local function fit()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scaleObj.Scale = math.clamp(math.min(vp.X / 1000, vp.Y / 620), 0.55, 1)
end
fit()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end

local data = { pts = 0, skills = {}, vehicles = {}, fish = {}, rupees = 0 }
local tab = "skills"
local panes = {}
local tabButtons = {}

local tabRow = make("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1 }, content)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, tabRow)
local body = make("Frame", { Size = UDim2.new(1, 0, 1, -48), Position = UDim2.fromOffset(0, 46), BackgroundTransparency = 1 }, content)

local refresh
local function setTab(name)
	tab = name
	for k, p in panes do
		p.Visible = k == name
	end
	for k, b in tabButtons do
		Kit.recolor(b, k == name and "green" or "dark")
	end
	refresh()
end

for i, t in { { "skills", "Pickpocket" }, { "garage", "Garage" }, { "journal", "Journal" } } do
	local b = Kit.button(tabRow, t[2], UDim2.fromOffset(150, 38), "dark", function()
		setTab(t[1])
	end)
	b.LayoutOrder = i
	tabButtons[t[1]] = b
	local p = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, body)
	panes[t[1]] = p
end

local function label(parent, text, size, pos, props)
	props = props or {}
	props.Size, props.Position, props.Text = size, pos, text
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	props.TextWrapped = true
	local l = Kit.text(parent, props)
	return l
end

-- ===== skills =====
local skillList = Kit.scroller(panes.skills, UDim2.new(1, 0, 1, -34), UDim2.fromOffset(0, 34), nil, 6)
local ptsLabel = label(panes.skills, "", UDim2.new(1, 0, 0, 30), UDim2.fromOffset(4, 0), { TextSize = 20, Outline = 2.5 })
local function buildSkills()
	Kit.clear(skillList)
	ptsLabel.Text = ("Skill points: %d   (lift 3 wallets with Z for 1 point)   Wallets lifted: %d"):format(data.pts or 0, data.picked or 0)
	for i, s in WorldCfg.Skills do
		local lv = data.skills[s.id] or 0
		local row = Kit.row(skillList, UDim2.new(1, -8, 0, 62))
		row.LayoutOrder = i
		label(row, s.name .. "  (" .. lv .. "/" .. s.max .. ")", UDim2.new(1, -120, 0, 24), UDim2.fromOffset(12, 4), { TextSize = 20, TextColor3 = C(255, 226, 120) })
		label(row, s.desc .. "  " .. s.per, UDim2.new(1, -120, 0, 30), UDim2.fromOffset(12, 28), { TextSize = 13, Font = Kit.BODY, Outline = 1.5 })
		local b = Kit.button(row, lv >= s.max and "MAX" or "+1", UDim2.fromOffset(84, 42), lv >= s.max and "grey" or ((data.pts or 0) > 0 and "green" or "dark"), function()
			WR.SkillBuy:FireServer(s.id)
		end)
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, -10, 0.5, 0)
	end
end

-- ===== garage =====
local garageList = Kit.scroller(panes.garage, UDim2.new(1, 0, 1, -30), UDim2.fromOffset(0, 30), nil, 6)
local garageHead = label(panes.garage, "", UDim2.new(1, 0, 0, 28), UDim2.fromOffset(4, 0), { TextSize = 17, Outline = 2 })
local function buildGarage()
	Kit.clear(garageList)
	garageHead.Text = "Buy at Scooter Seth's shop near the plaza. Ride: W/A/S/D, honk with B (zigzag past walkers for tips)."
	for i, v in WorldCfg.Vehicles do
		local owned = data.vehicles[v.id]
		local row = Kit.row(garageList, UDim2.new(1, -8, 0, 62))
		row.LayoutOrder = i
		local swatch = make("Frame", { Size = UDim2.fromOffset(14, 46), Position = UDim2.fromOffset(10, 8), BackgroundColor3 = v.color, BorderSizePixel = 0 }, row)
		Kit.corner(swatch, 5)
		label(row, v.name, UDim2.new(1, -250, 0, 24), UDim2.fromOffset(32, 4), { TextSize = 20, TextColor3 = C(255, 226, 120) })
		label(row, v.blurb .. "  Top speed " .. v.speed, UDim2.new(1, -250, 0, 28), UDim2.fromOffset(32, 28), { TextSize = 13, Font = Kit.BODY, Outline = 1.5 })
		local bar, fill = Kit.bar(row, UDim2.fromOffset(80, 12), "orange")
		bar.Position = UDim2.new(1, -210, 0.5, -6)
		fill.Size = UDim2.fromScale(math.clamp(v.speed / 90, 0.1, 1), 1)
		local b
		if owned then
			b = Kit.button(row, "RIDE", UDim2.fromOffset(100, 42), "green", function()
				WR.VehicleSpawn:FireServer(v.id)
				frame.Visible = false
			end)
		else
			b = Kit.button(row, "Rs " .. UI.commas(v.cost), UDim2.fromOffset(100, 42), (data.rupees or 0) >= v.cost and "yellow" or "dark", function()
				WR.VehicleBuy:FireServer(v.id)
			end)
		end
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, -10, 0.5, 0)
	end
end

-- ===== journal =====
local journalList = Kit.scroller(panes.journal, UDim2.fromScale(1, 1), nil, nil, 4)
local function line(text, color)
	local r = Kit.row(journalList, UDim2.new(1, -8, 0, 32))
	label(r, text, UDim2.new(1, -16, 1, 0), UDim2.fromOffset(10, 0), { TextSize = 16, Font = Kit.BODY, TextColor3 = color or C(255, 255, 255), Outline = 2 })
end
local WEATHER = { clear = "Clear skies", monsoon = "MONSOON", smog = "Smog day", heat = "Heat wave" }
local function buildJournal()
	Kit.clear(journalList)
	line("Weather: " .. (WEATHER[data.weather or "clear"] or "Clear") .. "   Time: " .. string.format("%02d:%02d", math.floor(data.hour or 12), math.floor(((data.hour or 12) % 1) * 60)), C(150, 220, 255))
	line("Train chai cups sold: " .. (data.chai or 0))
	line("Secret alleys found: " .. (data.secrets or 0) .. " of 3")
	local g = data.gala or 0
	line("Chapter 3 (The Gala): " .. (g >= 99 and "complete" or (g == 0 and "not started (talk to Butler Bhatt)" or ("in progress, step " .. g))), C(255, 226, 120))
	local any = false
	for id, n in data.fish or {} do
		any = true
		local def = Config.Items[id]
		line(("Fish log: %s x%d"):format(def and def.name or id, n), def and Config.Rarities[def.rarity].color or nil)
	end
	if not any then
		line("Fish log: nothing yet. Look for wooden docks along Goods River.", C(180, 190, 220))
	end
end

function refresh()
	if tab == "skills" then
		buildSkills()
	elseif tab == "garage" then
		buildGarage()
	else
		buildJournal()
	end
end

WR.Book.OnClientEvent:Connect(function(a, b)
	if type(a) == "table" then
		data = a
		if frame.Visible then
			refresh()
		end
	elseif a == "open" then
		frame.Visible = true
		setTab(b or tab)
	end
end)

local function toggle()
	frame.Visible = not frame.Visible
	if frame.Visible then
		WR.BookOpen:FireServer()
		setTab(tab)
	end
end
pcall(function()
	UI.addAction("Hustle (J)", toggle, "orange")
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.J then
		toggle()
	end
end)
setTab("skills")
frame.Visible = false

return WBook
