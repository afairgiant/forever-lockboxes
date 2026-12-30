local _, ns = ...

-- World objects that need lockpicking: game object ID -> name to count it under.
ns.LOCKBOX_IDS = {}
for name, ids in pairs({
  ["Buccaneer's Strongbox"] = { 123330, 123331, 123332, 123333 },
  ["Practice Lockbox"] = { 178244, 178245, 178246 },
  ["Battered Footlocker"] = { 179486, 179488, 179490 },
  ["Waterlogged Footlocker"] = { 179487, 179489, 179491 },
  ["Dented Footlocker"] = { 179492, 179494, 179496 },
  ["Mossy Footlocker"] = { 179493, 179497 },
  ["Scarlet Footlocker"] = { 179498 },
  ["Syndicate Footlocker"] = { 656157 }, -- new in Forever
}) do
  for _, id in ipairs(ids) do ns.LOCKBOX_IDS[id] = name end
end

-- Lockboxes carried in the bags: item ID -> name, used until the game has loaded its own.
ns.LOCKBOX_ITEMS = {
  [4632] = "Ornate Bronze Lockbox",
  [4633] = "Heavy Bronze Lockbox",
  [4634] = "Iron Lockbox",
  [4636] = "Strong Iron Lockbox",
  [4637] = "Steel Lockbox",
  [4638] = "Reinforced Steel Lockbox",
  [5758] = "Mithril Lockbox",
  [5759] = "Thorium Lockbox",
  [5760] = "Eternium Lockbox",
  [6354] = "Small Locked Chest",
  [6355] = "Sturdy Locked Chest",
  [13875] = "Ironbound Locked Chest",
  [13918] = "Reinforced Locked Chest",
  [16882] = "Battered Junkbox",
  [16883] = "Worn Junkbox",
  [16884] = "Sturdy Junkbox",
  [16885] = "Heavy Junkbox",
  [208838] = "Dark Iron Lockbox",
  [239248] = "Scarlet Junkbox",
}

-- English names, for boxes not listed above (Forever adds new ones). Lower case.
local WORLD_WORDS = { "footlocker", "strongbox", "lockbox" }
local ITEM_WORDS = { "lockbox", "junkbox" }

local function hasWord(name, words)
  if type(name) ~= "string" then return false end
  name = name:lower()
  for _, word in ipairs(words) do
    if name:find(word, 1, true) then return true end
  end
  return false
end
function ns.IsLockboxName(name) return hasWord(name, WORLD_WORDS) end
function ns.IsLockboxItemName(name) return hasWord(name, ITEM_WORDS) end
