-- ServerScriptService/CharacterSetup (Script)
-- Every player uses the custom R6 StarterCharacter and spawns with a random-but-stable look.
-- CustomizationHandler then re-applies what the player saved, once their data has loaded.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Outfits = require(ReplicatedStorage.Modules.CharacterOutfits)

local function setup(player, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then return end
	character:WaitForChild("Body Colors", 10)
	Outfits.ApplyLook(character, Outfits.ForPlayer(player.UserId))
end

local function onPlayerAdded(player)
	player.CharacterAdded:Connect(function(character)
		setup(player, character)
	end)
	if player.Character then
		task.spawn(setup, player, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end
