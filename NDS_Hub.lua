-- ============================================================
-- NDS_HUB.lua · 自然灾害生存 (PlaceId 189707) 辅助面板
-- 基于 AURA_UI.lua（脚本中心布局：顶栏 + 左侧导航 + 右侧纵向卡片）
-- 单文件自包含：AURA UI 源码已内嵌，无需 readfile / 额外文件
-- ============================================================

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local LP = Players.LocalPlayer

local SR = RS:WaitForChild("State Replicators", 15)
local Remotes = RS:WaitForChild("Remotes", 15)
local ContentModel = workspace:WaitForChild("ContentModel", 15)
local DrawingLib = (getgenv and getgenv().Drawing) or Drawing

-- ---------- 清理上一轮会话 ----------
local oldSession = getgenv and getgenv().__NDS_SESSION
if oldSession and oldSession.cleanup then pcall(oldSession.cleanup) end

local S = { stop = false, conns = {}, espSets = {}, objHighlights = {} }
local function addConn(c) table.insert(S.conns, c); return c end

-- ---------- 内置 AURA UI（原 AURA_UI.lua 全文内嵌，单文件运行，不依赖 readfile） ----------
local AuraUI = (function()
-- ============================================================
-- AURA UI v1.0 · 紧凑滑动版通用界面源码
-- 作者：辞
-- 特点：
--   · 小面板 460×320，脚本中心式布局：顶部标题栏 + 左侧导航栏 + 右侧纵向滚动卡片
--   · 标题栏：AURA 标识居左，在线人数胶囊与最小化/关闭按钮居右
--   · 左侧导航栏：菱形图标条目（主页/设置），底部作者头像与署名
--   · 右侧内容区：纵向 ScrollingFrame，卡片自上而下堆叠滚动，留白不变
--   · 整块空白区域都可拖动窗口（标题、卡片空白、文字、窗口背景）；
--     PC 端卡片 Active=true 接管空白处拖动，触屏端点标题拖动以免影响滑动
--   · 折叠为 AURA 标志：可拖动、松手固定、单击展开、不再自动移动
--   · 设置页：语言（中/英实时切换）、关于（版本/作者/平台）、小字说明
--   · 适配安卓 / PC 注入器：优先 gethui()，回退 PlayerGui；鼠标+触摸双输入；
--     UIScale 按视口自适应并限制在屏幕内
-- ============================================================
-- 用法（以后照 AURA 风格做脚本可直接套用）：
--
--   AURA UI 已内嵌于本文件，无需再读取 AURA_UI.lua
--   local ui = AuraUI.new({
--       version = "AURA v1.0",
--       author  = "辞",
--       game    = "Roblox",
--       lang    = "zh",
--       config  = { esp = true, fov = 25 },            -- 任意配置表
--       strings = { zh = { chipEsp = "ESP 总开关" }, en = { chipEsp = "ESP" } },
--       onToggle = function(key, value) end,
--   })
--   local card = ui:card(ui.homeFrame, 340, 1, "small_key", "title_key")
--   ui:chip(card, 14, 54, 96, "esp", "chipEsp")
--   ui:slider(card, 14, 90, 146, "fov", 5, 90, 1, function(v) return v.."°" end, "slFov")
--   ui:button(card, 14, 120, 100, 28, "btnKey", true, function() end)
--   ui:stat(card, 14, 100, "rowGun")            --> 返回 value TextLabel
--   ui:setLang("en") / ui:setPage("settings") / ui:setPage("home")
--   ui:minimize() / ui:expand() / ui:refreshStatus() / ui:destroy()
--
-- 组件清单：
--   ui:card(pageFrame, width, order, labelKey?, titleKey?)  -> Frame（自动绑定整块空白区拖动）
--   ui:smallLabel(parent, key) / ui:titleLabel(parent, key)
--   ui:label(parent, x, y, w, h, key, props)                -> 绑定词条的 TextLabel
--   ui:chip(parent, x, y, w, key, labelKey, onChanged?)     -> 开关胶囊（读写 ui.cfg[key]）
--   ui:button(parent, x, y, w, h, labelKey, dark?, onClick?)
--   ui:slider(parent, x, y, w, key, min, max, step, fmt?, labelKey)
--   ui:stat(parent, x, y, labelKey)                          -> 状态小格：标签 + 值
--   ui:aboutRow(parent, y, labelKey, valueText, accent?)
--   ui:bindText(obj, key) / ui:_t(key)
--   ui:setLang("zh"|"en") / ui:setPage("home"|"settings") / ui:refreshNav(instant?)
--   ui:minimize() / ui:expand() / ui:applyResponsive() / ui:refreshStatus() / ui:destroy()
-- ============================================================
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local WS = game:GetService("Workspace")
local LP = Players.LocalPlayer

local AuraUI = {}
AuraUI.__index = AuraUI

local C = {
    bg = Color3.fromRGB(246, 245, 241),
    card = Color3.fromRGB(255, 255, 255),
    border = Color3.fromRGB(229, 228, 222),
    soft = Color3.fromRGB(240, 239, 234),
    text = Color3.fromRGB(20, 22, 26),
    muted = Color3.fromRGB(132, 136, 145),
    faint = Color3.fromRGB(168, 171, 178),
    dark = Color3.fromRGB(21, 23, 28),
    darkHover = Color3.fromRGB(37, 40, 48),
    mint = Color3.fromRGB(72, 205, 130),
    mintSoft = Color3.fromRGB(223, 247, 233),
    red = Color3.fromRGB(224, 86, 86),
}
AuraUI.colors = C

local DEFAULT_STRINGS = {
    zh = {
        navHome = "主页", navSettings = "设置",
        settingsLabel = "SETTINGS · 设置", settingsTitle = "设置",
        langLabel = "语言", langHint = "界面文案即时切换",
        langZh = "中文", langEn = "English",
        aboutLabel = "ABOUT · 关于", aboutTitle = "关于",
        rowVersion = "版本", rowAuthor = "作者", rowGame = "平台",
        notesLabel = "NOTES · 小字", notesTitle = "小字",
        notesText = "客户端叠加层 · 仅本地测试\n作者：辞 · AURA v1.0",
        onlineShort = "%d 在线",
    },
    en = {
        navHome = "Home", navSettings = "Settings",
        settingsLabel = "SETTINGS", settingsTitle = "Settings",
        langLabel = "Language", langHint = "UI text switches instantly",
        langZh = "中文", langEn = "English",
        aboutLabel = "ABOUT", aboutTitle = "About",
        rowVersion = "Version", rowAuthor = "Author", rowGame = "Platform",
        notesLabel = "NOTES", notesTitle = "Notes",
        notesText = "Client overlay · local testing only\nAuthor: 辞 · AURA v1.0",
        onlineShort = "%d online",
    },
}

local function make(className, props, parent)
    local obj = Instance.new(className)
    for k, v in pairs(props or {}) do obj[k] = v end
    if parent then obj.Parent = parent end
    return obj
end
local function corner(obj, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 12)
    c.Parent = obj
    return c
end
local function stroke(obj, color, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color or C.border
    s.Thickness = thickness or 1
    s.Parent = obj
    return s
end

-- ============================================================
-- 构造
-- ============================================================
function AuraUI.new(opts)
    opts = opts or {}
    local self = setmetatable({}, AuraUI)
    self.cfg = opts.config or {}
    self.state = {
        stop = false, collapsed = false,
        lang = (opts.lang == "en") and "en" or "zh", page = "home",
        logoPos = nil, winPos = nil, vp = nil, scale = 1,
    }
    self.conns, self.textBinds, self.chips, self.sliders, self.langChips, self.cards = {}, {}, {}, {}, {}, {}
    self.HEADER_H, self.SIDEBAR_W = 46, 104
    self.W, self.H = opts.width or 460, opts.height or 320
    self.CARD_W, self.CARD_H = opts.cardWidth or 340, opts.cardHeight or 214
    self.LOGO_W, self.LOGO_H = 84, 34
    self.version = opts.version or "AURA v1.0"
    self.author = opts.author or "辞"
    self.game = opts.game or "Roblox"
    self.onToggle = opts.onToggle
    self.name = opts.name or "AuraV1UI"

    self.T = {}
    for _, code in ipairs({ "zh", "en" }) do
        local t = {}
        for k, v in pairs(DEFAULT_STRINGS[code]) do t[k] = v end
        for k, v in pairs(DEFAULT_STRINGS.zh) do if t[k] == nil then t[k] = v end end
        if opts.strings and opts.strings[code] then
            for k, v in pairs(opts.strings[code]) do t[k] = v end
        end
        t.versionVal, t.authorVal, t.gameVal = self.version, self.author, self.game
        self.T[code] = t
    end

    self:_buildScreen()
    self:_buildHeader()
    self:_buildSidebar()
    self:_buildScrollers()
    self:_buildSettings()
    self:_buildLogo()
    self:_bindDrag()
    self:applyResponsive()
    self:setPage("home", true)
    self:setLang(self.state.lang)
    return self
end

function AuraUI:_t(key)
    local t = self.T[self.state.lang]
    return (t and t[key]) or self.T.zh[key] or tostring(key)
end

-- 跨端/跨注入器：优先 gethui()，回退 PlayerGui
local function getGuiParent()
    local ok, h = pcall(function()
        if type(gethui) == "function" then return gethui() end
        return nil
    end)
    if ok and h then return h end
    return LP:WaitForChild("PlayerGui", 10)
end

function AuraUI:_buildScreen()
    local parent = getGuiParent()
    for _, p in ipairs({ parent, LP:FindFirstChild("PlayerGui") }) do
        if p then
            for _, old in ipairs(p:GetChildren()) do
                if old.Name == self.name or old.Name == "AuraV2UI" then old:Destroy() end
            end
        end
    end
    self.screen = make("ScreenGui", {
        Name = self.name, ResetOnSpawn = false, IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 9999,
    }, parent)
    pcall(function() if type(protectgui) == "function" then protectgui(self.screen) end end)
    local W, H = self.W, self.H
    self.window = make("Frame", {
        Name = "Window", Parent = self.screen, Size = UDim2.new(0, W, 0, H),
        Position = UDim2.new(0, 40, 0, 40), BackgroundColor3 = C.bg, BorderSizePixel = 0,
        ClipsDescendants = true, Active = true,
    }, self.screen)
    corner(self.window, 16)
    stroke(self.window, C.border, 1)
    self.uiScale = Instance.new("UIScale")
    self.uiScale.Scale = 1
    self.uiScale.Parent = self.window
end

function AuraUI:bindText(obj, key)
    table.insert(self.textBinds, { obj = obj, key = key })
    obj.Text = self:_t(key)
    return obj
end

function AuraUI:_buildHeader()
    local W, HH = self.W, self.HEADER_H
    self.header = make("Frame", { Parent = self.window, Size = UDim2.new(1, 0, 0, HH), BackgroundTransparency = 1, BorderSizePixel = 0, Active = true }, self.window)
    -- 标题栏（可拖）
    self.dragZone = make("Frame", {
        Name = "DragZone", Parent = self.header, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(0, W - 190, 0, HH),
        BackgroundTransparency = 1, BorderSizePixel = 0, Active = true,
    }, self.header)
    local dot = make("Frame", { Parent = self.dragZone, Position = UDim2.new(0, 14, 0, (HH - 14) / 2), Size = UDim2.new(0, 6, 0, 14), BackgroundColor3 = C.mint, BorderSizePixel = 0 }, self.dragZone)
    corner(dot, 3)
    make("TextLabel", {
        Parent = self.dragZone, Position = UDim2.new(0, 25, 0, (HH - 32) / 2), Size = UDim2.new(0, 70, 0, 32),
        BackgroundTransparency = 1, Text = "AURA", TextColor3 = C.text, Font = Enum.Font.GothamBold,
        TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left,
    }, self.dragZone)

    -- 在线人数胶囊
    local pill = make("Frame", { Parent = self.header, Position = UDim2.new(0, W - 14 - 52 - 6 - 10 - 96, 0, (HH - 22) / 2), Size = UDim2.new(0, 96, 0, 22), BackgroundColor3 = C.mintSoft, BorderSizePixel = 0 }, self.header)
    corner(pill, 11)
    local pdot = make("Frame", { Parent = pill, Position = UDim2.new(0, 8, 0.5, -2.5), Size = UDim2.new(0, 5, 0, 5), BackgroundColor3 = C.mint, BorderSizePixel = 0 }, pill)
    corner(pdot, 2.5)
    self.statePillLabel = make("TextLabel", {
        Parent = pill, Position = UDim2.new(0, 17, 0, 0), Size = UDim2.new(1, -20, 1, 0),
        BackgroundTransparency = 1, Text = "", TextColor3 = C.dark, Font = Enum.Font.GothamBold,
        TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
    }, pill)

    -- 右上角：最小化 / 关闭（均折叠为 AURA 标志，保留展开能力）
    local function headBtn(x, text, onClick)
        local b = make("TextButton", {
            Parent = self.header, Position = UDim2.new(0, x, 0, (HH - 26) / 2), Size = UDim2.new(0, 26, 0, 26),
            BackgroundColor3 = C.soft, BorderSizePixel = 0, AutoButtonColor = false, Text = text,
            TextColor3 = C.muted, Font = Enum.Font.GothamBold, TextSize = 14,
        }, self.header)
        corner(b, 8)
        stroke(b, C.border, 1)
        b.MouseEnter:Connect(function() b.BackgroundColor3 = C.card end)
        b.MouseLeave:Connect(function() b.BackgroundColor3 = C.soft end)
        b.MouseButton1Click:Connect(function() if onClick then pcall(onClick) end end)
        return b
    end
    self.closeBtn = headBtn(W - 14 - 26, "×", function() self:minimize() end)
    self.collapseBtn = headBtn(W - 14 - 52 - 6, "–", function() self:minimize() end)

    -- 标题栏底部分隔线
    make("Frame", { Parent = self.header, Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.border, BorderSizePixel = 0 }, self.header)
end

-- 左侧边栏：菱形图标 + 页面导航 + 底部作者信息
function AuraUI:_buildSidebar()
    local HH, SW, H = self.HEADER_H, self.SIDEBAR_W, self.H
    self.sidebar = make("Frame", {
        Name = "Sidebar", Parent = self.window, Position = UDim2.new(0, 0, 0, HH),
        Size = UDim2.new(0, SW, 1, -HH), BackgroundTransparency = 1, BorderSizePixel = 0, Active = true,
    }, self.window)
    self.navItems = {}
    local function navBtn(order, page, key)
        local b = make("TextButton", {
            Parent = self.sidebar, Position = UDim2.new(0, 4, 0, 10 + (order - 1) * 34), Size = UDim2.new(0, SW - 8, 0, 30),
            BackgroundColor3 = C.soft, BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
        }, self.sidebar)
        corner(b, 8)
        local diamond = make("Frame", {
            Parent = b, Position = UDim2.new(0, 15, 0.5, 0), Size = UDim2.new(0, 9, 0, 9),
            AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 45,
            BackgroundColor3 = C.soft, BackgroundTransparency = 1, BorderSizePixel = 0,
        }, b)
        local ds = stroke(diamond, C.faint, 1.2)
        local l = make("TextLabel", {
            Parent = b, Position = UDim2.new(0, 28, 0, 0), Size = UDim2.new(1, -32, 1, 0),
            BackgroundTransparency = 1, Text = "", TextColor3 = C.muted, Font = Enum.Font.GothamBold,
            TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
        }, b)
        self:bindText(l, key)
        b.MouseEnter:Connect(function()
            if self.state.page ~= page then l.TextColor3 = C.text end
        end)
        b.MouseLeave:Connect(function() self:refreshNav(true) end)
        table.insert(self.navItems, { btn = b, diamond = diamond, stroke = ds, label = l, key = page })
        return b, l
    end
    self.navHome, self.navHomeLabel = navBtn(1, "home", "navHome")
    self.navSettings, self.navSettingsLabel = navBtn(2, "settings", "navSettings")
    self.navHome.MouseButton1Click:Connect(function() self:setPage("home") end)
    self.navSettings.MouseButton1Click:Connect(function() self:setPage("settings") end)

    -- 边栏底线
    make("Frame", { Parent = self.sidebar, Position = UDim2.new(1, -1, 0, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = C.border, BorderSizePixel = 0 }, self.sidebar)

    -- 底部作者信息
    local profile = make("Frame", {
        Parent = self.sidebar, Position = UDim2.new(0, 0, 1, -52), Size = UDim2.new(1, -1, 0, 46),
        BackgroundTransparency = 1, BorderSizePixel = 0, Active = true,
    }, self.sidebar)
    self.profile = profile
    make("Frame", { Parent = profile, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, -10, 0, 1), BackgroundColor3 = C.border, BorderSizePixel = 0 }, profile)
    local avatar = make("Frame", {
        Parent = profile, Position = UDim2.new(0, 12, 0.5, -12), Size = UDim2.new(0, 24, 0, 24),
        BackgroundColor3 = C.dark, BorderSizePixel = 0,
    }, profile)
    corner(avatar, 12)
    make("TextLabel", {
        Parent = avatar, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1, Text = "A", TextColor3 = C.card, Font = Enum.Font.GothamBold,
        TextSize = 10, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
    }, avatar)
    make("TextLabel", {
        Parent = profile, Position = UDim2.new(0, 42, 0.5, -12), Size = UDim2.new(1, -48, 0, 24),
        BackgroundTransparency = 1, Text = self.author, TextColor3 = C.text, Font = Enum.Font.GothamBold,
        TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, profile)
end

function AuraUI:_newScroller(parent)
    local HH, SW = self.HEADER_H, self.SIDEBAR_W
    local sf = make("ScrollingFrame", {
        Parent = parent, Position = UDim2.new(0, SW + 4, 0, HH + 6),
        Size = UDim2.new(1, -(SW + 4 + 8), 1, -(HH + 6 + 10)),
        BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 2, ScrollBarImageColor3 = C.border, ScrollBarImageTransparency = 0.2,
        ClipsDescendants = true, ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
    }, parent)
    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Vertical
    layout.Padding = UDim.new(0, 10)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
    layout.Parent = sf
    return sf
end

function AuraUI:_buildScrollers()
    self.homeFrame = self:_newScroller(self.window)
    self.settingsFrame = self:_newScroller(self.window)
    self.settingsFrame.Visible = false
end

-- ============================================================
-- 控件工厂
-- ============================================================
function AuraUI:label(parent, x, y, w, h, key, props)
    props = props or {}
    local l = make("TextLabel", {
        Parent = parent, Position = UDim2.new(0, x, 0, y), Size = UDim2.new(0, w, 0, h),
        BackgroundTransparency = 1, Text = "",
        TextColor3 = props.Color or C.text,
        Font = props.Bold and Enum.Font.GothamBold or Enum.Font.GothamMedium,
        TextSize = props.Size or 11,
        TextXAlignment = props.Align or Enum.TextXAlignment.Left,
        TextYAlignment = props.Top and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
        TextWrapped = props.Wrap == true,
        TextTruncate = props.Truncate and Enum.TextTruncate.AtEnd or Enum.TextTruncate.None,
    }, parent)
    return self:bindText(l, key)
end

function AuraUI:smallLabel(parent, x, key)
    return self:label(parent, x or 14, 9, 200, 11, key, { Bold = true, Size = 9, Color = C.faint })
end
function AuraUI:titleLabel(parent, x, key)
    return self:label(parent, x or 14, 20, 240, 26, key, { Bold = true, Size = 19, Color = C.text })
end

function AuraUI:card(parent, width, order, labelKey, titleKey)
    local card = make("Frame", {
        Parent = parent, LayoutOrder = order, Size = UDim2.new(0, width or self.CARD_W, 0, self.CARD_H),
        BackgroundColor3 = C.card, BorderSizePixel = 0,
        -- PC：卡片空白/文字区域可拖动整窗；触屏：False 以保留纵向滑动
        Active = not UIS.TouchEnabled,
    }, parent)
    corner(card, 14)
    stroke(card, C.border, 1)
    if labelKey then self:smallLabel(card, 14, labelKey) end
    if titleKey then self:titleLabel(card, 14, titleKey) end
    card.InputBegan:Connect(function(input) self:_beginWinDrag(input) end)
    table.insert(self.cards, card)
    return card
end

function AuraUI:chip(parent, x, y, w, key, labelKey, onChanged)
    local b = make("TextButton", {
        Parent = parent, Position = UDim2.new(0, x, 0, y), Size = UDim2.new(0, w, 0, 26),
        BackgroundColor3 = C.soft, BorderSizePixel = 0, AutoButtonColor = false,
        Text = "", TextColor3 = C.muted, Font = Enum.Font.GothamBold, TextSize = 11, ClipsDescendants = true,
    }, parent)
    corner(b, 9)
    local s = stroke(b, C.border, 1)
    local self_ = self
    local function refresh()
        local on = self_.cfg[key]
        b.Text = self_:_t(labelKey)
        b.BackgroundColor3 = on and C.dark or C.soft
        b.TextColor3 = on and C.card or C.muted
        s.Color = on and C.dark or C.border
    end
    b.MouseButton1Click:Connect(function()
        self_.cfg[key] = not self_.cfg[key]
        refresh()
        if onChanged then pcall(onChanged, self_.cfg[key]) end
        if self_.onToggle then pcall(self_.onToggle, key, self_.cfg[key], self_) end
    end)
    self.chips[key] = { btn = b, refresh = refresh }
    refresh()
    return b
end

function AuraUI:button(parent, x, y, w, h, labelKey, dark, onClick)
    local b = make("TextButton", {
        Parent = parent, Position = UDim2.new(0, x, 0, y), Size = UDim2.new(0, w, 0, h),
        BackgroundColor3 = dark and C.dark or C.soft, BorderSizePixel = 0, AutoButtonColor = false,
        Text = "", TextColor3 = dark and C.card or C.text, Font = Enum.Font.GothamBold,
        TextSize = 11, ClipsDescendants = true,
    }, parent)
    corner(b, 9)
    stroke(b, dark and C.dark or C.border, 1)
    self:bindText(b, labelKey)
    b.MouseEnter:Connect(function() b.BackgroundColor3 = dark and C.darkHover or C.card end)
    b.MouseLeave:Connect(function() b.BackgroundColor3 = dark and C.dark or C.soft end)
    b.MouseButton1Click:Connect(function() if onClick then pcall(onClick) end end)
    return b
end

function AuraUI:slider(parent, x, y, w, key, min, max, step, fmt, labelKey)
    local self_ = self
    local box = make("Frame", { Parent = parent, Position = UDim2.new(0, x, 0, y), Size = UDim2.new(0, w, 0, 38), BackgroundTransparency = 1, BorderSizePixel = 0 }, parent)
    local lab = make("TextLabel", {
        Parent = box, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(0, w * 0.58, 0, 14),
        BackgroundTransparency = 1, Text = "", TextColor3 = C.muted, Font = Enum.Font.GothamBold,
        TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
    }, box)
    table.insert(self.textBinds, { obj = lab, key = labelKey })
    lab.Text = self:_t(labelKey)
    local val = make("TextLabel", {
        Parent = box, Position = UDim2.new(0, w * 0.42, 0, 0), Size = UDim2.new(0, w * 0.58, 0, 14),
        BackgroundTransparency = 1, Text = "", TextColor3 = C.text, Font = Enum.Font.GothamBold,
        TextSize = 10, TextXAlignment = Enum.TextXAlignment.Right,
    }, box)
    local track = make("Frame", { Parent = box, Position = UDim2.new(0, 0, 0, 20), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = C.soft, BorderSizePixel = 0 }, box)
    corner(track, 2)
    local fill = make("Frame", { Parent = track, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = C.dark, BorderSizePixel = 0 }, track)
    corner(fill, 2)
    local knob = make("Frame", { Parent = box, Position = UDim2.new(0, 0, 0, 17), Size = UDim2.new(0, 10, 0, 10), BackgroundColor3 = C.dark, BorderSizePixel = 0 }, box)
    corner(knob, 5)
    local hit = make("Frame", { Parent = box, Position = UDim2.new(0, 0, 0, 10), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, BorderSizePixel = 0, Active = true }, box)
    local function refresh()
        local v = self_.cfg[key]
        local frac = math.clamp((v - min) / (max - min), 0, 1)
        fill.Size = UDim2.new(frac, 0, 1, 0)
        knob.Position = UDim2.new(frac, -5, 0, 17)
        val.Text = fmt and fmt(v) or tostring(v)
    end
    local dragging = false
    local function applyX(px)
        local ax = track.AbsolutePosition.X
        local aw = track.AbsoluteSize.X
        local frac = math.clamp((px - ax) / math.max(aw, 1), 0, 1)
        local v = min + frac * (max - min)
        if step and step > 0 then v = math.floor(v / step + 0.5) * step end
        self_.cfg[key] = math.clamp(v, min, max)
        refresh()
    end
    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            applyX(input.Position.X)
        end
    end)
    self:_addConn(UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            applyX(input.Position.X)
        end
    end))
    self:_addConn(UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end))
    refresh()
    table.insert(self.sliders, { refresh = refresh })
    return { refresh = refresh, box = box, label = lab, value = val }
