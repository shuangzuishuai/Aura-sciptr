-- ============================================================
-- MM2_Hub.lua · Murder Mystery 2 (PlaceId 142823291) 身份透视面板
-- 界面：内置 AURA_UI（AURA v1.0，作者：辞）
-- 数据源：Remotes.Gameplay.RoundStart / PlayerDataChanged / GetCurrentPlayerData
--   RoundStart 事件第 2 个参数就是全服玩家身份表（Role / Dead / Killed / Perk …），
--   所以每局一开始即可实时知道谁是凶手、谁是警长、谁是平民。
-- 功能：角色 ESP（方框 / 名字 / 身份 / 距离 / 连线）、凶手高亮、实时身份播报与名单
-- 用法：用执行器直接运行本文件（单文件自包含）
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