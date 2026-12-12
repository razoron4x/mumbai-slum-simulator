-- Studio-only frame-time probe. Prints average / worst Heartbeat dt, FPS, instance count and NPC count every 10 s
-- so before/after numbers can be compared. Does nothing in a live server.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return
end
local Stats = game:GetService("Stats")

local sum, n, worst = 0, 0, 0
RunService.Heartbeat:Connect(function(dt)
	sum += dt
	n += 1
	if dt > worst then
		worst = dt
	end
end)

task.wait(15) -- let the world build first
while true do
	task.wait(10)
	local npcs = 0
	for _, m in game:GetService("CollectionService"):GetTagged("ActNpc") do
		npcs += 1
	end
	print(string.format("[PerfProbe] avg %.1f ms (%.0f fps) | worst %.0f ms | instances %d | active NPCs %d | memory %.0f MB",
		sum / math.max(n, 1) * 1000, n / math.max(sum, 0.001), worst * 1000,
		Stats.InstanceCount, npcs, Stats:GetTotalMemoryUsageMb()))
	sum, n, worst = 0, 0, 0
end
