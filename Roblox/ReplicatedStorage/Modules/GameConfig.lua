--!strict

export type DishData = {
	DisplayName: string,
	Ingredients: { string },
	BasePayout: number,
	PrepTime: number,
}

export type UpgradeData = {
	DisplayName: string,
	Cost: number,
	Description: string,
}

export type AdminCommandData = {
	DisplayName: string,
	Duration: number,
	Description: string,
}

local GameConfig = {}

GameConfig.Dishes = {
	BubbleTea = {
		DisplayName = "Alien Bubble Tea",
		Ingredients = { "Tea", "Milk", "Boba" },
		BasePayout = 25,
		PrepTime = 1.5,
	},
	StinkyTofu = {
		DisplayName = "Radioactive Stinky Tofu",
		Ingredients = { "Tofu", "GreenSauce", "Chili" },
		BasePayout = 45,
		PrepTime = 2,
	},
	AlienChicken = {
		DisplayName = "Crispy Comet Chicken",
		Ingredients = { "AlienMeat", "SpaceFlour", "SecretSpice" },
		BasePayout = 75,
		PrepTime = 2.5,
	},
} :: { [string]: DishData }

GameConfig.Upgrades = {
	Upgrade_Speed = {
		DisplayName = "Rapid Assembly",
		Cost = 150,
		Description = "Prepare dishes 25% faster.",
	},
	Upgrade_Price = {
		DisplayName = "Premium Pricing",
		Cost = 300,
		Description = "Earn 25% more StarCoins.",
	},
	Upgrade_Decor = {
		DisplayName = "Comforting Decor",
		Cost = 500,
		Description = "Customers wait 5 seconds longer.",
	},
} :: { [string]: UpgradeData }

GameConfig.AdminCommands = {
	stinky_rain = {
		DisplayName = "Stinky Tofu Meteor Shower",
		Duration = 15,
		Description = "Drop 60 slippery tofu meteors over the market.",
	},
	giant_aliens = {
		DisplayName = "Attack of the Giant Aliens",
		Duration = 30,
		Description = "Enlarge every character for 30 seconds.",
	},
	disco_fever = {
		DisplayName = "Forced Disco & 2x Coins",
		Duration = 30,
		Description = "Start a disco and double coin earnings.",
	},
	spicy_boom = {
		DisplayName = "Super Spicy Rocket Run",
		Duration = 8,
		Description = "Launch everyone into a spicy forward sprint.",
	},
} :: { [string]: AdminCommandData }

return GameConfig
