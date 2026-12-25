-- Every read of the game, and nothing else: no game function is called and nothing is changed. Game-facing, tested in
-- game. The facts it relies on are in docs/game-data.md. No game object is kept after a function here returns.
local game = {}

local AUTHORITY = 3 -- ROLE_Authority of ENetRole

local function isValid(object)
  local ok, valid = pcall(function()
    return object ~= nil and object:IsValid()
  end)
  return ok and valid
end

-- FindAllOf and FindFirstOf also return class defaults and templates: only what lives in a level counts.
local function inWorld(object)
  if not isValid(object) then
    return false
  end
  local name = object:GetFullName()
  return name:find(":PersistentLevel.", 1, true) ~= nil and not name:find("Default__", 1, true)
end

-- totals[item][stack size] = how many stacks of that size. Not a sum: raw materials are counted in uses, and two stacks
-- with half a unit each are not a unit.
local function addSlots(slots, totals)
  for index = 1, #slots do
    local slot = slots[index]
    local stack = slot.ItemStack
    if stack > 0 then
      local name = slot.ItemName:ToString()
      local size = string.format("%d", stack)
      local sizes = totals[name]
      if not sizes then
        sizes = {}
        totals[name] = sizes
      end
      sizes[size] = (sizes[size] or 0) + 1
    end
  end
end

function game.containers()
  return FindAllOf("IngredientContainerComponent") or {}
end

-- Adds a storage container to the totals. The same rule as the overlay has for a save: a settled building whose id has
-- "Container" in it, which leaves out trash barrels and the bags on the ground.
function game.readContainer(component, totals)
  if not inWorld(component) then
    return
  end
  -- Not GetOwner: it crashed the game on a template.
  local building = component:GetOuter()
  if not isValid(building) then
    return
  end
  local settled = building.bSettled
  if type(settled) ~= "boolean" then
    error("bSettled is not there: the game changed")
  end
  if settled and building.ConfigName:ToString():find("Container", 1, true) then
    addSlots(component.FacilityContainer.Slots, totals)
  end
end

-- What the player carries, the time and today's counters. Returns nil and "multiplayer" with other players in the
-- world: whose inventory it finds, and what a guest's game knows of the containers, has not been checked.
function game.readPlayer()
  local controller = nil
  for _, found in ipairs(FindAllOf("BeltTDPlayerController") or {}) do
    if inWorld(found) then
      if controller then
        return nil, "multiplayer"
      end
      controller = found
    end
  end
  local state = FindFirstOf("BeltTDGameStateBase")
  if not controller or not inWorld(state) then
    error("the player or the game state is not there")
  end
  if state.Role ~= AUTHORITY then
    return nil, "multiplayer"
  end
  local carried = {}
  addSlots(controller.playerInventory.ContainerInventory.Slots, carried)
  local today = {}
  local records = state.DailyIngredients.IngredientCounts
  for index = 1, #records do
    local record = records[index]
    today[record.IngredientName:ToString()] = {
      produced = record.ProduceCount,
      sold = record.SellCount,
      restocked = record.RestockCount,
      dispatched = record.DispatchedCount,
    }
  end
  return { days = state.TimeDay.GameDays, seconds = state.TimeDay.GameSeconds, carried = carried, today = today }
end

-- Calls fn({ folder, name, workshop }) when the player takes a blueprint in hand.
function game.onPick(fn)
  RegisterHook("/Script/BeltTD.SpatialCloneState:EnterBlueprintMode", function(_, index)
    local value = index:get()
    fn({
      folder = value.RelativeFolder:ToString(),
      name = value.IndexName:ToString(),
      workshop = value.Workshop == true,
    })
  end)
end

return game
