--!strict

local DataStoreService = game:GetService("DataStoreService")
local ServerState = require(script.Parent.ServerState)

type PlayerProfile = {
	StarCoins: number,
	OwnedUpgrades: { [string]: boolean },
}

local store = DataStoreService:GetDataStore("AlienNightMarket_v1")
local profiles: { [Player]: PlayerProfile } = {}
local loading: { [Player]: boolean } = {}
local saving: { [Player]: boolean } = {}
local EconomyService = {}
local multipliers: { [string]: number } = {}
local GlobalServerMultiplier = 1

local function recalculateMultiplier()
	local combined = 1
	for _, multiplier in pairs(multipliers) do
		combined *= multiplier
	end
	GlobalServerMultiplier = math.clamp(combined, 0, 10)
end

local function updateVisibleCoins(player: Player, amount: number)
	local leaderstats = player:FindFirstChild("leaderstats")
	local coinValue = leaderstats and leaderstats:FindFirstChild("StarCoins")
	if coinValue and coinValue:IsA("IntValue") then
		coinValue.Value = amount
	end
	player:SetAttribute("StarCoins", amount)
end

local function retryStore(operation: () -> any): (boolean, any)
	local lastError: any = nil
	for attempt = 1, 3 do
		local ok, result = pcall(operation)
		if ok then
			return true, result
		end
		lastError = result
		if attempt < 3 then
			task.wait(attempt)
		end
	end
	warn("Alien Night Market data store operation failed after 3 attempts:", lastError)
	return false, lastError
end

function EconomyService.LoadPlayer(player: Player)
	if loading[player] or profiles[player] then
		return
	end
	loading[player] = true
	local key = "Player_" .. tostring(player.UserId)
	local ok, data = retryStore(function()
		return store:GetAsync(key)
	end)
	if not ok then
		loading[player] = nil
		player:Kick("Your market data could not be loaded. Please rejoin in a moment.")
		return
	end
	if player.Parent ~= game:GetService("Players") then
		loading[player] = nil
		return
	end

	local coins = 100
	local upgrades: { [string]: boolean } = {}
	if type(data) == "table" then
		if type(data.StarCoins) == "number" and data.StarCoins >= 0 then
			coins = math.floor(data.StarCoins)
		end
		if type(data.OwnedUpgrades) == "table" then
			for upgradeId, owned in pairs(data.OwnedUpgrades) do
				if type(upgradeId) == "string" and owned == true then
					upgrades[upgradeId] = true
				end
			end
		end
	end

	local profile: PlayerProfile = {
		StarCoins = coins,
		OwnedUpgrades = upgrades,
	}
	profiles[player] = profile
	loading[player] = nil

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player
	local coinValue = Instance.new("IntValue")
	coinValue.Name = "StarCoins"
	coinValue.Value = coins
	coinValue.Parent = leaderstats
	player:SetAttribute("DataLoaded", true)
	player:SetAttribute("HasSpeedUpgrade", upgrades.Upgrade_Speed == true)
	player:SetAttribute("HasPriceUpgrade", upgrades.Upgrade_Price == true)
	player:SetAttribute("HasDecorUpgrade", upgrades.Upgrade_Decor == true)
	updateVisibleCoins(player, coins)
end

function EconomyService.SavePlayer(player: Player): boolean
	while saving[player] do
		task.wait()
	end
	local profile = profiles[player]
	if not profile then
		return true
	end
	saving[player] = true
	local key = "Player_" .. tostring(player.UserId)
	local payload = {
		StarCoins = profile.StarCoins,
		OwnedUpgrades = profile.OwnedUpgrades,
	}
	local ok = retryStore(function()
		return store:UpdateAsync(key, function()
			return payload
		end)
	end)
	saving[player] = nil
	return ok
end

function EconomyService.ReleasePlayer(player: Player)
	while saving[player] do
		task.wait()
	end
	profiles[player] = nil
end

function EconomyService.GetCoins(player: Player): number
	local profile = profiles[player]
	return if profile then profile.StarCoins else 0
end

function EconomyService.SpendCoins(player: Player, amount: number): boolean
	local profile = profiles[player]
	if not profile or amount <= 0 or amount ~= amount or amount == math.huge then
		return false
	end
	local cost = math.floor(amount)
	if profile.StarCoins < cost then
		return false
	end
	profile.StarCoins -= cost
	updateVisibleCoins(player, profile.StarCoins)
	return true
end

function EconomyService.AddCoins(player: Player, baseAmount: number): number
	local profile = profiles[player]
	if not profile or baseAmount <= 0 or baseAmount ~= baseAmount or baseAmount == math.huge then
		return 0
	end
	local playerMultiplier = if profile.OwnedUpgrades.Upgrade_Price then 1.25 else 1
	local earned = math.max(0, math.floor(baseAmount * playerMultiplier * GlobalServerMultiplier))
	profile.StarCoins += earned
	updateVisibleCoins(player, profile.StarCoins)
	ServerState.CoinEarned:FireClient(player, earned)
	return earned
end

function EconomyService.OwnsUpgrade(player: Player, upgradeId: string): boolean
	local profile = profiles[player]
	return profile ~= nil and profile.OwnedUpgrades[upgradeId] == true
end

function EconomyService.PurchaseUpgrade(player: Player, upgradeId: string, cost: number): boolean
	local profile = profiles[player]
	if not profile or profile.OwnedUpgrades[upgradeId] or not EconomyService.SpendCoins(player, cost) then
		return false
	end
	profile.OwnedUpgrades[upgradeId] = true
	if upgradeId == "Upgrade_Speed" then
		player:SetAttribute("HasSpeedUpgrade", true)
	elseif upgradeId == "Upgrade_Price" then
		player:SetAttribute("HasPriceUpgrade", true)
	elseif upgradeId == "Upgrade_Decor" then
		player:SetAttribute("HasDecorUpgrade", true)
	end
	return true
end

function EconomyService.GetPrepTime(player: Player, baseTime: number): number
	return if EconomyService.OwnsUpgrade(player, "Upgrade_Speed") then baseTime * 0.75 else baseTime
end

function EconomyService.GetCustomerPatienceBonus(): number
	for player, profile in pairs(profiles) do
		if player.Parent == game:GetService("Players") and profile.OwnedUpgrades.Upgrade_Decor then
			return 5
		end
	end
	return 0
end

function EconomyService.SetGlobalServerMultiplier(multiplier: number)
	multipliers.Global = math.clamp(multiplier, 0, 10)
	recalculateMultiplier()
end

function EconomyService.SetMultiplier(source: string, multiplier: number)
	if multiplier <= 0 then
		multipliers[source] = nil
	else
		multipliers[source] = math.clamp(multiplier, 0.1, 10)
	end
	recalculateMultiplier()
end

function EconomyService.GetGlobalServerMultiplier(): number
	return GlobalServerMultiplier
end

return EconomyService
