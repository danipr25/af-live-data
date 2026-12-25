local lu = require("luaunit")
local feed = require("feed")
local sweep = require("sweep")

-- A feed over a fake game: 5 containers of 10 Stone, read two at a time. `at(world, now, ticks)` runs it.
local function rig()
  local r = { written = {}, logs = {}, containers = { 10, 10, 10, 10, 10 }, player = { carried = { Stone = 1 } } }
  r.feed = feed.new({
    session = 7,
    version = "0.1.0",
    settle = 15,
    every = 10,
    sweep = sweep.new({
      slice = 2,
      list = function()
        return r.containers
      end,
      read = function(count, totals)
        if count == "broken" then
          error("cannot read it")
        end
        totals.Stone = (totals.Stone or 0) + count
      end,
    }),
    read = function()
      if r.player == "gone" then
        error("no player")
      elseif r.player == "multiplayer" then
        return nil, "multiplayer"
      end
      return r.player
    end,
    write = function(data)
      if r.locked then
        error("the file is open elsewhere")
      end
      r.written[#r.written + 1] = data
    end,
    log = function(text)
      r.logs[#r.logs + 1] = text
    end,
  })
  function r.at(world, now, ticks)
    for _ = 1, ticks or 1 do
      r.feed:tick(world, now)
    end
    return r.written[#r.written]
  end
  return r
end

local WORLD = { title = "T_1", generation = 1 }

return {
  TestFeed = {
    testWaitsForTheWorldAndForAWholeRound = function()
      local r = rig()
      lu.assertEquals(r.at(nil, 0, 5).state, "menu")
      lu.assertEquals(r.at(WORLD, 1, 5).state, "loading")
      lu.assertEquals(r.at(WORLD, 16, 2).state, "loading")
      lu.assertEquals(#r.written, 2) -- a state without data is not written at every step
      local data = r.at(WORLD, 16)
      lu.assertEquals(data.state, "playing")
      lu.assertEquals(data.stored, { Stone = 50 })
      lu.assertEquals({ data.schema, data.session, data.world, data.written }, { 1, 7, "T_1", 16 })
    end,

    testAContainerThatCannotBeReadIsNotReportedAsEmpty = function()
      local r = rig()
      r.at(WORLD, 0)
      r.at(WORLD, 20, 3)
      r.containers[3] = "broken"
      lu.assertEquals(r.at(WORLD, 21, 20).state, "unreadable")
      lu.assertNil(r.written[#r.written].stored)
      lu.assertEquals(#r.logs, 1)
      r.containers[3] = 5
      lu.assertEquals(r.at(WORLD, 22, 20).stored, { Stone = 45 })
    end,

    testContainersThatComeAndGoAreNotCountedTwiceNorMissed = function()
      local r = rig()
      r.at(WORLD, 0)
      r.at(WORLD, 20, 3)
      for _ = 1, 30 do -- what the player holds is a container too, and it is empty
        table.insert(r.containers, 1, 0)
        lu.assertEquals(r.at(WORLD, 20).stored, { Stone = 50 })
        table.remove(r.containers, 1)
        lu.assertEquals(r.at(WORLD, 20).stored, { Stone = 50 })
      end
      r.containers[5] = 20 -- and with all that, the round ends
      for _ = 1, 10 do
        table.insert(r.containers, 1, 0)
        r.at(WORLD, 21)
        table.remove(r.containers, 1)
        r.at(WORLD, 21)
      end
      lu.assertEquals(r.at(WORLD, 21).stored, { Stone = 60 })
    end,

    testAStateWithoutDataIsRepeated = function()
      local r = rig()
      r.at(nil, 0)
      lu.assertEquals(r.at(nil, 2).written, 0)
      lu.assertEquals(r.at(nil, 3).written, 3)
    end,

    testNoPlayerOrOtherPlayersGiveNoNumbers = function()
      for player, state in pairs({ gone = "unreadable", multiplayer = "multiplayer" }) do
        local r = rig()
        r.at(WORLD, 0)
        r.player = player
        local data = r.at(WORLD, 20, 40)
        lu.assertEquals(data.state, state)
        lu.assertNil(data.carried)
        r.player = { carried = {} }
        lu.assertEquals(r.at(WORLD, 21, 40).state, "playing")
      end
    end,

    testAnotherWorldStartsFromNothing = function()
      local r = rig()
      r.at(WORLD, 0)
      r.at(WORLD, 20, 3)
      r.feed:pick({ folder = "", name = "a.af", workshop = false })
      lu.assertEquals(r.at(WORLD, 20).picked.name, "a.af") -- at once, not at the next second
      r.containers = { 1 }
      local other = { title = "T_2", generation = 2 }
      lu.assertEquals(r.at(other, 21).state, "loading")
      local data = r.at(other, 40)
      lu.assertEquals({ data.world, data.stored }, { "T_2", { Stone = 1 } })
      lu.assertNil(data.picked)
      r.feed:pick({ folder = "", name = "a.af", workshop = false })
      lu.assertEquals(r.at(other, 40).picked.count, 2) -- the same blueprint again is another pick
    end,

    testAFileThatCannotBeWrittenIsTriedAgain = function()
      local r = rig()
      r.locked = true
      lu.assertNil(r.at(nil, 0, 3))
      lu.assertEquals(#r.logs, 1)
      r.locked = false
      lu.assertEquals(r.at(nil, 1).state, "menu")
    end,
  },
}
