-- Our two pages in the game's options, GoblinHub Bags and below it Price Row: the settings with their previews, and
-- what the questions of Reset Position and of both Defaults say. How a page is made, and what every row looks like, is
-- in OptionsPage.lua. What the settings do is in the files of what they change.

local _, ns = ...

-- Sizes in UI units. They are those of the game's own pages, so that ours look like them.
local SLOT_SIZE, GAP_BETWEEN_SLOTS = 37, 5
local SAMPLE_PADDING = 14
local SAMPLE_AMOUNT = 42000

-- On the page of the price row
local ROW_BOX_HEIGHT = 84
local MAX_ROW_HEIGHT = 80 -- with its plate. A higher row gets smaller, so that it fits into its box
local SIGNS_LEFT, SIGN_COLUMN_WIDTH, SIGN_LINE_HEIGHT = 47, 208, 29
local SIGNS_IN_COLUMN = 7
local SIGN_LEFT, SIGN_SCALE = 34, 21 / 24 -- from its box. In the row a sign is 24 wide, and here 21
local SIGN_NAME_LEFT, SIGN_NAME_WIDTH = 61, 143 -- from the box too

local ICONS = "Interface\\Icons\\"

-- The slots of the first preview, from the left. isCounted: whether the item belongs to what is pointed at.
-- sign, mark: the kind and the mark for ns.drawSign.
local SLOTS = {
  { icon = "INV_Misc_Bone_Skull_02", quality = Enum.ItemQuality.Poor, isCounted = true, sign = "junk" },
  { icon = "INV_Misc_Note_02", quality = Enum.ItemQuality.Common, isCounted = false, sign = "quest" },
  { icon = "INV_Scroll_04", quality = Enum.ItemQuality.Common, isCounted = true, sign = "leftover" },
  { icon = "INV_Helmet_08", quality = Enum.ItemQuality.Uncommon, isCounted = true, sign = "armor", mark = "boe" },
  { icon = "INV_Misc_Coin_02", quality = Enum.ItemQuality.Poor, isCounted = false, sign = "junk" },
  { icon = "INV_Sword_27", quality = Enum.ItemQuality.Rare, isCounted = true, sign = "weapon", mark = "bound" },
}

-- What the lists offer, as ns.addList takes it
local LOOKS = {
  { text = "Glow" }, { value = "strong", text = "Strong glow" }, { value = "frame", text = "White frame" },
  { value = "dark", text = "Only darken the rest" }, { value = "off", text = OFF },
}

local ROW_SIZES = {}
for index, size in ipairs(ns.ROW_SIZES) do
  ROW_SIZES[index] = { value = size, text = PERCENTAGE_STRING:format(size) }
end