end

function AuraUI:stat(parent, x, y, labelKey)
    local l = make("TextLabel", {
        Parent = parent, Position = UDim2.new(0, x, 0, y), Size = UDim2.new(0, 150, 0, 11),
        BackgroundTransparency = 1, Text = "", TextColor3 = C.faint, Font = Enum.Font.GothamBold,
        TextSize = 8, TextXAlignment = Enum.TextXAlignment.Left,
    }, parent)
    self:bindText(l, labelKey)
    return make("TextLabel", {
        Parent = parent, Position = UDim2.new(0, x, 0, y + 12), Size = UDim2.new(0, 150, 0, 18),
        BackgroundTransparency = 1, Text = "—", TextColor3 = C.text, Font = Enum.Font.GothamBold,
        TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, parent)
end

function AuraUI:aboutRow(parent, y, labelKey, valueText, accent)
    self:label(parent, 14, y, 80, 22, labelKey, { Bold = false, Size = 10, Color = C.muted })
    return make("TextLabel", {
        Parent = parent, Position = UDim2.new(0, 100, 0, y), Size = UDim2.new(0, 226, 0, 22),
        BackgroundTransparency = 1, Text = valueText, TextColor3 = accent or C.text,
        Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right,
    }, parent)
end

function AuraUI:_buildSettings()
    local cardLang = self:card(self.settingsFrame, self.CARD_W, 1, "settingsLabel", "settingsTitle")
    self:label(cardLang, 14, 56, 120, 14, "langLabel", { Bold = true, Size = 10, Color = C.muted })
    local self_ = self
    local function langChip(x, w, code, labelKey)
        local b = make("TextButton", {
            Parent = cardLang, Position = UDim2.new(0, x, 0, 76), Size = UDim2.new(0, w, 0, 32),
            BackgroundColor3 = C.soft, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
            TextColor3 = C.muted, Font = Enum.Font.GothamBold, TextSize = 12,
        }, cardLang)
        corner(b, 10)
        local s = stroke(b, C.border, 1)
        local function refresh()
            local on = self_.state.lang == code
            b.Text = (self_.T[code] and self_.T[code][labelKey]) or labelKey
            b.BackgroundColor3 = on and C.dark or C.soft
            b.TextColor3 = on and C.card or C.muted
            s.Color = on and C.dark or C.border
        end
        b.MouseButton1Click:Connect(function()
            if self_.state.lang ~= code then self_:setLang(code) end
        end)
        table.insert(self.langChips, { refresh = refresh })
        refresh()
        return b
    end
    langChip(14, 130, "zh", "langZh")
    langChip(154, 130, "en", "langEn")
    self:label(cardLang, 14, 122, 312, 14, "langHint", { Bold = false, Size = 9, Color = C.muted })

    local cardAbout = self:card(self.settingsFrame, self.CARD_W, 2, "aboutLabel", "aboutTitle")
    self.aboutRows = {
        version = self:aboutRow(cardAbout, 64, "rowVersion", self.version, C.mint),
        author = self:aboutRow(cardAbout, 94, "rowAuthor", self.author),
        game = self:aboutRow(cardAbout, 124, "rowGame", self.game),
    }
    local cardNotes = self:card(self.settingsFrame, self.CARD_W, 3, "notesLabel", "notesTitle")
    self.notesText = self:label(cardNotes, 14, 56, 312, 130, "notesText", { Bold = false, Size = 10, Color = C.muted, Wrap = true, Top = true })
    make("TextLabel", {
        Parent = cardNotes, Position = UDim2.new(0, 14, 0, 190), Size = UDim2.new(1, -28, 0, 14),
        BackgroundTransparency = 1, Text = self.version, TextColor3 = C.faint,
        Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
    }, cardNotes)
end

function AuraUI:_buildLogo()
    local logo = make("Frame", {
        Name = "AuraLogo", Parent = self.screen, Size = UDim2.new(0, self.LOGO_W, 0, self.LOGO_H),
        Position = UDim2.new(0, 100, 0, 100), BackgroundColor3 = C.dark, BorderSizePixel = 0,
        Visible = false, Active = true,
    }, self.screen)
    corner(logo, 17)
    stroke(logo, C.mint, 1.2)
    self.logoScale = Instance.new("UIScale")
    self.logoScale.Scale = 1
    self.logoScale.Parent = logo
    local dot = make("Frame", { Parent = logo, Position = UDim2.new(0, 11, 0.5, -3), Size = UDim2.new(0, 6, 0, 6), BackgroundColor3 = C.mint, BorderSizePixel = 0 }, logo)
    corner(dot, 3)
    make("TextLabel", {
        Parent = logo, Position = UDim2.new(0, 23, 0, 0), Size = UDim2.new(1, -23, 1, 0),
        BackgroundTransparency = 1, Text = "AURA", TextColor3 = C.card, Font = Enum.Font.GothamBold,
        TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
    }, logo)
    self.logo = logo

    local drag = { active = false, moved = false, startPos = Vector3.zero, origin = Vector2.zero }
    self.logoDrag = drag
    logo.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            drag.active = true
            drag.moved = false
            drag.startPos = input.Position
            drag.origin = self.state.logoPos or Vector2.new(logo.AbsolutePosition.X, logo.AbsolutePosition.Y)
        end
    end)
    self:_addConn(UIS.InputChanged:Connect(function(input)
        if not drag.active then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - drag.startPos
            if delta.Magnitude > 6 then drag.moved = true end
            if drag.moved then
                self.state.logoPos = Vector2.new(drag.origin.X + delta.X, drag.origin.Y + delta.Y)
                self:_clampLogo()
            end
        end
    end))
    self:_addConn(UIS.InputEnded:Connect(function(input)
        if not drag.active then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            drag.active = false
            if not drag.moved then self:expand() else self:_clampLogo() end
        end
    end))
