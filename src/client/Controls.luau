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

local humanoids, scanAt = {}, -10

-- nearest living non-player humanoid inside a cone in front of the camera
local function nearestEnemy(maxDist, minDot)
	local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	local cam = workspace.CurrentCamera
	if not hrp then
		return nil
	end
	local look = cam.CFrame.LookVector
	look = Vector3.new(look.X, 0, look.Z)
	look = look.Magnitude > 0 and look.Unit or hrp.CFrame.LookVector
	local best, bestScore
	-- the humanoid list is rebuilt at most every 3 seconds (streaming keeps the scan small)
	if os.clock() - scanAt > 3 then
		scanAt = os.clock()
		table.clear(humanoids)
		for _, h in workspace:GetDescendants() do
			if h:IsA("Humanoid") then
				table.insert(humanoids, h)
			end
		end
	end
	for _, h in humanoids do
		if h.Parent and h.Health > 0 and h.Parent ~= lp.Character and h.Parent:IsA("Model") and not Players:GetPlayerFromCharacter(h.Parent) then
			local root = h.Parent:FindFirstChild("HumanoidRootPart") or h.Parent:FindFirstChild("Torso")
			if root then
				local off = root.Position - hrp.Position
				local dist = Vector3.new(off.X, 0, off.Z).Magnitude
				if dist < maxDist and dist > 0.5 then
					local dot = Vector3.new(off.X, 0, off.Z).Unit:Dot(look)
					if dot > minDot then
						local score = dist * (2 - dot)
						if not bestScore or score < bestScore then
							best, bestScore = root, score
						end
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