-- Six slots of a bag, as they look while the player points at a sign of the price row.
local function addSlots(page)
  local box = ns.addPreview(page)
  for index, sample in ipairs(SLOTS) do
    local slot = CreateFrame("Frame", nil, box)
    slot:SetSize(SLOT_SIZE, SLOT_SIZE)
    slot:SetPoint("CENTER", box, "CENTER", (index - (#SLOTS + 1) / 2) * (SLOT_SIZE + GAP_BETWEEN_SLOTS), 0)
    local background = slot:CreateTexture(nil, "BACKGROUND")
    background:SetAtlas("bags-item-slot64")
    background:SetAllPoints(slot)
    local icon = slot:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ICONS .. sample.icon)
    icon:SetAllPoints(slot)
    local border = slot:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Common\\WhiteIconFrame")
    border:SetAllPoints(slot)
    local overlay = ns.createOverlay(slot)
    overlay:SetAllPoints(slot)
    local sign = ns.createSign(slot)

    table.insert(page.drawers, function()
      -- As the game colors its bags: gray for Common, and none for Poor.
      local color = ColorManager.GetColorDataForBagItemQuality(sample.quality)
      border:SetShown(color ~= nil)
      if color then
        border:SetVertexColor(color.r, color.g, color.b)
      end
      ns.drawOverlay(overlay, sample.quality, sample.isCounted)
      -- The levels each time, because the game gives the page a new parent whenever it shows it.
      ns.placeSign(sign, slot)
      overlay:SetFrameLevel(slot:GetFrameLevel() + ns.OVERLAY_RAISE)
      ns.drawSign(sign, sample.sign, sample.quality, false, sample.mark)
      sign:SetShown(ns.areSignsOn()) -- ns.drawSign shows it in any case
    end)
  end
end

-- The preview of the Text Size: a row with a sum. It has our fonts, so its letters follow that size by themselves.
local function addSample(page)
  local box = ns.addPreview(page)
  local row = ns.createRow({ content = box }, ITEMS, { "amount" })
  local inset = SAMPLE_PADDING - ns.sizes.ROW_OVERHANG
  row:SetPoint("TOPLEFT", box, "TOPLEFT", inset, 0)
  row:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -inset, 0)
  row.icon:SetTexture(ICONS .. "Inv_misc_bag_08")
  row.border:SetVertexColor(ns.GRAY.r, ns.GRAY.g, ns.GRAY.b)
  table.insert(page.drawers, function()
    row.amount:SetText(GetMoneyString(SAMPLE_AMOUNT, true)) -- letters in colorblind mode
    ns.hangSum(row.amount, ns.scale(ns.sizes.ROW_TEXT), "RIGHT", row, "RIGHT", -ns.sizes.ROW_OVERHANG, 0)
  end)
end

-- The page GoblinHub Bags from top to bottom

local mainPage = ns.createPage(ns.addon.title, "GOBLINHUBBAGS_DEFAULTS",
  "The page Price Row and the position of the price row are kept.",
  function()
    GoblinHubBagsDB.highlight, GoblinHubBagsDB.textSize = nil, nil
    ns.applyTextSize()
    ns.switchSigns(true)
  end)

ns.addTextSize(mainPage, "the price row", addSample)
ns.addPlaces(mainPage, function() return ns.getRowPlace() ~= nil end, ns.resetRowPlace,
  "Moves the price row back to its default position.", "The price row goes back to its default position.")

ns.addHeading(mainPage, "Bags")
ns.addButton(mainPage, "Price row",
  "Opens the settings for the price row, such as its size, signs and auction prices.",
  OPTIONS, function() ns.openRowOptions() end)
ns.addSwitch(mainPage, "Item signs",
  function()
    return "Puts a small sign on each item in your bags. The picture shows its type and the ring its quality.\n"
      .. ns.getSignLegend()
  end,
  ns.areSignsOn, ns.switchSigns)
ns.addList(mainPage, "Item highlight",
  "How items light up in your bags when you point at a sign in the price row.",
  LOOKS, ns.getHighlight, function(word) GoblinHubBagsDB.highlight = word end)
addSlots(mainPage)

mainPage:HookScript("OnShow", ns.drawOptions)

-- The page Price Row from top to bottom

local rowPage = ns.createPage("Price Row", "GOBLINHUBBAGS_ROW_DEFAULTS",
  'Size, signs, "Auction prices" and "Open with the bags" go back to their defaults.', ns.resetRowSettings)

local bagItems = {} -- the last list from the bags, for the preview

-- The price row with what is in the bags now, drawn by the same functions as the one above the bags.
local function addRowPreview()
  local box = ns.addWideBox(rowPage, ROW_BOX_HEIGHT)
  local row = ns.createPriceRow(box)
  row:SetPoint("CENTER", box, "CENTER", 0, 0)

  table.insert(rowPage.drawers, function()
    local summary = ns.sumUpBags(bagItems)
    local plan, scale = ns.planFreeRow(row, ns.measurePriceRow(row, summary))
    row:SetScale(math.min(scale, MAX_ROW_HEIGHT / (plan.height + 2 * ns.ROW_PLATE_OVERHANG)))
    ns.arrangePriceRow(row, plan)
    ns.fillPriceRow(row, summary)
  end)
end

-- One box for each sign of the row: the types in two columns, the rarities in the third.
local function addSignBoxes()
  local top = ns.takeRoom(rowPage, SIGNS_IN_COLUMN * SIGN_LINE_HEIGHT)
  local counts = { left = 0, right = 0 }
  for _, entry in ipairs(ns.rowSigns) do
    local key, count = entry.key, counts[entry.side]
    counts[entry.side] = count + 1
    local column = entry.side == "right" and 2 or math.floor(count / SIGNS_IN_COLUMN)

    local box = ns.createBox(rowPage, function(isOn) ns.putInRow(key, isOn) end)
    box:SetPoint("TOPLEFT", rowPage, "TOPLEFT", SIGNS_LEFT + column * SIGN_COLUMN_WIDTH,
      -top - count % SIGNS_IN_COLUMN * SIGN_LINE_HEIGHT)
    -- No tooltip, because sign and name say it all. The template would also light up the whole page.
    box:SetScript("OnEnter", nil)
    box:SetScript("OnLeave", nil)
    -- A click on the sign or on the name counts as one on the box.
    box:SetHitRectInsets(0, box:GetWidth() - SIGN_NAME_LEFT - SIGN_NAME_WIDTH, 0, 0)

    local sign = ns.createRowSign(box)
    sign:SetScale(SIGN_SCALE)
    sign:SetPoint("LEFT", box, "LEFT", SIGN_LEFT / SIGN_SCALE, 0) -- counts in units of the sign
    local name = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    name:SetPoint("LEFT", box, "LEFT", SIGN_NAME_LEFT, 0)
    name:SetWidth(SIGN_NAME_WIDTH) -- a longer name goes on in a second line
    name:SetJustifyH("LEFT")
    name:SetText(ns.getLongSignName(key))

    table.insert(rowPage.drawers, function()
      box:SetChecked(ns.isInRow(key))
      ns.drawRowSign(sign, key, 1)
    end)
  end
end

addRowPreview()
ns.addSwitch(rowPage, "Open with the bags",
  "Opens the price row when you open your bags. If this is off, click the coin at the top of your backpack or type "
    .. "/goblinbags.",
  function() return GoblinHubBagsDB.opensWithBags ~= false end,
  function(isOn)
    if isOn then
      GoblinHubBagsDB.opensWithBags = nil
    else
      GoblinHubBagsDB.opensWithBags = false
    end
  end)
ns.addList(rowPage, HUD_EDIT_MODE_SETTING_MINIMAP_SIZE,
  ("Changes the size of the whole price row. It never gets wider than your bags, so its signs may need more lines, and "
    .. "without room above the bags it can be smaller than you chose. To change only the text, use %s.")
    :format(HUD_EDIT_MODE_SETTING_DAMAGE_METER_TEXT_SIZE),
  ROW_SIZES, ns.getRowSize, ns.setRowSize)

ns.addHeading(rowPage, "Prices in the Row")
ns.addSwitch(rowPage, ns.TSM_SWITCH,
  'Adds a second price, "Auction", to the price row: the market value of your items, before the auction house takes '
    .. "its cut.\n\n"
    .. '"Auction" leaves out soulbound and gray items, and items without an auction price. New prices count after you '
    .. "log in or type /reload."
    .. ns.CREDIT_BELOW,
  function() return ns.readTSMSwitch(ns.isTSMOn()) end,
  ns.switchTSM)

ns.addHeading(rowPage, "Signs in the Row")
addSignBoxes()

rowPage:HookScript("OnShow", function()
  ns.startBagWatch(rowPage, function(items) -- runs at once too, so this also draws the page that has just opened
    bagItems = items
    ns.drawOptions()
  end)
end)
rowPage:HookScript("OnHide", function()
  ns.stopBagWatch(rowPage)
end)

ns.registerPages()

function ns.openRowOptions() ns.openPage(rowPage) end

