local _, ns = ...

-- Counts the lockboxes you open, per character. A box counts when its loot window opens: the game then tells
-- where the loot comes from, as a GUID with the object's ID (world boxes) or an item's own GUID (bag boxes).
--
-- Saved in ForeverLockboxesDB:
--   chars[player GUID] = { name = "Kinder Ashkara", world = { [box name] = count }, bags = { [item ID] = count } }
--   unfinished[GUID] = time   boxes closed with loot left in them, so opening them again doesn't count twice

local Counter = {}
ns.Counter = Counter

local call, readable = ns.call, ns.readable
local CAST_MEMORY, USE_MEMORY = 15, 2 -- seconds
local KEEP_UNFINISHED = 7 * 24 * 3600

local learned = {} -- object ID -> name, for boxes that aren't in Data.lua
local lastCast     -- the last thing you cast on: { name, time }
local lastUse      -- the last lockbox item you clicked in your bags: { id, guid, time }
local window       -- the open loot window: { counted = {}, guids = {}, slots = {}, left = number }

local function character()
  local db = ns.GetDB()
  local guid = readable(call(UnitGUID, "player"))
  if type(guid) ~= "string" then return nil end
  db.chars = db.chars or {}
  local char = db.chars[guid]
  if not char then
    char = { world = {}, bags = {} }
    db.chars[guid] = char
  end
  -- Forever characters have a surname, as the second value
  local ok, first, surname = pcall(UnitName, "player")
  first, surname = ok and readable(first), ok and readable(surname)
  if type(first) == "string" then
    char.name = (type(surname) == "string" and surname ~= "") and (first .. " " .. surname) or first
  end
  return char
end

function Counter.Learn(id, name) learned[id] = name end

function Counter.ItemName(id)
  return readable(call(C_Item.GetItemNameByID, id)) or ns.LOCKBOX_ITEMS[id] or ("Item " .. id)
end

local function isLockboxItem(id)
  return ns.LOCKBOX_ITEMS[id] ~= nil or ns.IsLockboxItemName(readable(call(C_Item.GetItemNameByID, id)))
end

-- "world", name / "bags", item ID / nil when the loot doesn't come from a lockbox
local function boxFrom(guid)
  if guid:find("^GameObject%-") then
    local id = tonumber((select(6, strsplit("-", guid))))
    if not id then return nil end
    local name = ns.LOCKBOX_IDS[id] or learned[id]
    if not name and lastCast and GetTime() - lastCast.time < CAST_MEMORY and ns.IsLockboxName(lastCast.name) then
      name = lastCast.name
    end
    if name then return "world", name end
  elseif guid:find("^Item%-") then
    local id = readable(call(C_Item.GetItemIDByGUID, guid))
    if not id and lastUse and lastUse.guid == guid then id = lastUse.id end
    if id and isLockboxItem(id) then return "bags", id end
  end
end

local function add(guid, kind, key)
  if window.counted[guid] then return end
  window.counted[guid] = true
  local unfinished = ns.GetDB().unfinished
  local again = unfinished[guid]
  unfinished[guid] = time() -- until it's empty
  window.guids[#window.guids + 1] = guid
  if again then return end
  local char = character()
  if not char then return end
  char[kind][key] = (char[kind][key] or 0) + 1
  ns.Window.Refresh()
end

-- LOOT_READY and LOOT_OPENED both come for one window; with fast auto loot it can be empty by the second.
local function onLoot()
  if not window or window.closed then
    window = { counted = {}, guids = {}, slots = {}, left = 0 }
  end
  local anySource = false
  for slot = 1, readable(call(GetNumLootItems)) or 0 do
    if window.slots[slot] == nil then
      window.slots[slot] = true
      window.left = window.left + 1
    end
    local guid = readable(call(GetLootSourceInfo, slot))
    if type(guid) == "string" then
      anySource = true
      local kind, key = boxFrom(guid)
      if kind then add(guid, kind, key) end
    end
  end
  -- the game doesn't always say where loot from a bag item comes from: go by the box you just clicked
  if not anySource and window.left > 0 and lastUse and GetTime() - lastUse.time < USE_MEMORY then
    add(lastUse.guid or ("use" .. lastUse.time), "bags", lastUse.id)
    lastUse = nil
  end
end

local function onSlotCleared(slot)
  if not window or not window.slots[slot] then return end
  window.slots[slot] = false
  window.left = window.left - 1
  if window.left <= 0 then -- empty: the next loot from this GUID is a new box
    for _, guid in ipairs(window.guids) do ns.GetDB().unfinished[guid] = nil end
  end
end

local function onUseItem(bag, slot)
  local info = call(C_Container.GetContainerItemInfo, bag, slot)
  local id = type(info) == "table" and readable(info.itemID)
  if not id or readable(info.hasLoot) == false or not isLockboxItem(id) then return end
  local location = ItemLocation and call(ItemLocation.CreateFromBagAndSlot, ItemLocation, bag, slot)
  lastUse = { id = id, guid = location and readable(call(C_Item.GetItemGUID, location)), time = GetTime() }
end

-- For the window: { world = rows, bags = rows, mine = total, all = total }, each row { name, mine, all, icon }
function Counter.Summary()
  local db, mine = ns.GetDB(), character()
  local out = { mine = 0, all = 0 }
  for _, kind in ipairs({ "world", "bags" }) do
    local rows, byKey = {}, {}
    for _, char in pairs(db.chars or {}) do
      for key, count in pairs(char[kind]) do
        local row = byKey[key]
        if not row then
          row = { name = kind == "bags" and Counter.ItemName(key) or key, mine = 0, all = 0 }
          if kind == "bags" then row.icon = readable(call(C_Item.GetItemIconByID, key)) end
          byKey[key], rows[#rows + 1] = row, row
        end
        row.all, out.all = row.all + count, out.all + count
        if char == mine then row.mine, out.mine = row.mine + count, out.mine + count end
      end
    end
    table.sort(rows, function(a, b)
      if a.all ~= b.all then return a.all > b.all end
      return a.name < b.name
    end)
    out[kind] = rows
  end
  out.name = mine and mine.name
  return out
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_LOGIN", "LOOT_READY", "LOOT_OPENED", "LOOT_SLOT_CLEARED", "LOOT_CLOSED",
  "UNIT_SPELLCAST_SENT" }) do pcall(events.RegisterEvent, events, event) end
events:SetScript("OnEvent", function(_, event, arg1, arg2)
  if event == "PLAYER_LOGIN" then
    local db = ns.GetDB()
    db.unfinished = db.unfinished or {}
    for guid, when in pairs(db.unfinished) do
      if time() - when > KEEP_UNFINISHED then db.unfinished[guid] = nil end
    end
    if hooksecurefunc and C_Container and C_Container.UseContainerItem then
      hooksecurefunc(C_Container, "UseContainerItem", onUseItem)
    end
  elseif event == "UNIT_SPELLCAST_SENT" then
    -- opening or picking something: the target is the object's name
    if readable(arg1) == "player" then lastCast = { name = readable(arg2), time = GetTime() } end
  elseif event == "LOOT_SLOT_CLEARED" then
    onSlotCleared(arg1)
  elseif event == "LOOT_CLOSED" then
    if window then window.closed = true end
  else
    onLoot()
  end
end)
