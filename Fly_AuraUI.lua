-- ============================================================
-- Fly_AuraUI.lua · 全游戏通用飞行面板（AURA UI 适配版）
-- 基于 AURA_UI.lua（顶栏 + 左侧导航 + 右侧纵向滚动卡片）
-- 作者：辞 · AURA v1.0
-- 单文件自包含：AURA UI 源码已内嵌，无需 readfile / 额外文件
--
-- 原飞行脚本功能全部保留并重写适配：
--   · 飞行总开关：禁用全部移动状态 + 冻结动画 + BodyGyro / BodyVelocity 镜头飞行
--   · 速度层数（原 + / - 按钮）：每层独立 Heartbeat 推进，可叠加
--   · 速度上限：原脚本固定 50，现改为滑条（20 ~ 200）
--   · 上升 / 下降：按住按钮持续垂直移动
--   · 重置状态 / 重生自动恢复：恢复 Humanoid 状态、动画与 PlatformStand
--   · PC 键盘 WASD / 方向键 + 移动端摇杆（Humanoid.MoveDirection）双输入
-- ============================================================

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local WS = game:GetService("Workspace")
local LP = Players.LocalPlayer

-- ---------- 清理上一轮会话 ----------
local oldSession = (getgenv and getgenv().__AURA_FLY_SESSION) or nil
if oldSession and type(oldSession.cleanup) == "function" then pcall(oldSession.cleanup) end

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
local C = AuraUI.colors

-- ---------- 配置与状态 ----------
local cfg = {
  fly = false,       -- 飞行总开关
  speeds = 1,        -- 速度层数（对应原脚本的 speeds）
  flySpeed = 50,     -- 飞行上限速度（对应原脚本 maxspeed）
}

local S = {
  stop = false,
  conns = {},
  flying = false,
  flyToken = 0,
  walkToken = 0,
  layersRunning = 0,
  curSpeed = 0,
  lift = 0,
  bg = nil,
  bv = nil,
  frozenTracks = {},
}

-- 原脚本用到的全部 Humanoid 状态
local MOVE_STATES = {
  Enum.HumanoidStateType.Climbing,
  Enum.HumanoidStateType.FallingDown,
  Enum.HumanoidStateType.Flying,
  Enum.HumanoidStateType.Freefall,
  Enum.HumanoidStateType.GettingUp,
  Enum.HumanoidStateType.Jumping,
  Enum.HumanoidStateType.Landed,
  Enum.HumanoidStateType.Physics,
  Enum.HumanoidStateType.PlatformStanding,
  Enum.HumanoidStateType.Ragdoll,
  Enum.HumanoidStateType.Running,
  Enum.HumanoidStateType.RunningNoPhysics,
  Enum.HumanoidStateType.Seated,
  Enum.HumanoidStateType.StrafingNoPhysics,
  Enum.HumanoidStateType.Swimming,
}

-- ---------- 文案 ----------
local strings = {
  zh = {
    flySection = "FLY · 飞行", flyTitle = "飞行控制",
    chipFly = "飞行总开关",
    chipHint = "点击开启或关闭飞行",
    slLayers = "速度层数", slFlySpeed = "飞行上限速度",
    flyHint = "开启后按 WASD / 方向键或摇杆沿镜头方向飞行；速度层数会叠加前推速度。",
    statState = "当前状态", statLayers = "速度层数",
    valFlying = "飞行中", valIdle = "待机",
    liftSection = "LIFT · 升降", liftTitle = "升降与恢复",
    btnUp = "上升", btnDown = "下降", btnReset = "重置状态",
    liftHint = "按住「上升 / 下降」持续垂直移动；重置会结束飞行并恢复角色状态。",
    statHeight = "当前高度", statRate = "飞行速率",
    notesText = "全游戏通用飞行 · 客户端面板\n作者：辞 · AURA v1.0",
  },
  en = {
    flySection = "FLY", flyTitle = "Fly Control",
    chipFly = "Fly Master",
    chipHint = "Tap to toggle flight",
    slLayers = "Speed Layers", slFlySpeed = "Max Fly Speed",
    flyHint = "Use WASD / arrows or the stick to fly with the camera; layers stack extra forward push.",
    statState = "State", statLayers = "Layers",
    valFlying = "Flying", valIdle = "Idle",
    liftSection = "LIFT", liftTitle = "Lift & Restore",
    btnUp = "Up", btnDown = "Down", btnReset = "Reset State",
    liftHint = "Hold Up / Down to move vertically; Reset stops flight and restores the character state.",
    statHeight = "Height", statRate = "Fly Speed",
    notesText = "Universal Fly · client panel\nAuthor: 辞 · AURA v1.0",
  },
}

