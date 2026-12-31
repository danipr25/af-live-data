-- Live Data: writes what the player owns to ue4ss\Mods\.data\af-live-data.json while they play. Read only.

-- Without AF, UE4SS started this file on its own (enabled.txt or mods.txt) and nothing here can work.
if not AF then
  print(
    "[Live Data] UE4SS started this mod by itself, so this copy does nothing. AF Mod Loader starts it: delete "
      .. "enabled.txt from the mod's folder, and its line in ue4ss\\Mods\\mods.txt if there is one.\n"
  )
  return
end

local api = AF.require("af-modloader-api").use(AF)
local feed = require("feed")
local game = require("game")
local sweep = require("sweep")

local VERSION = "0.1.0"
local PATH = AF.dataDir .. "\\" .. AF.modId .. ".json"
local TICK_MS = 100

local function write(data)
  local text = AF.json.encode(data)
  local draft = PATH .. ".tmp"
  local file = assert(io.open(draft, "wb"))
  local written, problem = file:write(text)
  file:close()
  assert(written, problem)
  -- os.rename does not replace a file on Windows. Whoever reads finds the whole file or none, never half of it.
  os.remove(PATH)
  assert(os.rename(draft, PATH))
end

local live = feed.new({
  session = os.time(),
  version = VERSION,
  settle = 15,
  every = 10,
  sweep = sweep.new({ slice = 20, list = game.containers, read = game.readContainer }),
  read = game.readPlayer,
  write = write,
  log = AF.log,
})

-- One failure is logged once: these run many times a second.
local logged = {}
local function guarded(what, fn, ...)
  local ok, problem = pcall(fn, ...)
  if not ok and not logged[what] then
    logged[what] = true
    AF.log(what .. " failed: " .. tostring(problem))
  end
end

local hooked, problem = pcall(game.onPick, function(read)
  guarded("noting the blueprint you picked", function()
    live:pick(read())
  end)
end)
if not hooked then
  AF.log("the overlay will not know which blueprint you pick: " .. tostring(problem))
end

LoopInGameThreadWithDelay(TICK_MS, function()
  guarded("reading the game", function()
    live:tick(api.world.current(), os.time())
  end)
end)

AF.log("Live Data " .. VERSION .. " loaded. It only reads the game, and writes " .. PATH)
