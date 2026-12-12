-- Forwards slash commands (/give, /demo, /cash ...) to the server when the game uses TextChatService.
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Shared.Net)

if TextChatService.ChatVersion ~= Enum.ChatVersion.TextChatService then
	return {}
end

local NAMES = { "demo", "give", "cash", "tier", "level", "heal", "speed", "god", "tour", "tp", "here", "items", "help", "aura", "pet", "season", "spins" }
for _, n in NAMES do
	local c = Instance.new("TextChatCommand")
	c.Name = "MSB_" .. n
	c.PrimaryAlias = "/" .. n
	c.Parent = TextChatService
	c.Triggered:Connect(function(_, text)
		Net.Req:FireServer("chatcmd", text)
	end)
end

return {}
