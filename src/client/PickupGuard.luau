-- Press-E pickups (bags, junk piles, bins, knives, stashes) can't be grabbed through walls:
-- while a wall is between you and the pickup, its prompt is shut off locally.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Walls = require(ReplicatedStorage.Shared.Walls)

local lp = Players.LocalPlayer
local tracked = {}

local function track(d)
	if d:IsA("ProximityPrompt") and d:GetAttribute("Pickup") then
		tracked[d] = true
	end
end
for _, d in workspace:GetDescendants() do
	track(d)
end
workspace.DescendantAdded:Connect(track)
workspace.DescendantRemoving:Connect(function(d)
	tracked[d] = nil
end)

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.15 then
		return
	end
	acc = 0
	local char = lp.Character
	local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
	if not head then
		return
	end
	for pp in tracked do
		local part = pp.Parent
		if not part or not part:IsA("BasePart") then
			tracked[pp] = nil
			continue
		end
		local dist = pp:GetAttribute("Dist") or 10
		local to = part.Position + Vector3.new(0, 1.2, 0)
		if (to - head.Position).Magnitude < dist + 6 then
			local ignore = { char }
			local model = part:FindFirstAncestorOfClass("Model")
			if model then
				table.insert(ignore, model)
			end
			local blocked = Walls.blocked(head.Position, to, ignore)
			local want = blocked and 0 or dist
			if pp.MaxActivationDistance ~= want then
				pp.MaxActivationDistance = want
			end
		end
	end
end)

return {}