-- 供 UI 回调使用的函数前向声明
local startFly, stopFly, startWalkLayers, startFlyLoop

local ui = AuraUI.new({
  version = "AURA v1.0 · 飞行",
  author = "辞",
  game = "全游戏通用",
  lang = "zh",
  width = 460,
  height = 340,
  config = cfg,
  strings = strings,
  name = "AuraFlyUI",
})

-- ============================================================
-- 角色工具
-- ============================================================
local function getChar()
  local ch = LP.Character
  if not ch then return nil end
  local hum = ch:FindFirstChildOfClass("Humanoid")
  local hrp = ch:FindFirstChild("HumanoidRootPart")
  return ch, hum, hrp
end

local function setStates(hum, enabled)
  if not hum then return end
  for _, st in ipairs(MOVE_STATES) do
    pcall(function() hum:SetStateEnabled(st, enabled) end)
  end
end

local function setAnimate(ch, disabled)
  if not ch then return end
  local anim = ch:FindFirstChild("Animate")
  if anim then pcall(function() anim.Disabled = disabled end) end
end

local function freezeTracks(hum)
  S.frozenTracks = {}
  if not hum then return end
  local ok, tracks = pcall(function()
    local animator = hum:FindFirstChildOfClass("Animator")
    if animator then return animator:GetPlayingAnimationTracks() end
    return hum:GetPlayingAnimationTracks()
  end)
  if ok and type(tracks) == "table" then
    for _, tr in ipairs(tracks) do
      pcall(function() tr:AdjustSpeed(0) end)
      table.insert(S.frozenTracks, tr)
    end
  end
end

local function restoreTracks()
  for _, tr in ipairs(S.frozenTracks or {}) do
    pcall(function() tr:AdjustSpeed(1) end)
  end
  S.frozenTracks = {}
end

local function resetHumanoid(hum)
  if not hum then return end
  setStates(hum, true)
  pcall(function() hum:ChangeState(Enum.HumanoidStateType.RunningNoPhysics) end)
  pcall(function() hum.PlatformStand = false end)
end

local function restoreCharState()
  local ch, hum = getChar()
  if ch and hum then
    resetHumanoid(hum)
    setAnimate(ch, false)
    restoreTracks()
  end
end

local function pickFlyPart(ch, hrp)
  if not ch then return hrp end
  local hum = ch:FindFirstChildOfClass("Humanoid")
  if hum and hum.RigType == Enum.HumanoidRigType.R6 then
    return ch:FindFirstChild("Torso") or hrp
  end
  return ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso") or hrp
end

-- 读取移动输入：PC 键盘优先，其次移动端摇杆（Humanoid.MoveDirection）
-- 返回 ctrl{f,b,l,r}（f/r 为正、b/l 为负，可直接代入原速度公式）与水平方向 dir
local function readInput(cam, hum)
  local kz, kx = 0, 0
  if UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.Up) then kz = kz + 1 end
  if UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.Down) then kz = kz - 1 end
  if UIS:IsKeyDown(Enum.KeyCode.D) or UIS:IsKeyDown(Enum.KeyCode.Right) then kx = kx + 1 end
  if UIS:IsKeyDown(Enum.KeyCode.A) or UIS:IsKeyDown(Enum.KeyCode.Left) then kx = kx - 1 end

  local camCF = cam.CFrame
  local look = camCF.LookVector
  local flatLook = Vector3.new(look.X, 0, look.Z)
  if flatLook.Magnitude < 0.01 then
    flatLook = Vector3.new(0, 0, -1)
  else
    flatLook = flatLook.Unit
  end
  local rv = camCF.RightVector
  local flatRight = Vector3.new(rv.X, 0, rv.Z)
  if flatRight.Magnitude < 0.01 then
    flatRight = Vector3.new(1, 0, 0)
  else
    flatRight = flatRight.Unit
  end

  if kz == 0 and kx == 0 and hum then
    local md = hum.MoveDirection
    if md.Magnitude > 0.05 then
      kz = md:Dot(flatLook)
      kx = md:Dot(flatRight)
    end
  end

  kz = math.clamp(kz, -1, 1)
  kx = math.clamp(kx, -1, 1)

  local ctrl = {
    f = math.max(kz, 0),
    b = math.min(kz, 0),
    l = math.min(kx, 0),
    r = math.max(kx, 0),
  }
  local dir = flatLook * kz + flatRight * kx
  return ctrl, dir
