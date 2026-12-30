local ADDON, ns = ...

-- The sparkle. Adapted from OneForAll (GPL-3.0-or-later), which adapted it from Lueur (MIT);
-- see THIRD_PARTY_LICENSES.txt. The animation only runs while a glow is shown.

local Glow = {}
ns.Glow = Glow

local ASSETS = "Interface\\AddOns\\" .. ADDON .. "\\Assets\\"
local sin, cos, sqrt, random, min, max, pi = math.sin, math.cos, math.sqrt, math.random, math.min, math.max, math.pi
local R, G, B = 0.35, 0.75, 1.00 -- blue, so it isn't mistaken for OneForAll's gold herbs and ore
local SIZE, OFFSET_Y = 120, -45
local STARS, DUST = 6, 3

local frame, shade, haze, dust, stars
local appear, phase, clock

local function layer(file, drawLayer)
  local t = frame:CreateTexture(nil, drawLayer)
  t:SetTexture(ASSETS .. file)
  t:SetBlendMode("ADD")
  t:SetPoint("CENTER")
  t:SetVertexColor(1, 1, 1, 0)
  return t
end

local function build()
  frame = CreateFrame("Frame")
  frame:SetSize(1, 1)
  frame:Hide()
  shade = layer("glow", "BACKGROUND")
  shade:SetBlendMode("BLEND")
  haze = layer("glow", "BACKGROUND")
  dust, stars = {}, {}
  for i = 1, DUST do dust[i] = layer("glow", "ARTWORK") end
  for i = 1, STARS do stars[i] = { t = layer("flare", "OVERLAY"), age = 0, life = 0 } end
end

-- whiten: 0 = the glow's own colour, 1 = white
local function draw(t, size, whiten, alpha)
  size = max(size, 0.01)
  t:SetSize(size, size)
  t:SetVertexColor(R + (1 - R) * whiten, G + (1 - G) * whiten, B + (1 - B) * whiten, min(max(alpha, 0), 1))
end

local function animate(self, elapsed)
  elapsed = min(elapsed, 0.1)
  appear = min(1, appear + elapsed / 0.45)
  phase = phase + elapsed * 2 * pi / 2.5
  clock = clock + elapsed
  local a = 1 - (1 - appear) ^ 3
  local breath = 0.5 + 0.5 * sin(phase)

  shade:SetSize(SIZE * 1.9, SIZE * 1.9)
  shade:SetVertexColor(0, 0, 0, a * 0.28)
  draw(haze, SIZE * (1.55 + 0.12 * breath), 0, a * 0.5 * (0.85 + 0.15 * breath))

  for i, d in ipairs(dust) do -- motes slowly rising through the light
    local climb = (clock * 0.14 + i / DUST) % 1
    local x = (i - 2) * SIZE * 0.24 + sin(clock * 0.9 + i * 2.3) * SIZE * 0.05
    d:SetPoint("CENTER", self, "CENTER", x, (climb - 0.45) * SIZE * 0.8)
    draw(d, SIZE * 0.11, 0.55, a * sin(pi * climb) * 0.75)
  end

  for _, s in ipairs(stars) do -- stars light up, fade and come back elsewhere
    s.age = s.age + elapsed
    if s.age >= s.life then
      local angle, reach = random() * 2 * pi, sqrt(random())
      s.x, s.y = cos(angle) * reach, sin(angle) * reach
      s.life, s.scale, s.age = 0.7 + 0.9 * random(), 0.55 + 0.75 * random(), -0.5 * random()
    end
    local shine = s.age > 0 and sin(pi * s.age / s.life) or 0
    s.t:SetPoint("CENTER", self, "CENTER", s.x * SIZE * 0.40, s.y * SIZE * 0.40)
    draw(s.t, SIZE * 0.55 * s.scale * (0.4 + 0.6 * shine), 0.75, a * shine * 0.85)
  end
end

function Glow.Hide()
  if not Glow.anchor then return end
  frame:SetScript("OnUpdate", nil)
  frame:Hide()
  frame:ClearAllPoints()
  frame:SetParent(nil)
  Glow.anchor = nil
end

function Glow.Show(anchor, offsetY)
  if Glow.anchor == anchor then return end
  Glow.Hide()
  if not frame then build() end
  frame:SetParent(anchor)
  local ok, level = pcall(anchor.GetFrameLevel, anchor)
  if ok and type(level) == "number" then frame:SetFrameLevel(max(level - 1, 0)) end
  frame:SetPoint("CENTER", anchor, "CENTER", 0, offsetY or OFFSET_Y)
  if frame.SetIgnoreParentAlpha then frame:SetIgnoreParentAlpha(true) end
  Glow.anchor, appear, phase, clock = anchor, 0, 0, random() * 2 * pi
  for _, s in ipairs(stars) do s.age, s.life = 0, 0 end
  frame:SetScript("OnUpdate", animate)
  frame:Show()
end
