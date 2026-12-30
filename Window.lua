local _, ns = ...

-- The list of lockboxes you've opened.

local Window = {}
ns.Window = Window

local WIDTH, ROW, PAD = 330, 18, 14
local MIN_LIST, MAX_LIST = 120, 420
local MINE_X, ALL_X = -76, -4 -- right edges of the two number columns

local frame, list, total
local rows = {}

local function text(parent, font, justify)
  local t = parent:CreateFontString(nil, "ARTWORK", font)
  t:SetJustifyH(justify or "LEFT")
  return t
end

local function numbers(parent, font)
  local mine, all = text(parent, font, "RIGHT"), text(parent, font, "RIGHT")
  mine:SetPoint("RIGHT", parent, "RIGHT", MINE_X, 0)
  all:SetPoint("RIGHT", parent, "RIGHT", ALL_X, 0)
  return mine, all
end

local function line(parent, font)
  local r = CreateFrame("Frame", nil, parent)
  r:SetSize(WIDTH - 2 * PAD - 24, ROW)
  r.name = text(r, font)
  r.name:SetPoint("LEFT")
  r.name:SetWidth(170)
  r.name:SetWordWrap(false)
  r.mine, r.all = numbers(r, font)
  return r
end

local function row(i)
  if not rows[i] then
    rows[i] = line(list, "GameFontHighlightSmall")
    rows[i]:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
  end
  rows[i]:Show()
  return rows[i]
end

local function build()
  frame = CreateFrame("Frame", "ForeverLockboxesFrame", UIParent, "BasicFrameTemplateWithInset")
  frame:Hide()
  frame:SetFrameStrata("HIGH")
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, relative, x, y = self:GetPoint(1)
    ns.GetDB().window = { point = point, relative = relative, x = x, y = y }
  end)
  local at = ns.GetDB().window or { point = "CENTER", relative = "CENTER", x = 0, y = 0 }
  frame:SetPoint(at.point, UIParent, at.relative, at.x, at.y)
  tinsert(UISpecialFrames, "ForeverLockboxesFrame") -- Escape closes it

  local title = text(frame, "GameFontHighlight", "CENTER")
  title:SetPoint("TOP", 0, -5)
  title:SetText("Lockboxes opened")

  local header = line(frame, "GameFontNormalSmall")
  header:SetPoint("TOPLEFT", PAD, -30)
  header.mine:SetText("This character")
  header.all:SetText("Account")

  local scroll = CreateFrame("ScrollFrame", "ForeverLockboxesScroll", frame, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", PAD, -50)
  scroll:SetPoint("BOTTOMRIGHT", -PAD - 24, 36)
  list = CreateFrame("Frame", nil, scroll)
  list:SetSize(WIDTH - 2 * PAD - 24, 1)
  scroll:SetScrollChild(list)

  total = line(frame, "GameFontNormal")
  total:SetPoint("BOTTOMLEFT", PAD, 12)
  total.name:SetText("Total")
end

local function heading(i, label)
  local r = row(i)
  r.name:SetText("|cffffd100" .. label .. "|r")
  r.mine:SetText("")
  r.all:SetText("")
end

function Window.Refresh()
  if not frame or not frame:IsShown() then return end
  local s = ns.Counter.Summary()
  local n = 0
  for _, section in ipairs({ { "In the world", s.world }, { "In your bags", s.bags } }) do
    if n > 0 then -- a gap between the sections
      n = n + 1
      local gap = row(n)
      gap.name:SetText("")
      gap.mine:SetText("")
      gap.all:SetText("")
    end
    n = n + 1
    heading(n, section[1])
    if #section[2] == 0 then
      n = n + 1
      heading(n, "")
      rows[n].name:SetText("|cff808080None opened yet|r")
    end
    for _, box in ipairs(section[2]) do
      n = n + 1
      local r = row(n)
      r.name:SetText((box.icon and ("|T" .. box.icon .. ":14|t ") or "") .. box.name)
      r.mine:SetText(box.mine)
      r.all:SetText(box.all)
    end
  end
  for i = n + 1, #rows do rows[i]:Hide() end
  total.mine:SetText(s.mine)
  total.all:SetText(s.all)
  list:SetHeight(n * ROW)
  frame:SetSize(WIDTH, 50 + 36 + math.min(math.max(n * ROW, MIN_LIST), MAX_LIST))
end

function Window.Toggle()
  if not frame then build() end
  frame:SetShown(not frame:IsShown())
  Window.Refresh()
end
