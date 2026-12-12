-- Chat command bridge. Legacy chat fires player.Chatted; the new TextChatService does not, so the client
-- (ChatCmds.luau) registers TextChatCommands and forwards the text here over Net.Req "chatcmd".
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Shared.Net)

local ChatCmd = {}
local listeners = {} -- [player] = { fn, ... }

function ChatCmd.hook(player, fn)
	player.Chatted:Connect(fn)
	listeners[player] = listeners[player] or {}
	table.insert(listeners[player], fn)
end

Net.handlers["chatcmd"] = function(player, msg)
	if type(msg) ~= "string" or #msg > 200 or string.sub(msg, 1, 1) ~= "/" then
		return
	end
	for _, fn in listeners[player] or {} do
		task.spawn(fn, msg)
	end
end

game:GetService("Players").PlayerRemoving:Connect(function(p)
	listeners[p] = nil
end)

return ChatCmd
