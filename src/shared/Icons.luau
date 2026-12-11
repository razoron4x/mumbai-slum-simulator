-- Designed icon art. Key format is "<kind>:<key>", e.g. "style:kalari", "item:golden_mango", "ability:fireball".
-- Paste uploaded image asset ids here ("rbxassetid://123456"). Anything missing falls back to a
-- hand-built tile with the emoji, so the game keeps working while art is added piece by piece.
local Icons = {}

Icons.ids = {
	-- ["style:kalari"] = "rbxassetid://0",
}

function Icons.get(key)
	if not key then
		return nil
	end
	local id = Icons.ids[key]
	if id and id ~= "" and id ~= "rbxassetid://0" then
		return id
	end
	return nil
end

return Icons
