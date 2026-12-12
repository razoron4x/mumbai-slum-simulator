-- Every player's aura tier (attribute AuraTier, set by the server) shows as a body aura on their character.
local Players = game:GetService("Players")
local Aura = require(script.Parent.Aura)

local worn = {} -- [Player] = { aura, tier, char }

local function refresh(pl)
	local tier = pl:GetAttribute("AuraOn") == true and (pl:GetAttribute("AuraTier") or 0) or 0 -- only visible while switched on
	local char = pl.Character
	local cur = worn[pl]
	if cur and (cur.tier ~= tier or cur.char ~= char or not char or not char.Parent) then
		pcall(function()
			cur.aura:destroy(0.3)
		end)
		worn[pl] = nil
	end
	if tier >= 1 and char and char.Parent and not worn[pl] and char:FindFirstChild("HumanoidRootPart") then
		local ok, a = pcall(Aura.attach, char, tier, 0.45 + 0.1 * tier)
		if ok and a then
			worn[pl] = { aura = a, tier = tier, char = char }
		end
	end
end

local function watch(pl)
	pl:GetAttributeChangedSignal("AuraTier"):Connect(function()
		refresh(pl)
	end)
	pl:GetAttributeChangedSignal("AuraOn"):Connect(function()
		refresh(pl)
	end)
	pl.CharacterAdded:Connect(function()
		task.wait(1)
		refresh(pl)
	end)
	refresh(pl)
end
for _, pl in Players:GetPlayers() do
	watch(pl)
end
Players.PlayerAdded:Connect(watch)
Players.PlayerRemoving:Connect(function(pl)
	local cur = worn[pl]
	if cur then
		pcall(function()
			cur.aura:destroy(0.2)
		end)
	end
	worn[pl] = nil
end)

return {}
