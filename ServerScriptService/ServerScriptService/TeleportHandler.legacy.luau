local TeleportService = game:GetService("TeleportService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlaceIds = require(game.ServerScriptService.PlaceIds)
local RoleCheck = require(game.ServerScriptService.RoleCheck)

local teleportRemote = ReplicatedStorage.Remotes.TeleportToWorld

local STAFF_GATED_DESTINATIONS = {
	StaffServer = true,
}

local COOLDOWN = 5
local lastRequest = {}

Players.PlayerRemoving:Connect(function(player)
	lastRequest[player] = nil
end)

teleportRemote.OnServerEvent:Connect(function(player, destinationName)
	if typeof(destinationName) ~= "string" then return end

	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < COOLDOWN then return end
	lastRequest[player] = now

	local placeId = PlaceIds[destinationName]
	if not placeId then
		warn("Unknown destination: " .. tostring(destinationName))
		return
	end

	if STAFF_GATED_DESTINATIONS[destinationName] and not RoleCheck.HasAtLeast(player, "Staff") then
		warn(player.Name .. " tried to enter StaffServer without permission")
		return
	end

	local ok, err = pcall(function()
		TeleportService:TeleportAsync(placeId, {player})
	end)
	if not ok then
		warn("Teleport failed for " .. player.Name .. ": " .. tostring(err))
	end
end)