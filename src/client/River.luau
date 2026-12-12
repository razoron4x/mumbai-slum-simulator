-- Goods River current: the server marks a character that is in the water with a RiverDir attribute; we shove the local
-- player downstream (so walking upstream is a slog), smoothly because the client owns its own character.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local River = {}

function River.start()
	local player = Players.LocalPlayer
	RunService.Heartbeat:Connect(function(dt)
		local char = player.Character
		local dir = char and char:GetAttribute("RiverDir")
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if dir and hrp then
			local v = hrp.AssemblyLinearVelocity
			local along = v.X * dir.X + v.Z * dir.Z
			if along < 11 then
				hrp.AssemblyLinearVelocity = v + Vector3.new(dir.X, 0, dir.Z) * (60 * dt)
			end
		end
	end)
end

return River
