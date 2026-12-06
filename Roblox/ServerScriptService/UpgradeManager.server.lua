--!strict

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EconomyService = require(script.Parent.Modules.EconomyService)
local GameConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))

local buttonsFolder = workspace:WaitForChild("UpgradeButtons")
local connections: { [Instance]: { RBXScriptConnection } } = {}
local disabled: { [Instance]: boolean } = {}
local debounce: { [number]: number } = {}

local function createLabel(button: BasePart, displayName: string, cost: number)
	local old = button:FindFirstChild("UpgradeLabel")
	if old then
		old:Destroy()
	end
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "UpgradeLabel"
	billboard.Adornee = button
	billboard.Size = UDim2.fromOffset(220, 60)
	billboard.StudsOffset = Vector3.new(0, 3, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = button

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(20, 20, 35)
	label.BackgroundTransparency = 0.15
	label.TextColor3 = Color3.fromRGB(255, 245, 180)
	label.TextStrokeTransparency = 0.4
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Text = string.format("%s\n%d StarCoins", displayName, cost)
	label.Parent = billboard
end

local function disableButton(button: BasePart)
	disabled[button] = true
	button.CanTouch = false
	button.Transparency = 0.55
	local gui = button:FindFirstChild("UpgradeLabel")
	local label = gui and gui:FindFirstChildOfClass("TextLabel")
	if label then
		label.Text = "SOLD OUT"
	end
end

local function configureButton(instance: Instance)
	if not instance:IsA("BasePart") or not buttonsFolder:IsAncestorOf(instance) or connections[instance] then
		return
	end
	local upgradeId = instance:GetAttribute("UpgradeId")
	if type(upgradeId) ~= "string" then
		return
	end
	local upgrade = GameConfig.Upgrades[upgradeId]
	local cost = instance:GetAttribute("Cost")
	if not upgrade or type(cost) ~= "number" or cost ~= upgrade.Cost then
		warn("Ignoring invalid upgrade button:", instance:GetFullName())
		return
	end

	createLabel(instance, upgrade.DisplayName, upgrade.Cost)
	local touchConnection = instance.Touched:Connect(function(hit: BasePart)
		if disabled[instance] then
			return
		end
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		if not player or not character or player:GetAttribute("DataLoaded") ~= true then
			return
		end
		local now = os.clock()
		if now - (debounce[player.UserId] or 0) < 1 then
			return
		end
		debounce[player.UserId] = now
		if not EconomyService.PurchaseUpgrade(player, upgradeId, upgrade.Cost) then
			return
		end

		disableButton(instance)
		local sound = instance:FindFirstChild("PurchaseSound")
		if sound and sound:IsA("Sound") then
			sound:Play()
		end
		local burst = instance:FindFirstChildOfClass("ParticleEmitter")
		if burst then
			burst:Emit(25)
			Debris:AddItem(burst:Clone(), 3)
		end
	end)
	connections[instance] = { touchConnection }
end

local function removeButton(instance: Instance)
	local buttonConnections = connections[instance]
	if buttonConnections then
		for _, connection in buttonConnections do
			connection:Disconnect()
		end
	end
	connections[instance] = nil
	disabled[instance] = nil
end

for _, instance in CollectionService:GetTagged("UpgradeButton") do
	configureButton(instance)
end

CollectionService:GetInstanceAddedSignal("UpgradeButton"):Connect(configureButton)
CollectionService:GetInstanceRemovedSignal("UpgradeButton"):Connect(removeButton)
buttonsFolder.DescendantAdded:Connect(function(instance: Instance)
	if CollectionService:HasTag(instance, "UpgradeButton") then
		configureButton(instance)
	end
end)

Players.PlayerRemoving:Connect(function(player: Player)
	debounce[player.UserId] = nil
end)
