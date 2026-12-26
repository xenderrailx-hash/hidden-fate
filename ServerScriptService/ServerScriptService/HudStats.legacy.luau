-- ServerScriptService/HudStats: publishes saved values the HUD shows
local Players = game:GetService("Players")
local DataManager = require(script.Parent.DataManager)

while true do
	for _, player in Players:GetPlayers() do
		local account = DataManager.GetAccount(player)
		if account then for _, key in {"Yen", "HighestLevel", "LifetimeDeaths"} do player:SetAttribute(key, account[key]) end end
	end
	task.wait(1)
end