end

-- ============================================================
-- 整窗拖动：窗口背景 / 标题栏 / 标题 / 卡片空白区 均可拖
-- ============================================================
function AuraUI:_beginWinDrag(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        self.winDrag = self.winDrag or { active = false, startPos = nil, origin = Vector2.zero }
        self.winDrag.active = true
        self.winDrag.startPos = input.Position
        self.winDrag.origin = self.state.winPos or Vector2.new(self.window.AbsolutePosition.X, self.window.AbsolutePosition.Y)
    end
end

function AuraUI:_bindDrag()
    self.window.InputBegan:Connect(function(input) self:_beginWinDrag(input) end)
    self.header.InputBegan:Connect(function(input) self:_beginWinDrag(input) end)
    self.dragZone.InputBegan:Connect(function(input) self:_beginWinDrag(input) end)
    self.sidebar.InputBegan:Connect(function(input) self:_beginWinDrag(input) end)
    self.profile.InputBegan:Connect(function(input) self:_beginWinDrag(input) end)
    for _, sf in ipairs({ self.homeFrame, self.settingsFrame }) do
        sf.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then self:_beginWinDrag(input) end
        end)
    end
    self:_addConn(UIS.InputChanged:Connect(function(input)
        local d = self.winDrag
        if not d or not d.active then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            if input.UserInputType == Enum.UserInputType.MouseMovement and not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
                d.active = false
                return
            end
            local delta = input.Position - d.startPos
            self.state.winPos = Vector2.new(d.origin.X + delta.X, d.origin.Y + delta.Y)
            self:_clampWindow()
        end
    end))
    self:_addConn(UIS.InputEnded:Connect(function(input)
        if self.winDrag and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            self.winDrag.active = false
        end
    end))
