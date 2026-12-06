--!strict

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local EconomyService = require(script.Parent.Modules.EconomyService)
local ServerState = require(script.Parent.Modules.ServerState)
local GameConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))

type PlacedIngredient = {
	Name: string,
}

local ingredientTemplates = ServerStorage:WaitForChild("Ingredients")
local dishTemplates = ServerStorage:WaitForChild("Dishes")
local assemblyTable = workspace:WaitForChild("AssemblyTable") :: BasePart
local placedIngredients: { PlacedIngredient } = {}
local propFolder = Instance.new("Folder")
propFolder.Name = "AssemblyProps"
propFolder.Parent = workspace
local prepBusy = false
local stationConnections: { [Instance]: RBXScriptConnection } = {}
local deliveryConnections: { [Instance]: RBXScriptConnection } = {}

local function getRoot(character: Model): BasePart?
	local root = character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function isClose(player: Player, part: BasePart, distance: number): boolean
	local character = player.Character
	local root = if character then getRoot(character) else nil
	return root ~= nil and (root.Position - part.Position).Magnitude < distance
end

local function hasTool(player: Player, toolName: string): boolean
	local character = player.Character
	local backpack = player:FindFirstChildOfClass("Backpack")
	return (character ~= nil and character:FindFirstChild(toolName) ~= nil)
		or (backpack ~= nil and backpack:FindFirstChild(toolName) ~= nil)
end

local function clearAssembly()
	table.clear(placedIngredients)
	for _, prop in propFolder:GetChildren() do
		prop:Destroy()
	end
end

local function spawnIngredientProp(ingredientName: string, index: number)
	local template = ingredientTemplates:FindFirstChild(ingredientName)
	local sourcePart = if template and template:IsA("Tool") then template:FindFirstChild("Handle") else nil
	local prop: BasePart
	if sourcePart and sourcePart:IsA("BasePart") then
		prop = sourcePart:Clone()
	else
		prop = Instance.new("Part")
		prop.Size = Vector3.new(0.65, 0.35, 0.65)
		prop.Color = Color3.fromRGB(105, 235, 190)
	end
	prop.Name = ingredientName .. "_AssemblyProp"
	prop.Anchored = true
	prop.CanCollide = false
	prop.CFrame = assemblyTable.CFrame
		* CFrame.new((index - 2) * 0.8, assemblyTable.Size.Y / 2 + prop.Size.Y / 2, 0)
	prop.Parent = propFolder
end

local function getMatchingDish(): (string?, boolean)
	local placedCounts: { [string]: number } = {}
	for _, ingredient in placedIngredients do
		placedCounts[ingredient.Name] = (placedCounts[ingredient.Name] or 0) + 1
	end
	local possible = false
	for dishId, dish in pairs(GameConfig.Dishes) do
		local expected: { [string]: number } = {}
		for _, ingredientName in dish.Ingredients do
			expected[ingredientName] = (expected[ingredientName] or 0) + 1
		end
		local subset = true
		for ingredientName, count in pairs(placedCounts) do
			if (expected[ingredientName] or 0) < count then
				subset = false
				break
			end
		end
		if subset then
			possible = true
			if #placedIngredients == #dish.Ingredients then
				local complete = true
				for ingredientName, count in pairs(expected) do
					if (placedCounts[ingredientName] or 0) ~= count then
						complete = false
						break
					end
				end
				if complete then
					return dishId, true
				end
			end
		end
	end
	return nil, possible
end

local function grantDish(player: Player, dishId: string)
	if player.Parent ~= Players then
		return
	end
	local template = dishTemplates:FindFirstChild(dishId)
	if not template or not template:IsA("Tool") then
		warn("Missing ServerStorage.Dishes." .. dishId .. " tool template.")
		return
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		template:Clone().Parent = backpack
	end
end

