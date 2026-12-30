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
for _, m in ipairs{"SetSize","SetBlendMode","SetVertexColor","SetFrameLevel","SetIgnoreParentAlpha","ClearAllPoints"} do W[m] = function() end end
function W:SetPoint(p, rel, rp, x, y) self.x, self.y = x, y end
function W:SetTexture(t) self.tex = t end
function W:GetTexture() return self.tex end
function W:CreateTexture() return setmetatable({}, W) end
function W:GetFrameLevel() return 5 end
function W:SetParent(p) self.parent = p end
function W:Show() self.shown = true end
function W:Hide() self.shown = false end
function W:SetScript(n, f) self[n] = f end
function W:RegisterEvent(e) self.ev[e] = true end
function W:UnregisterEvent(e) self.ev[e] = nil end
function W:UnregisterAllEvents() self.ev = {} end
function CreateFrame() local f = setmetatable({ ev = {} }, W); frames[#frames+1] = f; return f end
UIParent = setmetatable({}, W)
plate = setmetatable({}, W)
C_CVar = { GetCVar = function(n) return cvars[n] end,
  SetCVar = function(n, v) assert(not combat, "setting changed in combat"); cvars[n] = v end }
C_AddOns = { IsAddOnLoaded = function() return OneForAllDB ~= nil end }
C_Timer = { After = function(s, f) timers[#timers+1] = f end }
C_NamePlate = { GetNamePlateForUnit = function(u) return plateUp and plate or nil end }
function InCombatLockdown() return combat end
function UnitIsGameObject() return target ~= nil and target.object ~= false end
function UnitGUID() return target and ("GameObject-0-1-2-3-%d-0"):format(target.id) end
function UnitName() return target and target.name end
function GetFileIDFromPath(p) return ({ ["Interface\\Cursor\\PickLock"]=1, ["Interface\\Cursor\\UnablePickLock"]=2,
  ["Interface\\Cursor\\Mine"]=3, ["Interface\\Cursor\\GatherHerbs"]=4 })[p] end
function SetUnitCursorTexture(t) t.tex = target.cursor; return true end
function IsPlayerSpell() return true end
function strtrim(s) return (s:gsub("^%s+",""):gsub("%s+$","")) end
function strsplit(sep, s) local o = {}; for p in (s..sep):gmatch("(.-)"..sep) do o[#o+1] = p end; return unpack(o) end
SlashCmdList = {}
printed = {}; function print(...) printed[#printed+1] = table.concat({...}, " ") end
function fire(e, a)
  for _, f in ipairs({unpack(frames)}) do if f.ev[e] and f.OnEvent then f.OnEvent(f, e, a) end end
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
        for f in ("Data.lua", "Glow.lua", "Core.lua"):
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
