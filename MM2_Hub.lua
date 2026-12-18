-- ============================================================
-- MM2_Hub.lua · Murder Mystery 2 (PlaceId 142823291) 身份透视面板
-- 界面：读取同目录 AURA_UI.lua（AURA v1.0，作者：辞）
-- 数据源：Remotes.Gameplay.RoundStart / PlayerDataChanged / GetCurrentPlayerData
--   RoundStart 事件第 2 个参数就是全服玩家身份表（Role / Dead / Killed / Perk …），
--   所以每局一开始即可实时知道谁是凶手、谁是警长、谁是平民。
-- 功能：角色 ESP（方框 / 名字 / 身份 / 距离 / 连线）、凶手高亮、实时身份播报与名单
-- 用法：loadstring(readfile("MM2_Hub.lua"), "=MM2_Hub")()
-- ============================================================

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local WS = game:GetService("Workspace")
local CS = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local LP = Players.LocalPlayer

-- ---------- 清理旧会话 / 旧监控 ----------
local oldSession = getgenv and getgenv().__MM2_SESSION
if oldSession and oldSession.cleanup then pcall(oldSession.cleanup) end
local oldMon = getgenv and getgenv().__MM2_MON
if oldMon then pcall(function() oldMon.stop = true end) end

-- ---------- 加载 AURA_UI.lua ----------
local AuraUI
do
  local ok, src = pcall(readfile, "AURA_UI.lua")
  if not ok or type(src) ~= "string" then
    ok, src = pcall(readfile, "C:\\Users\\35577\\Desktop\\AURA_UI.lua")
  end
  if not ok or type(src) ~= "string" then
    error("[MM2] 读不到 AURA_UI.lua: " .. tostring(src))
  end
  local fn, err = loadstring(src, "=AURA_UI")
  if not fn then error("[MM2] AURA_UI 编译失败: " .. tostring(err)) end
  local ok2, res = pcall(fn)
  if not ok2 or type(res) ~= "table" then
    error("[MM2] AURA_UI 加载失败: " .. tostring(res))
  end
  AuraUI = res
end

local DrawingLib = (getgenv and getgenv().Drawing) or Drawing

-- ============================================================
-- 常量 / 状态
-- ============================================================
local S = {
  stop = false,
  conns = {},
  roles = {},            -- [playerName] = { Role, Dead, Killed, Perk, Knife, Gun, ... }
  roundActive = false,
  roundStartAt = 0,
  time = -1,
  roundLength = 180,
  lastSync = 0,
  inactiveSince = nil,
  drawings = {},         -- [userId] = { box = {4 Line}, tracer = Line, text = Text }
  hl = {},               -- [userId] = Highlight
  inset = Vector2.zero,
  showStatus = true,
}
local function addConn(c)
  table.insert(S.conns, c)
  return c
end

local ROLE_COLORS = {
  Murderer   = Color3.fromRGB(255, 78, 78),
  Assassin   = Color3.fromRGB(255, 96, 96),
  Zombie     = Color3.fromRGB(74, 190, 90),
  Juggernaut = Color3.fromRGB(235, 70, 70),
  Red        = Color3.fromRGB(235, 70, 70),
  Sheriff    = Color3.fromRGB(84, 150, 255),
  Blue       = Color3.fromRGB(90, 160, 255),
  Gladiator  = Color3.fromRGB(110, 170, 255),
  Innocent   = Color3.fromRGB(72, 205, 130),
  Survivor   = Color3.fromRGB(96, 190, 250),
  Freezer    = Color3.fromRGB(150, 220, 250),
  Runner     = Color3.fromRGB(0, 200, 100),
}
local DEAD_COLOR = Color3.fromRGB(150, 152, 158)
local UNKNOWN_COLOR = Color3.fromRGB(235, 235, 235)
local WHITE = Color3.fromRGB(255, 255, 255)

local KILLER_ROLES = { Murderer = true, Assassin = true, Zombie = true, Juggernaut = true, Red = true }

local ROLE_PRIORITY = {
  Murderer = 1, Assassin = 1, Zombie = 1, Juggernaut = 1, Red = 1,
  Sheriff = 2, Blue = 2,
  Survivor = 3, Freezer = 3, Runner = 3, Gladiator = 3,
  Innocent = 4,
}

