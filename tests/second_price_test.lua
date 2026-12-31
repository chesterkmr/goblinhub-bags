-- Run from the repo root: luajit tests/second_price_test.lua
-- Loads Bags.lua with TSM.lua and Summary.lua, with stand-ins for the addon TradeSkillMaster and for what the game
-- tells about it. Checks which items of a scan get a second price, the switch for it, and how often TradeSkillMaster
-- is asked. Every scan in here also checks that no error comes out and that the vendor sums, which Summary.lua works
-- out, stay the same.

local standIns = dofile("tests/own_frames.lua")
standIns.add("tsm_frames")

local COMMON = 1
local BAD_LINKS = { "bad 1", "bad 2", "bad 3", "bad 4", "bad 5" }
local TEST_ITEMS = { "i:2589", "i:2770", "i:2318", "i:2447" }

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

local function fail() error("an error of TradeSkillMaster") end

-- One slot of the bags as a scan hands it over, worth 7 copper to a vendor. fields: what is different.
local function item(link, fields)
  local one = { link = link, isBound = false, quality = COMMON, count = 1, price = 7, kind = "material" }
  for field, value in pairs(fields or {}) do one[field] = value end
  return one
end

-- Returns the vendor sums as one text.
local function readVendor(summary)
  local groups = {}
  for key, group in pairs(summary.groups) do
    table.insert(groups, ("%s=%s (%d)"):format(key, group.value, #group.items))
  end
  table.sort(groups)
  return ("%s | %d | %d | %s"):format(summary.total, summary.loading, summary.count, table.concat(groups, ", "))
end

-- A game right after the login. TradeSkillMaster is not installed until the test changes game.tsm.
-- saved: GoblinHubBagsDB, an empty one if left out
local function newGame(saved)
  local game = standIns.newTSMGame({ "Summary.lua", "Bags.lua", "Shared/TSM.lua" }, saved)
  local ns = game.ns
  game.scansBySwitch = {}
  function ns.scanBags() table.insert(game.scansBySwitch, ns.isTSMOn() and "on" or "off") end

  -- Hands over the items of a scan, as the scan itself does. Returns the mark on the list and the second price of each
  -- item, such as "true: 22 nil".
  function game.scan(items)
    local vendor, choice, copies = readVendor(ns.sumUp(items)), game.saved.tsmPrices, {}
    for index, one in ipairs(items) do
      copies[index] = {}
      for field, value in pairs(one) do copies[index][field] = value end
    end
    ns.addTSMPrices(items)

    local prices = {}
    for index, one in ipairs(items) do
      prices[index] = tostring(one.tsmPrice)
      for field, value in pairs(one) do
        assert(field == "tsmPrice" or copies[index][field] == value, "the scan has changed " .. field)
      end
      for field in pairs(copies[index]) do assert(one[field] ~= nil, "the scan has taken away " .. field) end
    end
    expectEqual("the vendor sums with the second price", readVendor(ns.sumUp(items)), vendor)
    expectEqual("the choice of the player after a scan", game.saved.tsmPrices, choice)
    assert(items.hasTSM == true or items.hasTSM == nil, "the mark on the list is neither true nor nil")
    return tostring(items.hasTSM) .. ":" .. (#prices > 0 and " " or "") .. table.concat(prices, " ")
  end
  return game
end

-- A game in which TradeSkillMaster runs with prices, and is worth 5 copper for "good" and "better".
local function newRunning(saved)
  local game = newGame(saved)
  game.tsm.run()
  game.tsm.prices["i:good"], game.tsm.prices["i:better"] = 5, 5
  return game
end

-- When there are prices

for name, case in pairs(standIns.TSM_STATES) do
  local game = newGame()
  standIns.enterTSMState(game, case)
  expectEqual(name .. ", a scan", game.scan({ item("good"), item("2589") }), "nil: nil nil")
  expectEqual(name .. ", what a scan asks", game.tsm.takeCounts(), case[3])
  expectEqual(name .. ", empty bags", game.scan({}), "nil:")
  expectEqual(name .. ", errors", game.tsm.errors, 0)

  -- It gets prices while the player is in the game.
  game.tsm.run()
  expectEqual(name .. ", then a scan with prices", game.scan({ item("good"), item("2589") }), "true: nil 22")
end

expectEqual("empty bags while there are prices", newRunning().scan({}), "true:")

-- What counts

for name, case in pairs({
  ["a usual item"] = { {}, "true: 5" },
  ["a soulbound item"] = { { isBound = true }, "true: nil", isLeftOut = true },
  ["a gray item"] = { { quality = 0 }, "true: nil", isLeftOut = true },
  ["an unknown quality"] = { { hasNoQuality = true }, "true: nil", isLeftOut = true },
  ["a gray and soulbound item"] = { { quality = 0, isBound = true }, "true: nil", isLeftOut = true },
  ["a green item"] = { { quality = 2 }, "true: 5" },
  ["a legendary item"] = { { quality = 5 }, "true: 5" },
  ["an item that no vendor buys"] = { { price = 0 }, "true: 5" },
  ["an item without value"] = { { price = 0, hasNoValue = true }, "true: 5" },
  ["an item whose vendor price is still loading"] = { { hasNoPrice = true }, "true: 5" },
  ["a stack"] = { { count = 20 }, "true: 5" },
}) do
  local game = newRunning()
  local one = item("good", case[1])
  if one.hasNoQuality then one.quality = nil end
  if one.hasNoPrice then one.price = nil end
  game.ns.getTSMState()
  game.tsm.takeCounts()
  expectEqual(name, game.scan({ one }), case[2])
  expectEqual(name .. ", what is asked", game.tsm.takeCounts(),
    case.isLeftOut and "" or "GetCustomPriceValue 1, ToItemString 1")
end

do -- All of them in one scan, and none that counts
  local game = newRunning()
  local loading, unknown = item("better"), item("good")
  loading.price, unknown.quality = nil, nil
  expectEqual("everything at once", game.scan({
    item("good"), item("good", { isBound = true }), item("good", { quality = 0 }), unknown, loading,
    item("rare find"), item("good", { price = 0, count = 3 }),
  }), "true: 5 nil nil nil 5 nil 5")
  expectEqual("nothing that counts", game.scan({
    item("good", { isBound = true }), item("good", { quality = 0 }),
  }), "true: nil nil")
end

do -- Bound and quality come from each scan, although the price is remembered.
  local game = newRunning()
  local one = item("good")
  one.quality = nil
  expectEqual("the game does not know the quality yet", game.scan({ one }), "true: nil")
  expectEqual("the quality has come", game.scan({ item("good") }), "true: 5")
  expectEqual("the item was worn", game.scan({ item("good", { isBound = true }) }), "true: nil")
end

-- Odd answers

for name, answer in pairs(standIns.ODD_PRICES) do
  local game = newRunning()
  game.tsm.prices["i:odd"] = answer
  expectEqual("a scan while the price is " .. name, game.scan({ item("odd"), item("good"), item("odd") }),
    "true: nil 5 nil")
end

-- Errors

-- Makes TradeSkillMaster fail for an item, in the first or in the second question about it.
local function breakItem(game, link, isInName)
  if isInName then
    game.tsm.names[link] = fail
  else
    game.tsm.prices["i:" .. link] = fail
  end
end

-- Returns the items of the bad links from first to last, with a good one before and another one behind them.
local function badItems(first, last)
  local items = { item("good") }
  for index = first, last do table.insert(items, item(BAD_LINKS[index])) end
  table.insert(items, item("better"))
  return items
end

for name, isInName in pairs({ ["in the price"] = false, ["in the name"] = true }) do
  local function newBroken()
    local game = newRunning()
    for _, link in ipairs(BAD_LINKS) do breakItem(game, link, isInName) end
    return game
  end
  -- Nothing is asked any more, not even whether TradeSkillMaster is there.
  local function expectEnd(title, game)
    expectEqual(title .. ", errors", game.tsm.errors, 5)
    expectEqual(title .. ", the pages", game.nextFrame(), "0 then 1")
    game.tsm.takeCounts()
    expectEqual(title .. ", state", game.ns.getTSMState(), "failed")
    expectEqual(title .. ", next scan", game.scan({ item("good"), item("never seen") }), "nil: nil nil")
    expectEqual(title .. ", what is asked", game.tsm.takeCounts(), "")
    expectEqual(title .. ", the pages later", game.nextFrame(), "0 then 0")
  end

  local game = newBroken()
  expectEqual("an error " .. name, game.scan(badItems(1, 1)), "true: 5 nil 5")
  game.tsm.takeCounts()
  for _ = 1, 10 do expectEqual("later scans after an error " .. name, game.scan(badItems(1, 1)), "true: 5 nil 5") end
  expectEqual("what they ask after an error " .. name, game.tsm.takeCounts(), "")
  expectEqual("errors after an error " .. name, game.tsm.errors, 1)

  game = newBroken()
  expectEqual("four errors " .. name, game.scan(badItems(1, 4)), "true: 5 nil nil nil nil 5")
  expectEqual("four errors, state, " .. name, game.ns.getTSMState(), "works")
  expectEqual("four errors, the pages, " .. name, game.nextFrame(), "0 then 0")
  local fifth = badItems(5, 5)
  game.scan(fifth)
  expectEqual("the fifth error in a later scan, the mark, " .. name, fifth.hasTSM, nil)
  expectEnd("the fifth error in a later scan, " .. name, game)

  game = newBroken()
  local items = badItems(1, 5)
  game.scan(items)
  expectEqual("five errors in one scan, the mark, " .. name, items.hasTSM, nil)
  expectEqual("five errors in one scan, the item behind them, " .. name, items[7].tsmPrice, nil)
  expectEnd("five errors in one scan, " .. name, game)
end

do -- Three test items fail, the last one has a price, and one item in the bags fails too.
  local game = newRunning()
  for index = 1, 3 do game.tsm.prices[TEST_ITEMS[index]] = fail end
  game.tsm.prices[TEST_ITEMS[4]] = 12
  breakItem(game, "bad 1")
  expectEqual("four errors, three of them at test items", game.scan(badItems(1, 1)), "true: 5 nil 5")
  expectEqual("four errors, three of them at test items, errors", game.tsm.errors, 4)
end

do -- Everything fails, as with a new version of TradeSkillMaster.
  local game = newRunning()
  game.tsm.isBroken = true
  for scan, errors in ipairs({ 4, 5, 5, 5 }) do -- one for each test item, and then the fifth
    expectEqual("everything fails, scan " .. scan, game.scan({ item("good"), item("better") }), "nil: nil nil")
    expectEqual("everything fails, errors after scan " .. scan, game.tsm.errors, errors)
  end
  expectEqual("everything fails, state", game.ns.getTSMState(), "failed")
  game.tsm.isBroken = false
  expectEqual("it works again, but only after the next login", game.scan({ item("good") }), "nil: nil")

  game = newRunning()
  game.scan({ item("good") })
  game.tsm.isBroken = true
  expectEqual("everything fails after a scan that worked", game.scan({ item("good"), item("better") }), "true: 5 nil")
end

-- How often TradeSkillMaster is asked

do
  local game = newRunning()
  local function newBags()
    local items = {}
    for slot = 1, 128 do
      local number = slot % 40
      if number > 0 and number % 10 > 0 then game.tsm.prices["i:item " .. number] = number end
      items[slot] = item("item " .. number)
    end
    return items
  end
  game.scan(newBags())
  expectEqual("128 slots with 40 links, and one test item", game.tsm.takeCounts(),
    "GetCustomPriceValue 41, IsAddOnLoaded 1, ToItemString 40")
  local items = newBags()
  game.scan(items)
  expectEqual("the same bags again", game.tsm.takeCounts(), "")
  expectEqual("the same bags again, a price", items[41].tsmPrice, 1)
  expectEqual("the same bags again, an item without one", items[50].tsmPrice, nil)
  items[128] = item("good")
  game.scan(items)
  expectEqual("one new link", game.tsm.takeCounts(), "GetCustomPriceValue 1, ToItemString 1")
end

-- The switch

for name, case in pairs({
  ["missing"] = { nil, true }, ["false"] = { false, false }, ["true"] = { true, true }, ["a text"] = { "off", true },
  ["a number"] = { 0, true }, ["a table"] = { {}, true },
}) do
  local game = newRunning({ tsmPrices = case[1] })
  expectEqual("on while the choice is " .. name, game.ns.isTSMOn(), case[2])
  expectEqual("a scan while the choice is " .. name, game.scan({ item("good") }), case[2] and "true: 5" or "nil: nil")
  if not case[2] then expectEqual("what is asked while it is off", game.tsm.takeCounts(), "") end
end

standIns.TSM_STATES["running with prices"] = {
  { isInstalled = true, isSwitchedOn = true, isLoaded = true, prices = { ["i:2589"] = 22 } }, "works",
}
for name, case in pairs(standIns.TSM_STATES) do
  local game = newGame()
  standIns.enterTSMState(game, case)

  game.ns.switchTSM(false)
  expectEqual(name .. ", off", game.saved.tsmPrices, false)
  expectEqual(name .. ", what switching off asks", game.tsm.takeCounts(), "")
  expectEqual(name .. ", a scan while off", game.scan({ item("2589") }), "nil: nil")
  expectEqual(name .. ", what a scan while off asks", game.tsm.takeCounts(), "")
  expectEqual(name .. ", the state while off, which the options page needs", game.ns.getTSMState(), case[2])
  expectEqual(name .. ", still off", game.saved.tsmPrices, false)

  game.ns.switchTSM(true)
  expectEqual(name .. ", nothing is saved for on", next(game.saved), nil)
  expectEqual(name .. ", a scan after on", game.scan({ item("2589") }), case[2] == "works" and "true: 22" or "nil: nil")
  expectEqual(name .. ", still nothing saved", next(game.saved), nil)
  expectEqual(name .. ", each click scans once, after the choice is saved", table.concat(game.scansBySwitch, " "),
    "off on")
end

do -- Also after the fifth error the choice stays, and the player can change it.
  local game = newRunning()
  game.tsm.isBroken = true
  for _ = 1, 3 do game.scan({ item("good") }) end
  expectEqual("nothing is saved after five errors", next(game.saved), nil)
  game.ns.switchTSM(false)
  game.ns.switchTSM(true)
  expectEqual("switched off and on after five errors", game.ns.getTSMState(), "failed")
  expectEqual("errors after that", game.tsm.errors, 5)
end

do -- Off and on again: what is known is not asked for once more.
  local game = newRunning()
  game.scan({ item("good") })
  game.ns.switchTSM(false)
  game.tsm.takeCounts()
  expectEqual("switched off after a scan", game.scan({ item("good") }), "nil: nil")
  game.ns.switchTSM(true)
  expectEqual("switched on again", game.scan({ item("good") }), "true: 5")
  expectEqual("what is asked after that", game.tsm.takeCounts(), "")
end

print("second_price_test: ok")
