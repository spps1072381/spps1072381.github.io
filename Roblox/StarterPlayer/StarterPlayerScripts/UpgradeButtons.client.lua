--!strict

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local upgradePurchased = remotes:WaitForChild("UpgradePurchased") :: RemoteEvent

local function getOwnedAttribute(upgradeId: any): string?
	if upgradeId == "Upgrade_Speed" then
		return "HasSpeedUpgrade"
	elseif upgradeId == "Upgrade_Price" then
		return "HasPriceUpgrade"
	elseif upgradeId == "Upgrade_Decor" then
		return "HasDecorUpgrade"
	end
	return nil
end

local function hideOwnedButton(instance: Instance)
	if not instance:IsA("BasePart") then
		return
	end
	local upgradeId = instance:GetAttribute("UpgradeId")
	local ownedAttribute = getOwnedAttribute(upgradeId)
	if not ownedAttribute or player:GetAttribute(ownedAttribute) ~= true then
		return
	end
	instance.LocalTransparencyModifier = 1
	local gui = instance:FindFirstChild("UpgradeLabel")
	if gui and gui:IsA("BillboardGui") then
		gui.Enabled = false
	end
end

local function applyOwnedUpgrade(upgradeId: string)
	for _, instance in CollectionService:GetTagged("UpgradeButton") do
		if instance:GetAttribute("UpgradeId") == upgradeId then
			hideOwnedButton(instance)
		end
	end
end

local function watchButton(instance: Instance)
	if not instance:IsA("BasePart") then
		return
	end
	local upgradeId = instance:GetAttribute("UpgradeId")
	local attributeName = getOwnedAttribute(upgradeId)
	if attributeName and player:GetAttribute(attributeName) == true then
		hideOwnedButton(instance)
	end
end

for _, instance in CollectionService:GetTagged("UpgradeButton") do
	watchButton(instance)
end
CollectionService:GetInstanceAddedSignal("UpgradeButton"):Connect(watchButton)
upgradePurchased.OnClientEvent:Connect(function(upgradeId: any)
	if type(upgradeId) == "string" then
		applyOwnedUpgrade(upgradeId)
	end
end)

player:GetAttributeChangedSignal("HasSpeedUpgrade"):Connect(function()
	if player:GetAttribute("HasSpeedUpgrade") == true then
		applyOwnedUpgrade("Upgrade_Speed")
	end
end)
player:GetAttributeChangedSignal("HasPriceUpgrade"):Connect(function()
	if player:GetAttribute("HasPriceUpgrade") == true then
		applyOwnedUpgrade("Upgrade_Price")
	end
end)
player:GetAttributeChangedSignal("HasDecorUpgrade"):Connect(function()
	if player:GetAttribute("HasDecorUpgrade") == true then
		applyOwnedUpgrade("Upgrade_Decor")
	end
end)
