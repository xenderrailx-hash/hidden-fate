-- ServerScriptService/DataLoader (Script)
-- Loads account data on join, autosaves, saves on leave and on server shutdown.
local Players = game:GetService("Players")
local DataManager = require(script.Parent.DataManager)

local AUTOSAVE_INTERVAL = 60

local function onPlayerAdded(player)
	local data = DataManager.LoadAccount(player)
	if not data then
		player:Kick("Your data could not be loaded, so you were removed to protect your progress. Please rejoin.")
		return
	end
	-- Player left while their data was loading: save and release right away
	if player.Parent ~= Players then
		DataManager.SaveAccount(player, true)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	DataManager.SaveAccount(player, true)
end)

task.spawn(function()
	while true do
		task.wait(AUTOSAVE_INTERVAL)
		for _, player in Players:GetPlayers() do
			task.spawn(DataManager.SaveAccount, player, false)
		end
	end
end)

game:BindToClose(function()
	local pending = 0
	for _, player in Players:GetPlayers() do
		pending += 1
		task.spawn(function()
			DataManager.SaveAccount(player, true)
			pending -= 1
		end)
	end
	while pending > 0 do
		task.wait()
	end
end)
