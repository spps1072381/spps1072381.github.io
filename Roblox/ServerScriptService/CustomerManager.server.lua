--!strict

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local EconomyService = require(script.Parent.Modules.EconomyService)
local CustomerService = require(script.Parent.Modules.CustomerService)
local GameConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))

type CustomerRecord = {
	Model: Model,
	Humanoid: Humanoid,
	Root: BasePart,
	MoveConnection: RBXScriptConnection?,
	Prompt: ProximityPrompt,
	StartedAt: number?,
	Removed: boolean,
}

local spawnPoint = workspace:WaitForChild("SpawnPoint") :: BasePart
local queuePoints = workspace:WaitForChild("QueuePoints")
local points = {
	queuePoints:WaitForChild("Point1") :: BasePart,
	queuePoints:WaitForChild("Point2") :: BasePart,
	queuePoints:WaitForChild("Point3") :: BasePart,
}
local templates = ServerStorage:WaitForChild("AlienCustomers")
local records: { CustomerRecord } = {}

local function getHead(model: Model): BasePart?
	local head = model:FindFirstChild("Head")
	return if head and head:IsA("BasePart") then head else nil
end

local function setPatienceBar(record: CustomerRecord, startedAt: number, duration: number)
	local head = getHead(record.Model)
	if not head then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "OrderBillboard"
	gui.Size = UDim2.fromOffset(190, 54)
	gui.StudsOffset = Vector3.new(0, 2.8, 0)
	gui.AlwaysOnTop = true
	gui.Parent = head

	local label = Instance.new("TextLabel")
	label.Name = "DishName"
	label.Size = UDim2.new(1, 0, 0.62, 0)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	local dishId = record.Model:GetAttribute("OrderId")
	local dish = if type(dishId) == "string" then GameConfig.Dishes[dishId] else nil
	label.Text = if dish then dish.DisplayName else "Unknown order"
	label.Parent = gui

	local track = Instance.new("Frame")
	track.Name = "Track"
	track.Position = UDim2.new(0, 0, 0.72, 0)
	track.Size = UDim2.new(1, 0, 0.2, 0)
	track.BackgroundColor3 = Color3.fromRGB(55, 55, 55)
	track.BorderSizePixel = 0
	track.Parent = gui
	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.Size = UDim2.fromScale(1, 1)
	bar.BackgroundColor3 = Color3.fromRGB(50, 220, 90)
	bar.BorderSizePixel = 0
	bar.Parent = track

	task.spawn(function()
		while gui.Parent and not record.Removed do
			local remaining = math.clamp(1 - (os.clock() - startedAt) / duration, 0, 1)
			bar.Size = UDim2.fromScale(remaining, 1)
			bar.BackgroundColor3 = Color3.fromRGB(235, 55, 45):Lerp(
				Color3.fromRGB(55, 220, 80),
				remaining
			)
			task.wait(0.1)
		end
	end)
end

local function clearFromQueue(record: CustomerRecord)
	for index, current in records do
		if current == record then
			table.remove(records, index)
			break
		end
	end
	record.Removed = true
	if record.MoveConnection then
		record.MoveConnection:Disconnect()
		record.MoveConnection = nil
	end
	record.Prompt.Enabled = false
	CollectionService:RemoveTag(record.Model, "ActiveCustomer")
end

local function updateQueue()
	for index, record in records do
		if record.Removed or not record.Model.Parent then
			continue
		end
		record.Model:SetAttribute("IsFrontCustomer", index == 1)
		record.Prompt.Enabled = false
		record.Humanoid:MoveTo(points[index].Position)
		if index == 1 then
			if record.MoveConnection then
				record.MoveConnection:Disconnect()
			end
			record.MoveConnection = record.Humanoid.MoveToFinished:Connect(function(reached: boolean)
				if not reached or record.Removed or records[1] ~= record or record.StartedAt then
					return
				end
				local dishIds = {}
				for id in pairs(GameConfig.Dishes) do
					table.insert(dishIds, id)
				end
				local orderId = dishIds[math.random(1, #dishIds)]
				record.Model:SetAttribute("OrderId", orderId)
				record.StartedAt = os.clock()
				record.Prompt.Enabled = true
				local patience = 30 + EconomyService.GetCustomerPatienceBonus()
				setPatienceBar(record, record.StartedAt, patience)
				task.delay(patience, function()
					if record.Removed or records[1] ~= record or not record.Model.Parent then
						return
					end
					clearFromQueue(record)
					updateQueue()
					local angry = Instance.new("ParticleEmitter")
					angry.Texture = "rbxasset://textures/particles/sparkles_main.dds"
					angry.Color = ColorSequence.new(Color3.fromRGB(255, 70, 30))
					angry.Rate = 30
					angry.Lifetime = NumberRange.new(0.4, 0.8)
					angry.Parent = record.Root
					Debris:AddItem(angry, 2)
					record.Humanoid:MoveTo(spawnPoint.Position)
					task.delay(5, function()
						if record.Model.Parent then
							record.Model:Destroy()
						end
					end)
				end)
			end)
		end
	end
end

local function spawnCustomer()
	local available = templates:GetChildren()
	if #available == 0 then
		warn("ServerStorage.AlienCustomers has no customer models.")
		return
	end
	local template = available[math.random(1, #available)]
	if not template:IsA("Model") then
		return
	end
	local customer = template:Clone()
	local humanoid = customer:FindFirstChildOfClass("Humanoid")
	local root = customer:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		customer:Destroy()
		warn("Customer template needs a Humanoid and HumanoidRootPart.")
		return
	end
	customer:PivotTo(spawnPoint.CFrame)
	customer.Parent = workspace

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "DeliverOrderPrompt"
	prompt.ActionText = "Deliver order"
	prompt.ObjectText = "Customer"
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = root

	local record: CustomerRecord = {
		Model = customer,
		Humanoid = humanoid,
		Root = root,
		MoveConnection = nil,
		Prompt = prompt,
		StartedAt = nil,
		Removed = false,
	}
	table.insert(records, record)
	CollectionService:AddTag(customer, "ActiveCustomer")
	updateQueue()
end

CustomerService.Served.Event:Connect(function(customer: Instance, player: Player)
	if not customer:IsA("Model") or records[1] == nil or records[1].Model ~= customer then
		return
	end
	local record = records[1]
	if record.Removed or customer:GetAttribute("IsFrontCustomer") ~= true then
		return
	end
	clearFromQueue(record)
	updateQueue()
	record.Humanoid.Jump = true
	local animator = record.Humanoid:FindFirstChildOfClass("Animator")
	if animator then
		local animation = Instance.new("Animation")
		animation.AnimationId = "rbxassetid://507771019"
		local ok, track = pcall(function()
			return animator:LoadAnimation(animation)
		end)
		if ok then
			track:Play()
		end
		Debris:AddItem(animation, 2)
	end
	record.Humanoid:MoveTo(spawnPoint.Position - spawnPoint.CFrame.LookVector * 12)
	task.delay(6, function()
		if record.Model.Parent then
			record.Model:Destroy()
		end
	end)
end)

task.spawn(function()
	while true do
		task.wait(math.random(7, 11))
		if #records < 3 then
			spawnCustomer()
		end
	end
end)
