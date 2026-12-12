-- Wall awareness shared by server and client.
-- Walls.blocked(from, to, ignore): is a wall, building side or solid obstacle between two points?
-- Walls.solidAt(pos, ignore): is this spot inside a wall or building?
-- A "wall" is any anchored, collidable part that is tall (not ground, road, litter or a person).
local Walls = {}

local function isWallPart(p)
	if not p:IsA("BasePart") or not p.CanCollide then
		return false
	end
	local top = p.Position.Y + p.Size.Y / 2
	if top < 3.5 or p.Size.Y < 2.5 then
		return false -- ground, road, rubble, small litter
	end
	local m = p:FindFirstAncestorOfClass("Model")
	if m and m:FindFirstChildOfClass("Humanoid") then
		return false -- people
	end
	if p:IsDescendantOf(workspace.Terrain) then
		return false
	end
	return true
end
Walls.isWallPart = isWallPart

-- ignore: list of instances never counted (the player's character, the pickup's own model)
function Walls.blocked(from, to, ignore)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local list = {}
	for _, i in ignore or {} do
		table.insert(list, i)
	end
	params.FilterDescendantsInstances = list
	local dir = to - from
	if dir.Magnitude < 0.5 then
		return false
	end
	for _ = 1, 8 do
		local hit = workspace:Raycast(from, dir, params)
		if not hit then
			return false
		end
		if isWallPart(hit.Instance) then
			return true
		end
		table.insert(list, hit.Instance)
		params.FilterDescendantsInstances = list
	end
	return false
end

-- true when a standing-height box at pos (feet level) overlaps a wall
function Walls.solidAt(pos, ignore, half)
	half = half or 2.2
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore or {}
	params.MaxParts = 40
	for _, p in workspace:GetPartBoundsInBox(CFrame.new(pos + Vector3.new(0, 4.2, 0)), Vector3.new(half * 2, 5.4, half * 2), params) do
		if isWallPart(p) then
			return true
		end
	end
	return false
end

return Walls
