-- ServerScriptService/CodeHandler (Script)
-- Redeems codes. Redemptions are saved in the player's account data, so a code can't be reused after rejoining.
-- There are NO working codes right now. Add them to VALID_CODES when you are ready.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataManager = require(script.Parent.DataManager)
local redeemRemote = ReplicatedStorage.Remotes.RedeemCode

-- Example (uncomment to add a code): LAUNCH = { type = "Yen", amount = 100 },
local VALID_CODES = {
}

local COOLDOWN = 2
local lastTry = {}

Players.PlayerRemoving:Connect(function(player)
	lastTry[player] = nil
end)

redeemRemote.OnServerInvoke = function(player, codeText)
	if typeof(codeText) ~= "string" or #codeText > 32 then
		return "Invalid code."
	end

	local now = os.clock()
	if lastTry[player] and now - lastTry[player] < COOLDOWN then
		return "Slow down."
	end
	lastTry[player] = now

	local account = DataManager.GetAccount(player)
	if not account then
		return "Your data is still loading. Try again in a moment."
	end

	local code = string.upper((codeText:gsub("%s+", "")))
	local reward = VALID_CODES[code]
	if not reward then
		return "Invalid code."
	end

	account.RedeemedCodes = account.RedeemedCodes or {}
	if account.RedeemedCodes[code] then
		return "Already redeemed."
	end

	account.RedeemedCodes[code] = true
	if reward.type == "Yen" then
		account.Yen = (account.Yen or 0) + reward.amount
	end
	-- Save right away so a crash can't let the code be used twice
	task.spawn(DataManager.SaveAccount, player, false)

	return "Code redeemed! +" .. tostring(reward.amount) .. " " .. reward.type
end
