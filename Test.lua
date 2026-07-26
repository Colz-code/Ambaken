--[[
	Custom UI Library for Roblox
	----------------------------
	A lightweight, self-contained UI library for building in-game
	interfaces (settings menus, shops, HUD panels, admin tools, etc).
	Theme: dark background with a neon-blue glowing edge.

	USAGE:
		1. Put this file's contents into a ModuleScript
		   (e.g. ReplicatedStorage.UILibrary).
		2. From a LocalScript:

			local UILibrary = require(path.to.UILibrary)
			local Window = UILibrary.new("Menu")

			local MainTab = Window:CreateTab("Main")
			MainTab:CreateButton("Say Hello", function()
				print("Hello!")
			end)

			local SettingsTab = Window:CreateTab("Settings")
			SettingsTab:CreateToggle("Music", true, function(state)
				print("Music enabled:", state)
			end)
			SettingsTab:CreateSlider("Volume", 0, 100, 50, function(value)
				print("Volume:", value)
			end)
			SettingsTab:CreateDropdown("Difficulty", {"Easy", "Normal", "Hard"}, "Normal", function(choice)
				print("Difficulty:", choice)
			end)

			Window:BindToggleKey(Enum.KeyCode.RightControl) -- optional show/hide hotkey
			Window:Notify("Welcome", "UI loaded successfully!", 3)

	NOTE: This library builds UI under the LocalPlayer's PlayerGui, so it
	must be required from a LocalScript (client-side), not a Script.
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

local LocalPlayer = Players.LocalPlayer
assert(LocalPlayer, "UILibrary must be required from a LocalScript (client-side).")
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

--============================================================
-- THEME (dark + neon blue)
--============================================================
local Theme = {
	Background = Color3.fromRGB(8, 9, 13),
	Secondary  = Color3.fromRGB(14, 16, 22),
	Elevated   = Color3.fromRGB(20, 23, 31),
	Track      = Color3.fromRGB(26, 29, 38),
	Accent     = Color3.fromRGB(0, 195, 255),
	AccentDim  = Color3.fromRGB(0, 110, 165),
	Text       = Color3.fromRGB(235, 245, 255),
	SubText    = Color3.fromRGB(120, 140, 160),
}

--============================================================
-- UTILITIES
--============================================================
local function Create(className, properties, children)
	local inst = Instance.new(className)
	for prop, value in pairs(properties or {}) do
		inst[prop] = value
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	return inst
end

local function Tween(instance, properties, duration, style, direction)
	duration = duration or 0.18
	style = style or Enum.EasingStyle.Quad
	direction = direction or Enum.EasingDirection.Out
	local tween = TweenService:Create(instance, TweenInfo.new(duration, style, direction), properties)
	tween:Play()
	return tween
end

local function MakeDraggable(dragHandle, target)
	local dragging = false
	local dragInput, dragStart, startPos

	dragHandle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = target.Position

			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	dragHandle.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if input == dragInput and dragging then
			local delta = input.Position - dragStart
			target.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end
	end)
end

--============================================================
-- LIBRARY / WINDOW / TAB
--============================================================
local Library = {}

local Window = {}
Window.__index = Window

local Tab = {}
Tab.__index = Tab

function Library.new(title, size)
	title = title or "Menu"
	size = size or UDim2.new(0, 560, 0, 380)

	local self = setmetatable({}, Window)
	self.TabsByName = {}
	self._tabCount = 0

	self.ScreenGui = Create("ScreenGui", {
		Name = "CustomUILibrary",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = PlayerGui,
	})

	self.MainFrame = Create("Frame", {
		Name = "MainFrame",
		Size = size,
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Theme.Background,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = self.ScreenGui,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 12) }),
		Create("UIStroke", {
			Color = Theme.Accent,
			Thickness = 1.5,
			Transparency = 0.15,
		}, {
			Create("UIGradient", {
				Color = ColorSequence.new(Theme.Accent, Theme.AccentDim),
				Rotation = 90,
			}),
		}),
	})

	local uiScale = Create("UIScale", { Scale = 0.85, Parent = self.MainFrame })

	-- Title bar
	local titleBar = Create("Frame", {
		Name = "TitleBar",
		Size = UDim2.new(1, 0, 0, 42),
		BackgroundColor3 = Theme.Secondary,
		BorderSizePixel = 0,
		Parent = self.MainFrame,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 12) }),
	})
	Create("Frame", { -- squares off the bottom corners of the title bar's rounding
		Size = UDim2.new(1, 0, 0, 14),
		Position = UDim2.new(0, 0, 1, -14),
		BackgroundColor3 = Theme.Secondary,
		BorderSizePixel = 0,
		ZIndex = 0,
		Parent = titleBar,
	})

	Create("TextLabel", {
		Size = UDim2.new(1, -80, 1, 0),
		Position = UDim2.new(0, 14, 0, 0),
		BackgroundTransparency = 1,
		Text = title,
		TextColor3 = Theme.Text,
		Font = Enum.Font.GothamBlack,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = titleBar,
	})

	local closeButton = Create("TextButton", {
		Size = UDim2.new(0, 28, 0, 28),
		Position = UDim2.new(1, -36, 0.5, -14),
		BackgroundColor3 = Theme.Elevated,
		Text = "×",
		TextColor3 = Theme.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		AutoButtonColor = false,
		Parent = titleBar,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
	})
	closeButton.MouseButton1Click:Connect(function()
		self.MainFrame.Visible = false
	end)
	closeButton.MouseEnter:Connect(function()
		Tween(closeButton, { BackgroundColor3 = Color3.fromRGB(200, 70, 70) })
	end)
	closeButton.MouseLeave:Connect(function()
		Tween(closeButton, { BackgroundColor3 = Theme.Elevated })
	end)

	MakeDraggable(titleBar, self.MainFrame)

	-- Sidebar (tab buttons)
	self.TabContainer = Create("ScrollingFrame", {
		Name = "TabContainer",
		Size = UDim2.new(0, 136, 1, -50),
		Position = UDim2.new(0, 0, 0, 42),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Accent,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = self.MainFrame,
	}, {
		Create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
		Create("UIPadding", {
			PaddingTop = UDim.new(0, 8),
			PaddingLeft = UDim.new(0, 8),
			PaddingRight = UDim.new(0, 8),
		}),
	})

	-- Content area
	self.ContentContainer = Create("Frame", {
		Name = "ContentContainer",
		Size = UDim2.new(1, -144, 1, -50),
		Position = UDim2.new(0, 138, 0, 42),
		BackgroundTransparency = 1,
		Parent = self.MainFrame,
	})

	Tween(uiScale, { Scale = 1 }, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

	return self
end

--============================================================
-- WINDOW METHODS
--============================================================
function Window:SelectTab(name)
	for tabName, data in pairs(self.TabsByName) do
		local isSelected = (tabName == name)
		data.Content.Visible = isSelected
		Tween(data.Button, {
			BackgroundTransparency = isSelected and 0 or 1,
			TextColor3 = isSelected and Theme.Accent or Theme.SubText,
		}, 0.2, Enum.EasingStyle.Quint)
		Tween(data.Indicator, {
			Size = isSelected and UDim2.new(0, 3, 0, 18) or UDim2.new(0, 3, 0, 0),
		}, 0.2, Enum.EasingStyle.Quint)
	end
end

function Window:CreateTab(name)
	self._tabCount = self._tabCount + 1

	local tabButton = Create("TextButton", {
		Name = "Tab_" .. name,
		LayoutOrder = self._tabCount,
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundColor3 = Theme.Elevated,
		BackgroundTransparency = 1,
		Text = name,
		TextColor3 = Theme.SubText,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		AutoButtonColor = false,
		Parent = self.TabContainer,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
	})

	local indicator = Create("Frame", {
		Name = "Indicator",
		Size = UDim2.new(0, 3, 0, 0),
		Position = UDim2.new(0, 3, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Parent = tabButton,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})

	local tabContent = Create("ScrollingFrame", {
		Name = "Content_" .. name,
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = Theme.Accent,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
		Parent = self.ContentContainer,
	}, {
		Create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		Create("UIPadding", {
			PaddingTop = UDim.new(0, 4),
			PaddingLeft = UDim.new(0, 4),
			PaddingRight = UDim.new(0, 12),
			PaddingBottom = UDim.new(0, 10),
		}),
	})

	tabButton.MouseButton1Click:Connect(function()
		self:SelectTab(name)
	end)

	local tabObject = setmetatable({
		Content = tabContent,
		_elementCount = 0,
	}, Tab)

	self.TabsByName[name] = { Button = tabButton, Content = tabContent, Indicator = indicator }

	if self._tabCount == 1 then
		self:SelectTab(name)
	end

	return tabObject
end

function Window:Notify(title, text, duration)
	duration = duration or 3

	local notif = Create("Frame", {
		Size = UDim2.new(0, 260, 0, 74),
		Position = UDim2.new(1, 20, 1, -94),
		BackgroundColor3 = Theme.Secondary,
		ClipsDescendants = true,
		Parent = self.ScreenGui,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 10) }),
		Create("UIStroke", { Color = Theme.AccentDim, Thickness = 1, Transparency = 0.4 }),
		Create("Frame", {
			Name = "AccentBar",
			Size = UDim2.new(0, 3, 1, 0),
			BackgroundColor3 = Theme.Accent,
			BorderSizePixel = 0,
		}),
		Create("TextLabel", {
			Size = UDim2.new(1, -28, 0, 22),
			Position = UDim2.new(0, 14, 0, 8),
			BackgroundTransparency = 1,
			Text = title or "Notification",
			TextColor3 = Theme.Text,
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
		Create("TextLabel", {
			Size = UDim2.new(1, -28, 0, 36),
			Position = UDim2.new(0, 14, 0, 30),
			BackgroundTransparency = 1,
			Text = text or "",
			TextColor3 = Theme.SubText,
			Font = Enum.Font.Gotham,
			TextSize = 12,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
		}),
	})

	Tween(notif, { Position = UDim2.new(1, -280, 1, -94) }, 0.3, Enum.EasingStyle.Quint)

	task.delay(duration, function()
		local tween = Tween(notif, { Position = UDim2.new(1, 20, 1, -94) }, 0.3, Enum.EasingStyle.Quint)
		tween.Completed:Connect(function()
			notif:Destroy()
		end)
	end)
end

function Window:BindToggleKey(keyCode)
	keyCode = keyCode or Enum.KeyCode.RightControl
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		if input.KeyCode == keyCode then
			self.MainFrame.Visible = not self.MainFrame.Visible
		end
	end)
