-- Mobile and controller help: aim assist for strikes and throws, gamepad bindings, bigger thumb buttons.
--   Controls.aim()  -> world point to strike or throw at (mouse on PC, nearest enemy in front on touch / gamepad)
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Prefs = require(script.Parent.Prefs)

local lp = Players.LocalPlayer
local mouse = lp:GetMouse()
local Controls = {}

Controls.touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
Controls.pad = UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled

-- Nearest NPC to throw at. Thieves and thugs (models flagged Hittable / Fightable) win over ordinary pedestrians, so a
-- chappal aimed with the button goes at the pickpocket, not at whoever is closest in the crowd.
local overlap = OverlapParams.new()
overlap.MaxParts = 600
local function nearbyNpcs(pos, radius, priorityOnly)
	local seen, out = {}, {}
	if priorityOnly then
		-- the crowd can hold more than the spatial query cap, so look straight at the flagged models
		for _, model in workspace:GetChildren() do
			if model:IsA("Model") and (model:GetAttribute("Hittable") or model:GetAttribute("Fightable")) then
				local h = model:FindFirstChildOfClass("Humanoid")
				if h and h.Health > 0 and model ~= lp.Character then
					table.insert(out, model)
				end
			end
		end
		return out
	end
	for _, part in workspace:GetPartBoundsInRadius(pos, radius, overlap) do
		local model = part.Parent
		if model and model:IsA("Model") and not seen[model] then
			seen[model] = true
			local h = model:FindFirstChildOfClass("Humanoid")
			if h and h.Health > 0 and model ~= lp.Character and not Players:GetPlayerFromCharacter(model) then
				table.insert(out, model)
			end
		end
	end
	return out
end

local function nearestEnemy(maxDist, minDot, priorityOnly)
	local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	local cam = workspace.CurrentCamera
	if not hrp then
		return nil
	end
	local look = cam.CFrame.LookVector
	look = Vector3.new(look.X, 0, look.Z)
	look = look.Magnitude > 0 and look.Unit or hrp.CFrame.LookVector
	local best, bestScore
	for _, model in nearbyNpcs(hrp.Position, maxDist, priorityOnly) do
		local root = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso")
		if root then
			local priority = model:GetAttribute("Hittable") or model:GetAttribute("Fightable")
			if priorityOnly and not priority then
				continue
			end
			local off = root.Position - hrp.Position
			local flat = Vector3.new(off.X, 0, off.Z)
			local dist = flat.Magnitude
			if dist < maxDist and dist > 0.5 then
				local dot = flat.Unit:Dot(look)
				if dot > (priorityOnly and -2 or priority and -0.3 or minDot) then
					local score = dist * (2 - dot) * (priority and 0.05 or 1)
					if not bestScore or score < bestScore then
						best, bestScore = root, score
					end
				end
			end
		end
	end
	return best
end
function Controls.aim(useCameraAim)
	local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	local assist = Prefs.get("aim")
	local noMouse = Controls.touch or Controls.pad or useCameraAim
	-- a live thief / thug in front of you always gets the throw, even with the mouse parked on a hotbar button
	if hrp then
		local t = nearestEnemy(70, 0.0, true)
		if t then
			return t.Position
		end
	end
	if assist and noMouse then
		local e = nearestEnemy(60, 0.35)
		if e then
			return e.Position
		end
	end
	if noMouse and hrp then
		return hrp.Position + workspace.CurrentCamera.CFrame.LookVector * 80
	end
	return mouse.Hit.Position
end

-- gamepad: X chappal, Y ability, R1 strike, B puri, R2 butter, L2 meditate
function Controls.bindPad(handlers)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local fn = handlers[input.KeyCode]
		if fn then
			fn()
		end
	end)
end

return Controls
