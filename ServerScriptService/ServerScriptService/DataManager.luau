-- ServerScriptService/DataManager (ModuleScript)
-- Account data: loads with retries, session lock, safe saves. Used by DataLoader.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local AccountStore = DataStoreService:GetDataStore("HiddenFate_Account_v1")
local RunStore = DataStoreService:GetDataStore("HiddenFate_Run_v1")

local SESSION_ID = HttpService:GenerateGUID(false)
local LOCK_TIMEOUT = 180 -- seconds before a lock from a crashed server is ignored
local LOAD_ATTEMPTS = 6
local SAVE_ATTEMPTS = 3
local RETRY_DELAY = 2

local DataManager = {}
local sessions = {} -- [UserId] = account data table
local temporary = {} -- [UserId] = true when using an in-memory profile (Studio without API access)

local function defaultAccount()
	return {
		ShinobiRecord = { UnlockedRecipes = {}, DiscoveredLocations = {}, XPMultiplier = 1.0 },
		Cosmetics = {},
		Appearance = { BodyColor = "Medium stone grey", ShirtId = 0, PantsId = 0, Customized = false, HairStyle = "", HairColor = "", Face = "" },
		LifetimeDeaths = 0,
		HighestLevel = 0,
		Yen = 0,
		RedeemedCodes = {},
	}
end

-- Fill in any fields missing from older saves
local function reconcile(data, template)
	for key, value in template do
		if data[key] == nil then
			data[key] = value
		elseif type(value) == "table" and type(data[key]) == "table" then
			reconcile(data[key], value)
		end
	end
end

local function keyFor(player)
	return "acct_" .. player.UserId
end

function DataManager.LoadAccount(player)
	local key = keyFor(player)
	for attempt = 1, LOAD_ATTEMPTS do
		local lockedByOther = false
		local ok, result = pcall(function()
			return AccountStore:UpdateAsync(key, function(current)
				current = current or defaultAccount()
				local lock = current._Lock
				if lock and lock.Session ~= SESSION_ID and os.time() - lock.Time < LOCK_TIMEOUT then
					lockedByOther = true
					return nil -- cancel: another server still owns this player's data
				end
				current._Lock = { Session = SESSION_ID, Time = os.time() }
				return current
			end)
		end)
		if ok and not lockedByOther and type(result) == "table" then
			reconcile(result, defaultAccount())
			result.Currency = nil -- old test field, replaced by Yen
			result.RedeemedCodes = result.RedeemedCodes or {}
			sessions[player.UserId] = result
			return result
		end
		if not ok then
			warn("DataStore load failed for " .. key .. " (attempt " .. attempt .. "): " .. tostring(result))
		end
		task.wait(RETRY_DELAY)
	end
	warn("Could not load data for " .. key .. "; not creating a profile so existing data is not overwritten")
	if RunService:IsStudio() then
		-- Studio testing without "Enable Studio Access to API Services": use a temporary profile that is never saved
		warn("Studio detected: using a TEMPORARY profile for " .. key .. " (nothing will be saved)")
		sessions[player.UserId] = defaultAccount()
		temporary[player.UserId] = true
		return sessions[player.UserId]
	end
	return nil
end

function DataManager.GetAccount(player)
	return sessions[player.UserId]
end

-- release = true on leave/shutdown: removes the lock and clears the cached data
function DataManager.SaveAccount(player, release)
	local data = sessions[player.UserId]
	if not data then return false end
	if temporary[player.UserId] then
		if release then
			sessions[player.UserId] = nil
			temporary[player.UserId] = nil
		end
		return true
	end
	local key = keyFor(player)
	for attempt = 1, SAVE_ATTEMPTS do
		local ok, err = pcall(function()
			AccountStore:UpdateAsync(key, function(current)
				if current and current._Lock and current._Lock.Session ~= SESSION_ID then
					return nil -- another server owns it now; never overwrite
				end
				if release then
					data._Lock = nil
				else
					data._Lock = { Session = SESSION_ID, Time = os.time() }
				end
				return data
			end)
		end)
		if ok then
			if release then sessions[player.UserId] = nil end
			return true
		end
		warn("DataStore save failed for " .. key .. " (attempt " .. attempt .. "): " .. tostring(err))
		task.wait(RETRY_DELAY)
	end
	if release then sessions[player.UserId] = nil end
	return false
end

function DataManager.ClearRun(player)
	local ok, err = pcall(function()
		RunStore:RemoveAsync("run_" .. player.UserId)
	end)
	if not ok then warn("ClearRun failed for " .. player.UserId .. ": " .. tostring(err)) end
end

return DataManager
