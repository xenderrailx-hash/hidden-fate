-- ServerScriptService/RoleCheck.lua (ModuleScript)
local RoleCheck = {}

local GROUP_ID = 217093455 -- replace with your real group ID

local RANKS = {
	Wave = 10,
	Tester = 20,
	Balancer = 30,
	ContentCreator = 40,
	Staff = 50,
}

function RoleCheck.GetPlayerRank(player)
	local ok, rank = pcall(function()
		return player:GetRankInGroup(GROUP_ID)
	end)
	return ok and rank or 0
end

function RoleCheck.HasAtLeast(player, roleName)
	local required = RANKS[roleName]
	if not required then return false end
	return RoleCheck.GetPlayerRank(player) >= required
end

return RoleCheck


