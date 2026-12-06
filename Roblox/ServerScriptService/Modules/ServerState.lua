--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local remoteFolder = ReplicatedStorage:FindFirstChild("Remotes")
if not remoteFolder then
	remoteFolder = Instance.new("Folder")
	remoteFolder.Name = "Remotes"
	remoteFolder.Parent = ReplicatedStorage
end

local function ensureRemoteEvent(name: string): RemoteEvent
	local existing = remoteFolder:FindFirstChild(name)
	if existing and existing:IsA("RemoteEvent") then
		return existing
	end
	if existing then
		existing:Destroy()
	end
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remoteFolder
	return remote
end

local checkAdminStatus = remoteFolder:FindFirstChild("CheckAdminStatus")
if not checkAdminStatus or not checkAdminStatus:IsA("RemoteFunction") then
	if checkAdminStatus then
		checkAdminStatus:Destroy()
	end
	checkAdminStatus = Instance.new("RemoteFunction")
	checkAdminStatus.Name = "CheckAdminStatus"
	checkAdminStatus.Parent = remoteFolder
end

local eventFolder = ServerScriptService:FindFirstChild("ServerEvents")
if not eventFolder then
	eventFolder = Instance.new("Folder")
	eventFolder.Name = "ServerEvents"
	eventFolder.Parent = ServerScriptService
end

local customerServed = eventFolder:FindFirstChild("CustomerServed")
if not customerServed or not customerServed:IsA("BindableEvent") then
	if customerServed then
		customerServed:Destroy()
	end
	customerServed = Instance.new("BindableEvent")
	customerServed.Name = "CustomerServed"
	customerServed.Parent = eventFolder
end

return {
	CoinEarned = ensureRemoteEvent("CoinEarned"),
	GlobalAlert = ensureRemoteEvent("GlobalAlert"),
	TriggerAdminAbuse = ensureRemoteEvent("TriggerAdminAbuse"),
	UpgradePurchased = ensureRemoteEvent("UpgradePurchased"),
	CheckAdminStatus = checkAdminStatus :: RemoteFunction,
	CustomerServed = customerServed :: BindableEvent,
}