local ROLE_NAMES = {
  zh = {
    Murderer = "凶手", Assassin = "刺客", Zombie = "僵尸", Juggernaut = "主宰", Red = "红队",
    Sheriff = "警长", Blue = "蓝队", Gladiator = "角斗士",
    Innocent = "平民", Survivor = "幸存者", Freezer = "冰冻者", Runner = "奔跑者",
  },
  en = {
    Murderer = "Murderer", Assassin = "Assassin", Zombie = "Zombie", Juggernaut = "Juggernaut", Red = "Red",
    Sheriff = "Sheriff", Blue = "Blue", Gladiator = "Gladiator",
    Innocent = "Innocent", Survivor = "Survivor", Freezer = "Freezer", Runner = "Runner",
  },
}

-- ============================================================
-- 文案（中 / 英）
-- ============================================================
local strings = {
  zh = {
    reportSection = "LIVE · 实时身份",
    reportTitle = "凶手播报",
    tagKiller = "当前凶手",
    listSection = "ROSTER · 全员身份",
    listTitle = "身份名单",
    espSection = "ESP · 透视",
    espTitle = "透视与高亮",
    chipEsp = "ESP 总开关",
    chipBox = "方框",
    chipName = "名字",
    chipRole = "身份",
    chipDist = "距离",
    chipTracer = "连线",
    chipAliveOnly = "仅存活",
    chipHl = "高亮凶手",
    slMaxDist = "透视最大距离",
    infoSection = "INFO · 对局",
    infoTitle = "对局信息",
    statMode = "模式",
    statTime = "回合时间",
    statAlive = "存活人数",
    statLocal = "我的身份",
    notesText = "Murder Mystery 2 · 角色透视面板\n数据源：RoundStart / PlayerDataChanged\n作者：辞 · AURA v1.0",
  },
  en = {
    reportSection = "LIVE · REAL-TIME ROLES",
    reportTitle = "Murderer Report",
    tagKiller = "CURRENT MURDERER",
    listSection = "ROSTER · ALL PLAYERS",
    listTitle = "Role Roster",
    espSection = "ESP · OVERLAY",
    espTitle = "ESP & Highlight",
    chipEsp = "ESP Master",
    chipBox = "Box",
    chipName = "Name",
    chipRole = "Role",
    chipDist = "Distance",
    chipTracer = "Tracer",
    chipAliveOnly = "Alive Only",
    chipHl = "Highlight Killer",
    slMaxDist = "Max ESP Distance",
    infoSection = "INFO · MATCH",
    infoTitle = "Match Info",
    statMode = "Mode",
    statTime = "Round Time",
    statAlive = "Alive",
    statLocal = "Your Role",
    notesText = "Murder Mystery 2 · role overlay\nSource: RoundStart / PlayerDataChanged\nAuthor: 辞 · AURA v1.0",
  },
}

local cfg = {
  esp = true,
  box = true,
  name = true,
  role = true,
  dist = true,
  tracer = false,
  aliveOnly = true,
  hl = true,
  maxDist = 400,
}

-- ============================================================
-- AURA UI
-- ============================================================
local ui = AuraUI.new({
  version = "AURA v1.0",
  author = "辞",
  game = "Murder Mystery 2",
  lang = "zh",
  width = 460,
  height = 340,
  config = cfg,
  strings = strings,
  name = "MM2_AuraUI",
})
local C = AuraUI.colors

local function tr(zh, en)
  return ui.state.lang == "en" and en or zh
end

local function roleName(role)
  local set = ROLE_NAMES[ui.state.lang] or ROLE_NAMES.zh
  if role and set[role] then return set[role] end
  if role and type(role) == "string" and role ~= "" then return role end
  return tr("未知", "Unknown")
end

local function escapeRich(s)
  s = tostring(s)
  s = s:gsub("&", "&amp;")
  s = s:gsub("<", "&lt;")
  s = s:gsub(">", "&gt;")
  return s
end

local function colorToHex(c)
  return string.format("%02X%02X%02X",
    math.clamp(math.floor(c.R * 255 + 0.5), 0, 255),
    math.clamp(math.floor(c.G * 255 + 0.5), 0, 255),
    math.clamp(math.floor(c.B * 255 + 0.5), 0, 255))
