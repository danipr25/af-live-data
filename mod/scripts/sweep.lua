-- Adds up the containers a few at a time, so that no frame pays for all of them. Pure Lua with no game access.
local sweep = {}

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
  self.totals = {}
  self.problem = nil
end

-- Forgets everything, for another world.
function Sweep:reset()
  self:restart()
  self.stored = nil
end

-- Reads the next containers. The list is asked for again at every step because a container kept from one frame to the
-- next may have been demolished; if that moves the others, one may be counted twice or missed until the next round.
-- After the last one the totals are published in self.stored. A round with a container that could not be read
-- publishes nil: materials the player has must not be reported as missing. Returns that problem, once per round.
function Sweep:step()
  local ok, list = pcall(self.list)
  if not ok then
    self:reset()
    return tostring(list)
  end
  local last = math.min(#list, self.next + self.slice - 1)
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
  self:restart()
  return problem
end

return sweep
