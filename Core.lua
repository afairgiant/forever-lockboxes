local ADDON, ns = ...

-- Adapted from OneForAll's UI/NodeGlow.lua (GPL-3.0-or-later); see THIRD_PARTY_LICENSES.txt.
--
-- How it works: the game's soft targeting picks the ONE thing near you that an Interact key would use, as the
-- unit "softinteract". When that is a lockbox, the game is told to give it a nameplate, and the sparkle sits on
-- that nameplate. Addons can't see or draw on world objects any other way.

local Glow = ns.Glow
local SOFT = "softinteract"
local PLATE_CVAR = "SoftTargetNameplateInteract"
local RANGE_CVAR, RANGE = "SoftTargetInteractRange", 15
local WANTED = {
  SoftTargetInteract = "3",            -- soft targeting for mouse & keyboard as well as controllers
  SoftTargetIconGameObject = "1",      -- without it objects never get a nameplate
  SoftTargetInteractArc = "2",         -- all around you, not only in front
  SoftTargetInteractOnlyInRange = "0", -- also before you are close enough to open it
}

local db
local plateOpened = false -- we switched PLATE_CVAR on and haven't handed it back
local pending             -- "apply" / "restore": settings can't change in combat

local function say(...) print("|cff59bfffForever Lockboxes:|r", ...) end
local function call(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, value = pcall(fn, ...)
  if ok then return value end
end
-- The game hides some values from addons ("secret" values); treat those as unknown.
local function readable(value)
  if value ~= nil and issecretvalue and issecretvalue(value) then return nil end
  return value
end
ns.say, ns.call, ns.readable = say, call, readable

function ns.GetDB()
  if not db then
    ForeverLockboxesDB = type(ForeverLockboxesDB) == "table" and ForeverLockboxesDB or {}
    db = ForeverLockboxesDB
    if db.enabled == nil then db.enabled = true end
  end
  return db
end

-- Game settings ------------------------------------------------------------------------------------------

local function getCVar(name) return call(C_CVar.GetCVar, name) end
local function setCVar(name, value)
  local current = getCVar(name)
  if current ~= nil and current ~= value then pcall(C_CVar.SetCVar, name, value) end
end

-- OneForAll's herb & ore sparkle uses the same settings.
local function oneForAllActive()
  local qol = type(OneForAllDB) == "table" and OneForAllDB.qol
  return C_AddOns.IsAddOnLoaded("OneForAll") and type(qol) == "table" and qol.nodeGlow == true
end

-- With a controller connected the game runs its own interact target, and changing these settings breaks its
-- action bar (OneForAll found this out), so do nothing then.
local function controllerConnected()
  if getCVar("GamePadEnable") ~= "1" then return false end
  local ids = C_GamePad and call(C_GamePad.GetAllDeviceIDs)
  return type(ids) == "table" and #ids > 0
end

local function restore()
  if InCombatLockdown() then pending = "restore"; return end
  pending, plateOpened = nil, false
  if not db.saved then return end
  if not oneForAllActive() then -- otherwise OneForAll still needs them, and gives them back itself
    for name, value in pairs(db.saved) do setCVar(name, value) end
  end
  db.saved = nil
end

local function apply()
  if InCombatLockdown() then pending = "apply"; return end
  pending = nil
  if controllerConnected() then restore(); return end
  if not db.saved then
    db.saved = { [PLATE_CVAR] = getCVar(PLATE_CVAR), [RANGE_CVAR] = getCVar(RANGE_CVAR) }
    for name in pairs(WANTED) do db.saved[name] = getCVar(name) end
  end
  for name, value in pairs(WANTED) do setCVar(name, value) end
  if (tonumber(getCVar(RANGE_CVAR)) or RANGE) < RANGE then setCVar(RANGE_CVAR, tostring(RANGE)) end
end

-- What is it ---------------------------------------------------------------------------------------------

local probe
local cursors = {} -- cursor texture file ID -> "lock" / "node"
local function cursorOf(unit)
  if not SetUnitCursorTexture then return nil end
  if not probe then
    probe = UIParent:CreateTexture(nil, "BACKGROUND")
    probe:Hide()
    for file, kind in pairs({ PickLock = "lock", GatherHerbs = "node", Mine = "node" }) do
      for _, prefix in ipairs({ "", "Unable" }) do
        local id = call(GetFileIDFromPath, "Interface\\Cursor\\" .. prefix .. file)
        if id then cursors[id] = kind end
      end
    end
  end
  probe:SetTexture(nil)
  if not pcall(SetUnitCursorTexture, probe, unit, nil, true) then return nil end
  return readable(call(probe.GetTexture, probe))
end

local function cursorKind(texture)
  if type(texture) ~= "string" then return texture and cursors[texture] end
  texture = texture:lower()
  if texture:find("picklock", 1, true) then return "lock" end
  if texture:find("gatherherbs", 1, true) or texture:find("mine", 1, true) then return "node" end
end

local function describe(unit)
  if readable(call(UnitIsGameObject, unit)) ~= true then return nil end
  local guid = readable(call(UnitGUID, unit))
  local id = type(guid) == "string" and tonumber((select(6, strsplit("-", guid)))) or nil
  return id, readable(call(UnitName, unit)), cursorOf(unit)
end

-- "lock" for a lockbox, "node" for a herb or ore vein, nil for anything else
local function kindOf(unit)
  local id, name, cursor = describe(unit)
  if id and ns.LOCKBOX_IDS[id] then return "lock" end
  local kind = ns.IsLockboxName(name) and "lock" or cursorKind(cursor)
  if kind == "lock" and id and name then ns.Counter.Learn(id, name) end
  return kind
end

-- Decide -------------------------------------------------------------------------------------------------

local function closePlate()
  if not plateOpened or InCombatLockdown() then return end
  plateOpened = false
  setCVar(PLATE_CVAR, "0")
end

local function evaluate()
  if not db.enabled or controllerConnected() then Glow.Hide(); closePlate(); return end
  local kind = kindOf(SOFT)
  if kind ~= "lock" then
    Glow.Hide()
    -- on a herb or ore vein OneForAll has just switched the nameplate on for itself: leave it
    if not (kind == "node" and oneForAllActive()) then closePlate() end
    return
  end
  if not InCombatLockdown() then
    setCVar(PLATE_CVAR, "1")
    plateOpened = true
  end
  local plate = call(C_NamePlate.GetNamePlateForUnit, SOFT)
  if plate then Glow.Show(plate) else Glow.Hide() end -- a new nameplate arrives with NAME_PLATE_UNIT_ADDED
end

-- One frame later, so OneForAll has already reacted to the same event (it switches the nameplate off for
-- anything that isn't a herb or ore) and ours is the last word on a lockbox.
local queued = false
local function queue()
  if queued then return end
  queued = true
  C_Timer.After(0, function() queued = false; evaluate() end)
end

local events = CreateFrame("Frame")
local EVENTS = { "PLAYER_SOFT_INTERACT_CHANGED", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED",
  "PLAYER_ENTERING_WORLD", "VARIABLES_LOADED", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED" }

local function start()
  for _, event in ipairs(EVENTS) do pcall(events.RegisterEvent, events, event) end
  apply()
  queue()
end

local function stop()
  for _, event in ipairs(EVENTS) do pcall(events.UnregisterEvent, events, event) end
  Glow.Hide()
  restore()
  if pending then events:RegisterEvent("PLAYER_REGEN_ENABLED") end
end

events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(_, event, unit)
  if event == "PLAYER_LOGIN" then
    if ns.GetDB().enabled then start() end
    return
  elseif event == "PLAYER_REGEN_DISABLED" then
    -- last moment before settings lock: otherwise every corpse and NPC you pass in combat gets a nameplate
    Glow.Hide()
    closePlate()
    return
  elseif event == "PLAYER_REGEN_ENABLED" then
    if pending == "restore" then
      restore()
      if not db.enabled then events:UnregisterEvent("PLAYER_REGEN_ENABLED") end
    elseif pending == "apply" then
      apply()
    end
  elseif event == "PLAYER_ENTERING_WORLD" or event == "VARIABLES_LOADED" then
    -- settings kept on Blizzard's server can arrive after login and overwrite ours
    if db.enabled then apply() end
  elseif event == "NAME_PLATE_UNIT_REMOVED" then
    -- nameplates are reused: let go now, before this one belongs to something else
    local plate = call(C_NamePlate.GetNamePlateForUnit, unit)
    if plate and plate == Glow.anchor then Glow.Hide() end
  end
  queue()
end)

-- Commands -----------------------------------------------------------------------------------------------

local function check()
  if controllerConnected() then say("a controller is connected, so the sparkle is off.") end
  local id, name, cursor = describe(SOFT)
  if not (id or name or cursor) then say("no object near you is being picked up right now."); return end
  say(("%s, object %s, cursor %s: %s"):format(tostring(name), tostring(id), tostring(cursor),
    kindOf(SOFT) == "lock" and "a lockbox" or "not a lockbox"))
end

SLASH_FOREVERLOCKBOXES1, SLASH_FOREVERLOCKBOXES2 = "/lockboxes", "/flb"
SlashCmdList.FOREVERLOCKBOXES = function(message)
  local command = strtrim(message):lower()
  if command == "on" then
    db.enabled = true
    start()
    say("on.")
  elseif command == "off" then
    db.enabled = false
    stop()
    say("off.")
  elseif command == "stats" then
    ns.Window.Toggle()
  elseif command == "minimap" then
    ns.MinimapButton.Toggle()
  elseif command == "check" then
    check()
  elseif command == "test" then
    Glow.Show(UIParent, 0)
    C_Timer.After(5, function() if Glow.anchor == UIParent then Glow.Hide(); queue() end end)
  else
    say("it's " .. (db.enabled and "on" or "off") .. ".")
    print("  /flb on, /flb off - the sparkle; boxes are counted either way")
    print("  /flb stats - how many lockboxes you've opened")
    print("  /flb minimap - show or hide the minimap button")
    print("  /flb test - show the sparkle in the middle of the screen for 5 seconds")
    print("  /flb check - what the game says about the object next to you")
  end
end