end

-- ============================================================
-- 飞行核心
-- ============================================================
startWalkLayers = function()
  S.walkToken = S.walkToken + 1
  local token = S.walkToken
  local layers = math.clamp(math.floor(tonumber(cfg.speeds) or 1), 1, 10)
  S.layersRunning = layers
  for _ = 1, layers do
    task.spawn(function()
      local hb = RunService.Heartbeat
      while S.flying and S.walkToken == token do
        local ch, hum = getChar()
        local cam = WS.CurrentCamera
        if not ch or not hum or hum.Health <= 0 or not cam then break end
        local _, dir = readInput(cam, hum)
        if dir.Magnitude > 0.05 then
          pcall(function() ch:TranslateBy(dir.Unit) end)
        end
        hb:Wait()
      end
    end)
  end
end

startFlyLoop = function()
  local ch, hum, hrp = getChar()
  if not (ch and hum and hrp) then
    stopFly(true)
    cfg.fly = false
    pcall(function() ui.chips.fly.refresh() end)
    return
  end
  local part = pickFlyPart(ch, hrp)
  if not part then
    stopFly(true)
    cfg.fly = false
    pcall(function() ui.chips.fly.refresh() end)
    return
  end

  S.flyToken = S.flyToken + 1
  local token = S.flyToken
  if S.bg then pcall(function() S.bg:Destroy() end) end
  if S.bv then pcall(function() S.bv:Destroy() end) end

  local bg = Instance.new("BodyGyro")
  bg.Name = "AURA_FlyGyro"
  bg.P = 9e4
  bg.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
  bg.CFrame = part.CFrame
  bg.Parent = part

  local bv = Instance.new("BodyVelocity")
  bv.Name = "AURA_FlyVelocity"
  bv.Velocity = Vector3.new(0, 0.1, 0)
  bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
  bv.Parent = part

  S.bg, S.bv = bg, bv

  task.spawn(function()
    local ctrl = { f = 0, b = 0, l = 0, r = 0 }
    local lastctrl = { f = 0, b = 0, l = 0, r = 0 }
    local speed = 0
    local rs = RunService

    while S.flying and S.flyToken == token do
      local ch2, hum2 = getChar()
      local cam = WS.CurrentCamera
      if not ch2 or not hum2 or hum2.Health <= 0 or not part.Parent or not cam then break end

      local maxspeed = math.max(tonumber(cfg.flySpeed) or 50, 1)
      ctrl = readInput(cam, hum2)
      local camCF = cam.CFrame
      local fsum = ctrl.f + ctrl.b
      local rsum = ctrl.l + ctrl.r

      if fsum ~= 0 or rsum ~= 0 then
        speed = speed + 0.5 + (speed / maxspeed)
        if speed > maxspeed then speed = maxspeed end
      elseif speed ~= 0 then
        speed = speed - 1
        if speed < 0 then speed = 0 end
      end

      if fsum ~= 0 or rsum ~= 0 then
        bv.Velocity = ((camCF.LookVector * fsum) + ((camCF * CFrame.new(rsum, fsum * 0.2, 0).Position) - camCF.Position)) * speed
        lastctrl = { f = ctrl.f, b = ctrl.b, l = ctrl.l, r = ctrl.r }
      elseif speed ~= 0 then
        local lf = lastctrl.f + lastctrl.b
        local lr = lastctrl.l + lastctrl.r
        bv.Velocity = ((camCF.LookVector * lf) + ((camCF * CFrame.new(lr, lf * 0.2, 0).Position) - camCF.Position)) * speed
      else
        bv.Velocity = Vector3.new(0, 0, 0)
      end

      bg.CFrame = camCF * CFrame.Angles(-math.rad(fsum * 50 * speed / maxspeed), 0, 0)
      S.curSpeed = speed

      rs.RenderStepped:Wait()
    end

    pcall(function() bg:Destroy() end)
    pcall(function() bv:Destroy() end)
    if S.bg == bg then S.bg = nil end
    if S.bv == bv then S.bv = nil end

    -- 角色死亡 / 部件丢失导致循环自行退出时，自动收回飞行状态
    if S.flying and S.flyToken == token then
      S.flying = false
      S.walkToken = S.walkToken + 1
      S.layersRunning = 0
      S.curSpeed = 0
      cfg.fly = false
      pcall(function() ui.chips.fly.refresh() end)
      local ch2, hum2 = getChar()
      if ch2 and hum2 then
        resetHumanoid(hum2)
        setAnimate(ch2, false)
        restoreTracks()
      end
    end
  end)