end

function AuraUI:_addConn(c)
    table.insert(self.conns, c)
    return c
end

-- ============================================================
-- 页面 / 语言 / 导航动画
-- ============================================================
function AuraUI:refreshNav(instant)
    for _, item in ipairs(self.navItems) do
        local active = self.state.page == item.key
        item.label.TextColor3 = active and C.text or C.muted
        item.diamond.BackgroundTransparency = active and 0 or 1
        item.diamond.BackgroundColor3 = C.dark
        item.stroke.Color = active and C.dark or C.faint
        item.btn.BackgroundColor3 = C.soft
        item.btn.BackgroundTransparency = active and 0 or 1
    end
end

function AuraUI:setPage(page, instant)
    self.state.page = (page == "settings") and "settings" or "home"
    local home = self.state.page == "home"
    self.homeFrame.Visible = home
    self.settingsFrame.Visible = not home
    self:refreshNav(instant)
end

function AuraUI:setLang(code)
    self.state.lang = (code == "en") and "en" or "zh"
    for _, b in ipairs(self.textBinds) do b.obj.Text = self:_t(b.key) end
    for _, c in pairs(self.chips) do c.refresh() end
    for _, s in ipairs(self.sliders) do s.refresh() end
    for _, lc in ipairs(self.langChips) do lc.refresh() end
    self.aboutRows.version.Text = self:_t("versionVal")
    self.aboutRows.author.Text = self:_t("authorVal")
    self.aboutRows.game.Text = self:_t("gameVal")
    self:refreshNav(true)
    self:refreshStatus()
end

-- ============================================================
-- 响应式（安卓 / PC）
-- ============================================================
function AuraUI:_viewportSize()
    local cam = WS.CurrentCamera
    if cam then return cam.ViewportSize end
    return Vector2.new(1920, 1080)
end
function AuraUI:_clampWindow()
    local vp = self.state.vp or self:_viewportSize()
    local sc = self.state.scale or 1
    local p = self.state.winPos or Vector2.new(0, 0)
    local x = math.clamp(p.X, 0, math.max(0, vp.X - self.W * sc))
    local y = math.clamp(p.Y, 0, math.max(0, vp.Y - self.H * sc))
    self.state.winPos = Vector2.new(x, y)
    self.window.Position = UDim2.new(0, x, 0, y)
