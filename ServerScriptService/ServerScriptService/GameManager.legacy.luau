local Players = game:GetService("Players")
local DataManager = require(game.ServerScriptService.DataManager)

local GameManager = {}
local ActiveRuns = {}

local function startNewRun(player)
	ActiveRuns[player.UserId] = {
		Village = ActiveRuns[player.UserId] and ActiveRuns[player.UserId].Village or nil,
		Level = 1,
		SpawnTime = os.time(),
	}
end

function GameManager.HandleDeath(player)
	local run = ActiveRuns[player.UserId]
	if not run then return end

	print(player.Name .. " has died. Run ended at level " .. run.Level)

	-- Account-wide stats survive death (forgiving permadeath)
	local account = DataManager.GetAccount(player)
	if account then
		account.LifetimeDeaths += 1
		if run.Level > account.HighestLevel then
			account.HighestLevel = run.Level
		end
	end

	task.wait(2)
	if player.Parent ~= Players then return end -- left during the wait
	startNewRun(player)
	player:LoadCharacter()
end

local function onCharacterAdded(player, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then return end
	humanoid.Died:Connect(function()
		GameManager.HandleDeath(player)
	end)
end

local function onPlayerAdded(player)
	startNewRun(player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	-- The character may already exist if the player joined before this script started
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	ActiveRuns[player.UserId] = nil
end)

return GameManager