end

local function makeText(parent, x, y, w, h, props)
  props = props or {}
  local l = Instance.new("TextLabel")
  l.BackgroundTransparency = 1
  l.BorderSizePixel = 0
  l.Position = UDim2.new(0, x, 0, y)
  l.Size = UDim2.new(0, w, 0, h)
  l.Font = props.Font or Enum.Font.GothamBold
  l.TextSize = props.Size or 12
  l.TextColor3 = props.Color or C.text
  l.TextXAlignment = props.Align or Enum.TextXAlignment.Left
  l.TextYAlignment = props.YAlign or Enum.TextYAlignment.Center
  l.TextWrapped = props.Wrap == true
  l.RichText = props.Rich == true
  l.Text = props.Text or ""
  l.Parent = parent
  return l
end

-- ============================================================
-- 卡片 1：凶手播报
-- ============================================================
local cardReport = ui:card(ui.homeFrame, 340, 1, "reportSection", "reportTitle")
cardReport.Size = UDim2.new(0, 340, 0, 186)
ui:label(cardReport, 14, 52, 312, 12, "tagKiller", { Bold = true, Size = 9, Color = C.red })

local lblKillerName = makeText(cardReport, 14, 63, 312, 26, { Size = 19, Color = C.text, Font = Enum.Font.GothamBold })
local lblKillerSub = makeText(cardReport, 14, 90, 312, 14, { Size = 9, Color = C.muted, Font = Enum.Font.GothamMedium })

local divider = Instance.new("Frame")
divider.BackgroundColor3 = C.border
divider.BorderSizePixel = 0
divider.Position = UDim2.new(0, 14, 0, 109)
divider.Size = UDim2.new(0, 312, 0, 1)
divider.Parent = cardReport

local lblSheriff = makeText(cardReport, 14, 114, 312, 18, { Size = 12, Color = C.muted })
local lblSelf = makeText(cardReport, 14, 134, 312, 18, { Size = 12, Color = C.text })
local lblRound = makeText(cardReport, 14, 156, 312, 16, { Size = 10, Color = C.muted, Font = Enum.Font.GothamMedium })

-- ============================================================
-- 卡片 2：身份名单（RichText 多行）
-- ============================================================
local cardList = ui:card(ui.homeFrame, 340, 2, "listSection", "listTitle")
cardList.Size = UDim2.new(0, 340, 0, 214)
local lblRoster = Instance.new("TextLabel")
lblRoster.BackgroundTransparency = 1
lblRoster.BorderSizePixel = 0
lblRoster.Position = UDim2.new(0, 14, 0, 52)
lblRoster.Size = UDim2.new(0, 312, 0, 150)
lblRoster.Font = Enum.Font.GothamMedium
lblRoster.TextSize = 10
lblRoster.TextColor3 = C.text
lblRoster.TextXAlignment = Enum.TextXAlignment.Left
lblRoster.TextYAlignment = Enum.TextYAlignment.Top
lblRoster.TextWrapped = false
lblRoster.RichText = true
lblRoster.Text = ""
lblRoster.Parent = cardList

-- ============================================================
-- 卡片 3：ESP 开关与滑块
-- ============================================================
local cardEsp = ui:card(ui.homeFrame, 340, 3, "espSection", "espTitle")
cardEsp.Size = UDim2.new(0, 340, 0, 202)
local CW = 98
ui:chip(cardEsp, 14, 54, CW, "esp", "chipEsp")
ui:chip(cardEsp, 121, 54, CW, "box", "chipBox")
ui:chip(cardEsp, 228, 54, CW, "name", "chipName")
ui:chip(cardEsp, 14, 86, CW, "role", "chipRole")
ui:chip(cardEsp, 121, 86, CW, "dist", "chipDist")
ui:chip(cardEsp, 228, 86, CW, "tracer", "chipTracer")
ui:chip(cardEsp, 14, 118, CW, "aliveOnly", "chipAliveOnly")
ui:chip(cardEsp, 121, 118, CW, "hl", "chipHl")
ui:slider(cardEsp, 14, 152, 312, "maxDist", 50, 1000, 10, function(v)
  return tostring(math.floor(v)) .. "m"
end, "slMaxDist")