end
function AuraUI:_clampLogo()
    local vp = self.state.vp or self:_viewportSize()
    local sc = self.state.scale or 1
    local p = self.state.logoPos or Vector2.new(0, 0)
    local x = math.clamp(p.X, 2, math.max(2, vp.X - self.LOGO_W * sc - 2))
    local y = math.clamp(p.Y, 2, math.max(2, vp.Y - self.LOGO_H * sc - 2))
    self.state.logoPos = Vector2.new(x, y)
    self.logo.Position = UDim2.new(0, x, 0, y)
end
function AuraUI:applyResponsive()
    local vp = self:_viewportSize()
    self.state.vp = vp
    local sc = math.clamp(math.min(vp.X / (self.W + 36), vp.Y / (self.H + 32)), 0.62, 1)
    self.state.scale = sc
    self.uiScale.Scale = sc
    self.logoScale.Scale = sc
    if not self.state.winPos then
        self.state.winPos = Vector2.new((vp.X - self.W * sc) / 2, (vp.Y - self.H * sc) / 2)
    end
    self:_clampWindow()
    if self.state.logoPos then self:_clampLogo() end
end

function AuraUI:minimize()
    self.state.collapsed = true
    self.window.Visible = false
    self.logo.Visible = true
    if not self.state.logoPos then
        local vp = self.state.vp or self:_viewportSize()
        local sc = self.state.scale or 1
        self.state.logoPos = Vector2.new(vp.X - self.LOGO_W * sc - 16, 16)
    end
    self:_clampLogo()
end

function AuraUI:expand()
    self.state.collapsed = false
    self.logo.Visible = false
    self.window.Visible = true
end

function AuraUI:refreshStatus()
    self.statePillLabel.Text = string.format(self:_t("onlineShort"), #Players:GetPlayers())
end

function AuraUI:destroy()
    if self.state.stop then return end
    self.state.stop = true
    for _, c in ipairs(self.conns) do pcall(function() c:Disconnect() end) end
    table.clear(self.conns)
    pcall(function() self.screen:Destroy() end)
end

return AuraUI
end)()

-- ---------- 配置 ----------
local cfg = {
  walkSpeed = 16, jumpPower = 50,
  infJump = false, noclip = false, fly = false, antiFall = false,
  espPlayers = false, espObjects = false,
  autoSafe = false, autoVote = false, autoPrompt = false,
  voteIndex = 1,
}
local State = {
  disaster = nil, disasterRaw = nil,
  safeAnchor = false,
  manualAnchor = false,
  roundSpawnPos = nil,
  savedCFrame = nil,
  targetPlayer = nil, targetList = {},
  votedStamp = nil,
  lastSpeed = 16, lastJump = 50,
  espVisible = 0, espObjectsCount = 0,
  objScanAt = 0,
}

-- ---------- 文案 ----------
local strings = {
  zh = {
    charSection = "CHARACTER · 角色", charTitle = "角色与移动",
    slSpeed = "移动速度", slJump = "跳跃力",
    chipInfJump = "无限跳跃", chipNoclip = "穿墙", chipFly = "飞行", chipAntiFall = "防跌落",
    tpSection = "TELEPORT · 传送", tpTitle = "传送与坐标",
    btnSpawn = "回出生点", btnSky = "安全高空", btnCenter = "地图中心",
    btnSave = "保存位置", btnReturn = "回到位置", btnNext = "下一个玩家",
    btnTp = "传送到目标", statTarget = "当前目标",
    visSection = "VISUAL · 视觉", visTitle = "透视与标记",
    chipEsp = "玩家透视", chipObjEsp = "事件/秘密标记", statEsp = "已追踪",
    btnClearEsp = "清除全部标记",
    autoSection = "AUTO · 自动", autoTitle = "自动与辅助",
    chipAutoSafe = "自动避灾", chipAutoVote = "自动投票",
    chipAutoPrompt = "自动交互提示",
    btnVoteNext = "切换候选", btnVoteNow = "立即投票", statChoice = "投票候选",
    infoSection = "INFO · 状态", infoTitle = "对局信息",
    statMap = "当前地图", statDisaster = "灾难", statAlive = "存活玩家",
    statHealth = "生命值", statState = "回合状态",
    notesText = "自然灾害生存 · 本地辅助面板\n作者：辞 · AURA v1.0",
  },
  en = {
    charSection = "CHARACTER", charTitle = "Character & Movement",
    slSpeed = "Walk Speed", slJump = "Jump Power",
    chipInfJump = "Inf Jump", chipNoclip = "Noclip", chipFly = "Fly", chipAntiFall = "Anti Fall",
    tpSection = "TELEPORT", tpTitle = "Teleport & Waypoints",
    btnSpawn = "Spawn", btnSky = "Sky Safe", btnCenter = "Map Center",
    btnSave = "Save Pos", btnReturn = "Go Back", btnNext = "Next Player",
    btnTp = "Teleport To Target", statTarget = "Target",
    visSection = "VISUAL", visTitle = "ESP & Markers",
    chipEsp = "Player ESP", chipObjEsp = "Event/Secret ESP", statEsp = "Tracked",
    btnClearEsp = "Clear All ESP",
    autoSection = "AUTO", autoTitle = "Automation",
    chipAutoSafe = "Auto Survive", chipAutoVote = "Auto Vote",
    chipAutoPrompt = "Auto Prompt",
    btnVoteNext = "Next Choice", btnVoteNow = "Vote Now", statChoice = "Map Choice",
    infoSection = "INFO", infoTitle = "Round Info",
    statMap = "Map", statDisaster = "Disaster", statAlive = "Alive",
    statHealth = "Health", statState = "Round State",
    notesText = "Natural Disaster Survival · local helper\nAuthor: 辞 · AURA v1.0",
  },
}

local ui = AuraUI.new({
  version = "AURA v1.0",
  author = "辞",
  game = "自然灾害生存",
  lang = "zh",
  width = 460,
  height = 340,
  config = cfg,
  strings = strings,
  name = "NDS_AuraUI",
})

-- 主标题后缀：AURA 自然灾害模拟器
do
  local sub = Instance.new("TextLabel")
  sub.Name = "TitleSuffix"
  sub.Parent = ui.dragZone
  sub.Position = UDim2.new(0, 86, 0, 13)
  sub.Size = UDim2.new(0, 170, 0, 20)
  sub.BackgroundTransparency = 1
  sub.Text = "自然灾害模拟器"
  sub.TextColor3 = AuraUI.colors.muted
  sub.Font = Enum.Font.GothamBold
  sub.TextSize = 12
  sub.TextXAlignment = Enum.TextXAlignment.Left
end

-- ============================================================
-- 通用工具
-- ============================================================
local function getChar()
  local ch = LP.Character
  if not ch then return nil end
  return ch, ch:FindFirstChildOfClass("Humanoid"), ch:FindFirstChild("HumanoidRootPart")
end

local function mapInfo()
  local island = workspace:FindFirstChild("Island")
  if island then
    local ok, cf, size = pcall(function() return island:GetBoundingBox() end)
    if ok and cf and size then
      return cf.Position.Y + size.Y / 2, cf.Position, size
    end
  end
  local pos = Vector3.new(0, 60, 0)
  local ch, _, hrp = getChar()
  if hrp then pos = hrp.Position end
  return pos.Y, pos, Vector3.new(100, 20, 100)
end

local function spawnPos()
  if State.roundSpawnPos then return State.roundSpawnPos end
  local top, center = mapInfo()
  return Vector3.new(center.X, top + 8, center.Z)
end

local function teleportCF(cf)
  local ch, hum, hrp = getChar()
  if not hrp then return end
  State.safeAnchor = false
  State.manualAnchor = false
  hrp.Anchored = false
  hrp.CFrame = cf
  pcall(function() hrp.AssemblyLinearVelocity = Vector3.zero end)
end

local function teleportPos(pos)
  teleportCF(CFrame.new(pos))
end

-- ============================================================
-- 1. 角色与移动
-- ============================================================
local collideList = {}
local collideSet = setmetatable({}, { __mode = "k" })

local function refreshCollide()
  local ch = LP.Character
  if not ch then return end
  local want = cfg.noclip or cfg.fly
  if want then
    for _, d in ipairs(ch:GetDescendants()) do
      if d:IsA("BasePart") then
        if collideSet[d] then
          if d.CanCollide then d.CanCollide = false end
        elseif d.CanCollide then
          collideSet[d] = true
          d.CanCollide = false
          table.insert(collideList, d)
        end
      end
    end
  elseif #collideList > 0 then
    for _, d in ipairs(collideList) do
      if d and d.Parent then pcall(function() d.CanCollide = true end) end
      collideSet[d] = nil
    end
    table.clear(collideList)
  end
end

addConn(RunService.Stepped:Connect(function()
  if S.stop then return end
  refreshCollide()
end))

local flyState = { bv = nil, conn = nil }

local function stopFly()
  if flyState.conn then pcall(function() flyState.conn:Disconnect() end); flyState.conn = nil end
  if flyState.bv then pcall(function() flyState.bv:Destroy() end); flyState.bv = nil end
  local _, hum = getChar()
  if hum then pcall(function() hum.PlatformStand = false end) end
