local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RoleCheck = require(game.ServerScriptService.RoleCheck)
local roleCheckRemote = ReplicatedStorage.Remotes.RequestRoleCheck

roleCheckRemote.OnServerInvoke = function(player)
	return RoleCheck.HasAtLeast(player, "Staff")
end