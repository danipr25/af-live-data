# Game data used by Live Data

Verified in game 1.4.1 (build 5035) on 2026-12-25, single player, with a throwaway probe in two worlds. In one of them (231 containers) the live numbers were compared with the save of the same game second: carried, stored and today's counters were all equal.

| What | Where |
|---|---|
| What the player carries | `ABeltTDPlayerController.playerInventory.ContainerInventory.Slots`, each with `ItemName` and `ItemStack` |
| Containers | Components of class `IngredientContainerComponent`, items in `FacilityContainer.Slots`. The building is the component's outer |
| Which are storage | The building's `ConfigName` (the same id as in the save) has `Container` in it. Trash barrels (`JunkBarrel`) and bags on the ground (`PhantomTempBag`) have the component too |
| Placed buildings | `bSettled` is true. It is false in the preview of what is being built |
| Time | `ABeltTDGameStateBase.TimeDay`: `GameDays` (finished days), `GameSeconds` |
| Today's counters | `ABeltTDGameStateBase.DailyIngredients.IngredientCounts`: `IngredientName`, `ProduceCount`, `SellCount`, `RestockCount`, `DispatchedCount` |
| Taking a blueprint in hand | `USpatialCloneState:EnterBlueprintMode(FPackBlueprintIndex)` fires once per pick. `IndexName` is the file's name with its extension |
| Raw materials and relics | Counted in uses |

What crashes the game: `GetOwner` on a component of a template (the outer is safe), hooks on the inventory's getters, and keeping a game object from one frame to another.

Cost in the world with 231 containers: 20 containers per step take 0.75 ms, all of them 6.4 ms. That is why they are read in turns.

Not verified: a blueprint in a subfolder. Every pick seen was at the root, with `RelativeFolder` empty; what it holds for the others is assumed.

Not verified: multiplayer. `AActor.Role` (dump only, 1.1.5023) and the number of player controllers are used only to stay silent there.
