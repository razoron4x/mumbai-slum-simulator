-- Distance culling for lights and particle emitters (client only, nothing is replicated).
-- The slum has ~1200 point lights and ~250 emitters spread over the whole map; with streaming the client holds all of
-- them, but only the ones near the camera can be seen. Everything beyond the radius is switched off and comes back when
-- you walk close. Work is sliced over many frames so the culler itself never causes a hitch.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Quality = require(script.Parent.Quality)

local Cull = {}

local LIGHT_R = { [1] = 70, [2] = 100, [3] = 140 }
local EMITTER_R = { [1] = 80, [2] = 120, [3] = 170 }
local SLICE = 150 -- instances re-checked per step

local items = {} -- array of { inst = Light|ParticleEmitter, light = bool, off = bool }
local index = setmetatable({}, { __mode = "k" })
local pending = {}

local function track(d)
	if index[d] then
		return
	end
	local isLight = d:IsA("Light")
	if not isLight and not d:IsA("ParticleEmitter") then
		return
	end
	local e = { inst = d, light = isLight, off = false }
	index[d] = e
	table.insert(items, e)
end

local function posOf(inst)
	local p = inst.Parent
	if not p then
		return nil
	end
	if p:IsA("BasePart") then
		return p.Position
	elseif p:IsA("Attachment") then
		return p.WorldPosition
	end
	return nil
end

function Cull.start()
	task.spawn(function()
		for i, d in Workspace:GetDescendants() do
			track(d)
			if i % 20000 == 0 then
				task.wait()
			end
		end
		Workspace.DescendantAdded:Connect(function(d)
			if d:IsA("Light") or d:IsA("ParticleEmitter") then
				table.insert(pending, d)
			end
		end)
		local cursor = 1
		while true do
			task.wait(0.1)
			for i = #pending, 1, -1 do
				track(pending[i])
				pending[i] = nil
			end
			local cam = Workspace.CurrentCamera
			if cam and #items > 0 then
				local cpos = cam.CFrame.Position
				local tier = Quality.tier
				local lr, er = LIGHT_R[tier] or 100, EMITTER_R[tier] or 120
				for _ = 1, math.min(SLICE, #items) do
					if cursor > #items then
						cursor = 1
					end
					local e = items[cursor]
					local inst = e.inst
					if not inst.Parent then
						-- gone: swap-remove
						items[cursor] = items[#items]
						items[#items] = nil
						index[inst] = nil
					else
						local pos = posOf(inst)
						if pos then
							local r = e.light and lr or er
							local far = (pos - cpos).Magnitude > r
							if far and not e.off and inst.Enabled then
								e.off = true
								inst.Enabled = false
							elseif not far and e.off then
								e.off = false
								inst.Enabled = true
							end
						end
						cursor += 1
					end
				end
			end
		end
	end)
end

return Cull
