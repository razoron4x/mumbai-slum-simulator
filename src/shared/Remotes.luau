-- Creates (server) or waits for (client) every RemoteEvent the game uses.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = {
	-- server -> client
	"StateUpdate", "Notify", "LootReveal", "Announce", "Objective", "Payout",
	"Glowup", "Stunned", "Alarm", "TradeOffer", "LevelUp", "SpinResult", "OpenPanel", "ShowCreator", "Wardrobe", "Pointer", "Dialog", "AQI", "StoryJournal", "Zone", "MapData", "MarketData", "Stamina", "Safe", "Meditating", "Tour", "Ride", "Demo",
	-- client -> server
	"SellItem", "Eat", "ThrowChappal", "TradeSend", "TradeReply", "VaultMove", "Melee", "CreateCharacter", "BuyClothes", "EquipClothes", "EquipStyle", "Spin", "DialogChoice", "SetMeleeAim", "Rebirth", "SpendPoint", "Shutter", "UseAbility", "EquipAbility", "HireCrew", "MarketList", "MarketBuy", "MarketCancel", "MarketOpen", "Sprint", "Quality", "Meditate", "PhoneOrder", "CombatFx", "Block", "IntroDone",
	-- settings, tips, collection, favourites (Prefs.luau)
	"MetaSync", "SetPref", "TipSeen", "ClaimSet", "ToggleFav", "SellCommons", "CollectionNew",
}

local isServer = RunService:IsServer()
local folder: Folder
if isServer then
	folder = Instance.new("Folder")
	folder.Name = "Remotes"
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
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