end

stopFly = function(restore)
  local wasFlying = S.flying
  S.flying = false
  S.flyToken = S.flyToken + 1
  S.walkToken = S.walkToken + 1
  S.layersRunning = 0
  S.curSpeed = 0
  if S.bg then pcall(function() S.bg:Destroy() end); S.bg = nil end
  if S.bv then pcall(function() S.bv:Destroy() end); S.bv = nil end
  if restore and wasFlying then
    restoreCharState()
  end
end

startFly = function()
  if S.flying then return end
  local ch, hum, hrp = getChar()
  if not (ch and hum and hrp and hum.Health > 0) then
    cfg.fly = false
    pcall(function() ui.chips.fly.refresh() end)
    return
  end

  S.flying = true
  S.curSpeed = 0

  -- 冻结动画
  setAnimate(ch, true)
  freezeTracks(hum)

  -- 关闭全部移动状态并进入游泳状态（与原脚本一致）
  setStates(hum, false)
  pcall(function() hum:ChangeState(Enum.HumanoidStateType.Swimming) end)
  pcall(function() hum.PlatformStand = true end)

  -- 速度层数推进 + 镜头飞行
  startWalkLayers()
  startFlyLoop()
end

-- ============================================================
-- 界面卡片
-- ============================================================
-- 卡片 1：飞行控制
local cardFly = ui:card(ui.homeFrame, 340, 1, "flySection", "flyTitle")
ui:chip(cardFly, 14, 52, 154, "fly", "chipFly", function(v)
  if v then startFly() else stopFly(true) end
end)
ui:label(cardFly, 176, 52, 150, 26, "chipHint", { Bold = false, Size = 9, Color = C.muted, Wrap = true })
ui:slider(cardFly, 14, 86, 146, "speeds", 1, 10, 1, function(v) return "x" .. math.floor(v) end, "slLayers")
ui:slider(cardFly, 180, 86, 146, "flySpeed", 20, 200, 5, function(v) return tostring(math.floor(v)) .. " st/s" end, "slFlySpeed")
ui:label(cardFly, 14, 128, 312, 26, "flyHint", { Bold = false, Size = 9, Color = C.muted, Wrap = true, Top = true })
local statState = ui:stat(cardFly, 14, 160, "statState")
local statLayers = ui:stat(cardFly, 176, 160, "statLayers")

-- 卡片 2：升降与恢复
local cardLift = ui:card(ui.homeFrame, 340, 2, "liftSection", "liftTitle")
local btnUp = ui:button(cardLift, 14, 56, 94, 34, "btnUp", false)
local btnDown = ui:button(cardLift, 114, 56, 94, 34, "btnDown", false)
local btnReset = ui:button(cardLift, 214, 56, 98, 34, "btnReset", true, function()
  cfg.fly = false
  pcall(function() ui.chips.fly.refresh() end)
  stopFly(false)
  S.lift = 0
  restoreCharState()
end)
ui:label(cardLift, 14, 100, 312, 26, "liftHint", { Bold = false, Size = 9, Color = C.muted, Wrap = true, Top = true })
local statHeight = ui:stat(cardLift, 14, 134, "statHeight")
local statRate = ui:stat(cardLift, 176, 134, "statRate")

