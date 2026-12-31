-- What more the tests of the bags need, added to the stand-ins of own_frames.lua: the functions of the game that the
-- addon hooks, the parts of the game that only the price row, only the button in the title bar of the bags or only the
-- signs on the items need, how the game closes and reopens its bag windows, and the quests of the character.
-- Not a test of its own.

local standIns = ...

-- For hooksecurefunc. Only the functions named here may be hooked, and no method of a frame of the game.
-- Also returns what runs everything that was hooked on one of them, in the order in which it was hooked.
function standIns.newHooks()
  local hooked = { UpdateContainerFrameAnchors = {}, AcceptQuest = {} }
  return function(name, func)
    table.insert(assert(hooked[name], "the addon hooks something else: " .. tostring(name)), func)
  end, function(name)
    for _, func in ipairs(hooked[name]) do func() end
  end
end

-- What else of the game only the price row needs, for the globals of a test
function standIns.newRowGlobals()
  return { ITEM_UNSELLABLE = "No sell price", SEARCH_LOADING_TEXT = "Loading..." }
end

-- The game closes bag windows and opens them again, all in one frame, in the order of the client. The numbers are lines
-- of Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua. What the player does:
-- 1. Switches between combined and separate bags. One call closes all windows and opens each bag that was open, 2474.
-- 2. Puts on a bag, with combined bags. One call closes the window and opens it, 2502.
-- 3. Takes off or replaces a bag. The first event closes the window that shows it, 594 and 2536, and the second one
--    opens it again if there is a bag, 2518. BAG_UPDATE comes between them:
--    github.com/DomenikIrrgang/wowlua, docs/reference/api/notes/BAG_UPDATE.md
-- The game lays out its bags after each window that closes, 808, or opens, 1314. The combined one also does it in its
-- OnShow, 2860. A window that opens is raised only after its OnShow, 1305.
-- closed, opened: lists of windows, as the functions of the test take them. With nothing in opened this is also how the
-- player closes the bags. isByEvents: true for the third row.
-- act: what the test does for the game: hide(window), show(window), raise(window), isCombined(window), layOut() and
-- update() for BAG_UPDATE. None of them may call back what waits for the next frame.
function standIns.reopenBags(act, closed, opened, isByEvents)
  for _, window in ipairs(closed) do
    act.hide(window)
    act.layOut()
  end
  if isByEvents then act.update() end
  for _, window in ipairs(opened) do
    act.show(window)
    if act.isCombined(window) then act.layOut() end
    act.raise(window)
    act.layOut()
  end
end

-- A bag window of the game with its X, which is all that the button in its title bar asks for. Nothing can be written
-- into either. The X is in every window of this kind and has level 510:
-- Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:134, 670-674
-- members: what the test needs of the window itself.
function standIns.newBagWindow(label, members)
  members.CloseButton = standIns.strict("X of " .. label, { GetFrameLevel = function() return 510 end })
  return standIns.strict(label, members)
end

-- What else of the game only the button in the title bar of the bags needs, for the globals of a test. Whether there is
-- a fight says game.options.isInFight, from newOptionsGlobals.
function standIns.newButtonGlobals(game)
  return {
    -- Blizzard_GamepadSmartNavigation/Utility.lua:46. In a fight the game refuses it and writes that into the chat:
    -- SecureHelper.lua:26, 47-79 in the same folder.
    SmartNavigation_MarkFrameIgnored = function(button)
      assert(not game.options.isInFight, "an action of the addon is blocked in a fight")
      assert(button.frameType == "Button" and rawget(button, "scripts"), "the mark is only for a button of ours")
      button.marks = (button.marks or 0) + 1
    end,
    -- Blizzard_APIDocumentationGenerated/RestrictedActionsDocumentation.lua:55
    C_RestrictedActions = standIns.strict("C_RestrictedActions", {
      IsAddOnRestrictionActive = function(restriction)
        assert(restriction == 0, "the addon asks for something else than a fight")
        return game.options.isInFight
      end,
    }),
  }
end

