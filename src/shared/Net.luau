-- Two RemoteEvents for the "Live" feature set (pets, shop, season, social). Using one pair keeps Remotes.luau untouched.
-- Server -> client: Net.Push:FireClient(player, topic, payload)   Client -> server: Net.Req:FireServer(topic, ...)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local folder
if RunService:IsServer() then
	folder = ReplicatedStorage:FindFirstChild("LiveNet")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "LiveNet"
		for _, n in { "Push", "Req" } do
			local r = Instance.new("RemoteEvent")
			r.Name = n
			r.Parent = folder
		end
		folder.Parent = ReplicatedStorage
	end
else
	folder = ReplicatedStorage:WaitForChild("LiveNet")
end

local Net = {}
Net.Push = folder:WaitForChild("Push") :: RemoteEvent
Net.Req = folder:WaitForChild("Req") :: RemoteEvent

-- server: simple handler table, one OnServerEvent for everything. handlers[topic] = function(player, ...)
if RunService:IsServer() then
	Net.handlers = {}
	local last = {}
	Net.Req.OnServerEvent:Connect(function(player, topic, ...)
		if type(topic) ~= "string" then
			return
		end
		local h = Net.handlers[topic]
		if not h then
			return
		end
		-- soft rate limit: 12 requests/second per player
		local now = os.clock()
		local b = last[player] or { t = now, n = 0 }
		if now - b.t > 1 then
			b.t, b.n = now, 0
		end
		b.n += 1
		last[player] = b
		if b.n > 12 then
			return
		end
		local ok, err = pcall(h, player, ...)
		if not ok then
			warn("[Net] " .. topic .. ": " .. tostring(err))
		end
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
	function Net.on(topic, fn)
		Net.handlers[topic] = fn
	end
	function Net.push(player, topic, payload)
		Net.Push:FireClient(player, topic, payload)
	end
	function Net.pushAll(topic, payload)
		Net.Push:FireAllClients(topic, payload)
	end
end

return Net
