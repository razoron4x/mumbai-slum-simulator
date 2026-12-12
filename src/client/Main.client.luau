-- Client entry: hooks remotes to the UI, handles input (chappal throw) and prompt visibility.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local R = require(ReplicatedStorage.Shared.Remotes)
local UI = require(script.Parent.UI)
require(script.Parent.Sway).start()
require(script.Parent.River).start()
require(script.Parent.Quality).start()
require(script.Parent.Anim).start()

-- Live systems (pets, shop, season, social). Each loads on its own so one failure can't take the others down.
task.spawn(function()
	for _, name in { "PetRig", "LiveUI", "LivePets", "LiveShop", "LiveSeason", "LiveSocial", "LiveTrade", "LiveInbox", "Tags" } do
		local ok, err = pcall(function()
			require(script.Parent[name])
		end)
		if not ok then
			warn("[Live] " .. name .. ": " .. tostring(err))
		end
	end
	task.wait(1)
	require(ReplicatedStorage.Shared.Net).Req:FireServer("sync")
end)

local lp = Players.LocalPlayer
local camera = workspace.CurrentCamera
local mouse = lp:GetMouse()

R.StateUpdate.OnClientEvent:Connect(UI.setState)
R.Notify.OnClientEvent:Connect(UI.notify)
R.LootReveal.OnClientEvent:Connect(UI.reveal)
R.Announce.OnClientEvent:Connect(UI.announce)
R.Objective.OnClientEvent:Connect(UI.setObjective)
R.Payout.OnClientEvent:Connect(UI.payout)
R.Alarm.OnClientEvent:Connect(UI.alarm)
R.Stunned.OnClientEvent:Connect(UI.stunned)
R.TradeOffer.OnClientEvent:Connect(UI.tradeOffer)
R.Glowup.OnClientEvent:Connect(function(title)
	UI.confetti(140)
	UI.notify("✨ GLOW UP! You are now " .. title, Color3.fromRGB(255, 215, 90))
end)

-- Chappal: F key (or the button). Aims at the mouse; on touch devices aims where the camera looks.
local function throwChappal(useCameraAim, kind)
	local target
	if useCameraAim or (UserInputService.TouchEnabled and not UserInputService.MouseEnabled) then
		local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		if not hrp then
			return
		end
		target = hrp.Position + camera.CFrame.LookVector * 80
	else
		target = mouse.Hit.Position
	end
	R.ThrowChappal:FireServer(target, kind)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.F then
		throwChappal(false, "chappal")
	elseif not processed and input.KeyCode == Enum.KeyCode.G then
		throwChappal(false, "puri")
	elseif not processed and input.KeyCode == Enum.KeyCode.Q then
		R.Melee:FireServer(mouse.Hit.Position)
	elseif not processed and input.KeyCode == Enum.KeyCode.T then
		throwChappal(false, "butter")
	elseif not processed and input.KeyCode == Enum.KeyCode.P then
		R.Meditate:FireServer()
	elseif not processed and input.KeyCode == Enum.KeyCode.One then
		R.UseAbility:FireServer()
	end
end)
UI.addAction("👊\nQ Strike", function()
	R.Melee:FireServer(mouse.Hit.Position)
end, Color3.fromRGB(150, 50, 40))
UI.addAction("🧘\nMeditate (P)", function()
	R.Meditate:FireServer()
end, Color3.fromRGB(190, 110, 30))
UI.addAction("⚡\n1 Ability", function()
	R.UseAbility:FireServer()
end, Color3.fromRGB(110, 60, 170))
UI.addAction("🍗\nT Butter", function()
	throwChappal(true, "butter")
end)
UI.onPress(UI.chappalButton, function()
	throwChappal(true, "chappal")
end)
UI.onPress(UI.puriButton, function()
	throwChappal(true, "puri")
end)

-- Hide prompts that aren't meant for this player (owner-only vs thief-only).
local function applyPrompt(prompt)
	if not prompt:IsA("ProximityPrompt") then
		return
	end
	local function update()
		local role = prompt:GetAttribute("Role")
		if not role then
			return
		end
		local isOwner = prompt:GetAttribute("OwnerId") == lp.UserId
		prompt.Enabled = (role == "Owner") == isOwner
	end
	update()
	prompt:GetAttributeChangedSignal("Role"):Connect(update)
	prompt:GetAttributeChangedSignal("OwnerId"):Connect(update)
end
for _, d in workspace:GetDescendants() do
	applyPrompt(d)
end
workspace.DescendantAdded:Connect(applyPrompt)

-- Progression UI (inventory vault/skills, spins, dialog, pointer). Loaded last and protected so a UI
-- error can never take the core controls down with it.
for _, name in { "Panels", "Minimap", "Vitals", "Sprint", "Phone", "Fighting", "Signs", "DemoFx", "PickupGuard", "Ride", "AuraWear", "Intro" } do
	local ok, err = pcall(function()
		require(script.Parent[name])
	end)
	if not ok then
		warn("[" .. name .. "] failed to load: " .. tostring(err))
	end
end
