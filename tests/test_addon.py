"""Runs the addon in Lua 5.1 with a small fake of the game, next to OneForAll's real NodeGlow.lua if installed.

    python tests/test_addon.py
"""
import pathlib
from lupa import lua51

ROOT = pathlib.Path(__file__).resolve().parent.parent
OFA = pathlib.Path("D:/Battle.net/World of Warcraft/_forever_/Interface/AddOns/OneForAll/UI/NodeGlow.lua")

FAKE = r'''
frames, timers, combat, target, cvars = {}, {}, false, nil, {
  SoftTargetInteract="1", SoftTargetNameplateInteract="0", SoftTargetInteractRange="10", SoftTargetInteractArc="0",
  SoftTargetInteractOnlyInRange="1", SoftTargetIconGameObject="0", GamePadEnable="0" }
local W = {}; W.__index = W
for _, m in ipairs{"SetSize","SetBlendMode","SetVertexColor","SetFrameLevel","SetIgnoreParentAlpha","ClearAllPoints",
  "SetJustifyH","SetWidth","SetHeight","SetWordWrap","SetFrameStrata","SetClampedToScreen","SetMovable","EnableMouse",
  "RegisterForDrag","RegisterForClicks","StartMoving","StopMovingOrSizing","SetScrollChild","SetTexCoord",
  "SetHighlightTexture"} do W[m] = function() end end
function W:SetPoint(p, rel, rp, x, y) self.x, self.y = x, y end
function W:SetTexture(t) self.tex = t end
function W:GetTexture() return self.tex end
function W:CreateTexture() return setmetatable({}, W) end
function W:GetFrameLevel() return 5 end
function W:SetParent(p) self.parent = p end
function W:Show() self.shown = true end
function W:Hide() self.shown = false end
function W:SetShown(s) self.shown = s end
function W:IsShown() return self.shown ~= false end
function W:SetText(t) self.text = tostring(t) end
function W:CreateFontString() return setmetatable({}, W) end
function W:GetPoint() return "CENTER", nil, "CENTER", 10, 20 end
function W:GetWidth() return 140 end
function W:GetCenter() return 100, 100 end
function W:GetEffectiveScale() return 1 end
function W:SetOwner() self.lines = {} end
function W:AddLine(t) self.lines[#self.lines+1] = t end
function W:SetScript(n, f) self[n] = f end
function W:RegisterEvent(e) self.ev[e] = true end
function W:UnregisterEvent(e) self.ev[e] = nil end
function W:UnregisterAllEvents() self.ev = {} end
function CreateFrame(_, name) local f = setmetatable({ ev = {} }, W); frames[#frames+1] = f
  if name then _G[name] = f end; return f end
Minimap, GameTooltip, UISpecialFrames, tinsert = setmetatable({}, W), setmetatable({}, W), {}, table.insert
now = 1000; function GetTime() return now end; function time() return now end
function GetCursorPosition() return 100, 200 end
me = "Player-1-AAAA"
itemIDs = { ["Item-1-0-A"] = 4632, ["Item-1-0-B"] = 4632, ["Item-1-0-C"] = 999, ["Item-1-0-D"] = 777 }
C_Item = { GetItemNameByID = function(id) return ({ [777] = "Void Lockbox", [999] = "Clam" })[id] end,
  GetItemIDByGUID = function(g) return itemIDs[g] end, GetItemIconByID = function() return 134344 end,
  GetItemGUID = function(l) return l end }
ItemLocation = { CreateFromBagAndSlot = function(_, b, s) return "Item-bag-" .. b .. "-" .. s end }
C_Container = { GetContainerItemInfo = function(b, s) return bagItem end, UseContainerItem = function() end }
function hooksecurefunc(t, k, f) local o = t[k]; t[k] = function(...) o(...); f(...) end end
SECRET = {}; function issecretvalue(v) return v == SECRET end
loot = {}; function GetNumLootItems() return #loot end; function GetLootSourceInfo(i) return loot[i], 1 end
-- open a box; take = how many slots are looted before closing; fast = emptied before LOOT_OPENED
function open(sources, take, fast)
  loot = sources; fire("LOOT_READY")
  local function grab() for i = 1, take or #sources do fire("LOOT_SLOT_CLEARED", i) end end
  if fast then grab(); loot = {} end
  fire("LOOT_OPENED"); if not fast then grab() end
  loot = {}; fire("LOOT_CLOSED"); now = now + 60
end
UIParent = setmetatable({}, W)
plate = setmetatable({}, W)
C_CVar = { GetCVar = function(n) return cvars[n] end,
  SetCVar = function(n, v) assert(not combat, "setting changed in combat"); cvars[n] = v end }
C_AddOns = { IsAddOnLoaded = function() return OneForAllDB ~= nil end }
C_Timer = { After = function(s, f) timers[#timers+1] = f end }
C_NamePlate = { GetNamePlateForUnit = function(u) return plateUp and plate or nil end }
function InCombatLockdown() return combat end
function UnitIsGameObject() return target ~= nil and target.object ~= false end
function UnitGUID(u) if u == "player" then return me end return target and ("GameObject-0-1-2-3-%d-0"):format(target.id) end
function UnitName(u) if u == "player" then return "Kinder", "Ashkara" end return target and target.name end
function GetFileIDFromPath(p) return ({ ["Interface\\Cursor\\PickLock"]=1, ["Interface\\Cursor\\UnablePickLock"]=2,
  ["Interface\\Cursor\\Mine"]=3, ["Interface\\Cursor\\GatherHerbs"]=4 })[p] end
function SetUnitCursorTexture(t) t.tex = target.cursor; return true end
function IsPlayerSpell() return true end
function strtrim(s) return (s:gsub("^%s+",""):gsub("%s+$","")) end
function strsplit(sep, s) local o = {}; for p in (s..sep):gmatch("(.-)"..sep) do o[#o+1] = p end; return unpack(o) end
SlashCmdList = {}
printed = {}; function print(...) printed[#printed+1] = table.concat({...}, " ") end
function fire(e, a, b)
  for _, f in ipairs({unpack(frames)}) do if f.ev[e] and f.OnEvent then f.OnEvent(f, e, a, b) end end
end
function flush() local t = timers; timers = {}; for _, f in ipairs(t) do f() end end
-- the game: nameplate comes and goes with the setting and the target
function settle()
  for _ = 1, 4 do
    flush()
    local want = target ~= nil and cvars.SoftTargetNameplateInteract == "1"
    if want and not plateUp then plateUp = true; fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
    elseif plateUp and not want then fire("NAME_PLATE_UNIT_REMOVED", "nameplate1"); plateUp = false end
  end
end
function goTo(t)
  if plateUp then fire("NAME_PLATE_UNIT_REMOVED", "nameplate1"); plateUp = false end
  target = t; fire("PLAYER_SOFT_INTERACT_CHANGED"); settle()
end
BOX  = { id = 179486, name = "Kiste" }           -- by ID, other language
NAME = { id = 999001, name = "Rusty Strongbox" } -- by name
PICK = { id = 999002, name = "Mystery", cursor = 2 } -- by cursor
ORE  = { id = 1731, name = "Copper Vein", cursor = 3 }
CHEST = { id = 2843, name = "Battered Chest", cursor = 9 }
NPC  = { id = 1, name = "Strongbox Vendor", object = false }
'''