-- ============================================================
-- 卡片 4：对局信息
-- ============================================================
local cardInfo = ui:card(ui.homeFrame, 340, 4, "infoSection", "infoTitle")
cardInfo.Size = UDim2.new(0, 340, 0, 172)
local statMode = ui:stat(cardInfo, 14, 52, "statMode")
local statTime = ui:stat(cardInfo, 180, 52, "statTime")
local statAlive = ui:stat(cardInfo, 14, 100, "statAlive")
local statLocal = ui:stat(cardInfo, 180, 100, "statLocal")

-- ============================================================
-- 身份数据：RoundStart / PlayerDataChanged / GetCurrentPlayerData
-- ============================================================
local Remotes = RS:FindFirstChild("Remotes")
local Gameplay = Remotes and Remotes:FindFirstChild("Gameplay")

local function ingest(data)
  if type(data) ~= "table" then return false end
  local count = 0
  local new = {}
  for k, v in pairs(data) do
    if type(v) == "table" and v.Role ~= nil then
      new[tostring(k)] = v
      count = count + 1
    end
  end
  if count > 0 then
    S.roles = new
    S.lastSync = os.clock()
    return true
  end
  return false
end

local function readRound()
  local rtp = WS:FindFirstChild("RoundTimerPart")
  local t = rtp and rtp:GetAttribute("Time")
  if type(t) ~= "number" then return S.roundActive, S.time end
  return t >= 0, t
end

local function refreshRoundState()
  local active, t = readRound()
  S.roundActive = active
  S.time = t
  if active then
    S.inactiveSince = nil
  else
    if not S.inactiveSince then S.inactiveSince = os.clock() end
    if os.clock() - S.inactiveSince > 1.5 then
      if next(S.roles) then S.roles = {} end
    end
  end
end

-- 角色 / 死亡状态（身份表优先；缺失时用角色身上的武器标签兜底）
local function getRoleData(p)
  local d = S.roles[p.Name]
  local role = d and d.Role or nil
  local dead
  if d then
    dead = (d.Dead == true) or (d.Killed == true)
  else
    dead = (p:GetAttribute("Alive") == false)
  end
  if not role then
    local ch = p.Character
    if ch then
      for _, c in ipairs(ch:GetChildren()) do
        if c:IsA("Tool") then
          local tags
          pcall(function() tags = CS:GetTags(c) end)
          local tagSet = {}
          if tags then for _, tg in ipairs(tags) do tagSet[tg] = true end end
          local lname = string.lower(c.Name)
          if tagSet["Weapon_Knife"] or string.find(lname, "knife", 1, true) then
            role = "Murderer"
          elseif tagSet["Weapon_Gun"] or string.find(lname, "gun", 1, true) then
            role = "Sheriff"
          end
        end
      end
    end
  end
  return role, dead, d
end

if Gameplay then
  local roundStart = Gameplay:FindFirstChild("RoundStart")
  if roundStart and roundStart:IsA("RemoteEvent") then
    addConn(roundStart.OnClientEvent:Connect(function(...)
      local n = select("#", ...)
      for i = 1, n do
        local v = select(i, ...)
        if type(v) == "table" then ingest(v) end
        if type(v) == "number" and v > 0 then S.roundLength = v end
      end
      S.roundActive = true
      S.inactiveSince = nil
    end))
  end

  local pdc = Gameplay:FindFirstChild("PlayerDataChanged")
  if pdc and pdc:IsA("RemoteEvent") then
    addConn(pdc.OnClientEvent:Connect(function(...)
      local n = select("#", ...)
      for i = 1, n do
        local v = select(i, ...)
        if type(v) == "table" then ingest(v) end
      end
    end))
  end

  local roleSelect = Gameplay:FindFirstChild("RoleSelect")
  if roleSelect and roleSelect:IsA("RemoteEvent") then
    addConn(roleSelect.OnClientEvent:Connect(function(role, ...)
      if type(role) == "string" then
        local cur = S.roles[LP.Name]
        if not cur then
          cur = { Role = role, Dead = false, Killed = false }
        else
          cur.Role = role
        end
        S.roles[LP.Name] = cur
        S.lastSync = os.clock()
      end
    end))
  end
end