-- ============================================================
-- 上升 / 下降：按住按钮持续移动
-- ============================================================
local function bindHold(btn, dir)
  local function press()
    S.lift = dir
  end
  local function release()
    if S.lift == dir then S.lift = 0 end
  end
  btn.MouseButton1Down:Connect(press)
  btn.MouseButton1Up:Connect(release)
  btn.MouseLeave:Connect(release)
  btn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch then press() end
  end)
  btn.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch then release() end
  end)
end

bindHold(btnUp, 1)
bindHold(btnDown, -1)

table.insert(S.conns, UIS.InputEnded:Connect(function(input)
  if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
    S.lift = 0
  end
end))

-- 升降推进循环（原脚本每帧 ±1 stud，这里按帧时间折算，保持 60 帧下手感一致）
table.insert(S.conns, RunService.RenderStepped:Connect(function(dt)
  if S.lift == 0 then return end
  local ch, hum, hrp = getChar()
  if not (ch and hum and hrp and hum.Health > 0) then
    S.lift = 0
    return
  end
  local delta = dt * 60 * S.lift
  pcall(function()
    hrp.CFrame = hrp.CFrame * CFrame.new(0, delta, 0)
  end)
end))

-- ============================================================
-- 重生恢复（对应原脚本 CharacterAdded 处理）
-- ============================================================
table.insert(S.conns, LP.CharacterAdded:Connect(function(ch)
  stopFly(false)
  cfg.fly = false
  S.lift = 0
  pcall(function() ui.chips.fly.refresh() end)
  task.spawn(function()
    task.wait(0.5)
    local hum = ch:FindFirstChildOfClass("Humanoid") or ch:WaitForChild("Humanoid", 5)
    if hum then resetHumanoid(hum) end
    setAnimate(ch, false)
  end)
end))

-- ============================================================
-- 状态同步 / 数据更新
-- ============================================================
task.spawn(function()
  while not S.stop do
    if cfg.fly ~= S.flying then
      if cfg.fly then
        pcall(startFly)
      else
        pcall(stopFly, true)
      end
    end
    if S.flying and tonumber(cfg.speeds) ~= S.layersRunning then
      pcall(startWalkLayers)
    end

    local _, _, hrp = getChar()
    if S.flying then
      statState.Text = ui:_t("valFlying")
    else
      statState.Text = ui:_t("valIdle")
    end
    statLayers.Text = "x" .. tostring(math.floor(tonumber(cfg.speeds) or 1))
    if hrp then
      statHeight.Text = string.format("%d studs", math.floor(hrp.Position.Y + 0.5))
    else
      statHeight.Text = "—"
    end
    local maxs = math.floor(tonumber(cfg.flySpeed) or 50)
    if S.flying then
      statRate.Text = string.format("%d / %d", math.floor(S.curSpeed + 0.5), maxs)
    else
      statRate.Text = "0 / " .. maxs
    end

    task.wait(0.12)
  end
end)

-- ============================================================
-- 会话清理
-- ============================================================
local function cleanupSession()
  S.stop = true
  cfg.fly = false
  pcall(function() ui.chips.fly.refresh() end)
  stopFly(false)
  S.lift = 0
  restoreCharState()
  for _, c in ipairs(S.conns) do pcall(function() c:Disconnect() end) end
  S.conns = {}
  pcall(function() ui:destroy() end)
end

if getgenv then getgenv().__AURA_FLY_SESSION = { cleanup = cleanupSession } end

return {
  ui = ui,
  state = S,
  cfg = cfg,
  statLabels = { state = statState, layers = statLayers, height = statHeight, rate = statRate },
  buttons = { up = btnUp, down = btnDown, reset = btnReset },
  cleanup = cleanupSession,
}
