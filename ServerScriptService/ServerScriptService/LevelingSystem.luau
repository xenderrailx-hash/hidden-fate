local LevelingSystem = {}

local function xpForLevel(level)
	if level <= 20 then
		return 50 + (level * 25)
	else
		return 500 + ((level - 20) ^ 1.6) * 40
	end
end

function LevelingSystem.GrantXP(player, run, amount, xpMultiplier)
	run.XP = (run.XP or 0) + math.floor(amount * (xpMultiplier or 1.0))
	local needed = xpForLevel(run.Level)

	while run.XP >= needed do
		run.XP -= needed
		run.Level += 1
		needed = xpForLevel(run.Level)

		if run.Level % 10 == 0 then
			LevelingSystem.OnMilestone(player, run.Level)
		end
	end
end

function LevelingSystem.OnMilestone(player, level)
	print(player.Name .. " hit milestone level " .. level)
end

return LevelingSystem