--!strict

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EconomyService = require(script.Parent.Modules.EconomyService)
local ServerState = require(script.Parent.Modules.ServerState)
local GameConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))

local ADMIN_WHITELIST: { [number]: boolean } = { [game.CreatorId] = true }
local activeEvent = false
local coinToggleEnabled = false
local lastRequest: { [number]: number } = {}
local coinToggleLastRequest: { [number]: number } = {}
local randomGenerator = Random.new()

ServerState.CheckAdminStatus.OnServerInvoke = function(player: Player): boolean
	return ADMIN_WHITELIST[player.UserId] == true
end

local function announce(message: string, duration: number)
	ServerState.GlobalAlert:FireAllClients({
		Kind = "admin",
		Message = message,
		Duration = duration,
	})
end

local function playersWithHumanoids(): { { Player: Player, Character: Model, Humanoid: Humanoid } }
	local result = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if character and humanoid then
			table.insert(result, {
				Player = player,
				Character = character,
				Humanoid = humanoid,
			})
		end
	end
	return result
end

local function stinkyRain()
	announce("STINKY TOFU METEOR SHOWER! Take cover!", 7)
	local touchTimes: { [number]: number } = {}
	for index = 1, 60 do
		task.delay((index - 1) * 0.25, function()
			local center = workspace:GetAttribute("MarketCenter")
			local centerPosition = if typeof(center) == "Vector3" then center else Vector3.zero
			local offset = Vector3.new(randomGenerator:NextNumber(-100, 100), 0, randomGenerator:NextNumber(-100, 100))
			local meteor = Instance.new("Part")
			meteor.Name = "StinkyTofuMeteor"
			meteor.Shape = Enum.PartType.Ball
			meteor.Size = Vector3.new(9, 9, 9)
			meteor.Material = Enum.Material.Neon
			meteor.Color = Color3.fromRGB(90, 255, 35)
			meteor.Position = centerPosition + offset + Vector3.new(0, 130, 0)
			meteor.CanCollide = true
			meteor.Parent = workspace
			meteor.AssemblyLinearVelocity = Vector3.new(0, -55, 0)
			meteor.Touched:Connect(function(hit: BasePart)
				local character = hit:FindFirstAncestorOfClass("Model")
				local player = character and Players:GetPlayerFromCharacter(character)
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if not player or not humanoid or not root or not root:IsA("BasePart")
					or os.clock() - (touchTimes[player.UserId] or 0) < 1.5 then
					return
				end
				touchTimes[player.UserId] = os.clock()
				local displacement = root.Position - meteor.Position
				local direction = if displacement.Magnitude > 0 then displacement.Unit else Vector3.yAxis
				root.AssemblyLinearVelocity = direction * 75 + Vector3.new(0, 50, 0)
				humanoid.PlatformStand = true
				task.delay(1.5, function()
					if humanoid.Parent then
						humanoid.PlatformStand = false
					end
				end)
			end)
			Debris:AddItem(meteor, 10)
		end)
	end
	task.wait(15)
end

local function giantAliens()
	announce("ATTACK OF THE GIANT ALIENS! Everyone is growing!", 6)
	local originals: { { Humanoid: Humanoid, Description: HumanoidDescription } } = {}
	for _, entry in playersWithHumanoids() do
		local ok, description = pcall(function()
			return entry.Humanoid:GetAppliedDescription()
		end)
		if ok then
			local original = description:Clone()
			table.insert(originals, { Humanoid = entry.Humanoid, Description = original })
			description.HeightScale *= 3
			description.WidthScale *= 3
			description.DepthScale *= 3
			pcall(function()
				entry.Humanoid:ApplyDescriptionAsync(description)
			end)
			Debris:AddItem(description, 35)
		end
	end
	task.wait(30)
	for _, original in originals do
		if original.Humanoid.Parent then
			pcall(function()
				original.Humanoid:ApplyDescriptionAsync(original.Description)
			end)
		end
		original.Description:Destroy()
	end
end

local function discoFever()
	announce("DISCO FEVER! Dance time — 2x StarCoins for 30 seconds!", 7)
	EconomyService.SetMultiplier("DiscoFever", 2)
	local oldAmbient = Lighting.Ambient
	local speedSnapshots: { { Humanoid: Humanoid, WalkSpeed: number } } = {}
	local animationTracks: { AnimationTrack } = {}
	for _, entry in playersWithHumanoids() do
		table.insert(speedSnapshots, { Humanoid = entry.Humanoid, WalkSpeed = entry.Humanoid.WalkSpeed })
		entry.Humanoid.WalkSpeed = 0
		local animator = entry.Humanoid:FindFirstChildOfClass("Animator")
		if animator then
			local animation = Instance.new("Animation")
			animation.AnimationId = "rbxassetid://507771019"
			local ok, track = pcall(function()
				return animator:LoadAnimation(animation)
			end)
			if ok then
				track.Looped = true
				track:Play()
				table.insert(animationTracks, track)
			end
			Debris:AddItem(animation, 35)
		end
	end
	task.delay(10, function()
		for _, snapshot in speedSnapshots do
			if snapshot.Humanoid.Parent then
				snapshot.Humanoid.WalkSpeed = snapshot.WalkSpeed
			end
		end
	end)
	local endsAt = os.clock() + 30
	while os.clock() < endsAt do
		local hue = (os.clock() % 3) / 3
		Lighting.Ambient = Color3.fromHSV(hue, 1, 1)
		task.wait(0.2)
	end
	Lighting.Ambient = oldAmbient
	EconomyService.SetMultiplier("DiscoFever", 0)
	for _, snapshot in speedSnapshots do
		if snapshot.Humanoid.Parent then
			snapshot.Humanoid.WalkSpeed = snapshot.WalkSpeed
		end
	end
	for _, track in animationTracks do
		track:Stop()
		track:Destroy()
	end