def world(ofa_first=None):
    lua = lua51.LuaRuntime()
    lua.execute(FAKE)
    def ours():
        lua.execute("ns = {}")
        for f in ("Data.lua", "Glow.lua", "Core.lua", "Counter.lua", "Window.lua", "MinimapButton.lua"):
            lua.eval("function(s, n) return assert(loadstring(s, n))('ForeverLockboxes', ns) end")((ROOT / f).read_text("utf-8"), f)
    def ofa():
        lua.execute("OneForAllDB = { qol = { nodeGlow = true } }; FLT = { QoL = { Get = function(k) return OneForAllDB.qol[k] end } }")
        lua.eval("function(s) return assert(loadstring(s, 'NodeGlow'))('OneForAll', FLT) end")(OFA.read_text("utf-8"))
    for load in ([ours] if ofa_first is None else [ofa, ours] if ofa_first else [ours, ofa]):
        load()
    lua.execute('fire("PLAYER_LOGIN"); fire("PLAYER_ENTERING_WORLD"); settle()')
    return lua

COMMON = r'''
  local function on(why) assert(ns.Glow.anchor == plate, why .. ": should glow") end
  local function off(why) assert(ns.Glow.anchor == nil, why .. ": should not glow") end
  goTo(BOX); on("by ID"); goTo(nil); off("nothing")
  goTo(NAME); on("by name"); goTo(NPC); off("NPC")
  assert(cvars.SoftTargetNameplateInteract == "0", "NPCs get no nameplate from us")
  goTo(PICK); on("by cursor"); goTo(CHEST); off("ordinary chest"); goTo(ORE); off("ore")
  goTo(BOX); on("after ore"); goTo(ORE); goTo(BOX); on("ore to box")
  for _ = 1, 50 do for _, f in ipairs(frames) do if f.OnUpdate then f.OnUpdate(f, 0.05) end end end
  fire("PLAYER_REGEN_DISABLED"); combat = true; settle(); off("combat starts")
  goTo(NAME); off("in combat"); combat = false; fire("PLAYER_REGEN_ENABLED"); settle(); on("after combat")
  goTo(BOX); fire("PLAYER_ENTERING_WORLD"); settle(); on("after a loading screen")
'''

