-- Client entry for the world/story/humor features. Each module loads in its own pcall so one error never
-- takes the others (or the core game) down.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
ReplicatedStorage:WaitForChild("WorldRemotes")
task.wait(2) -- let the main client finish building its HUD first (UI.addAction targets)

for _, name in { "WHud", "WWeatherFx", "WCine", "WBook", "WPlay" } do
	local ok, err = pcall(function()
		require(script.Parent[name])
	end)
	if not ok then
		warn("[World:" .. name .. "] failed to load: " .. tostring(err))
	end
end