end

local function spicyBoom()
	announce("SUPER SPICY ROCKET RUN! Hold on tight!", 5)
	local snapshots: { { Humanoid: Humanoid, WalkSpeed: number, Fire: Fire? } } = {}
	for _, entry in playersWithHumanoids() do
		local head = entry.Character:FindFirstChild("Head")
		local fire: Fire? = nil
		if head and head:IsA("BasePart") then
			fire = Instance.new("Fire")
			fire.Color = Color3.fromRGB(255, 80, 10)
			fire.SecondaryColor = Color3.fromRGB(255, 220, 30)
			fire.Parent = head
		end
		table.insert(snapshots, {
			Humanoid = entry.Humanoid,
			WalkSpeed = entry.Humanoid.WalkSpeed,
			Fire = fire,
		})
		entry.Humanoid.WalkSpeed = 36
	end
	local endsAt = os.clock() + 8
	while os.clock() < endsAt do
		for _, snapshot in snapshots do
			if snapshot.Humanoid.Parent then
				snapshot.Humanoid:Move(Vector3.new(0, 0, -1), true)
			end
		end
		task.wait()
	end
	for _, snapshot in snapshots do
		if snapshot.Humanoid.Parent then
			snapshot.Humanoid.WalkSpeed = snapshot.WalkSpeed
		end
		if snapshot.Fire then
			snapshot.Fire:Destroy()
		end
	end
end

local commands = {
	stinky_rain = stinkyRain,
	giant_aliens = giantAliens,
	disco_fever = discoFever,
	spicy_boom = spicyBoom,
}

local function toggleCoins(player: Player)
	if ADMIN_WHITELIST[player.UserId] ~= true then
		return
	end
	local now = os.clock()
	local previousRequest = coinToggleLastRequest[player.UserId]
	if previousRequest and now - previousRequest < 2 then
		return
	end
	coinToggleLastRequest[player.UserId] = now
	coinToggleEnabled = not coinToggleEnabled
	EconomyService.SetMultiplier("AdminCoinToggle", if coinToggleEnabled then 2 else 0)
	announce(if coinToggleEnabled then "ADMIN BONUS: 2x StarCoins enabled!" else "ADMIN BONUS: 2x StarCoins disabled.", 5)
end

local function trigger(player: Player, commandId: any)
	if ADMIN_WHITELIST[player.UserId] ~= true or type(commandId) ~= "string" then
		return
	end
	if commandId == "double_coins" then
		toggleCoins(player)
		return
	end
	local command = commands[commandId]
	if not command or not GameConfig.AdminCommands[commandId] or activeEvent then
		return
	end
	local now = os.clock()
	local previousRequest = lastRequest[player.UserId]
	if previousRequest and now - previousRequest < 2 then
		return
	end
	lastRequest[player.UserId] = now
	activeEvent = true
	task.spawn(function()
		local ok, err = pcall(command)
		if not ok then
			warn("Admin event failed:", err)
		end
		activeEvent = false
	end)
end

ServerState.TriggerAdminAbuse.OnServerEvent:Connect(function(player: Player, commandId: any)
	if ADMIN_WHITELIST[player.UserId] ~= true then
		return
	end
	trigger(player, commandId)
end)

Players.PlayerAdded:Connect(function(player: Player)
	player.Chatted:Connect(function(message: string)
		if ADMIN_WHITELIST[player.UserId] ~= true then
			return
		end
		local commandId = string.match(message, "^/abuse%s+(%S+)$")
		if commandId then
			trigger(player, commandId)
		end
	end)
end)

for _, player in Players:GetPlayers() do
	task.spawn(function()
		player.Chatted:Connect(function(message: string)
			if ADMIN_WHITELIST[player.UserId] == true then
				local commandId = string.match(message, "^/abuse%s+(%S+)$")
				if commandId then
					trigger(player, commandId)
				end
			end
		end)
	end)
end

Players.PlayerRemoving:Connect(function(player: Player)
	lastRequest[player.UserId] = nil
	coinToggleLastRequest[player.UserId] = nil
end)