end

local function startFly()
  local ch, hum, hrp = getChar()
  if not hrp or not hum or flyState.bv then return end
  pcall(function() hum.PlatformStand = true end)
  local bv = Instance.new("BodyVelocity")
  bv.Name = "AURA_Fly"
  bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
  bv.P = 1e5
  bv.Velocity = Vector3.zero
  bv.Parent = hrp
  flyState.bv = bv
  flyState.conn = RunService.Heartbeat:Connect(function()
    local ch2, hum2, hrp2 = getChar()
    if not hrp2 or not hum2 then return end
    if bv.Parent ~= hrp2 then bv.Parent = hrp2 end
    local cam = workspace.CurrentCamera
    if not cam then return end
    local look = cam.CFrame.LookVector
    local right = cam.CFrame.RightVector
    local forward = Vector3.new(look.X, 0, look.Z)
    if forward.Magnitude < 0.01 then forward = Vector3.new(0, 0, -1) end
    forward = forward.Unit
    local r = Vector3.new(right.X, 0, right.Z).Unit
    local dir = Vector3.zero
    if UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.Up) then dir += forward end
    if UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.Down) then dir -= forward end
    if UIS:IsKeyDown(Enum.KeyCode.D) or UIS:IsKeyDown(Enum.KeyCode.Right) then dir += r end
    if UIS:IsKeyDown(Enum.KeyCode.A) or UIS:IsKeyDown(Enum.KeyCode.Left) then dir -= r end
    if UIS:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.new(0, 1, 0) end
    if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.LeftShift) then dir -= Vector3.new(0, 1, 0) end
    if dir.Magnitude > 0 then dir = dir.Unit end
    bv.Velocity = dir * 70
  end)
end

local function setFly(on)
  if on then startFly() else stopFly() end
end

addConn(UIS.JumpRequest:Connect(function()
  if not cfg.infJump then return end
  local _, hum = getChar()
  if hum and hum.Health > 0 then
    pcall(function()
      hum:ChangeState(Enum.HumanoidStateType.Jumping)
      hum.Jump = true
    end)
  end
end))

-- ============================================================
-- 2. 自动避灾（高空悬停）
-- ============================================================
local function safeHover()
  local ch, hum, hrp = getChar()
  if not hrp or not hum or hum.Health <= 0 then return end
  local top, center = mapInfo()
  local target = Vector3.new(center.X, top + 250, center.Z)
  hrp.Anchored = true
  pcall(function() hrp.AssemblyLinearVelocity = Vector3.zero end)
  hrp.CFrame = CFrame.new(target)
  State.safeAnchor = true
end

local function safeRelease()
  if not State.safeAnchor and not State.manualAnchor then return end
  State.safeAnchor = false
  State.manualAnchor = false
  local ch, hum, hrp = getChar()
  if hrp then
    hrp.Anchored = false
    if hum and hum.Health > 0 then
      local sp = spawnPos()
      hrp.CFrame = CFrame.new(sp + Vector3.new(0, 5, 0))
      pcall(function() hrp.AssemblyLinearVelocity = Vector3.zero end)
    end
  end
end

local function clearDisaster()
  State.disaster = nil
  State.disasterRaw = nil
end

local function disasterName(raw)
  local s = tostring(raw or "")
  local name = s:match("^([^!]+)") or s
  name = name:match("^%s*(.-)%s*$") or name
  return name
end

addConn(Remotes.Round.OnClientEvent:Connect(function(cmd, ...)
  if cmd == "Warn Disaster" then
    local text = ...
    State.disasterRaw = tostring(text)
    State.disaster = disasterName(text)
    if cfg.autoSafe then
      task.defer(function() task.wait(0.4); if cfg.autoSafe and LP:GetAttribute("Playing") == true then safeHover() end end)
    end
  elseif cmd == "Display Survivors" then
    clearDisaster()
    safeRelease()
  end
end))

-- ============================================================
-- 3. 传送
-- ============================================================
local function tpSpawn()
  teleportPos(spawnPos() + Vector3.new(0, 5, 0))
end

local function tpSky()
  safeHover()
end

local function tpCenter()
  local top, center = mapInfo()
  teleportPos(Vector3.new(center.X, top + 8, center.Z))
end

local function savePos()
  local _, _, hrp = getChar()
  if hrp then State.savedCFrame = hrp.CFrame end
end

local function returnPos()
  if State.savedCFrame then teleportCF(State.savedCFrame) end
end

local function refreshTargets()
  local list = {}
  for _, p in ipairs(Players:GetPlayers()) do
    if p ~= LP and p.Character then
      local hrp = p.Character:FindFirstChild("HumanoidRootPart")
      local hum = p.Character:FindFirstChildOfClass("Humanoid")
      if hrp and hum and hum.Health > 0 then table.insert(list, p) end
    end
  end
  State.targetList = list
  local found = false
  for _, p in ipairs(list) do
    if p == State.targetPlayer then found = true; break end
  end
  if not found then State.targetPlayer = list[1] end
end

