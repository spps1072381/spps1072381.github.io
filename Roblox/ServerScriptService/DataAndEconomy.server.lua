--!strict

local Players = game:GetService("Players")
local EconomyService = require(script.Parent.Modules.EconomyService)

Players.PlayerAdded:Connect(function(player: Player)
	EconomyService.LoadPlayer(player)
end)

Players.PlayerRemoving:Connect(function(player: Player)
	EconomyService.SavePlayer(player)
	EconomyService.ReleasePlayer(player)
end)

for _, player in Players:GetPlayers() do
	task.spawn(EconomyService.LoadPlayer, player)
end

game:BindToClose(function()
	local pending = 0
	for _, player in Players:GetPlayers() do
		pending += 1
		task.spawn(function()
			EconomyService.SavePlayer(player)
			pending -= 1
		end)
	end
	local deadline = os.clock() + 25
	while pending > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end)

task.spawn(function()
	while true do
		task.wait(60)
		for _, player in Players:GetPlayers() do
			if player:GetAttribute("DataLoaded") == true then
				task.spawn(EconomyService.SavePlayer, player)
			end
		end
	end
end)
