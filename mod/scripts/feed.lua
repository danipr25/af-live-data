-- Decides what the file says and when it is written. Pure Lua with no game access: main.lua hands in the game reads.
-- The format is described in docs/format.md.
local feed = {}

feed.SCHEMA = 1
-- Seconds between two writes of a state without data, so that a reader can tell it is still so.
local REPEAT = 3

local Feed = {}
Feed.__index = Feed

-- options:
--   session: a number that differs every time the game starts
--   version: the mod's version
--   settle: seconds between entering a world and the first read
--   every: ticks between two writes
--   sweep: see sweep.lua
--   read(): { days, seconds, carried, today }, or nil and "multiplayer", or raises
--   write(data): writes the file, or raises
--   log(text)
function feed.new(options)
  local self = setmetatable({}, Feed)
  self.options = options
  self.picks = 0
  self.logged = {}
  return self
end

function Feed:logOnce(text)
  if not self.logged[text] then
    self.logged[text] = true
    self.options.log(text)
  end
end

function Feed:write(state, now, extra)
  local data = extra or {}
  data.schema = feed.SCHEMA
  data.mod = self.options.version
  data.session = self.options.session
  data.state = state
  data.written = now
  local ok, problem = pcall(self.options.write, data)
  if not ok then
    self:logOnce("could not write the file, trying again: " .. tostring(problem))
  end
  return ok
end

function Feed:writeState(state, now)
  if (self.state ~= state or now - self.writtenAt >= REPEAT) and self:write(state, now) then
    self.state = state
    self.writtenAt = now
  end
end

-- The player took a blueprint in hand.
function Feed:pick(blueprint)
  self.picks = self.picks + 1
  self.picked = { count = self.picks, folder = blueprint.folder, name = blueprint.name, workshop = blueprint.workshop }
  self.wait = 0
end

-- world: the API's current world or nil; now: seconds.
function Feed:tick(world, now)
  if not world then
    self.generation = nil
    self:writeState("menu", now)
    return
  end
  if world.generation ~= self.generation then
    self.generation = world.generation
    self.startAt = now + self.options.settle
    self.wait = 0
    self.picked = nil
    self.logged = {}
    self.options.sweep:reset()
  end
  if now < self.startAt then
    self:writeState("loading", now)
    return
  end
  if self.state == "multiplayer" and self.wait > 0 then
    self.wait = self.wait - 1
    return
  end
  local problem = self.options.sweep:step()
  if problem then
    self:logOnce("could not read the containers: " .. problem)
  end
  self.wait = self.wait - 1
  -- The first round is not complete yet.
  if self.wait > 0 or (not self.options.sweep.stored and not problem) then
    return
  end
  self.wait = self.options.every
  local ok, now_, why = pcall(self.options.read)
  if ok and not now_ then
    self:writeState(why, now)
    return
  end
  if not ok then
    self:logOnce("could not read the player: " .. tostring(now_))
  end
  if not ok or not self.options.sweep.stored then
    self:writeState("unreadable", now)
    return
  end
  local written = self:write("playing", now, {
    world = world.title,
    days = now_.days,
    seconds = now_.seconds,
    carried = now_.carried,
    stored = self.options.sweep.stored,
    today = now_.today,
    picked = self.picked,
  })
  if written then
    self.state = "playing"
  end
end

return feed