local function nextTarget()
  refreshTargets()
  local list = State.targetList
  if #list == 0 then State.targetPlayer = nil; return end
  local idx = 1
  for i, p in ipairs(list) do
    if p == State.targetPlayer then idx = i; break end
  end
  State.targetPlayer = list[(idx % #list) + 1]
end

local function tpTarget()
  refreshTargets()
  local p = State.targetPlayer
  if not p or not p.Character then return end
  local hrp = p.Character:FindFirstChild("HumanoidRootPart")
  if hrp then teleportCF(hrp.CFrame * CFrame.new(0, 0, 3)) end
end

-- ============================================================
-- 4. 投票
-- ============================================================
local function splitChoices()
  local raw = SR.Compass:GetAttribute("Choices") or ""
  local list = {}
  for part in string.gmatch(raw, "([^,]+)") do
    part = part:match("^%s*(.-)%s*$")
    if part and part ~= "" then table.insert(list, part) end
  end
  return list
end

local function fireVote()
  local list = splitChoices()
  if #list == 0 then return false end
  local idx = math.clamp(cfg.voteIndex, 1, #list)
  Remotes.Compass:FireServer("Vote Map", idx)
  return true
end

-- ============================================================
-- 5. 玩家透视 (Drawing)
-- ============================================================
local function newDrawing(class, props)
  if not DrawingLib then return nil end
  local ok, obj = pcall(function() return DrawingLib.new(class) end)
  if not ok or not obj then return nil end
  for k, v in pairs(props or {}) do pcall(function() obj[k] = v end) end
  return obj
end

local function destroyEspSet(set)
  if not set then return end
  for _, key in ipairs({ "box", "name", "sub", "hpBg", "hpFg" }) do
    if set[key] then pcall(function() set[key]:Remove() end); set[key] = nil end
  end
end

local function ensureEspSet(p)
  local set = S.espSets[p]
  if set then return set end
  set = {}
  set.box = newDrawing("Square", { Filled = false, Thickness = 1.2, Color = Color3.fromRGB(20, 22, 26), Visible = false })
  set.name = newDrawing("Text", { Size = 13, Center = true, Color = Color3.fromRGB(20, 22, 26), Visible = false, Font = 2 })
  set.sub = newDrawing("Text", { Size = 11, Center = true, Color = Color3.fromRGB(132, 136, 145), Visible = false, Font = 2 })
  set.hpBg = newDrawing("Square", { Filled = true, Color = Color3.fromRGB(229, 228, 222), Visible = false })
  set.hpFg = newDrawing("Square", { Filled = true, Color = Color3.fromRGB(72, 205, 130), Visible = false })
  pcall(function() set.name.Outline = true; set.name.OutlineColor = Color3.fromRGB(246, 245, 241) end)
  pcall(function() set.sub.Outline = true; set.sub.OutlineColor = Color3.fromRGB(246, 245, 241) end)
  S.espSets[p] = set
  return set
end

local function hideEspSet(set)
  if not set then return end
  for _, key in ipairs({ "box", "name", "sub", "hpBg", "hpFg" }) do
    if set[key] then pcall(function() set[key].Visible = false end) end
  end
end

local function clearPlayerEsp()
  for p, set in pairs(S.espSets) do
    destroyEspSet(set)
    S.espSets[p] = nil
  end
  State.espVisible = 0
end

local function setPlayerEsp(on)
  if not on then
    for _, set in pairs(S.espSets) do hideEspSet(set) end
    State.espVisible = 0
  end
end

addConn(RunService.RenderStepped:Connect(function()
  if S.stop then return end
  if not cfg.espPlayers then
    for _, set in pairs(S.espSets) do hideEspSet(set) end
    State.espVisible = 0
    return
  end
  local cam = workspace.CurrentCamera
  if not cam then return end
  local _, _, myHrp = getChar()
  local myPos = myHrp and myHrp.Position or Vector3.zero
  local seen, count = {}, 0
  for _, p in ipairs(Players:GetPlayers()) do
    if p ~= LP and p.Character then
      local hum = p.Character:FindFirstChildOfClass("Humanoid")
      local hrp = p.Character:FindFirstChild("HumanoidRootPart")
      if hum and hrp and hum.Health > 0 then
        local cf, size
        local ok = pcall(function() cf, size = p.Character:GetBoundingBox() end)
        if not ok or not cf then cf = hrp.CFrame; size = Vector3.new(3, 5, 1) end
        local top = cf.Position + Vector3.new(0, size.Y / 2, 0)
        local bottom = cf.Position - Vector3.new(0, size.Y / 2, 0)
        local st, on = cam:WorldToViewportPoint(top)
        local sb, ob = cam:WorldToViewportPoint(bottom)
        if on and ob and st.Z > 0 and sb.Z > 0 then
          local h = math.abs(sb.Y - st.Y)
          if h < 4 then h = 4 end
          local w = h * 0.55
          local x = sb.X - w / 2
          local y = st.Y
          local set = ensureEspSet(p)
          seen[p] = true
          count += 1
          local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
          local cx = (st.X + sb.X) / 2
          if set.box then
            set.box.Visible = true
            set.box.Position = Vector2.new(x, y)
            set.box.Size = Vector2.new(w, h)
          end
          if set.hpBg then
            set.hpBg.Visible = true
            set.hpBg.Position = Vector2.new(x - 6, y)
            set.hpBg.Size = Vector2.new(3, h)
          end
          if set.hpFg then
            set.hpFg.Visible = true
            set.hpFg.Position = Vector2.new(x - 6, y + h * (1 - frac))
            set.hpFg.Size = Vector2.new(3, h * frac)
          end
          if set.name then
            set.name.Visible = true
            set.name.Text = p.Name
            set.name.Position = Vector2.new(cx, y - 19)
          end
          if set.sub then
            set.sub.Visible = true
            set.sub.Text = string.format("%dm · %d%%", math.floor((hrp.Position - myPos).Magnitude), math.floor(frac * 100))
            set.sub.Position = Vector2.new(cx, y + h + 3)
          end
        end
      end
    end
  end
  for p, set in pairs(S.espSets) do
    if not seen[p] then hideEspSet(set) end
  end
  State.espVisible = count
end))

-- ============================================================
-- 6. 事件 / 秘密标记 (Highlight)
-- ============================================================
local function isEspTarget(inst)
  local n = inst.Name
  if n == "Basic Token" or n == "Mega Token" or n == "SecretElevator" or n == "Secret Lab" then return true end
  if string.find(n, "RescueEvent", 1, true) == 1 and (inst:IsA("Model") or inst:IsA("BasePart")) then return true end
  return false
end

local function createObjHighlight(inst)
  local guiParent = LP:FindFirstChild("PlayerGui")
  local hl = Instance.new("Highlight")
  hl.Name = "AURA_ObjESP"
  hl.Adornee = inst
  hl.FillColor = Color3.fromRGB(72, 205, 130)
  hl.FillTransparency = 0.78
  hl.OutlineColor = Color3.fromRGB(21, 23, 28)
  hl.OutlineSize = 2
  hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
  hl.Parent = inst
  local bill = Instance.new("BillboardGui")
  bill.Name = "AURA_ObjLabel"
  bill.Adornee = inst
  bill.AlwaysOnTop = true
  bill.Size = UDim2.fromOffset(150, 20)
  bill.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
  bill.Parent = guiParent
  local label = Instance.new("TextLabel")
  label.Size = UDim2.new(1, 0, 1, 0)
  label.BackgroundTransparency = 1
  label.Text = inst.Name
  label.TextColor3 = Color3.fromRGB(21, 23, 28)
  label.Font = Enum.Font.GothamBold
  label.TextSize = 12
  label.TextStrokeTransparency = 0.4
  label.TextStrokeColor3 = Color3.fromRGB(246, 245, 241)
  label.Parent = bill
  return { href = hl, bill = bill }
end

local function clearObjEsp()
  for inst, data in pairs(S.objHighlights) do
    pcall(function() if data.href then data.href:Destroy() end end)
    pcall(function() if data.bill then data.bill:Destroy() end end)
    S.objHighlights[inst] = nil
  end
  State.espObjectsCount = 0
end

local function scanObjectEsp()
  local found = {}
  for _, d in ipairs(workspace:GetDescendants()) do
    if isEspTarget(d) then found[d] = true end
  end
  for inst, data in pairs(S.objHighlights) do
    if not found[inst] or not inst.Parent then
      pcall(function() if data.href then data.href:Destroy() end end)
      pcall(function() if data.bill then data.bill:Destroy() end end)
      S.objHighlights[inst] = nil
    end
  end
  for inst in pairs(found) do
    if not S.objHighlights[inst] then
      local ok, data = pcall(createObjHighlight, inst)
      if ok and data then S.objHighlights[inst] = data end
    end
  end
  local n = 0
  for _ in pairs(S.objHighlights) do n += 1 end
  State.espObjectsCount = n
end

local function setObjectEsp(on)
  if not on then
    clearObjEsp()
  else
    State.objScanAt = 0
  end
end

local function clearAllEsp()
  cfg.espPlayers = false
  cfg.espObjects = false
  if ui.chips then
    if ui.chips.espPlayers then ui.chips.espPlayers.refresh() end
    if ui.chips.espObjects then ui.chips.espObjects.refresh() end
  end
  clearPlayerEsp()
  clearObjEsp()
end

-- ============================================================
-- 7. 主循环（更新数值 / 自动投票 / 自动交互 / 防跌落 / 避灾检查）
-- ============================================================
local STATE_ZH = {
  ["Start Round"] = "回合中",
  ["End Round"] = "回合结束",
  ["Start Intermission"] = "中场休息",
  ["End Intermission"] = "休息结束",
  ["Prepare Map"] = "加载地图",
  ["Prepare Disaster"] = "准备灾难",
  ["Paused"] = "已暂停",
}

local statTarget, statEsp, statChoice, statMap, statDisaster, statAlive, statHealth, statState

local function updateStats()
  refreshTargets()
  if statTarget then
    statTarget.Text = State.targetPlayer and State.targetPlayer.Name or "—"
  end
  if statEsp then
    if ui.state.lang == "zh" then
      statEsp.Text = string.format("%d 人 · %d 物", State.espVisible, State.espObjectsCount)
    else
      statEsp.Text = string.format("%d players · %d objects", State.espVisible, State.espObjectsCount)
    end
  end
  if statChoice then
    local list = splitChoices()
    if #list > 0 then
      local idx = math.clamp(cfg.voteIndex, 1, #list)
      statChoice.Text = string.format("%d/%d · %s", idx, #list, list[idx])
    else
      statChoice.Text = "—"
    end
  end
  if statMap then
    local info = ContentModel:FindFirstChild("Information")
    statMap.Text = (info and tostring(info.Value)) or "—"
  end
  if statDisaster then
    statDisaster.Text = State.disaster or "—"
  end
  if statAlive then
    local n = 0
    for _, p in ipairs(Players:GetPlayers()) do
      if p:GetAttribute("Playing") == true then n += 1 end
    end
    statAlive.Text = tostring(n)
  end
  if statHealth then
    statHealth.Text = string.format("%d / 100", math.floor(tonumber(LP:GetAttribute("Health")) or 0))
  end
  if statState then
    local raw = tostring(SR.Round:GetAttribute("Round_State") or "—")
    if ui.state.lang == "zh" then
      statState.Text = STATE_ZH[raw] or raw
    else
      statState.Text = raw
    end
  end
  pcall(function() ui:refreshStatus() end)
end

task.spawn(function()
  while not S.stop do
    task.wait(0.4)
    if S.stop then break end
    local _, hum, hrp = getChar()

    -- 速度 / 跳跃滑块应用
    if hum then
      if cfg.walkSpeed ~= State.lastSpeed then
        State.lastSpeed = cfg.walkSpeed
        pcall(function() hum.WalkSpeed = cfg.walkSpeed end)
      end
      if cfg.jumpPower ~= State.lastJump then
        State.lastJump = cfg.jumpPower
        pcall(function()
          hum.UseJumpPower = true
          hum.JumpPower = cfg.jumpPower
        end)
      end
    end

    -- 自动投票：中场/切图阶段各尝试投一次（公共服由服务器自动选图，可能被忽略）
    local rs = SR.Round:GetAttribute("Round_State")
    if rs == "Start Intermission" or rs == "End Intermission" or rs == "Prepare Map" then
      local choices = SR.Compass:GetAttribute("Choices") or ""
      local stamp = tostring(rs) .. "|" .. choices
      if cfg.autoVote and choices ~= "" and State.votedStamp ~= stamp then
        if fireVote() then State.votedStamp = stamp end
      end
    else
      State.votedStamp = nil
    end

    -- 自动避灾：回合进行中保持高空锚定
    if cfg.autoSafe and LP:GetAttribute("Playing") == true and hum and hrp and hum.Health > 0 then
      if not State.safeAnchor then safeHover() end
    end

    -- 防跌落
    if cfg.antiFall and hrp and hum and hum.Health > 0 and hrp.Position.Y < -40 then
      local sp = spawnPos()
      teleportPos(sp + Vector3.new(0, 5, 0))
    end

    -- 事件/秘密标记扫描
    if cfg.espObjects and os.clock() >= State.objScanAt then
      State.objScanAt = os.clock() + 1.5
      pcall(scanObjectEsp)
    end

    updateStats()
  end
end)

-- 自动交互提示
task.spawn(function()
  while not S.stop do
    task.wait(0.3)
    if S.stop then break end
    if cfg.autoPrompt and typeof(fireproximityprompt) == "function" then
      local _, hum, hrp = getChar()
      if hum and hrp and hum.Health > 0 then
        for _, d in ipairs(workspace:GetDescendants()) do
          if d:IsA("ProximityPrompt") and d.Enabled and d.Parent then
            local pos
            if d.Parent:IsA("BasePart") then pos = d.Parent.Position
            elseif d.Parent:IsA("Attachment") then pos = d.Parent.WorldPosition end
            if pos then
              local dist = (pos - hrp.Position).Magnitude
              if dist <= math.max(d.MaxActivationDistance or 10, 12) + 3 then
                pcall(fireproximityprompt, d)
              end
            end
          end
        end
      end
    end
  end
end)

-- 角色重生处理
local function onCharacter(ch)
  State.safeAnchor = false
  State.manualAnchor = false
  task.wait(0.25)
  local hum = ch:FindFirstChildOfClass("Humanoid")
  local hrp = ch:FindFirstChild("HumanoidRootPart")
  if hum then
    State.lastSpeed = cfg.walkSpeed
    State.lastJump = cfg.jumpPower
    pcall(function()
      hum.WalkSpeed = cfg.walkSpeed
      hum.UseJumpPower = true
      hum.JumpPower = cfg.jumpPower
    end)
  end
  if cfg.fly then task.wait(0.1); startFly() end
  if hrp and LP:GetAttribute("Playing") == true then
    task.wait(0.4)
    local top, center = mapInfo()
    if hrp.Position.Y < top + 80 then
      State.roundSpawnPos = hrp.Position
    end
  end
  if cfg.autoSafe and LP:GetAttribute("Playing") == true then
    task.wait(1.0)
    if cfg.autoSafe and LP:GetAttribute("Playing") == true then safeHover() end
  end
end
addConn(LP.CharacterAdded:Connect(function(ch) task.spawn(onCharacter, ch) end))
if LP.Character then task.spawn(onCharacter, LP.Character) end

-- 回合状态监听：记录回合出生点 / 清理灾难
addConn(SR.Round:GetAttributeChangedSignal("Round_State"):Connect(function()
  local rs = SR.Round:GetAttribute("Round_State")
  if rs == "Prepare Map" then
    clearDisaster()
  elseif rs == "Start Round" then
    task.defer(function()
      task.wait(0.8)
      local _, hum, hrp = getChar()
      if hum and hrp and LP:GetAttribute("Playing") == true then
        local top = mapInfo()
        if hrp.Position.Y < top + 80 then State.roundSpawnPos = hrp.Position end
      end
    end)
  end
end))

-- 生命值异常时自动避灾（兜底）
addConn(LP:GetAttributeChangedSignal("Health"):Connect(function()
  if not cfg.autoSafe then return end
  local hp = tonumber(LP:GetAttribute("Health")) or 100
  if hp < 99 and hp > 0 and LP:GetAttribute("Playing") == true and not State.safeAnchor then
    safeHover()
  end
end))

-- ============================================================
-- 界面搭建（主页 5 张卡片，自上而下滚动）
-- ============================================================
-- 卡片 1：角色与移动
local cardChar = ui:card(ui.homeFrame, 340, 1, "charSection", "charTitle")
ui:slider(cardChar, 14, 54, 312, "walkSpeed", 16, 200, 1, function(v) return tostring(math.floor(v)) end, "slSpeed")
ui:slider(cardChar, 14, 92, 312, "jumpPower", 50, 400, 5, function(v) return tostring(math.floor(v)) end, "slJump")
ui:chip(cardChar, 14, 136, 98, "infJump", "chipInfJump")
ui:chip(cardChar, 121, 136, 98, "noclip", "chipNoclip")
ui:chip(cardChar, 228, 136, 98, "fly", "chipFly", function(v)
  if v then startFly() else stopFly() end
end)
ui:chip(cardChar, 14, 168, 98, "antiFall", "chipAntiFall")

-- 卡片 2：传送与坐标
local cardTp = ui:card(ui.homeFrame, 340, 2, "tpSection", "tpTitle")
ui:button(cardTp, 14, 54, 98, 28, "btnSpawn", true, tpSpawn)
ui:button(cardTp, 121, 54, 98, 28, "btnSky", false, tpSky)
ui:button(cardTp, 228, 54, 98, 28, "btnCenter", false, tpCenter)
ui:button(cardTp, 14, 90, 98, 28, "btnSave", false, savePos)
ui:button(cardTp, 121, 90, 98, 28, "btnReturn", false, returnPos)
ui:button(cardTp, 228, 90, 98, 28, "btnNext", false, nextTarget)
ui:button(cardTp, 14, 126, 312, 28, "btnTp", true, tpTarget)
statTarget = ui:stat(cardTp, 14, 160, "statTarget")

-- 卡片 3：透视与标记
local cardVis = ui:card(ui.homeFrame, 340, 3, "visSection", "visTitle")
ui:chip(cardVis, 14, 54, 150, "espPlayers", "chipEsp", function(v) setPlayerEsp(v) end)
ui:chip(cardVis, 174, 54, 150, "espObjects", "chipObjEsp", function(v) setObjectEsp(v) end)
statEsp = ui:stat(cardVis, 14, 94, "statEsp")
ui:button(cardVis, 14, 134, 150, 28, "btnClearEsp", false, clearAllEsp)

-- 卡片 4：自动与辅助
local cardAuto = ui:card(ui.homeFrame, 340, 4, "autoSection", "autoTitle")
ui:chip(cardAuto, 14, 54, 150, "autoSafe", "chipAutoSafe", function(v)
  if v then
    if LP:GetAttribute("Playing") == true then safeHover() end
  else
    if State.safeAnchor then safeRelease() end
  end
end)
ui:chip(cardAuto, 174, 54, 150, "autoVote", "chipAutoVote", function(v)
  State.votedStamp = nil
end)
statChoice = ui:stat(cardAuto, 14, 94, "statChoice")
ui:button(cardAuto, 14, 132, 150, 28, "btnVoteNext", false, function()
  local list = splitChoices()
  local maxIdx = math.max(#list, 1)
  cfg.voteIndex = (cfg.voteIndex % maxIdx) + 1
end)
ui:button(cardAuto, 174, 132, 150, 28, "btnVoteNow", true, function() fireVote() end)
ui:chip(cardAuto, 14, 168, 150, "autoPrompt", "chipAutoPrompt")

-- 卡片 5：对局信息
local cardInfo = ui:card(ui.homeFrame, 340, 5, "infoSection", "infoTitle")
local statMapLbl = ui:stat(cardInfo, 14, 52, "statMap")
statMap = statMapLbl
-- ui:stat 返回的是值 TextLabel；上面赋值直接用
local disasterStat = ui:stat(cardInfo, 180, 52, "statDisaster")
statDisaster = disasterStat
statAlive = ui:stat(cardInfo, 14, 106, "statAlive")
statHealth = ui:stat(cardInfo, 180, 106, "statHealth")
statState = ui:stat(cardInfo, 14, 160, "statState")

-- ============================================================
-- 会话清理 / 对外接口
-- ============================================================
local actions = {
  setFly = setFly, setPlayerEsp = setPlayerEsp, setObjectEsp = setObjectEsp,
  safeHover = safeHover, safeRelease = safeRelease, fireVote = fireVote,
  tpSpawn = tpSpawn, tpCenter = tpCenter, tpSky = tpSky,
  clearAllEsp = clearAllEsp, updateStats = updateStats,
}

S.cleanup = function()
  S.stop = true
  stopFly()
  for _, c in ipairs(S.conns) do pcall(function() c:Disconnect() end) end
  table.clear(S.conns)
  clearPlayerEsp()
  clearObjEsp()
  pcall(function() ui:destroy() end)
end
getgenv().__NDS_SESSION = S
getgenv().NDS_HUB = { ui = ui, cfg = cfg, state = State, actions = actions, session = S }

updateStats()
print("[NDS] AURA UI ready · place " .. tostring(game.PlaceId))
return true