end

function Window:Destroy()
	self.ScreenGui:Destroy()
end

--============================================================
-- TAB ELEMENT METHODS
--============================================================
function Tab:CreateButton(text, callback)
	callback = callback or function() end
	self._elementCount = self._elementCount + 1

	local button = Create("TextButton", {
		LayoutOrder = self._elementCount,
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundColor3 = Theme.Elevated,
		Text = text or "Button",
		TextColor3 = Theme.Text,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		AutoButtonColor = false,
		Parent = self.Content,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
	})
	local buttonStroke = Create("UIStroke", {
		Color = Theme.Accent,
		Thickness = 1.25,
		Transparency = 1,
		Parent = button,
	})

	button.MouseEnter:Connect(function()
		Tween(buttonStroke, { Transparency = 0.2 }, 0.15)
	end)
	button.MouseLeave:Connect(function()
		Tween(buttonStroke, { Transparency = 1 }, 0.15)
	end)
	button.MouseButton1Click:Connect(function()
		callback()
	end)

	return button
end

function Tab:CreateToggle(text, default, callback)
	default = default and true or false
	callback = callback or function() end
	self._elementCount = self._elementCount + 1
	local state = default

	local container = Create("Frame", {
		LayoutOrder = self._elementCount,
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundColor3 = Theme.Elevated,
		Parent = self.Content,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
		Create("TextLabel", {
			Size = UDim2.new(1, -60, 1, 0),
			Position = UDim2.new(0, 12, 0, 0),
			BackgroundTransparency = 1,
			Text = text or "Toggle",
			TextColor3 = Theme.Text,
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
	})

	local switchBg = Create("Frame", {
		Size = UDim2.new(0, 40, 0, 20),
		Position = UDim2.new(1, -50, 0.5, -10),
		BackgroundColor3 = state and Theme.Accent or Theme.Track,
		Parent = container,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})

	local knob = Create("Frame", {
		Size = UDim2.new(0, 16, 0, 16),
		Position = state and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		Parent = switchBg,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})

	local clickDetector = Create("TextButton", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		Parent = container,
	})

	clickDetector.MouseButton1Click:Connect(function()
		state = not state
		Tween(switchBg, { BackgroundColor3 = state and Theme.Accent or Theme.Track })
		Tween(knob, { Position = state and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8) })
		callback(state)
	end)

	return container
