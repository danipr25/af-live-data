-- Adds up the containers a few at a time, so that no frame pays for all of them. Pure Lua with no game access.
local sweep = {}

-- Rounds in a row that may be cut short by a change in the list.
local MAX_BROKEN = 3

local Sweep = {}
Sweep.__index = Sweep

-- options: { slice = containers per step, list = function() -> array, read = function(container, totals) }
-- read adds the container's items to totals and raises when it cannot.
function sweep.new(options)
  local self = setmetatable({}, Sweep)
  self.slice = options.slice
  self.list = options.list
  self.read = options.read
  self:reset()
  return self
end

function Sweep:restart()
  self.next = 1
  self.count = nil
  self.totals = {}
  self.problem = nil
end

-- Forgets everything, for another world.
function Sweep:reset()
  self:restart()
  self.stored = nil
  self.broken = 0
end

-- Reads the next containers. The list is asked for again at every step because a container kept from one frame to the
-- next may have been demolished. If it is longer or shorter than before, the others have moved and some would be
-- counted twice or missed: the round starts again and what was published stays. After a few of those in a row, as when the
-- player keeps building, a round is read in one step.
-- After the last container the totals are published in self.stored. A round with a container that could not be read
-- publishes nil: materials the player has must not be reported as missing. Returns that problem, once per round.
function Sweep:step()
  local ok, list = pcall(self.list)
  if not ok then
    self:reset()
    return tostring(list)
  end
  if self.count and self.count ~= #list then
    self:restart()
    self.broken = self.broken + 1
  end
  self.count = #list
  local last = #list
  if self.broken < MAX_BROKEN then
    last = math.min(last, self.next + self.slice - 1)
  end
  for index = self.next, last do
    local okRead, problem = pcall(self.read, list[index], self.totals)
    if not okRead then
      self.problem = self.problem or tostring(problem)
    end
  end
  self.next = last + 1
  if last < #list then
    return nil
  end
  local problem = self.problem
  self.stored = not problem and self.totals or nil
  self.broken = 0
  self:restart()
  return problem
end

return sweep