-- C_Item.GetItemClassInfo. Signs.lua asks it for the word "Key" while it loads, with the number of Enum.ItemClass.Key.
function standIns.getItemClassInfo(class)
  return assert(class == 13 and "Key", "the addon asks for another class")
end

-- What else of the game only the signs on the items need, for the globals of a test. The words are those of the English
-- client. Also returns what the game calls when it darkens or lights up slots for another reason than the search, such
-- as the bank, and the quests of the character, as newQuests does.
function standIns.newSignGlobals()
  local callbacks = {}
  local questGlobals, quests = standIns.newQuests()
  local globals = {
    -- Blizzard_FrameXMLUtil/ItemUtil.lua:59-69. A plain function, unlike that of EventRegistry.
    ItemButtonUtil = standIns.strict("ItemButtonUtil", {
      Event = standIns.strict("ItemButtonUtil.Event", { ItemContextChanged = "ItemContextChanged" }),
      RegisterCallback = function(event, func, owner)
        assert(event == "ItemContextChanged" and type(func) == "function" and owner, "a callback the game refuses")
        callbacks[owner] = func
      end,
    }),
    -- The numbers of build 1.60.1, from Resources/AtlasInfo.lua:10667 in
    -- github.com/Ketho/BlizzardInterfaceResources
    C_Texture = standIns.strict("C_Texture", {
      GetAtlasInfo = function(atlas)
        assert(atlas == "Mobile-Alchemy", "the addon asks for another atlas: " .. tostring(atlas))
        return {
          width = 128, height = 128, file = 1450460,
          leftTexCoord = 0.0009765625, rightTexCoord = 0.1259765625, topTexCoord = 0.0009765625,
          bottomTexCoord = 0.1259765625,
        }
      end,
    }),
    -- For the pictures in the explanation of the signs, and in the tooltip of an item
    CreateAtlasMarkup = function(atlas, width, height, x, y)
      return ("<%s %dx%d%s>"):format(atlas, width, height, x and (" at %d %d"):format(x, y) or "")
    end,
    -- Blizzard_SharedXMLBase/TextureUtil.lua:263-277. The game gets parts of the file and writes pixels.
    CreateTextureMarkup = function(file, fileWidth, fileHeight, width, height, left, right, top, bottom)
      return ("<%s %dx%d, %d %d %d %d of %dx%d>"):format(file, width, height, left * fileWidth, right * fileWidth,
        top * fileHeight, bottom * fileHeight, fileWidth, fileHeight)
    end,
    AUCTION_CATEGORY_WEAPONS = "Weapons", ARMOR = "Armor", BAG_FILTER_CONSUMABLES = "Consumables",
    BAG_FILTER_REAGENTS = "Reagents", AUCTION_CATEGORY_RECIPES = "Recipes", BAG_FILTER_QUEST_ITEMS = "Quest Items",
    HUD_EDIT_MODE_BAGS_LABEL = "Bags", ITEM_SOULBOUND = "Soulbound", ITEM_BIND_ON_EQUIP = "Binds when equipped",
  }
  for name, value in pairs(questGlobals) do globals[name] = value end
  return globals, function()
    for owner, func in pairs(callbacks) do func(owner) end
  end, quests
end

