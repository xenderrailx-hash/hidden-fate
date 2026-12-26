-- ServerScriptService/PrivateServerHandler (Script)
-- Private servers: a player who owns the pass creates a reserved server and gets a 6-character code.
-- Anyone can join that server by entering the code. Codes are kept in a DataStore, so the owner's code never changes.
local MarketplaceService = game:GetService("MarketplaceService")
local TeleportService = game:GetService("TeleportService")
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlaceIds = require(script.Parent.PlaceIds)

local PRIVATE_SERVER_PASS_ID = 2130456780 -- Game Pass (400 Robux), required to CREATE a server. Joining by code is free.
local SERVER_PLACE_ID = PlaceIds.MainWorld

local store = DataStoreService:GetDataStore("HiddenFate_PrivateServers_v1")
local request = ReplicatedStorage.Remotes.PrivateServerRequest

-- Clients cannot read game.PrivateServerId, so the server publishes it for MenuController
ReplicatedStorage:SetAttribute("IsPrivateServer", game.PrivateServerId ~= "")

local CODE_ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789" -- no I, L, O, 0, 1 (easy to read aloud)
local CODE_LENGTH = 6
local COOLDOWN = 3

local rng = Random.new()
local lastRequest = {}
local busy = {}
local lastInfo = {}
local knownCode = {} -- a player's code never changes, so one successful lookup is enough

Players.PlayerRemoving:Connect(function(player)
	lastRequest[player] = nil
	busy[player] = nil
	lastInfo[player] = nil
	knownCode[player] = nil
end)

local function randomCode()
	local chars = {}
	for i = 1, CODE_LENGTH do
		local index = rng:NextInteger(1, #CODE_ALPHABET)
		chars[i] = string.sub(CODE_ALPHABET, index, index)
	end
	return table.concat(chars)
end

local function normalizeCode(text)
	local code = string.upper((text:gsub("[%s%-]", "")))
	if #code ~= CODE_LENGTH then return nil end
	for i = 1, #code do
		if not string.find(CODE_ALPHABET, string.sub(code, i, i), 1, true) then return nil end
	end
	return code
end

local function ownsPass(player)
	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, PRIVATE_SERVER_PASS_ID)
	end)
	if not ok then return nil end
	return owns
end

-- Returns the owner's record {Code, Access, PlaceId}, creating the server and code the first time
local function getOwnerRecord(player, createIfMissing)
	local ownerKey = "owner_" .. player.UserId
	local okGet, record = pcall(function()
		return store:GetAsync(ownerKey)
	end)
	if not okGet then return nil, "Could not reach the server list. Try again." end
	if record then return record end
	if not createIfMissing then return nil end

	local okReserve, accessCode = pcall(function()
		return TeleportService:ReserveServer(SERVER_PLACE_ID)
	end)
	if not okReserve then return nil, "Could not create a server right now. Try again." end

	for _ = 1, 5 do
		local code = randomCode()
		local claimed = false
		local okSet = pcall(function()
			store:UpdateAsync("code_" .. code, function(current)
				claimed = false
				if current then return nil end -- code already used
				claimed = true
				return { Access = accessCode, OwnerId = player.UserId, PlaceId = SERVER_PLACE_ID }
			end)
		end)
		if okSet and claimed then
			local newRecord = { Code = code, Access = accessCode, PlaceId = SERVER_PLACE_ID }
			local okOwner = pcall(function()
				store:SetAsync(ownerKey, newRecord)
			end)
			if okOwner then return newRecord end
			return nil, "Could not save your server. Try again."
		end
	end
	return nil, "Could not make a code. Try again."
end

local function teleportTo(player, placeId, accessCode)
	local ok, err = pcall(function()
		local options = Instance.new("TeleportOptions")
		options.ReservedServerAccessCode = accessCode
		TeleportService:TeleportAsync(placeId, { player }, options)
	end)
	if not ok then
		warn("Private server teleport failed: " .. tostring(err))
		return false
	end
	return true
end

request.OnServerInvoke = function(player, action, argument)
	if typeof(action) ~= "string" then return { ok = false, message = "Invalid request." } end

	local now = os.clock()
	-- Info only reads. It has its own cooldown and never touches the busy flag of Create / Join.
	if action == "Info" then
		if not knownCode[player] and not (lastInfo[player] and now - lastInfo[player] < COOLDOWN) then
			lastInfo[player] = now
			local record = getOwnerRecord(player, false)
			if record then knownCode[player] = record.Code end
		end
		return { ok = true, code = knownCode[player] }
	end

	if busy[player] then return { ok = false, message = "Please wait..." } end
	if lastRequest[player] and now - lastRequest[player] < COOLDOWN then
		return { ok = false, message = "Slow down." }
	end
	lastRequest[player] = now

	busy[player] = true
	local result = { ok = false, message = "Invalid request." }

	if action == "Create" then
		local owns = ownsPass(player)
		if owns == nil then
			result = { ok = false, message = "Could not check your pass. Try again." }
		elseif not owns then
			MarketplaceService:PromptGamePassPurchase(player, PRIVATE_SERVER_PASS_ID)
			result = { ok = false, needsPass = true, message = "You need the Private Server pass to create a server." }
		else
			local record, err = getOwnerRecord(player, true)
			if record then
				knownCode[player] = record.Code
				result = { ok = true, code = record.Code, message = "Your server is ready. Share the code!" }
			else
				result = { ok = false, message = err or "Something went wrong." }
			end
		end

	elseif action == "JoinOwn" then
		local record, err = getOwnerRecord(player, false)
		if not record then
			result = { ok = false, message = err or "Create a server first." }
		elseif teleportTo(player, record.PlaceId, record.Access) then
			result = { ok = true, message = "Joining your server..." }
		else
			result = { ok = false, message = "Teleport failed. Try again." }
		end

	elseif action == "Join" then
		local code = typeof(argument) == "string" and normalizeCode(argument) or nil
		if not code then
			result = { ok = false, message = "Invalid code." }
		else
			local okGet, record = pcall(function()
				return store:GetAsync("code_" .. code)
			end)
			if not okGet then
				result = { ok = false, message = "Could not look up that code. Try again." }
			elseif not record then
				result = { ok = false, message = "Invalid code." }
			elseif teleportTo(player, record.PlaceId, record.Access) then
				result = { ok = true, message = "Joining server..." }
			else
				result = { ok = false, message = "Teleport failed. Try again." }
			end
		end
	end

	busy[player] = nil
	return result
end