lua = world()
lua.execute(COMMON)
lua.execute(r'''
  local cmd = SlashCmdList.FOREVERLOCKBOXES
  cmd("check"); assert(printed[#printed]:find("179486") and printed[#printed]:find(": a lockbox"))
  cmd(""); goTo(nil); cmd("check"); cmd("test"); assert(ns.Glow.anchor == UIParent); flush(); assert(not ns.Glow.anchor)
  goTo(BOX); fire("PLAYER_REGEN_DISABLED"); combat = true; cmd("off"); combat = false; fire("PLAYER_REGEN_ENABLED"); settle()
  assert(not ns.Glow.anchor and cvars.SoftTargetInteract == "1" and cvars.SoftTargetInteractRange == "10"
    and cvars.SoftTargetIconGameObject == "0" and cvars.SoftTargetInteractArc == "0", "off gives the settings back")
  goTo(nil); goTo(BOX); assert(not ns.Glow.anchor, "off stays off")
  cmd("on"); settle(); assert(ns.Glow.anchor == plate, "on again")
  C_GamePad = { GetAllDeviceIDs = function() return { 1 } end }; cvars.GamePadEnable = "1"
  goTo(nil); goTo(BOX); assert(not ns.Glow.anchor, "controller")
''')
print("alone ok")

