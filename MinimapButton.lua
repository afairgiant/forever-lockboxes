local _, ns = ...

-- A round button on the edge of the minimap: click to open or close the window, drag to move it round the edge.

local MinimapButton = {}
ns.MinimapButton = MinimapButton

local button

local function settings()
  local db = ns.GetDB()
  db.minimap = db.minimap or { angle = 200 }
  return db.minimap
end

local function place()
  local angle, radius = math.rad(settings().angle), Minimap:GetWidth() / 2 + 5
  button:ClearAllPoints()
  button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function drag()
  local centerX, centerY = Minimap:GetCenter()
  local x, y = GetCursorPosition()
  local scale = Minimap:GetEffectiveScale()
  settings().angle = math.deg(math.atan2(y / scale - centerY, x / scale - centerX)) % 360
  place()
end

local function create()
  button = CreateFrame("Button", "ForeverLockboxesMinimapButton", Minimap)
  button:SetSize(31, 31)
  button:SetFrameStrata("MEDIUM")
  button:SetFrameLevel(8)
  button:RegisterForClicks("LeftButtonUp")
  button:RegisterForDrag("LeftButton")
  local icon = button:CreateTexture(nil, "BACKGROUND")
  icon:SetTexture("Interface\\Icons\\INV_Misc_Key_03")
  icon:SetSize(20, 20)
  icon:SetPoint("CENTER", 0, 1)
  icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  local border = button:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")
  button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  button:SetScript("OnClick", ns.Window.Toggle)
  button:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", drag) end)
  button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  button:SetScript("OnEnter", function(self)
    local s = ns.Counter.Summary()
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("Forever Lockboxes")
    GameTooltip:AddLine(("Opened: %d (account: %d)"):format(s.mine, s.all), 1, 1, 1)
    GameTooltip:AddLine("Click for the list, drag to move", 0.7, 0.7, 0.7)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  place()
end

local function update()
  if not Minimap then return end
  if not button and not settings().hide then create() end
  if button then button:SetShown(not settings().hide) end
end

function MinimapButton.Toggle()
  settings().hide = not settings().hide
  update()
  ns.say("minimap button " .. (settings().hide and "hidden. /flb minimap shows it again." or "shown."))
end

local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", update)

-- the addon menu by the minimap
function ForeverLockboxes_OnAddonCompartmentClick() ns.Window.Toggle() end