-- The quests of the character and all that the game tells of them, for the globals of a test, which are strict: the
-- addon may not ask for anything else, above all not SetAbandonQuest. Also returns the quests:
--   all: [ID] = { title, goals = list of { text, type }, count = the number of goals if the list has fewer,
--     takes = { [item ID] = how many of it the quest takes, or "all" }, usable = ID of the item that it offers for use,
--     isRepeatable, frequency, isFailed }. And, each true for a game that says nothing where it should: hasNoGoals for
--     the list, hasNoInfo for the quest in the log, hasNoItemIDs for the numbers of the items, hasNoLink for the usable
--     item, of which the game then only has the picture
--   log: list of IDs. As in the client, they stand below a heading, which is closed here.
--   done: [ID] = true once the game counts the quest as done
--   unloaded: [ID] = true while the game does not have its data
--   isLoading: true during a loading screen. The client then says of each quest that it has the data and no goals.
--   isFlagLate: true if the game does not count a quest as done at once when it leaves the log
--   answer: what becomes of a question for the data of a quest: "inside" or "refused" for an answer inside the call,
--     nil for none
--   requested: list of the IDs whose data the addon has asked for
--   takeCounts(): returns how often each function was asked since the last time, as "name number, ..."
--   clickAccept, accept, abandon, openWindow, handIn: what the player does. accept without clickAccept is a quest that
--   comes into the log in another way. Before that the test has to set these functions:
--   fire(event, ...), pass(seconds), take(quest), which lets a quest take its items out of the bags, runHooks from
--   newHooks, and getLink(itemID)
function standIns.newQuests()
  local quests = { all = {}, log = {}, done = {}, unloaded = {}, requested = {} }
  local counts = {}
  local window, required -- the quest in the window, and the one that has shown last what it takes

  local function hasData(id) return quests.isLoading or not quests.unloaded[id] end
  local function countHasData(id)
    counts.HaveQuestData = (counts.HaveQuestData or 0) + 1
    return hasData(id)
  end
  -- Blizzard_ObjectiveTracker/Blizzard_ObjectiveTrackerShared.lua:53. Link, picture, charges, and whether the game
  -- shows the item also when the goals are reached. What it says of a heading is not known.
  local function getUsableItem(index)
    counts.GetQuestLogSpecialItemInfo = (counts.GetQuestLogSpecialItemInfo or 0) + 1
    local quest = quests.all[assert(quests.log[index - 1], "there is no quest at this place in the log")]
    if quest.usable and not quests.isLoading then
      return not quest.hasNoLink and quests.getLink(quest.usable) or nil, 135432, 0, false
    end
  end
  local function findInLog(id)
    for index, other in ipairs(quests.log) do
      if other == id then return index end
    end
  end

  local functions = {}
  function functions.GetNumQuestLogEntries()
    if #quests.log == 0 then return 0, 0 end
    return #quests.log + 1, #quests.log
  end
  function functions.GetInfo(index)
    if index == 1 and #quests.log > 0 then
      return standIns.strict("heading", { isHeader = true, isCollapsed = true, questID = 0, title = "Westfall" })
    end
    local id = quests.log[index - 1]
    if not id then return end
    local quest = quests.all[id]
    if quest.hasNoInfo then return end
    return standIns.strict("QuestInfo", {
      isHeader = false, isCollapsed = true, questID = id, title = quest.title, frequency = quest.frequency or 0,
    })
  end
  function functions.GetLogIndexForQuestID(id)
    local index = findInLog(id)
    return index and index + 1
  end
  -- What the client says of a quest that it does not know is not recorded. Here it says nothing, or 0, or false.
  function functions.GetQuestObjectives(id)
    if not hasData(id) or quests.all[id].hasNoGoals then return end
    local rows = {}
    for index, goal in ipairs(quests.isLoading and {} or quests.all[id].goals or {}) do
      rows[index] = standIns.strict("QuestObjectiveInfo", {
        text = goal[1], type = goal[2], finished = false, numFulfilled = 0, numRequired = 1,
      }, { text = true, type = true })
    end
    return rows
  end
  function functions.GetNumQuestObjectives(id)
    if quests.isLoading or not hasData(id) then return 0 end
    local quest = quests.all[id]
    return quest.count or #(quest.goals or {})
  end
  function functions.IsFailed(id) return quests.all[id].isFailed or false end
  function functions.IsQuestFlaggedCompleted(id) return quests.done[id] or false end
  function functions.IsRepeatableQuest(id) return hasData(id) and quests.all[id].isRepeatable or false end
  function functions.IsOnQuest(id) return findInLog(id) ~= nil end
  function functions.GetTitleForQuestID(id) return hasData(id) and quests.all[id].title or nil end
  function functions.RequestLoadQuestByID(id)
    table.insert(quests.requested, id)
    if not quests.answer then return end
    if quests.answer == "inside" then quests.unloaded[id] = nil end
    quests.fire("QUEST_DATA_LOAD_RESULT", id, quests.answer == "inside")
  end

  for name, func in pairs(functions) do
    functions[name] = function(...)
      counts[name] = (counts[name] or 0) + 1
      assert(name == "GetNumQuestLogEntries" or type(...) == "number", name .. " needs a number")
      return func(...)
    end
  end
  function quests.takeCounts()
    local lines = {}
    for name, times in pairs(counts) do table.insert(lines, name .. " " .. times) end
    table.sort(lines)
    counts = {}
    return table.concat(lines, ", ")
  end

  -- What the player does

  local function leaveLog(id)
    table.remove(quests.log, assert(findInLog(id), "this quest is not in the log"))
    quests.fire("QUEST_REMOVED", id, false)
  end
  -- As recorded, GetQuestID knows the quest while its window is open: quest.lua:99-103 of the file named below. The
  -- game takes its time to answer, and may refuse.
  function quests.clickAccept(id)
    window = id
    quests.runHooks("AcceptQuest")
    window = nil
  end
  function quests.accept(id)
    assert(not findInLog(id), "this quest is already in the log")
    table.insert(quests.log, id)
    quests.fire("QUEST_ACCEPTED", id)
    quests.fire("QUEST_LOG_UPDATE")
    quests.pass(0)
  end
  function quests.abandon(id)
    leaveLog(id)
    quests.fire("QUEST_LOG_UPDATE")
    quests.pass(0)
  end
  -- The window for handing in, first the page that shows what the quest takes. A quest that takes nothing has only the
  -- second page. What the game then says of required items is not known. Here it still tells those of the last quest.
  function quests.openWindow(id)
    window = id
    if quests.all[id].takes then
      required = id
      quests.fire("QUEST_PROGRESS")
      quests.pass(1)
    end
    quests.fire("QUEST_COMPLETE")
    quests.pass(1)
  end
  -- What happens after the last click in that window.
  -- order: "recorded": github.com/DomenikIrrgang/wowlua, crates/wowlua-engine/tests/client/scenarios/quest.lua:
  -- 8767-8858. At the first event the quest has not taken anything and is not done yet.
  -- "removed first": QUEST_TURNED_IN comes a minute later. "never": it does not come. Both are reported.
  -- "items last": as "never", and the quest takes its items only when it has left the log.
  function quests.handIn(id, order)
    window = nil
    if order == "recorded" then
      quests.fire("QUEST_TURNED_IN", id, 170, 0)
      quests.pass(0.136)
    end
    if order ~= "items last" then quests.take(quests.all[id]) end
    quests.fire("BAG_UPDATE_DELAYED")
    quests.fire("QUEST_LOG_UPDATE")
    if not quests.isFlagLate then quests.done[id] = true end
    leaveLog(id)
    quests.pass(0.008)
    quests.fire("QUEST_LOG_UPDATE")
    quests.pass(0.161)
    if order == "items last" then quests.take(quests.all[id]) end
    quests.fire("BAG_UPDATE", 0) -- the reward
    quests.pass(0)
    if order == "removed first" then
      quests.pass(60)
      quests.fire("QUEST_TURNED_IN", id, 170, 0)
      quests.pass(0)
    end
  end

  local function getRequired()
    local items = {}
    assert(window, "no window of a quest is open")
    for itemID in pairs(required and quests.all[required].takes or {}) do
      table.insert(items, itemID)
    end
    table.sort(items)
    return items
  end
  return {
    C_QuestLog = standIns.strict("C_QuestLog", functions),
    HaveQuestData = countHasData,
    GetQuestLogSpecialItemInfo = getUsableItem,
    GetQuestID = function() return window or 0 end,
    GetTitleText = function() return quests.all[window].title end,
    GetNumQuestItems = function() return #getRequired() end,
    GetQuestItemInfo = function(kind, index)
      assert(kind == "required", "the addon asks for something else than what the quest takes")
      local itemID = assert(getRequired()[index], "the game raises an error for an item that is not there")
      return "name", 133972, 8, 1, true, not quests.all[required].hasNoItemIDs and itemID or nil
    end,
    OPTIONAL_QUEST_OBJECTIVE_DESCRIPTION = "%s (Optional)",
  }, quests
end
