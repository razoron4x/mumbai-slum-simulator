-- Dresses the Seth Billionaire palace gardens: lamps along the drive, flower beds, side fountains, trees, hedge rows.
local WLib = require(script.Parent.WLib)
local C = WLib.C

return function(folder)
	local petals = { C(255, 90, 120), C(255, 200, 60), C(250, 250, 250), C(190, 110, 240), C(255, 140, 50), C(90, 170, 255) }
	for _, s in { -1, 1 } do
		for z = -535, -650, -15 do
			WLib.box(folder, Vector3.new(0.6, 10, 0.6), CFrame.new(s * 9.5, 5, z), C(30, 30, 36), Enum.Material.Metal, { Name = "GardenLampPole" })
			local lamp = WLib.ball(folder, 2.2, CFrame.new(s * 9.5, 10.8, z), C(255, 236, 170), Enum.Material.Neon, { CanCollide = false, Name = "GardenLamp" })
			local pl = Instance.new("PointLight")
			pl.Range, pl.Brightness, pl.Color, pl.Shadows = 16, 0.9, C(255, 225, 160), false
			pl.Parent = lamp
		end
	end
	local rng = Random.new(7)
	for _, s in { -1, 1 } do
		for _, z in { -548, -572, -604, -628 } do
			local bx = s * 34
			WLib.box(folder, Vector3.new(16, 0.8, 8), CFrame.new(bx, 0.4, z), C(88, 60, 40), Enum.Material.Ground, { Name = "FlowerBed" })
			for _ = 1, 14 do
				local fx = bx + rng:NextNumber(-7, 7)
				local fz = z + rng:NextNumber(-3.4, 3.4)
				WLib.ball(folder, rng:NextNumber(1.1, 1.8), CFrame.new(fx, 1.4, fz), petals[rng:NextInteger(1, #petals)], Enum.Material.SmoothPlastic, { CanCollide = false, Name = "Flower" })
			end
		end
		WLib.cyl(folder, 1.2, 14, CFrame.new(s * 62, 0.6, -592), C(230, 225, 215), Enum.Material.Marble)
		WLib.cyl(folder, 0.8, 12, CFrame.new(s * 62, 1.3, -592), C(90, 170, 220), Enum.Material.Glass, { CanCollide = false, Transparency = 0.4 })
		WLib.cyl(folder, 5, 2, CFrame.new(s * 62, 3.5, -592), C(240, 235, 220), Enum.Material.Marble)
		WLib.ball(folder, 3, CFrame.new(s * 62, 6.4, -592), C(190, 230, 255), Enum.Material.Glass, { CanCollide = false, Transparency = 0.5 })
		for _, tz in { -545, -575, -605, -635 } do
			WLib.cyl(folder, 9, 1.6, CFrame.new(s * 92, 4.5, tz), C(110, 78, 48), Enum.Material.Wood)
			WLib.ball(folder, 12, CFrame.new(s * 92, 13, tz), C(52, 140, 62), Enum.Material.Grass, { Name = "TreeTop" })
			WLib.ball(folder, 8, CFrame.new(s * 92 + 3, 16, tz + 2), C(70, 160, 70), Enum.Material.Grass, { CanCollide = false })
		end
		for z = -545, -640, -24 do
			WLib.box(folder, Vector3.new(3, 3.2, 18), CFrame.new(s * 52, 1.6, z), C(40, 110, 50), Enum.Material.Grass)
		end
	end
end
