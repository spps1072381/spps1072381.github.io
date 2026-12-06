--!strict

local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local EconomyService = require(script.Parent.Modules.EconomyService)
local ServerState = require(script.Parent.Modules.ServerState)

local isEventActive = false

local function alert(message: string, duration: number)
	ServerState.GlobalAlert:FireAllClients({
		Kind = "random",
		Message = message,
		Duration = duration,
	})
end

local function startKitchenFire()
	local firePart = workspace:WaitForChild("StallFirePart") :: BasePart
	local fire = firePart:FindFirstChildOfClass("Fire")
	local smoke = firePart:FindFirstChildOfClass("Smoke")
	if not fire or not smoke then
		warn("StallFirePart needs Fire and Smoke instances.")
		return
	end
	isEventActive = true
	ServerScriptService:SetAttribute("AssemblyPaused", true)
	fire.Enabled = true
	smoke.Enabled = true
	alert("KITCHEN FIRE! Get an extinguisher and hold the prompt to put it out!", 8)

	local prompt = firePart:FindFirstChild("ExtinguishPrompt")
	if not prompt then
		prompt = Instance.new("ProximityPrompt")
		prompt.Name = "ExtinguishPrompt"
		prompt.ActionText = "Extinguish"
		prompt.ObjectText = "Kitchen Fire"
		prompt.HoldDuration = 3
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = firePart
	end
	local extinguishPrompt = prompt :: ProximityPrompt
	extinguishPrompt.Enabled = true
	local rack = workspace:WaitForChild("ExtinguisherRack") :: BasePart
	local rackPrompt = rack:FindFirstChild("GetExtinguisherPrompt")
	if not rackPrompt then
		rackPrompt = Instance.new("ProximityPrompt")
		rackPrompt.Name = "GetExtinguisherPrompt"
		rackPrompt.ActionText = "Take extinguisher"
		rackPrompt.ObjectText = "Extinguisher Rack"
		rackPrompt.MaxActivationDistance = 10
		rackPrompt.RequiresLineOfSight = false
		rackPrompt.Parent = rack
	end
	local extinguisherTemplate = ServerStorage:WaitForChild("Tools"):WaitForChild("FireExtinguisher")
	local rackConnection = (rackPrompt :: ProximityPrompt).Triggered:Connect(function(player: Player)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") or (root.Position - rack.Position).Magnitude >= 12 then
			return
		end
		local backpack = player:FindFirstChildOfClass("Backpack")
		if backpack and not backpack:FindFirstChild("FireExtinguisher")
			and not (character and character:FindFirstChild("FireExtinguisher")) then
			extinguisherTemplate:Clone().Parent = backpack
		end
	end)

	local finished = false
	local function stopFire()
		if finished then
			return
		end
		finished = true
		extinguishPrompt.Enabled = false
		fire.Enabled = false
		smoke.Enabled = false
		ServerScriptService:SetAttribute("AssemblyPaused", false)
		isEventActive = false
		rackConnection:Disconnect()
		alert("The kitchen fire is out. The market is open again!", 4)
	end

	local fireConnection = extinguishPrompt.Triggered:Connect(function(player: Player)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local tool = character and character:FindFirstChild("FireExtinguisher")
		if not root or not root:IsA("BasePart") or not tool or not tool:IsA("Tool")
			or (root.Position - firePart.Position).Magnitude >= 12 then
			return
		end
		stopFire()
	end)

	while not finished do
		task.wait(1)
		for _, player in Players:GetPlayers() do
			if player:GetAttribute("DataLoaded") == true then
				EconomyService.SpendCoins(player, 5)
			end
		end
	end
	fireConnection:Disconnect()
end

local function startHealthInspection()
	local spawnFolder = workspace:WaitForChild("GarbageSpawns")
	local positions: { BasePart } = {}
	for _, spawn in spawnFolder:GetChildren() do
		if spawn:IsA("BasePart") then
			table.insert(positions, spawn)
		end
	end
	if #positions < 3 then
		warn("Workspace.GarbageSpawns needs at least three spawn parts.")
		return
	end
	isEventActive = true
	alert("GALACTIC HEALTH INSPECTOR! Clean all 3 toxic piles in 18 seconds!", 7)
	local remaining = 3
	local garbageParts: { BasePart } = {}
	for index = 1, 3 do
		local spawn = positions[index]
		local garbage = Instance.new("Part")
		garbage.Name = "ToxicGarbage"
		garbage.Size = Vector3.new(2.5, 1, 2.5)
		garbage.Material = Enum.Material.Neon
		garbage.Color = Color3.fromRGB(100, 255, 40)
		garbage.Anchored = true
		garbage.CFrame = spawn.CFrame * CFrame.new(0, 1, 0)
		garbage.Parent = workspace
		table.insert(garbageParts, garbage)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Clean"
		prompt.ObjectText = "Toxic garbage"
		prompt.MaxActivationDistance = 10
		prompt.HoldDuration = 1
		prompt.RequiresLineOfSight = false
		prompt.Parent = garbage
		prompt.Triggered:Connect(function(player: Player)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not root or not root:IsA("BasePart") or (root.Position - garbage.Position).Magnitude >= 12
				or not garbage.Parent then
				return
			end
			garbage:Destroy()
			remaining -= 1
		end)
	end
	task.delay(18, function()
		if remaining > 0 then
			for _, player in Players:GetPlayers() do
				EconomyService.SpendCoins(player, 100)
			end
			alert("Inspection failed! The market was fined 100 StarCoins.", 5)
		else
			alert("Inspection passed! The market is spotless.", 4)
		end
		for _, garbage in garbageParts do
			if garbage.Parent then
				garbage:Destroy()
			end
		end
		isEventActive = false
	end)
end

task.spawn(function()
	while true do
		task.wait(math.random(90, 120))
		if isEventActive then
			continue
		end
		if math.random(1, 2) == 1 then
			startKitchenFire()
		else
			startHealthInspection()
		end
	end
end)
