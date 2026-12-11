-- Modern look: Future-style lighting stack, sunset sky tint, post effects and shadow quality.
-- (Lighting.Technology = Future is set in default.project.json; scripts cannot set it.)
-- Runs after Map/Neighborhood so it has the final say on mood.
local Lighting = game:GetService("Lighting")

local Visuals = {}

local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function effect(class, name, props)
	local e = Lighting:FindFirstChild(name)
	if e and e.ClassName ~= class then
		e:Destroy()
		e = nil
	end
	if not e then
		e = Instance.new(class)
		e.Name = name
		e.Parent = Lighting
	end
	for k, v in props do
		e[k] = v
	end
	return e
end

function Visuals.init()
	-- streaming radii (Rojo can't apply these; scripts may or may not be allowed: if the Output shows a
	-- warning, set Workspace.StreamingMinRadius = 96 and StreamingTargetRadius = 320 once in Studio)
	for prop, val in { StreamingMinRadius = 96, StreamingTargetRadius = 320 } do
		local ok, err = pcall(function()
			workspace[prop] = val
		end)
		if not ok then
			warn("[Visuals] could not set Workspace." .. prop .. " from script (set it once in Studio): " .. tostring(err))
		end
	end
	-- golden-hour sun through smog: low, warm, soft long shadows
	Lighting.ClockTime = 16.6
	Lighting.GeographicLatitude = 19 -- Mumbai
	Lighting.Brightness = 3
	Lighting.ColorShift_Top = C(255, 214, 160)
	Lighting.ColorShift_Bottom = C(120, 90, 70)
	Lighting.Ambient = C(86, 74, 70)
	Lighting.OutdoorAmbient = C(120, 105, 98)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.ShadowSoftness = 0.35
	Lighting.GlobalShadows = true
	pcall(function()
		Lighting.ExposureCompensation = 0.25
	end)
	Lighting.FogStart = 50
	Lighting.FogEnd = 520
	Lighting.FogColor = C(214, 176, 132)

	effect("Atmosphere", "Atmosphere", {
		Density = 0.52,
		Offset = 0.3,
		Color = C(222, 186, 140),
		Decay = C(158, 108, 72),
		Glare = 0.35,
		Haze = 3.4,
	})
	effect("ColorCorrectionEffect", "HazeTint", {
		TintColor = C(255, 238, 214),
		Saturation = -0.04, -- dull and grimy, the bazaar was far too cheerful
		Contrast = 0.12,
		Brightness = 0.02,
	})
	effect("BloomEffect", "SmogBloom", { Intensity = 0.55, Size = 38, Threshold = 1.1 })
	effect("SunRaysEffect", "GoldenRays", { Intensity = 0.12, Spread = 0.8 })
	effect("DepthOfFieldEffect", "FarBlur", { FarIntensity = 0.12, FocusDistance = 90, InFocusRadius = 80, NearIntensity = 0 })

	-- procedural sky if none exists (keeps the default gradient look but with a warm sun disc)
	local sky = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
	sky.SunAngularSize = 14
	sky.MoonAngularSize = 8
	sky.StarCount = 0
	sky.Parent = Lighting
end

return Visuals
