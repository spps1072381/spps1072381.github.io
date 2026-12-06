# Alien Night Market Tycoon — Roblox Studio setup

The source files in this folder are organized by their exact Roblox Studio destination. Create the listed instances in Studio and paste the matching file contents into each instance. Files ending in `.server.lua` are **Scripts**; files ending in `.client.lua` are **LocalScripts**; other `.lua` files are **ModuleScripts**.

## 1. Install the scripts

| Repository file | Roblox Studio instance |
| --- | --- |
| `Roblox/ReplicatedStorage/Modules/GameConfig.lua` | `ReplicatedStorage/Modules/GameConfig` (ModuleScript) |
| `Roblox/ServerScriptService/Modules/ServerState.lua` | `ServerScriptService/Modules/ServerState` (ModuleScript) |
| `Roblox/ServerScriptService/Modules/EconomyService.lua` | `ServerScriptService/Modules/EconomyService` (ModuleScript) |
| `Roblox/ServerScriptService/Modules/CustomerService.lua` | `ServerScriptService/Modules/CustomerService` (ModuleScript) |
| `Roblox/ServerScriptService/DataAndEconomy.server.lua` | `ServerScriptService/DataAndEconomy` (Script) |
| `Roblox/ServerScriptService/UpgradeManager.server.lua` | `ServerScriptService/UpgradeManager` (Script) |
| `Roblox/ServerScriptService/CustomerManager.server.lua` | `ServerScriptService/CustomerManager` (Script) |
| `Roblox/ServerScriptService/CookingManager.server.lua` | `ServerScriptService/CookingManager` (Script) |
| `Roblox/ServerScriptService/RandomEvents.server.lua` | `ServerScriptService/RandomEvents` (Script) |
| `Roblox/ServerScriptService/AdminAbuse.server.lua` | `ServerScriptService/AdminAbuse` (Script) |
| `Roblox/StarterPlayer/StarterPlayerScripts/ClientJuice.client.lua` | `StarterPlayer/StarterPlayerScripts/ClientJuice` (LocalScript) |
| `Roblox/StarterPlayer/StarterPlayerScripts/AdminPanel.client.lua` | `StarterPlayer/StarterPlayerScripts/AdminPanel` (LocalScript) |
| `Roblox/StarterPlayer/StarterPlayerScripts/UpgradeButtons.client.lua` | `StarterPlayer/StarterPlayerScripts/UpgradeButtons` (LocalScript) |

The server creates `ReplicatedStorage/Remotes` and its `CoinEarned`, `GlobalAlert`, `UpgradePurchased`, `TriggerAdminAbuse`, and `CheckAdminStatus` remotes at runtime. Do not create client-writable copies.

## 2. Build the Workspace

- Add a `SpawnLocation` for players.
- Add `Workspace/SpawnPoint` as an anchored `Part` where customer models appear.
- Add `Workspace/QueuePoints` as a `Folder`, containing anchored `Part`s named `Point1`, `Point2`, and `Point3`. Place `Point1` nearest the ordering counter.
- Add an anchored `Part` named `Workspace/AssemblyTable`.
- Add `Workspace/UpgradeButtons` as a `Folder`. Each upgrade button is a touchable `Part` tagged **UpgradeButton** with string attribute `UpgradeId` and number attribute `Cost`. Use the exact configured pairs: `Upgrade_Speed` / `150`, `Upgrade_Price` / `300`, `Upgrade_Decor` / `500`. The server validates these values against `GameConfig`.
- Add ingredient station `Part`s wherever needed. Tag each **IngredientStation** and set its string attribute `IngredientName` to the exact ingredient/tool name.
- Add `Workspace/StallFirePart` (a `Part`) with disabled `Fire` and `Smoke` children. Add `Workspace/ExtinguisherRack` as a `Part`.
- Add `Workspace/GarbageSpawns` as a `Folder` with at least three anchored `Part`s for the inspection cleanup event.
- Optionally set the `Workspace` Vector3 attribute `MarketCenter` to the center of the play area; tofu meteors use the world origin if it is not set.

Use Studio's **Tag Editor** to add CollectionService tags. Tags are case-sensitive.

## 3. Add ServerStorage tool and model templates

- `ServerStorage/Ingredients` (Folder): one `Tool` for each station ingredient used by the recipes: `Tea`, `Milk`, `Boba`, `Tofu`, `GreenSauce`, `Chili`, `AlienMeat`, `SpaceFlour`, and `SecretSpice`. Give every Tool a `Handle` BasePart and set `Handle` as its `Handle` child. Stations clone these tools; players can carry only one of a given ingredient.
- `ServerStorage/Dishes` (Folder): Tools named exactly `BubbleTea`, `StinkyTofu`, and `AlienChicken`, each with a `Handle` BasePart. Dish names are the recipe/order IDs, not their display names.
- `ServerStorage/AlienCustomers` (Folder): at least one R15-compatible customer `Model` with a `Humanoid`, `HumanoidRootPart`, and `Head`. The model should be unanchored, have its parts connected as a normal character rig, and have a PrimaryPart set to `HumanoidRootPart`.
- `ServerStorage/Tools/FireExtinguisher` (Tool): add a `Handle` BasePart. The extinguisher is cloned from the rack during a fire and must be equipped to extinguish it.

For a station, the `IngredientName` must match both its `ServerStorage/Ingredients` Tool name and one of the configured dish ingredient names.

## 4. Optional sounds and admin configuration

To supply alert audio, create `ReplicatedStorage/Sounds` (Folder) with `Sound` instances named `AlertAlarm` and `AdminHorn`; set each `SoundId` to an audio asset that your experience is permitted to use. The HUD still works without these optional sounds.

The admin server allows only `game.CreatorId`, as requested. This works directly for a user-owned experience. For a group-owned experience, change the whitelist to the group's authorized user IDs before publishing; the group ID itself is not a player's `UserId`. Admin commands are also available in chat as `/abuse stinky_rain`, `/abuse giant_aliens`, `/abuse disco_fever`, and `/abuse spicy_boom`. The GUI appears only after the server authorizes the player.

## 5. Enable persistence and test

1. Publish the experience and open **Game Settings → Security**.
2. Enable **Allow Studio Access to API Services** when testing DataStores in Studio. Use a separate test experience if you do not want Studio tests to touch live player data.
3. Run a server test with multiple clients. Collect matching ingredients, assemble a dish, deliver it to the front customer, and confirm the `StarCoins` leaderboard changes.
4. Buy each upgrade and leave/rejoin to verify saved coins and upgrades. Data loads and saves retry up to three times, autosaves every 60 seconds, and saves on player exit and server shutdown. If data cannot be loaded after retries, the player is kicked rather than allowing a default profile to overwrite existing data.
5. Test admin commands with the creator account and allow 90–120 seconds for a random event. Fire and inspection events require their matching Workspace parts and templates.

The project intentionally keeps currency, inventory grants, recipe matching, order validation, upgrade purchases, and admin authorization on the server. Studio's local client-only test mode does not exercise DataStore or cross-client event behavior as accurately as a published test server.