lua = world()
lua.execute(r'''
  local cmd = SlashCmdList.FOREVERLOCKBOXES
  local function obj(id, n) return ("GameObject-0-1-2-3-%d-%s"):format(id, n) end
  local function totals(mine, all, why)
    local s = ns.Counter.Summary()
    assert(s.mine == mine and s.all == all, ("%s: %d / %d"):format(why, s.mine, s.all)); return s
  end
  totals(0, 0, "start"); cmd("stats"); assert(ForeverLockboxesFrame.shown)
  open({ obj(179486, "1"), obj(179486, "1") }); totals(1, 1, "two items, one box")
  open({ obj(179488, "2") }, nil, true); local s = totals(2, 2, "fast auto loot")
  assert(#s.world == 1 and s.world[1].name == "Battered Footlocker", "tiers share a row")
  open({ obj(179486, "3"), obj(179486, "3") }, 1); totals(3, 3, "left one item")
  open({ obj(179486, "3") }); totals(3, 3, "back for the rest")
  open({ obj(179486, "3") }); totals(4, 4, "same GUID after it was emptied is a new box")
  open({ obj(2843, "4") }); open({ obj(1731, "5") }); open({ "Creature-0-1-2-3-99-6" }); totals(4, 4, "not lockboxes")
  open({ obj(999001, "7") }); totals(4, 4, "unknown object")
  fire("UNIT_SPELLCAST_SENT", "player", "Rusty Strongbox"); open({ obj(999001, "8") }); totals(5, 5, "by cast target")
  goTo(PICK); open({ obj(999002, "9") }); totals(6, 6, "learned from the sparkle"); goTo(nil)
  open({ "Item-1-0-A" }); open({ "Item-1-0-B" }); open({ "Item-1-0-C" }); s = totals(8, 8, "bag boxes, not clams")
  assert(#s.bags == 1 and s.bags[1].name == "Ornate Bronze Lockbox" and s.bags[1].mine == 2)
  open({ "Item-1-0-D" }); totals(9, 9, "new lockbox item by name")
  bagItem = { itemID = 4634, hasLoot = true }; C_Container.UseContainerItem(1, 2); open({ SECRET }); totals(10, 10, "hidden source, just clicked")
  open({ SECRET }); totals(10, 10, "hidden source later")
  C_Container.UseContainerItem(1, 2); open({ "Creature-0-1-2-3-99-6" }); totals(10, 10, "corpse right after a click")
  cmd("off"); settle(); open({ obj(179498, "10") }); totals(11, 11, "counts with the sparkle off")
  open({}); totals(11, 11, "empty window")
  me = "Player-1-BBBB"; open({ obj(179498, "11") }); s = totals(1, 12, "second character")
  assert(s.name == "Kinder Ashkara")
  local shown = {}; for _, f in ipairs(frames) do if f.name and f.shown ~= false and type(f.name) == "table" then
    shown[#shown+1] = (f.name.text or "") .. "/" .. (f.mine.text or "") .. "/" .. (f.all.text or "") end end
  shown = table.concat(shown, "\n")
  assert(shown:find("Scarlet Footlocker/1/2", 1, true) and shown:find("Total/1/12", 1, true), shown)
  ForeverLockboxesFrame.OnDragStop(ForeverLockboxesFrame); assert(ForeverLockboxesDB.window.x == 10)
  local b = ForeverLockboxesMinimapButton
  b.OnClick(b); assert(not ForeverLockboxesFrame.shown); b.OnEnter(b); assert(GameTooltip.lines[2] == "Opened: 1 (account: 12)")
  b.OnDragStart(b); b.OnUpdate(b); b.OnDragStop(b); assert(math.abs(ForeverLockboxesDB.minimap.angle - 90) < 0.01)
  cmd("minimap"); assert(b.shown == false); cmd("minimap"); assert(b.shown); ForeverLockboxes_OnAddonCompartmentClick(); cmd("")
''')
print("counter and window ok")

if OFA.exists():
    for first in (True, False):
        lua = world(first)
        lua.execute(COMMON)
        lua.execute(r'''
          local theirs = FLT.NodeGlow._glow
          goTo(ORE); assert(theirs.anchor == plate and not ns.Glow.anchor, "ore is OneForAll's")
          goTo(BOX); assert(ns.Glow.anchor == plate and not theirs.anchor, "the box is ours")
          goTo(ORE); assert(theirs.anchor == plate, "ore after a box")
          goTo(NPC); assert(cvars.SoftTargetNameplateInteract == "0", "NPC")
          SlashCmdList.FOREVERLOCKBOXES("off"); goTo(ORE); assert(theirs.anchor == plate, "OneForAll still works")
        ''')
    print("with OneForAll ok (either load order)")
else:
    print("OneForAll not found: skipped the test with it")