-- 兜底轮询：进入对局/中途执行脚本时也能立刻拿到身份表
task.spawn(function()
  if Gameplay then
    local getter = Gameplay:FindFirstChild("GetCurrentPlayerData")
    if getter and getter:IsA("RemoteFunction") then
      task.wait(0.15)
      local ok, data = pcall(function() return getter:InvokeServer() end)
      if ok then ingest(data) end
      while not S.stop do
        if S.roundActive and (os.clock() - (S.lastSync or 0) > 1.5) then
          local ok2, data2 = pcall(function() return getter:InvokeServer() end)
          if ok2 then ingest(data2) end
        end
        task.wait(1.5)
      end
    end
  end
end)

-- ============================================================
-- Drawing 工具
-- ============================================================
local function newDrawing(kind, props)
  if not DrawingLib or not DrawingLib.new then return nil end
  local ok, obj = pcall(DrawingLib.new, kind)
  if not ok or not obj then return nil end
  if props then
    for k, v in pairs(props) do pcall(function() obj[k] = v end) end
  end
  return obj
end

local function createSet()
  local set = { box = {} }
  for i = 1, 4 do
    set.box[i] = newDrawing("Line", { Thickness = 1.6, Visible = false })
  end
  set.tracer = newDrawing("Line", { Thickness = 1, Visible = false })
  set.text = newDrawing("Text", {
    Visible = false, Center = true, Outline = true,
    OutlineColor = Color3.new(0, 0, 0), Size = 14, Color = WHITE,
  })
  return set
end

local function destroySet(set)
  if not set then return end
  for i = 1, 4 do
    if set.box[i] then pcall(function() set.box[i]:Destroy() end); set.box[i] = nil end
  end
  if set.tracer then pcall(function() set.tracer:Destroy() end); set.tracer = nil end
  if set.text then pcall(function() set.text:Destroy() end); set.text = nil end
end

local function hideSet(set)
  if not set then return end
  for i = 1, 4 do
    if set.box[i] then pcall(function() set.box[i].Visible = false end) end
  end
  if set.tracer then pcall(function() set.tracer.Visible = false end) end
  if set.text then pcall(function() set.text.Visible = false end) end
end

local function setLine(l, a, b, color, thickness, visible)
  if not l then return end
  pcall(function()
    l.From = a
    l.To = b
    l.Color = color
    l.Thickness = thickness
    l.Visible = visible
  end)
end

-- 计算角色包围盒并投影到屏幕坐标
local SIGNS = { -1, 1 }
local function projectBox(char, cam, inset)
  local ok, cf, size = pcall(char.GetBoundingBox, char)
  if not ok or not cf or not size then
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end
    cf, size = CFrame.new(hrp.Position), Vector3.new(2.5, 5.2, 2.5)
  end
  local hx, hy, hz = size.X * 0.5, size.Y * 0.5, size.Z * 0.5
  local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
  local any = false
  for i = 1, 2 do
    local sx = SIGNS[i]
    for j = 1, 2 do
      local sy = SIGNS[j]
      for k = 1, 2 do
        local sz = SIGNS[k]
        local w = cf:PointToWorldSpace(Vector3.new(sx * hx, sy * hy, sz * hz))
        local v = cam:WorldToViewportPoint(w)
        if v.Z > 0 then
          any = true
          local x = v.X + inset.X
          local y = v.Y + inset.Y
          if x < minX then minX = x end
          if x > maxX then maxX = x end
          if y < minY then minY = y end
          if y > maxY then maxY = y end
        end
      end
    end
  end
  if not any then return nil end
  return minX, minY, maxX, maxY
end

