-- Remotes for the world/story/humor features (train, weather, vehicles, fishing, pickpocket, story, voice lines).
-- Kept in their own folder so this file never conflicts with Remotes.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = {
	-- server -> client
	"Weather", -- (kind, data...) kind: state | lightning | flood
	"Train", -- (kind, data) kind: board | leave | tc | hit | warn | ticket
	"Toast", -- (text, colorName) small banner
	"Bubble", -- (model, text, sticker) comic speech bubble over any model
	"Voice", -- (kind, model) funny voice line trigger
	"Fishing", -- (kind, data) kind: bite | result
	"Book", -- (data) Hustle Book contents (skills, garage, journal)
	"Cine", -- (kind, data) story cinematics / chapter cards
	"Pose", -- (model) influencer snap flash
	"Combo", -- (n, label) chai rush combo counter
	"Lottery", -- (kind, data)
	-- client -> server
	"Pickpocket", "SkillBuy", "VehicleSpawn", "VehicleBuy", "Honk", "FishCast", "FishReel", "BookOpen", "TrainAction", "GalaChoice",
}

local isServer = RunService:IsServer()
local folder: Folder
if isServer then
	folder = Instance.new("Folder")
	folder.Name = "WorldRemotes"
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild("WorldRemotes") :: Folder
end

local Remotes: { [string]: RemoteEvent } = {}
for _, name in NAMES do
	if isServer then
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = folder
		Remotes[name] = r
	else
		Remotes[name] = folder:WaitForChild(name) :: RemoteEvent
	end
end

return Remotes
