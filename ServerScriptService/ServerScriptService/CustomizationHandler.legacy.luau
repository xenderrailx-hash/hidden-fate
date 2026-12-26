-- ServerScriptService/CustomizationHandler (Script)
-- Applies appearance choices from the Customization menu (skin, hair style, hair color, face),
-- checks them against the allowed lists, saves them in the account data, and re-applies them on spawn.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataManager = require(script.Parent.DataManager)
local Outfits = require(ReplicatedStorage.Modules.CharacterOutfits)
local customizeRemote = ReplicatedStorage.Remotes.RequestCustomization

local THROTTLE = 0.1
local lastChange = {}

Players.PlayerRemoving:Connect(function(player)
	lastChange[player] = nil
end)

local function contains(list, value)
	return value ~= nil and table.find(list, value) ~= nil
end

-- The random default look, overridden by anything the player saved
local function buildLook(player)
	local look = Outfits.ForPlayer(player.UserId)
	local account = DataManager.GetAccount(player)
	local saved = account and account.Appearance
	if saved then
		if saved.Customized and contains(Outfits.SkinChoices, saved.BodyColor) then
			look.Skin = saved.BodyColor
		end
		if contains(Outfits.GetOptions("Hair"), saved.HairStyle) then
			look.HairStyle = saved.HairStyle
		end
		if contains(Outfits.HairColors, saved.HairColor) then
			look.HairColor = saved.HairColor
		end
		if contains(Outfits.GetOptions("Faces"), saved.Face) then
			look.Face = saved.Face
		end
	end
	return look
end

customizeRemote.OnServerEvent:Connect(function(player, changeType, value)
	if typeof(changeType) ~= "string" or typeof(value) ~= "string" then return end

	local now = os.clock()
	if lastChange[player] and now - lastChange[player] < THROTTLE then return end
	lastChange[player] = now

	local character = player.Character
	local account = DataManager.GetAccount(player)
	if not character or not account then return end
	local appearance = account.Appearance

	if changeType == "BodyColor" then
		if not contains(Outfits.SkinChoices, value) then return end
		appearance.BodyColor = value
		appearance.Customized = true
		Outfits.SetSkin(character, value)

	elseif changeType == "HairStyle" then
		if not contains(Outfits.GetOptions("Hair"), value) then return end
		appearance.HairStyle = value
		local look = buildLook(player)
		Outfits.SetHair(character, look.HairStyle, look.HairColor)

	elseif changeType == "HairColor" then
		if not contains(Outfits.HairColors, value) then return end
		appearance.HairColor = value
		local look = buildLook(player)
		Outfits.SetHair(character, look.HairStyle, look.HairColor)

	elseif changeType == "Face" then
		if not contains(Outfits.GetOptions("Faces"), value) then return end
		appearance.Face = value
		Outfits.SetFace(character, value)
	end
end)

-- This is the only script that dresses a character on spawn: the random default until the
-- account data has loaded, then the saved look. (CharacterSetup is disabled: it raced this.)
local function onCharacterAdded(player, character)
	task.spawn(function()
		-- Outside Workspace the outfit code anchors parts (menu preview), so wait until spawned
		if not character:IsDescendantOf(workspace) then
			character.AncestryChanged:Wait()
		end
		if not character:WaitForChild("Humanoid", 10) then return end
		character:WaitForChild("Body Colors", 10)

		if not DataManager.GetAccount(player) then
			Outfits.ApplyLook(character, Outfits.ForPlayer(player.UserId))
			local waited = 0
			while not DataManager.GetAccount(player) do
				if waited >= 30 or not character.Parent then return end
				task.wait(0.5)
				waited += 0.5
			end
		end
		if not character.Parent then return end
		Outfits.ApplyLook(character, buildLook(player))
	end)
end

local function onPlayerAdded(player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		onCharacterAdded(player, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end