-- ============================================================
-- ESP 渲染
-- ============================================================
local function renderEsp()
  local cam = WS.CurrentCamera
  if not cam then return end
  local vpSize = cam.ViewportSize
  local inset = S.inset
  local live = {}
  local now = os.clock()

  if cfg.esp and DrawingLib and DrawingLib.new then
    local camPos = cam.CFrame.Position
    local bottomCenter = Vector2.new(vpSize.X * 0.5, vpSize.Y + inset.Y)
    local maxDist = cfg.maxDist or 400
    for _, p in ipairs(Players:GetPlayers()) do
      if p ~= LP then
        local char = p.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if char and hrp then
          local role, dead = getRoleData(p)
          local dist = (hrp.Position - camPos).Magnitude
          if dist <= maxDist and (not cfg.aliveOnly or not dead) then
            local minX, minY, maxX, maxY = projectBox(char, cam, inset)
            if minX then
              local w, h = maxX - minX, maxY - minY
              if w >= 2 and h >= 2 and w < vpSize.X * 1.4 and h < vpSize.Y * 2.2 then
                local set = S.drawings[p.UserId]
                if not set then
                  set = createSet()
                  S.drawings[p.UserId] = set
                end
                live[p.UserId] = true

                local col = dead and DEAD_COLOR or (ROLE_COLORS[role or ""] or (cfg.role and UNKNOWN_COLOR or WHITE))
                local pad = 2
                minX = minX - pad
                maxX = maxX + pad
                minY = minY - pad
                maxY = maxY + pad

                if cfg.box then
                  setLine(set.box[1], Vector2.new(minX, minY), Vector2.new(maxX, minY), col, 1.6, true)
                  setLine(set.box[2], Vector2.new(maxX, minY), Vector2.new(maxX, maxY), col, 1.6, true)
                  setLine(set.box[3], Vector2.new(maxX, maxY), Vector2.new(minX, maxY), col, 1.6, true)
                  setLine(set.box[4], Vector2.new(minX, maxY), Vector2.new(minX, minY), col, 1.6, true)
                else
                  for i = 1, 4 do
                    if set.box[i] then pcall(function() set.box[i].Visible = false end) end
                  end
                end

                if cfg.tracer and set.tracer then
                  setLine(set.tracer, bottomCenter, Vector2.new((minX + maxX) * 0.5, maxY), col, 1, true)
                elseif set.tracer then
                  pcall(function() set.tracer.Visible = false end)
                end

                local parts = {}
                if cfg.role then parts[#parts + 1] = "[" .. roleName(role) .. "]" end
                if cfg.name then parts[#parts + 1] = p.DisplayName end
                if cfg.dist then parts[#parts + 1] = tostring(math.floor(dist + 0.5)) .. "m" end
                if set.text then
                  if #parts > 0 then
                    pcall(function()
                      set.text.Text = table.concat(parts, " ")
                      set.text.Color = col
                      set.text.Position = Vector2.new((minX + maxX) * 0.5, minY - 14)
                      set.text.Visible = true
                    end)
                  else
                    pcall(function() set.text.Visible = false end)
                  end
                end
              end
            end
          end
        end
      end
    end
  end

  for uid, set in pairs(S.drawings) do
    if not live[uid] then hideSet(set) end
  end

  -- 凶手高亮（Highlight）
  for uid, h in pairs(S.hl) do
    local okp, parent = pcall(function() return h.Parent end)
    if not okp or parent == nil then
      S.hl[uid] = nil
    end
  end
  for _, p in ipairs(Players:GetPlayers()) do
    local char = p.Character
    local role, dead = getRoleData(p)
    local h = S.hl[p.UserId]
    if cfg.hl and role == "Murderer" and not dead and char then
      if not h or h.Parent ~= char then
        if h then pcall(function() h:Destroy() end) end
        local nh = Instance.new("Highlight")
        nh.Name = "MM2Hub_MurdererHL"
        nh.Adornee = char
        nh.FillColor = Color3.fromRGB(255, 60, 60)
        nh.OutlineColor = Color3.fromRGB(255, 110, 110)
        nh.FillTransparency = 0.72
        nh.OutlineTransparency = 0
        nh.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        nh.Parent = char
        S.hl[p.UserId] = nh
      end
    elseif h then
      pcall(function() h:Destroy() end)
      S.hl[p.UserId] = nil
    end
  end
end

-- ============================================================
-- UI 数据刷新
-- ============================================================
local function updateUi()
  refreshRoundState()
  local players = Players:GetPlayers()
  local modeRaw = WS:GetAttribute("GameMode")
  if type(modeRaw) ~= "string" then modeRaw = "Classic" end
  local active = S.roundActive
  local t = S.time

  local killers, sheriffs = {}, {}
  local aliveCount = 0
  for _, p in ipairs(players) do
    local role, dead = getRoleData(p)
    if not dead then aliveCount = aliveCount + 1 end
    if role and KILLER_ROLES[role] then
      killers[#killers + 1] = { p = p, role = role, dead = dead }
    end
    if role == "Sheriff" then
      sheriffs[#sheriffs + 1] = { p = p, dead = dead }
    end
  end
  table.sort(killers, function(a, b)
    if a.dead ~= b.dead then return not a.dead end
    return a.p.Name < b.p.Name
  end)
  table.sort(sheriffs, function(a, b)
    if a.dead ~= b.dead then return not a.dead end
    return a.p.Name < b.p.Name
  end)

  -- 卡片 1：凶手播报
  local myData = S.roles[LP.Name]
  local myRole = myData and myData.Role or nil
  local myDead = myData and (myData.Dead == true or myData.Killed == true) or false
  local myHrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")

  if #killers > 0 then
    local k = killers[1]
    lblKillerName.Text = k.p.DisplayName
    lblKillerName.TextColor3 = k.dead and C.muted or (ROLE_COLORS[k.role] or ROLE_COLORS.Murderer)
    local extra = ""
    if k.role ~= "Murderer" then
      extra = " · " .. roleName(k.role)
    end
    local distTxt = ""
    local hrp = k.p.Character and k.p.Character:FindFirstChild("HumanoidRootPart")
    if hrp and myHrp and not myDead then
      distTxt = tr(" · 距你 ", " · ") .. tostring(math.floor((hrp.Position - myHrp.Position).Magnitude + 0.5)) .. "m"
    end
    local more = ""
    if #killers > 1 then
      more = tr(" · 另有 ", " · +") .. tostring(#killers - 1) .. tr(" 名", "")
    end
    lblKillerSub.Text = string.format("@%s · %s%s%s%s", k.p.Name,
      k.dead and tr("已死亡", "DEAD") or tr("存活", "ALIVE"), extra, distTxt, more)
    lblKillerSub.TextColor3 = k.dead and C.muted or C.dark
  elseif active then
    if next(S.roles) then
      lblKillerName.Text = tr("本局无凶手", "No murderer")
      lblKillerName.TextColor3 = C.muted
      lblKillerSub.Text = tr("当前模式没有凶手身份，请查看下方名单", "This mode has no Murderer role — see roster below")
    else
      lblKillerName.Text = tr("身份同步中…", "Syncing roles…")
      lblKillerName.TextColor3 = C.muted
      lblKillerSub.Text = tr("正在等待 RoundStart / PlayerDataChanged", "Waiting for RoundStart / PlayerDataChanged")
    end
    lblKillerSub.TextColor3 = C.muted
  else
    lblKillerName.Text = tr("等待下一局…", "Waiting for next round…")
    lblKillerName.TextColor3 = C.muted
    lblKillerSub.Text = tr("RoundStart 触发后实时同步全服身份", "Syncs every player's role when RoundStart fires")
    lblKillerSub.TextColor3 = C.muted
  end

  if #sheriffs > 0 then
    local s = sheriffs[1]
    lblSheriff.Text = tr("警长：", "Sheriff: ") .. s.p.DisplayName
      .. (s.dead and tr("（已死亡）", " (dead)") or tr("（存活）", " (alive)"))
      .. (#sheriffs > 1 and (" +" .. tostring(#sheriffs - 1)) or "")
    lblSheriff.TextColor3 = s.dead and C.muted or (ROLE_COLORS.Sheriff or C.text)
  else
    lblSheriff.Text = tr("警长：—", "Sheriff: —")
    lblSheriff.TextColor3 = C.muted
  end

  if myRole then
    lblSelf.Text = tr("你的身份：", "Your role: ") .. roleName(myRole) .. " · @" .. LP.Name
      .. (myDead and tr("（已死亡）", " (dead)") or "")
    lblSelf.TextColor3 = myDead and C.muted or (ROLE_COLORS[myRole] or C.text)
  else
    lblSelf.Text = tr("你的身份：未知（等待身份同步）", "Your role: unknown (syncing…)")
    lblSelf.TextColor3 = C.muted
  end

  if active then
    lblRound.Text = string.format("%s · %s %ds · %s %d/%d", tostring(modeRaw),
      tr("剩余", "Time"), math.max(0, math.floor((t or 0) + 0.5)),
      tr("存活", "Alive"), aliveCount, #players)
  else
    lblRound.Text = string.format("%s · %s", tostring(modeRaw), tr("等待下一局开始", "Waiting for next round"))
  end

  -- 卡片 2：身份名单
  local lines = {}
  local hasRole = next(S.roles) ~= nil
  if hasRole then
    local entries = {}
    for _, p in ipairs(players) do
      local role, dead = getRoleData(p)
      local pri = role and ROLE_PRIORITY[role] or 5
      entries[#entries + 1] = { p = p, role = role, dead = dead, pri = pri }
    end
    table.sort(entries, function(a, b)
      local ao = (a.dead and 100 or 0) + a.pri
      local bo = (b.dead and 100 or 0) + b.pri
      if ao ~= bo then return ao < bo end
      return a.p.Name < b.p.Name
    end)
    for _, e in ipairs(entries) do
      local p = e.p
      local role = e.role or ""
      local col = e.dead and DEAD_COLOR or (ROLE_COLORS[role] or UNKNOWN_COLOR)
      local hex = colorToHex(col)
      local status = e.dead and tr("已死亡", "Dead") or tr("存活", "Alive")
      local you = (p == LP) and tr(" · 你", " · YOU") or ""
      local bullet = e.dead and "○" or "●"
      lines[#lines + 1] = string.format('<font color="#%s">%s [%s] %s</font> <font color="#8A8E96">(@%s)</font> · %s%s',
        hex, bullet, escapeRich(roleName(role)), escapeRich(p.DisplayName), escapeRich(p.Name), status, you)
    end
    if #lines == 0 then
      lines[1] = tr("等待身份数据…", "Waiting for role data…")
    end
  elseif active then
    lines[1] = tr("身份同步中…", "Syncing roles…")
  else
    lines[1] = tr("等待下一局开始，身份名单会在 RoundStart 后刷新", "Waiting for next round — roster refreshes on RoundStart")
  end
  lblRoster.Text = table.concat(lines, "\n")
  local rosterH = math.max(1, #lines) * 15
  lblRoster.Size = UDim2.new(0, 312, 0, rosterH)
  cardList.Size = UDim2.new(0, 340, 0, 52 + rosterH + 12)

  -- 卡片 4：对局信息
  statMode.Text = tostring(modeRaw)
  statTime.Text = active and (tostring(math.max(0, math.floor((t or 0) + 0.5))) .. "s") or "--"
  statAlive.Text = string.format("%d / %d", aliveCount, #players)
  statLocal.Text = myRole and roleName(myRole) or tr("未知", "Unknown")
end

-- ============================================================
-- 主循环
-- ============================================================
addConn(RunService.RenderStepped:Connect(function()
  if S.stop then return end
  -- 实测 Madium 的 Drawing 直接用 WorldToViewportPoint 坐标系（不需要加 GuiInset）
  S.inset = Vector2.zero
  pcall(renderEsp)
end))

task.spawn(function()
  local tick = 0
  while not S.stop do
    pcall(updateUi)
    tick = tick + 1
    if tick % 4 == 0 then pcall(function() ui:refreshStatus() end) end
    task.wait(0.25)
  end
end)

-- ============================================================
-- 清理 / 对外接口
-- ============================================================
S.cleanup = function()
  if S.stop then return end
  S.stop = true
  for _, c in ipairs(S.conns) do pcall(function() c:Disconnect() end) end
  table.clear(S.conns)
  for uid, set in pairs(S.drawings) do destroySet(set) end
  table.clear(S.drawings)
  for uid, h in pairs(S.hl) do pcall(function() h:Destroy() end) end
  table.clear(S.hl)
  pcall(function() ui:destroy() end)
end

getgenv().__MM2_SESSION = S
getgenv().MM2_HUB = {
  ui = ui,
  cfg = cfg,
  session = S,
  getRoles = function() return S.roles end,
  getRound = function() return S.roundActive, S.time end,
  cleanup = S.cleanup,
}

pcall(updateUi)
print("[MM2] AURA UI ready · place " .. tostring(game.PlaceId) .. " · players " .. tostring(#Players:GetPlayers()))
return true
