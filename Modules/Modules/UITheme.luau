-- ReplicatedStorage/Modules/UITheme (ModuleScript)
-- "Bright Shinobi" design tokens. Change a value here and every styled UI follows.
local Theme = {}

-- Colors
Theme.Ink = Color3.fromHex("182046")        -- background
Theme.InkRaised = Color3.fromHex("2A3675")  -- button / panel surface
Theme.InkLine = Color3.fromHex("0B0F26")    -- borders
Theme.Ember = Color3.fromHex("FFB21E")      -- main accent
Theme.EmberHot = Color3.fromHex("FFD760")   -- hover accent
Theme.Parchment = Color3.fromHex("FFFFFF")  -- main text
Theme.Ash = Color3.fromHex("B9C3F0")        -- muted text

-- Village accents (see Art Direction note)
Theme.Villages = {
	Emberfall = Color3.fromHex("E8622C"),
	VerdantHollow = Color3.fromHex("2F8F83"),
	Ashenreach = Color3.fromHex("5C7C99"),
}

-- Fonts
Theme.FontTitle = Enum.Font.LuckiestGuy
Theme.FontButton = Enum.Font.FredokaOne
Theme.FontBody = Enum.Font.FredokaOne

-- Motion
Theme.HoverTime = 0.16
Theme.PressTime = 0.06

return Theme