local function createAssemblyPrompt()
	local prompt = assemblyTable:FindFirstChild("AssemblyPrompt")
	if not prompt then
		prompt = Instance.new("ProximityPrompt")
		prompt.Name = "AssemblyPrompt"
		prompt.ActionText = "Add ingredient"
		prompt.ObjectText = "Assembly Table"
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = assemblyTable
	end
	(prompt :: ProximityPrompt).Triggered:Connect(function(player: Player)
		if prepBusy or ServerScriptService:GetAttribute("AssemblyPaused") == true
			or not isClose(player, assemblyTable, 12) then
			return
		end
		local character = player.Character
		local tool = if character then character:FindFirstChildOfClass("Tool") else nil
		if not tool or tool:GetAttribute("MarketIngredient") ~= true
			or not ingredientTemplates:FindFirstChild(tool.Name) then
			return
		end
		tool:Destroy()
		table.insert(placedIngredients, { Name = tool.Name })
		spawnIngredientProp(tool.Name, #placedIngredients)

		local dishId, possible = getMatchingDish()
		if not possible then
			clearAssembly()
			return
		end
		if not dishId then
			return
		end
		local dish = GameConfig.Dishes[dishId]
		prepBusy = true
		clearAssembly()
		task.delay(EconomyService.GetPrepTime(player, dish.PrepTime), function()
			prepBusy = false
			grantDish(player, dishId)
		end)
	end)
end

local function configureStation(instance: Instance)
	if not instance:IsA("BasePart") or stationConnections[instance] then
		return
	end
	local ingredientName = instance:GetAttribute("IngredientName")
	local template = if type(ingredientName) == "string" then ingredientTemplates:FindFirstChild(ingredientName) else nil
	if type(ingredientName) ~= "string" or not template or not template:IsA("Tool") then
		warn("Ignoring invalid ingredient station:", instance:GetFullName())
		return
	end

	local prompt = instance:FindFirstChild("IngredientPrompt")
	if not prompt then
		prompt = Instance.new("ProximityPrompt")
		prompt.Name = "IngredientPrompt"
		prompt.ActionText = "Collect"
		prompt.ObjectText = ingredientName
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = instance
	end
	stationConnections[instance] = (prompt :: ProximityPrompt).Triggered:Connect(function(player: Player)
		if not isClose(player, instance, 12) or hasTool(player, ingredientName) then
			return
		end
		local backpack = player:FindFirstChildOfClass("Backpack")
		if backpack then
			local tool = template:Clone()
			tool:SetAttribute("MarketIngredient", true)
			tool.Parent = backpack
		end
	end)
end

local function removeStation(instance: Instance)
	local connection = stationConnections[instance]
	if connection then
		connection:Disconnect()
		stationConnections[instance] = nil
	end
end

local function configureCustomer(instance: Instance)
	if not instance:IsA("Model") or deliveryConnections[instance] then
		return
	end
	local root = getRoot(instance)
	local prompt = root and root:FindFirstChild("DeliverOrderPrompt")
	if not root or not prompt or not prompt:IsA("ProximityPrompt") then
		return
	end
	deliveryConnections[instance] = prompt.Triggered:Connect(function(player: Player)
		if instance:GetAttribute("IsFrontCustomer") ~= true or not isClose(player, root, 12) then
			return
		end
		local character = player.Character
		local tool = if character then character:FindFirstChildOfClass("Tool") else nil
		local orderId = instance:GetAttribute("OrderId")
		if not tool or type(orderId) ~= "string" or tool.Name ~= orderId then
			return
		end
		local dish = GameConfig.Dishes[orderId]
		local dishTemplate = dishTemplates:FindFirstChild(orderId)
		if not dish or not dishTemplate or not dishTemplate:IsA("Tool") then
			return
		end
		tool:Destroy()
		EconomyService.AddCoins(player, dish.BasePayout)
		ServerState.CustomerServed:Fire(instance, player)
	end)
end

local function removeCustomer(instance: Instance)
	local connection = deliveryConnections[instance]
	if connection then
		connection:Disconnect()
		deliveryConnections[instance] = nil
	end
end

createAssemblyPrompt()
for _, station in CollectionService:GetTagged("IngredientStation") do
	configureStation(station)
end
CollectionService:GetInstanceAddedSignal("IngredientStation"):Connect(configureStation)
CollectionService:GetInstanceRemovedSignal("IngredientStation"):Connect(removeStation)

for _, customer in CollectionService:GetTagged("ActiveCustomer") do
	configureCustomer(customer)
end
CollectionService:GetInstanceAddedSignal("ActiveCustomer"):Connect(configureCustomer)
CollectionService:GetInstanceRemovedSignal("ActiveCustomer"):Connect(removeCustomer)
