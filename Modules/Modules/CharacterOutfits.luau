-- ReplicatedStorage/Modules/CharacterOutfits (ModuleScript)
-- Custom R6 body look: skin, shirt color, pants color, hair and face.
-- Hair and faces come from ReplicatedStorage.CustomCharacters (drop in a new Accessory to add an option).
-- No catalog assets: everything is colors and simple parts, so nothing depends on the player's Roblox avatar.
-- The apply functions also set attributes on the character (SkinName, HairStyle, HairColor, FaceName)
-- so the Customization menu can show what is currently selected.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Outfits = {}

-- Skin colors a player may pick in the menu (the server only accepts these)
Outfits.SkinChoices = {
	"Institutional white", "Light orange", "Nougat", "Brick yellow",
	"Pastel brown", "Brown", "Dark taupe", "Medium stone grey",
}

-- Skins used for the random default look
Outfits.Skins = { "Light orange", "Nougat", "Brick yellow", "Pastel brown", "Brown", "Dark taupe" }

Outfits.Clothes = {
	{ Shirt = "Deep orange", Pants = "Navy blue" },
	{ Shirt = "Earth green", Pants = "Dark stone grey" },
	{ Shirt = "Navy blue", Pants = "Really black" },
	{ Shirt = "Maroon", Pants = "Dark taupe" },
	{ Shirt = "Dark stone grey", Pants = "Reddish brown" },
	{ Shirt = "Institutional white", Pants = "Navy blue" },
}

Outfits.HairColors = { "Really black", "Reddish brown", "Brown", "Daisy orange", "Dark stone grey", "Cool yellow" }

local function libraryFolder(folderName)
	local library = ReplicatedStorage:FindFirstChild("CustomCharacters")
	return library and library:FindFirstChild(folderName)
end

-- Names of the options in CustomCharacters/<folderName>, sorted so results are stable
function Outfits.GetOptions(folderName)
	local names = {}
	local folder = libraryFolder(folderName)
	if folder then
		for _, child in folder:GetChildren() do
			if child:IsA("Accessory") or child:IsA("Model") then
				table.insert(names, child.Name)
			end
		end
	end
	table.sort(names)
	return names
end

local function pick(rng, list)
	if #list == 0 then return nil end
	return list[rng:NextInteger(1, #list)]
end

-- Same player always gets the same look (seeded by UserId); different players get different looks
function Outfits.ForPlayer(userId)
	local rng = Random.new(userId)
	local clothes = Outfits.Clothes[rng:NextInteger(1, #Outfits.Clothes)]
	return {
		Skin = Outfits.Skins[rng:NextInteger(1, #Outfits.Skins)],
		Shirt = clothes.Shirt,
		Pants = clothes.Pants,
		HairStyle = pick(rng, Outfits.GetOptions("Hair")),
		HairColor = Outfits.HairColors[rng:NextInteger(1, #Outfits.HairColors)],
		Face = pick(rng, Outfits.GetOptions("Faces")),
	}
end

local function bodyColors(character)
	return character:FindFirstChildOfClass("BodyColors")
end

-- Skin = head and arms (short sleeves). Takes a Color3 (used by the client preview too)
function Outfits.ApplySkin(character, color)
	local bc = bodyColors(character)
	if not bc or not color then return end
	bc.HeadColor3 = color
	bc.LeftArmColor3 = color
	bc.RightArmColor3 = color
end

-- Same, by BrickColor name, and remembers the choice on the character
function Outfits.SetSkin(character, colorName)
	Outfits.ApplySkin(character, BrickColor.new(colorName).Color)
	character:SetAttribute("SkinName", colorName)
end

-- Shirt = torso, pants = legs
function Outfits.ApplyClothes(character, shirtName, pantsName)
	local bc = bodyColors(character)
	if not bc then return end
	local shirt = BrickColor.new(shirtName).Color
	local pants = BrickColor.new(pantsName).Color
	bc.TorsoColor3 = shirt
	bc.LeftLegColor3 = pants
	bc.RightLegColor3 = pants
end

local function removeNamed(character, accessoryName)
	for _, child in character:GetChildren() do
		if child:IsA("Accessory") and child.Name == accessoryName then
			child:Destroy()
		end
	end
end

-- Outside Workspace (the menu preview) welds do not move parts, so place the accessory by its attachment
-- and apply each weld's offset by hand
local function placeInPreview(character, accessory)
	if character:IsDescendantOf(workspace) then return end
	local handle = accessory:FindFirstChild("Handle")
	local own = handle and handle:FindFirstChildOfClass("Attachment")
	if not own then return end
	for _, part in character:GetChildren() do
		local target = part:IsA("BasePart") and part:FindFirstChild(own.Name)
		if target then
			local handleCFrame = part.CFrame * target.CFrame * own.CFrame:Inverse()
			for _, d in accessory:GetDescendants() do
				local weld = d:IsA("BasePart") and d ~= handle and d:FindFirstChildOfClass("Weld")
				if weld and weld.Part0 == handle then
					d.Anchored = true
					d.CFrame = handleCFrame * weld.C0 * weld.C1:Inverse()
				end
			end
			handle.Anchored = true
			handle.CFrame = handleCFrame
			return
		end
	end
end

-- Hair: clones the style from the library and recolors its HairPart parts. A Model (e.g. "None") means no hair.
function Outfits.SetHair(character, styleName, colorName)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local folder = libraryFolder("Hair")
	local template = folder and styleName and folder:FindFirstChild(styleName)
	if not humanoid or not template then return end

	removeNamed(character, "CustomHair")
	character:SetAttribute("HairStyle", styleName)
	character:SetAttribute("HairColor", colorName)
	if not template:IsA("Accessory") then return end

	local clone = template:Clone()
	clone.Name = "CustomHair"
	local color = BrickColor.new(colorName or "Really black").Color
	for _, descendant in clone:GetDescendants() do
		if descendant:IsA("BasePart") and descendant.Name == "HairPart" then
			descendant.Color = color
		end
	end
	humanoid:AddAccessory(clone)
	placeInPreview(character, clone)
end

-- Face: "Default" (or a missing name) shows the normal face decal; other faces replace it
function Outfits.SetFace(character, faceName)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local head = character:FindFirstChild("Head")
	if not humanoid or not head then return end

	removeNamed(character, "CustomFace")
	character:SetAttribute("FaceName", faceName)
	local decal = head:FindFirstChildOfClass("Decal")
	local folder = libraryFolder("Faces")
	local template = folder and faceName and folder:FindFirstChild(faceName)

	if template and template:IsA("Accessory") then
		if decal then decal.Transparency = 1 end
		local clone = template:Clone()
		clone.Name = "CustomFace"
		humanoid:AddAccessory(clone)
		placeInPreview(character, clone)
	elseif decal then
		decal.Transparency = 0
	end
end

-- Applies a whole look table (see ForPlayer)
function Outfits.ApplyLook(character, look)
	Outfits.SetSkin(character, look.Skin)
	Outfits.ApplyClothes(character, look.Shirt, look.Pants)
	Outfits.SetHair(character, look.HairStyle, look.HairColor)
	Outfits.SetFace(character, look.Face)
end

return Outfits
