--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local checkAdminStatus = remotes:WaitForChild("CheckAdminStatus") :: RemoteFunction
local triggerAdminAbuse = remotes:WaitForChild("TriggerAdminAbuse") :: RemoteEvent
local GameConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))

local ok, isAdmin = pcall(function()
	return checkAdminStatus:InvokeServer()
end)
if not ok or isAdmin ~= true then
	return
end

local screen = Instance.new("ScreenGui")
screen.Name = "AdminAbuseGui"
screen.ResetOnSpawn = false
screen.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Position = UDim2.new(1, -320, 0.5, -170)
panel.Size = UDim2.fromOffset(290, 360)
panel.BackgroundColor3 = Color3.fromRGB(23, 24, 38)
panel.BorderSizePixel = 0
panel.Parent = screen
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 14)
corner.Parent = panel
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(255, 204, 65)
stroke.Thickness = 2
stroke.Parent = panel

local title = Instance.new("TextLabel")
title.Name = "Title"
title.Size = UDim2.new(1, 0, 0, 52)
title.BackgroundColor3 = Color3.fromRGB(38, 39, 57)
title.Text = "👑 Admin Abuse Panel"
title.TextColor3 = Color3.fromRGB(255, 220, 90)
title.TextScaled = true
title.Font = Enum.Font.GothamBlack
title.Parent = panel
local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 12)
titleCorner.Parent = title

local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 8)
list.HorizontalAlignment = Enum.HorizontalAlignment.Center
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = panel
title.LayoutOrder = 0

local function makeButton(text: string, order: number, commandId: string)
	local button = Instance.new("TextButton")
	button.Name = commandId
	button.LayoutOrder = order
	button.Size = UDim2.new(1, -24, 0, 48)
	button.BackgroundColor3 = Color3.fromRGB(58, 60, 85)
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Text = text
	button.TextScaled = true
	button.TextWrapped = true
	button.Font = Enum.Font.GothamBold
	button.AutoButtonColor = true
	button.Parent = panel
	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 9)
	buttonCorner.Parent = button
	button.Activated:Connect(function()
		triggerAdminAbuse:FireServer(commandId)
		if commandId == "double_coins" then
			button.Text = if button.Text:find("ON") ~= nil then "2x Coins: OFF" else "2x Coins: ON"
		end
	end)
end

local commandIds: { string } = {}
for commandId in pairs(GameConfig.AdminCommands) do
	table.insert(commandIds, commandId)
end
table.sort(commandIds)
for index, commandId in commandIds do
	local command = GameConfig.AdminCommands[commandId]
	makeButton(command.DisplayName, index, commandId)
end
makeButton("2x Coins: OFF", #commandIds + 1, "double_coins")

local dragging = false
local dragInput: InputObject? = nil
local dragStart = Vector2.zero
local startPosition = panel.Position
title.InputBegan:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPosition = panel.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end
end)
title.InputChanged:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch then
		dragInput = input
	end
end)
UserInputService.InputChanged:Connect(function(input: InputObject)
	if dragging and input == dragInput then
		local delta = input.Position - dragStart
		panel.Position = UDim2.new(
			startPosition.X.Scale,
			startPosition.X.Offset + delta.X,
			startPosition.Y.Scale,
			startPosition.Y.Offset + delta.Y
		)
	end
end)
