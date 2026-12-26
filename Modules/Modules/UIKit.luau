-- ReplicatedStorage/Modules/UIKit (ModuleScript)
-- Reusable Ink & Ember button template.
--   UIKit.Build(button, variant)   -- creates the look (run in Edit mode or at runtime)
--   UIKit.Animate(button)          -- hover / press motion (run at runtime, client only)
-- Variants: "normal", "primary" (solid ember, big), "small"
local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent.UITheme)

local UIKit = {}

local function new(className, props, parent)
	local inst = Instance.new(className)
	for key, value in props do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end

function UIKit.Build(button, variant)
	variant = variant or "normal"
	button:SetAttribute("HFVariant", variant)

	local existingLabel = button:FindFirstChild("Label")
	local text = existingLabel and existingLabel.Text or button.Text
	for _, name in {"UICorner", "UIStroke", "Fill", "Accent", "Label"} do
		local child = button:FindFirstChild(name)
		if child then child:Destroy() end
	end

	local primary = variant == "primary"
	local small = variant == "small"

	button.Text = ""
	button.AutoButtonColor = false
	button.BorderSizePixel = 0
	button.ClipsDescendants = true
	button.BackgroundColor3 = Theme.InkRaised
	button.BackgroundTransparency = 0.1

	new("UIStroke", {
		Name = "UIStroke",
		Color = primary and Theme.EmberHot or Theme.InkLine,
		Thickness = primary and 2 or 1.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, button)

	new("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(primary and 1 or 0, 1),
		BackgroundColor3 = Theme.Ember,
		BorderSizePixel = 0,
		ZIndex = 2,
		Active = false,
	}, button)

	new("Frame", {
		Name = "Accent",
		Size = UDim2.new(0, small and 3 or 5, 1, 0),
		BackgroundColor3 = Theme.EmberHot,
		BorderSizePixel = 0,
		ZIndex = 3,
		Active = false,
	}, button)

	local label = new("TextLabel", {
		Name = "Label",
		Size = UDim2.new(1, -28, 0.6, 0),
		Position = UDim2.new(0, small and 12 or 20, 0.2, 0),
		BackgroundTransparency = 1,
		Text = string.upper(text),
		Font = Theme.FontButton,
		TextColor3 = primary and Theme.Ink or Theme.Parchment,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 4,
	}, button)
	new("UITextSizeConstraint", {
		MaxTextSize = primary and 40 or (small and 18 or 26),
		MinTextSize = 8,
	}, label)
end

function UIKit.Animate(button)
	if button:GetAttribute("HFAnimated") then return end
	local fill = button:FindFirstChild("Fill")
	local label = button:FindFirstChild("Label")
	local stroke = button:FindFirstChild("UIStroke")
	if not (fill and label and stroke) then return end
	button:SetAttribute("HFAnimated", true)

	local variant = button:GetAttribute("HFVariant") or "normal"
	local primary = variant == "primary"
	local small = variant == "small"
	local restX = small and 12 or 20
	local hoverX = restX + 8

	local function tween(inst, props, time)
		TweenService:Create(inst, TweenInfo.new(time or Theme.HoverTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
	end

	button.MouseEnter:Connect(function()
		tween(fill, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = primary and Theme.EmberHot or Theme.Ember })
		tween(label, { TextColor3 = Theme.Ink, Position = UDim2.new(0, hoverX, 0.2, 0) })
		tween(stroke, { Color = Theme.EmberHot })
	end)

	button.MouseLeave:Connect(function()
		tween(fill, { Size = UDim2.fromScale(primary and 1 or 0, 1), BackgroundColor3 = Theme.Ember })
		tween(label, { TextColor3 = Theme.Parchment, Position = UDim2.new(0, restX, 0.2, 0) })
		tween(stroke, { Color = Theme.InkLine })
	end)

	button.MouseButton1Down:Connect(function()
		tween(label, { Position = UDim2.new(0, restX - 4, 0.2, 0) }, Theme.PressTime)
	end)

	button.MouseButton1Up:Connect(function()
		tween(label, { Position = UDim2.new(0, hoverX, 0.2, 0) }, Theme.PressTime)
	end)
end

return UIKit