end

function Tab:CreateSlider(text, min, max, default, callback)
	min = min or 0
	max = max or 100
	default = math.clamp(default or min, min, max)
	callback = callback or function() end
	self._elementCount = self._elementCount + 1

	local container = Create("Frame", {
		LayoutOrder = self._elementCount,
		Size = UDim2.new(1, 0, 0, 50),
		BackgroundColor3 = Theme.Elevated,
		Parent = self.Content,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
		Create("TextLabel", {
			Size = UDim2.new(1, -70, 0, 20),
			Position = UDim2.new(0, 12, 0, 6),
			BackgroundTransparency = 1,
			Text = text or "Slider",
			TextColor3 = Theme.Text,
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
	})

	local valueLabel = Create("TextLabel", {
		Size = UDim2.new(0, 50, 0, 20),
		Position = UDim2.new(1, -62, 0, 6),
		BackgroundTransparency = 1,
		Text = tostring(default),
		TextColor3 = Theme.Accent,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = container,
	})

	local track = Create("Frame", {
		Size = UDim2.new(1, -24, 0, 6),
		Position = UDim2.new(0, 12, 1, -16),
		BackgroundColor3 = Theme.Track,
		Parent = container,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})

	local fill = Create("Frame", {
		Size = UDim2.new((default - min) / (max - min), 0, 1, 0),
		BackgroundColor3 = Theme.Accent,
		Parent = track,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Create("UIGradient", { Color = ColorSequence.new(Theme.AccentDim, Theme.Accent), Rotation = 0 }),
	})

	local dragging = false

	local function updateFromInput(inputPosition)
		local relative = math.clamp((inputPosition.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		local value = math.floor(min + (max - min) * relative + 0.5)
		fill.Size = UDim2.new(relative, 0, 1, 0)
		valueLabel.Text = tostring(value)
		callback(value)
	end

	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			updateFromInput(input.Position)
		end
	end)

	track.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			updateFromInput(input.Position)
		end
	end)

	return container
end

function Tab:CreateDropdown(text, options, default, callback)
	options = options or {}
	default = default or options[1] or ""
	callback = callback or function() end
	self._elementCount = self._elementCount + 1
	local isOpen = false

	local container = Create("Frame", {
		LayoutOrder = self._elementCount,
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundColor3 = Theme.Elevated,
		ClipsDescendants = false,
		ZIndex = 2,
		Parent = self.Content,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
	})

	local label = Create("TextLabel", {
		Size = UDim2.new(1, -40, 1, 0),
		Position = UDim2.new(0, 12, 0, 0),
		BackgroundTransparency = 1,
		Text = (text or "Dropdown") .. ": " .. tostring(default),
		TextColor3 = Theme.Text,
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = container,
	})

	Create("TextLabel", {
		Size = UDim2.new(0, 20, 1, 0),
		Position = UDim2.new(1, -28, 0, 0),
		BackgroundTransparency = 1,
		Text = "▼",
		TextColor3 = Theme.Accent,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		Parent = container,
	})

	local optionList = Create("Frame", {
		Size = UDim2.new(1, 0, 0, #options * 28),
		Position = UDim2.new(0, 0, 1, 4),
		BackgroundColor3 = Theme.Secondary,
		Visible = false,
		ZIndex = 10,
		Parent = container,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
		Create("UIStroke", { Color = Theme.Accent, Thickness = 1, Transparency = 0.3 }),
		Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	for i, option in ipairs(options) do
		local optionButton = Create("TextButton", {
			LayoutOrder = i,
			Size = UDim2.new(1, 0, 0, 28),
			BackgroundTransparency = 1,
			Text = tostring(option),
			TextColor3 = Theme.Text,
			Font = Enum.Font.Gotham,
			TextSize = 13,
			AutoButtonColor = false,
			ZIndex = 10,
			Parent = optionList,
		})
		optionButton.MouseButton1Click:Connect(function()
			label.Text = (text or "Dropdown") .. ": " .. tostring(option)
			optionList.Visible = false
			isOpen = false
			callback(option)
		end)
	end

	local clickDetector = Create("TextButton", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 2,
		Parent = container,
	})
	clickDetector.MouseButton1Click:Connect(function()
		isOpen = not isOpen
		optionList.Visible = isOpen
	end)

	return container
end

function Tab:CreateTextbox(placeholder, callback)
	callback = callback or function() end
	self._elementCount = self._elementCount + 1

	local container = Create("Frame", {
		LayoutOrder = self._elementCount,
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundColor3 = Theme.Elevated,
		Parent = self.Content,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
	})

	local textbox = Create("TextBox", {
		Size = UDim2.new(1, -20, 1, 0),
		Position = UDim2.new(0, 10, 0, 0),
		BackgroundTransparency = 1,
		PlaceholderText = placeholder or "",
		Text = "",
		TextColor3 = Theme.Text,
		PlaceholderColor3 = Theme.SubText,
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		Parent = container,
	})

	textbox.FocusLost:Connect(function(enterPressed)
		callback(textbox.Text, enterPressed)
	end)

	return container
end

function Tab:CreateLabel(text)
	self._elementCount = self._elementCount + 1
	local label = Create("TextLabel", {
		LayoutOrder = self._elementCount,
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
		Text = text or "",
		TextColor3 = Theme.SubText,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = self.Content,
	})
	return label
end

return Library
