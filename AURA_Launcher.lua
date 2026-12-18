-- ============================================================
-- AURA_Launcher.lua · AURA 执行最终脚本（启动选择页）
-- 作者：辞 · AURA v1.0
-- 单文件自包含：AURA UI 与四款付费游戏脚本源码全部内嵌，不依赖 readfile / 外部文件
--
-- 功能：
--   · 执行后显示「免费版 / 付费版」两个入口
--   · 免费版：在线拉取并执行
--     https://raw.githubusercontent.com/shuangzuishuai/Aura-sciptr/refs/heads/main/AURA_Hub_Free.lua
--     执行成功后自动关闭本启动页
--   · 付费版（白名单内测 Demo）：
--       1) 执行脚本前先检测白名单（WHITELIST，演示账号 PB_cyt）
--       2) 自动检测当前游戏（game.PlaceId）
--       3) 支持的游戏自动导入已内嵌脚本：
--            Blade Ball (13772394625) -> BladeBall_Hub
--            Natural Disaster Survival (189707) -> NDS_Hub
--            Murder Mystery 2 (142823291) -> MM2_Hub
--            Arsenal (286090429) -> Aura_bgc
--       4) 未支持的游戏 -> 自动跳转免费版
--     导入成功后自动关闭本启动页
-- ============================================================

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local LP = Players.LocalPlayer

local FREE_URL = "https://raw.githubusercontent.com/shuangzuishuai/Aura-sciptr/refs/heads/main/AURA_Hub_Free.lua"

-- ============================================================
-- 白名单（演示）：付费账号写在这里，大小写不敏感
-- ============================================================
local WHITELIST = {
  "PB_cyt",
}

-- ============================================================
-- 支持的游戏（自动检测用）与四款内嵌付费游戏脚本源码
-- ============================================================
local PAID_GAMES = {
  [13772394625] = { key = "bladeball", name = "Blade Ball", label = "BladeBall_Hub" },
  [189707] = { key = "nds", name = "Natural Disaster Survival", label = "NDS_Hub" },
  [142823291] = { key = "mm2", name = "Murder Mystery 2", label = "MM2_Hub" },
  [286090429] = { key = "arsenal", name = "Arsenal", label = "Aura_bgc" },
}

local PAID_SRC = {}
PAID_SRC.bladeball = [======[
-- ============================================================
-- BladeBall_Hub.lua · Blade Ball (PlaceId 13772394625) 辅助面板
-- 基于 AURA_UI.lua（顶栏 + 左侧导航 + 右侧纵向滚动卡片）
-- 单文件自包含：AURA UI 源码已内嵌，无需 readfile / 额外文件
-- ============================================================

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local WS = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")
local LP = Players.LocalPlayer

local Remotes = RS:WaitForChild("Remotes", 15)
local ParryAttempt = Remotes and Remotes:FindFirstChild("ParryAttempt")
local DrawingLib = (getgenv and getgenv().Drawing) or Drawing

-- ---------- 清理上一轮会话 ----------
local oldSession = getgenv and getgenv().__BB_SESSION
if oldSession and oldSession.cleanup then pcall(oldSession.cleanup) end

local S = { stop = false, conns = {}, espSets = {}, ballSets = {} }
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
local C = AuraUI.colors

-- ---------- 配置 ----------
local cfg = {
  walkSpeed = 36, jumpPower = 50,
  infJump = false, noclip = false, fly = false, antiFall = false,
  espPlayers = false, espBall = false,
  autoParry = false,
  parryExtra = 0.15, -- 隐藏参数：招架提前量补偿(秒)
}
local State = {
  safeAnchor = false, savedCFrame = nil,
  targetPlayer = nil, targetList = {},
  lastSpeed = 36, lastJump = 50,
  parryCount = 0, lastParryAt = 0,
  espVisible = 0, ballVisible = 0,
}

-- ---------- 穿墙 hook（Blade Ball 每帧会重置 HRP.CanCollide） ----------
local installNoclipHook, removeNoclipHook
do
  installNoclipHook = function()
    if S.noclipHook then return end
    local ok, mt = pcall(function() return getrawmetatable(game) end)
    if not ok or not mt then return end
    local oldNewIndex = mt.__newindex
    if type(oldNewIndex) ~= "function" then return end
    local wrap = function(self, key, value)
      if key == "CanCollide" and value == true and (cfg.noclip or cfg.fly) and typeof(self) == "Instance" then
        local ch = LP.Character
        if ch and self:IsA("BasePart") and (self == ch or self:IsDescendantOf(ch)) then
          return oldNewIndex(self, key, false)
        end
      end
      return oldNewIndex(self, key, value)
    end
    local nc = (type(newcclosure) == "function") and newcclosure(wrap) or wrap
    if type(setreadonly) == "function" then pcall(setreadonly, mt, false) end
    mt.__newindex = nc
    if type(setreadonly) == "function" then pcall(setreadonly, mt, true) end
    S.noclipHook = nc
    S.mt = mt
    S.oldNewIndex = oldNewIndex
  end
  removeNoclipHook = function()
    if not S.noclipHook or not S.mt then return end
    if S.mt.__newindex == S.noclipHook then
      if type(setreadonly) == "function" then pcall(setreadonly, S.mt, false) end
      S.mt.__newindex = S.oldNewIndex
      if type(setreadonly) == "function" then pcall(setreadonly, S.mt, true) end
    end
    S.noclipHook = nil
    S.mt = nil
    S.oldNewIndex = nil
  end
end

-- ---------- 文案 ----------
local strings = {
  zh = {
    charSection = "CHARACTER · 角色", charTitle = "角色与移动",
    slSpeed = "移动速度", slJump = "跳跃力",
    chipInfJump = "无限跳跃", chipNoclip = "穿墙", chipFly = "飞行", chipAntiFall = "防跌落",
    tpSection = "TELEPORT · 传送", tpTitle = "传送与坐标",
    btnSpawn = "回出生点", btnSky = "地图高空", btnCenter = "地图中心",
    btnSave = "保存位置", btnReturn = "回到位置", btnNext = "下一个玩家", btnTp = "传送到目标",
    statTarget = "当前目标",
    visSection = "VISUAL · 视觉", visTitle = "透视与追踪",
    chipEsp = "玩家透视", chipBall = "球体追踪", statEsp = "已追踪",
    btnClearEsp = "清除全部标记",
    visHint = "球体追踪显示距离/速度/目标；来球威胁时变红并画线。",
    autoSection = "AUTO · 自动", autoTitle = "自动 Blade",
    chipAutoBlade = "自动 Blade",
    autoHint = "开启后自动根据球路与网络延迟模拟格挡键，只对锁定你的来球生效。",
    infoSection = "INFO · 状态", infoTitle = "对局信息",
    statMap = "当前地图", statMode = "模式", statAlive = "存活玩家",
    statBall = "最近球", statState = "自身状态", statHealth = "生命值",
    notesText = "Blade Ball · 客户端辅助面板\n作者：辞 · AURA v1.0",
  },
  en = {
    charSection = "CHARACTER", charTitle = "Character & Movement",
    slSpeed = "Walk Speed", slJump = "Jump Power",
    chipInfJump = "Inf Jump", chipNoclip = "Noclip", chipFly = "Fly", chipAntiFall = "Anti Fall",
    tpSection = "TELEPORT", tpTitle = "Teleport & Waypoints",
    btnSpawn = "Spawn", btnSky = "Map Sky", btnCenter = "Map Center",
    btnSave = "Save Pos", btnReturn = "Go Back", btnNext = "Next Player", btnTp = "Teleport To Target",
    statTarget = "Target",
    visSection = "VISUAL", visTitle = "ESP & Tracking",
    chipEsp = "Player ESP", chipBall = "Ball ESP", statEsp = "Tracked",
    btnClearEsp = "Clear All ESP",
    visHint = "Ball ESP shows distance/speed/target; turns red when the ball is a threat.",
    autoSection = "AUTO", autoTitle = "Auto Blade",
    chipAutoBlade = "Auto Blade",
    autoHint = "Simulates your Block key from ball trajectory and ping; only reacts to balls targeting you.",
    infoSection = "INFO", infoTitle = "Match Info",
    statMap = "Map", statMode = "Mode", statAlive = "Alive",
    statBall = "Nearest Ball", statState = "State", statHealth = "Health",
    notesText = "Blade Ball · client helper\nAuthor: 辞 · AURA v1.0",
  },
}

local ui = AuraUI.new({
  version = "AURA v1.0",
  author = "辞",
  game = "Blade Ball",
  lang = "zh",
  width = 460,
  height = 340,
  config = cfg,
  strings = strings,
  name = "BladeBall_AuraUI",
})

-- ============================================================
-- 通用工具
-- ============================================================
local function getChar()
  local ch = LP.Character
  if not ch then return nil end
  return ch, ch:FindFirstChildOfClass("Humanoid"), ch:FindFirstChild("HumanoidRootPart")
end

local function getParryRange()
  local pr = WS:GetAttribute("PARRY_RANGE")
  return (type(pr) == "number" and pr or 10) + 4
end

local function getRealBalls()
  local out = {}
  local folder = WS:FindFirstChild("Balls")
  if not folder then return out end
  for _, b in ipairs(folder:GetChildren()) do
    if b:IsA("BasePart") and b:GetAttribute("realBall") ~= false then
      out[#out + 1] = b
    end
  end
  return out
end

local function ballInfo(ball, myPos)
  local p = ball.Position
  local v = ball.AssemblyLinearVelocity
  local r = myPos - p
  local dist = r.Magnitude
  local speed = v.Magnitude
  local vv = v:Dot(v)
  local tHit = vv > 1 and r:Dot(v) / vv or -1
  local closest = vv > 1 and (p + v * math.max(tHit, 0)) or p
  local dmin = (closest - myPos).Magnitude
  local target = ball:GetAttribute("target")
  local mine = target == LP.Name
  local approaching = vv > 1 and tHit >= -0.05 and dmin <= getParryRange() + 1
  return { pos = p, vel = v, dist = dist, speed = speed, tHit = tHit, dmin = dmin,
           target = target, mine = mine, approaching = approaching }
end

local function teleportCF(cf)
  local ch, hum, hrp = getChar()
  if not hrp then return end
  State.safeAnchor = false
  hrp.Anchored = false
  hrp.CFrame = cf
  pcall(function() hrp.AssemblyLinearVelocity = Vector3.zero end)
end

local function teleportPos(pos)
  teleportCF(CFrame.new(pos))
end

local function spawnPos()
  local sp = WS:FindFirstChild("Spawn")
  if sp then
    local sl = sp:FindFirstChildWhichIsA("SpawnLocation", true)
    if sl then return sl.Position + Vector3.new(0, 4, 0) end
    local ok, cf, size = pcall(function() return sp:GetBoundingBox() end)
    if ok and cf and size then return cf.Position + Vector3.new(0, size.Y / 2 + 5, 0) end
  end
  local _, _, hrp = getChar()
  return hrp and hrp.Position or Vector3.new(0, 50, 0)
end

local function mapBox()
  local map = WS:FindFirstChild("Map")
  if map then
    local ok, cf, size = pcall(function() return map:GetBoundingBox() end)
    if ok and cf and size then return cf.Position, size end
  end
  local _, _, hrp = getChar()
  local p = hrp and hrp.Position or Vector3.new(0, 50, 0)
  return p, Vector3.new(100, 20, 100)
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
  if hrp then teleportCF(hrp.CFrame * CFrame.new(0, 0, 4)) end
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
    local cam = WS.CurrentCamera
    if not cam then return end
    local look = cam.CFrame.LookVector
    local right = cam.CFrame.RightVector
    local forward = Vector3.new(look.X, 0, look.Z)
    if forward.Magnitude < 0.01 then forward = Vector3.new(0, 0, -1) end
    forward = forward.Unit
    local r = Vector3.new(right.X, 0, right.Z)
    if r.Magnitude < 0.01 then r = Vector3.new(1, 0, 0) end
    r = r.Unit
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

local lastInfJumpAt = 0
addConn(UIS.JumpRequest:Connect(function()
  if not cfg.infJump then return end
  local now = os.clock()
  if now - lastInfJumpAt < 0.10 then return end
  lastInfJumpAt = now
  local _, hum = getChar()
  if hum and hum.Health > 0 then
    task.defer(function()
      pcall(function()
        if hum.Parent and hum.Health > 0 then
          hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
      end)
    end)
  end
end))

-- ============================================================
-- 2. 传送
-- ============================================================
local function tpSpawn()
  teleportPos(spawnPos())
end

local function tpCenter()
  local center, size = mapBox()
  teleportPos(center + Vector3.new(0, size.Y / 2 + 8, 0))
end

local function tpSky()
  local center, size = mapBox()
  teleportPos(center + Vector3.new(0, size.Y / 2 + 150, 0))
end

local function savePos()
  local _, _, hrp = getChar()
  if hrp then State.savedCFrame = hrp.CFrame end
end

local function returnPos()
  if State.savedCFrame then teleportCF(State.savedCFrame) end
end

-- ============================================================
-- 3. Drawing 工具
-- ============================================================
local function newDrawing(class, props)
  if not DrawingLib then return nil end
  local ok, obj = pcall(function() return DrawingLib.new(class) end)
  if not ok or not obj then return nil end
  for k, v in pairs(props or {}) do pcall(function() obj[k] = v end) end
  return obj
end

local function destroySet(set)
  if not set then return end
  for _, key in ipairs({ "box", "name", "sub", "hpBg", "hpFg", "line", "label" }) do
    if set[key] then pcall(function() set[key]:Remove() end); set[key] = nil end
  end
end

local function hidePlayerSet(set)
  if not set then return end
  for _, key in ipairs({ "box", "name", "sub", "hpBg", "hpFg" }) do
    if set[key] then pcall(function() set[key].Visible = false end) end
  end
end

local function hideBallSet(set)
  if not set then return end
  for _, key in ipairs({ "box", "label", "line" }) do
    if set[key] then pcall(function() set[key].Visible = false end) end
  end
end

local function ensurePlayerSet(p)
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

local function clearPlayerEsp()
  for p, set in pairs(S.espSets) do
    destroySet(set)
    S.espSets[p] = nil
  end
  State.espVisible = 0
end

local function ensureBallSet(ball)
  local set = S.ballSets[ball]
  if set then return set end
  set = {}
  set.box = newDrawing("Square", { Filled = false, Thickness = 1.5, Color = Color3.fromRGB(20, 22, 26), Visible = false })
  set.label = newDrawing("Text", { Size = 12, Center = true, Color = Color3.fromRGB(20, 22, 26), Visible = false, Font = 2 })
  set.line = newDrawing("Line", { Thickness = 1.5, Color = Color3.fromRGB(20, 22, 26), Visible = false })
  pcall(function() set.label.Outline = true; set.label.OutlineColor = Color3.fromRGB(246, 245, 241) end)
  S.ballSets[ball] = set
  return set
end

local function clearBallEsp()
  for ball, set in pairs(S.ballSets) do
    destroySet(set)
    S.ballSets[ball] = nil
  end
  State.ballVisible = 0
end

local function clearAllEsp()
  cfg.espPlayers = false
  cfg.espBall = false
  if ui.chips then
    if ui.chips.espPlayers then ui.chips.espPlayers.refresh() end
    if ui.chips.espBall then ui.chips.espBall.refresh() end
  end
  clearPlayerEsp()
  clearBallEsp()
end

-- ============================================================
-- 4. 渲染循环：玩家 / 球体 ESP
-- ============================================================
addConn(RunService.RenderStepped:Connect(function()
  if S.stop then return end
  local cam = WS.CurrentCamera
  local ch, hum, hrp = getChar()
  local myPos = hrp and hrp.Position or Vector3.zero

  -- 玩家透视
  if cfg.espPlayers and cam then
    local seen, count = {}, 0
    local vp = cam.ViewportSize
    for _, p in ipairs(Players:GetPlayers()) do
      if p ~= LP and p.Character then
        local h2 = p.Character:FindFirstChildOfClass("Humanoid")
        local hrp2 = p.Character:FindFirstChild("HumanoidRootPart")
        if h2 and hrp2 and h2.Health > 0 then
          local cf, size
          local ok = pcall(function() cf, size = p.Character:GetBoundingBox() end)
          if not ok or not cf then cf = hrp2.CFrame; size = Vector3.new(3, 5, 1) end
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
            local set = ensurePlayerSet(p)
            seen[p] = true
            count += 1
            local frac = math.clamp(h2.Health / math.max(h2.MaxHealth, 1), 0, 1)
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
              set.sub.Text = string.format("%dm · %d%%", math.floor((hrp2.Position - myPos).Magnitude), math.floor(frac * 100))
              set.sub.Position = Vector2.new(cx, y + h + 3)
            end
          end
        end
      end
    end
    for p, set in pairs(S.espSets) do
      if not seen[p] then hidePlayerSet(set) end
    end
    State.espVisible = count
  else
    for _, set in pairs(S.espSets) do hidePlayerSet(set) end
    State.espVisible = 0
  end

  -- 球体追踪
  local seen, bcount = {}, 0
  if cfg.espBall and cam and hrp then
    local vp = cam.ViewportSize
    local myX, myY, myOn = cam:WorldToViewportPoint(myPos)
    local center = Vector2.new(vp.X / 2, vp.Y / 2)
    for _, ball in ipairs(getRealBalls()) do
      local info = ballInfo(ball, myPos)
      local set = ensureBallSet(ball)
      seen[ball] = true
      bcount += 1
      local sx, sy, on = cam:WorldToViewportPoint(info.pos)
      local onScreen = on and sx >= 0 and sy >= 0 and sx <= vp.X and sy <= vp.Y
      local threat = info.mine or info.approaching
      local color = threat and C.red or C.dark
      local tgt = info.target
      if tgt == nil or tgt == "" then tgt = "-" end
      local tgtText = (tgt == LP.Name) and (ui.state.lang == "zh" and "你" or "YOU") or tostring(tgt)
      if onScreen then
        local sz = math.clamp(1100 / math.max(info.dist, 1), 10, 90)
        local x, y = sx - sz / 2, sy - sz / 2
        if set.box then
          set.box.Visible = true
          set.box.Position = Vector2.new(x, y)
          set.box.Size = Vector2.new(sz, sz)
          set.box.Color = color
        end
        if set.line then
          if myOn and (Vector2.new(myX, myY) - Vector2.new(sx, sy)).Magnitude > 6 then
            set.line.Visible = true
            set.line.From = Vector2.new(sx, sy)
            set.line.To = Vector2.new(myX, myY)
            set.line.Color = threat and C.red or C.mint
            set.line.Transparency = threat and 0.3 or 0.7
          else
            set.line.Visible = false
          end
        end
        if set.label then
          set.label.Visible = true
          set.label.Position = Vector2.new(sx, y - 12)
          set.label.Color = color
          set.label.Text = string.format("%s · %.0fm · %.0f", tgtText, info.dist, info.speed)
        end
      else
        if set.box then set.box.Visible = false end
        local rel = cam.CFrame:PointToObjectSpace(info.pos)
        local dir = Vector2.new(rel.X, -rel.Y)
        if rel.Z > 0 then dir = -dir end
        if dir.Magnitude < 0.001 then dir = Vector2.new(0, -1) end
        dir = dir.Unit
        if set.line then
          set.line.Visible = true
          set.line.From = center + dir * 56
          set.line.To = center + dir * 96
          set.line.Color = threat and C.red or C.mint
          set.line.Transparency = 0.1
        end
        if set.label then
          set.label.Visible = true
          set.label.Position = center + dir * 118
          set.label.Color = threat and C.red or C.dark
          set.label.Text = string.format("◎ %.0fm", info.dist)
        end
      end
    end
  end
  for ball, set in pairs(S.ballSets) do
    if not seen[ball] then hideBallSet(set) end
  end
  State.ballVisible = bcount

  if cfg.noclip or cfg.fly then refreshCollide() end
end))

-- ============================================================
-- 5. 自动 Blade（模拟游戏当前格挡键；Blade Ball 的招架走真实输入链路）
-- ============================================================
local VIM = game:GetService("VirtualInputManager")
local Stats = game:GetService("Stats")

local function currentPingMs()
  local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
  v = ok and tonumber(v) or nil
  if not v or v <= 0 or v > 1000 then return 120 end
  return v
end

local cachedBlockBind, cachedBlockBindAt = nil, 0
local function getBlockBind()
  if cachedBlockBind and os.clock() - cachedBlockBindAt < 5 then return cachedBlockBind end
  local result = "MouseButton1"
  local ok, sc = pcall(require, RS.Controllers.SettingsController)
  if ok and type(sc) == "table" then
    local okb, b = pcall(function() return sc:GetBinds("Block") end)
    if okb and type(b) == "table" then
      for _, key in ipairs({ "Bind1", "Bind2", "Bind3" }) do
        local v = b[key]
        if type(v) == "string" and v ~= "" then result = v; break end
      end
    end
  end
  cachedBlockBind, cachedBlockBindAt = result, os.clock()
  return result
end

local function pickClickPoint()
  local cam = WS.CurrentCamera
  local vp = cam and cam.ViewportSize or Vector2.new(1920, 1080)
  local cands = { { 0.5, 0.45 }, { 0.3, 0.4 }, { 0.7, 0.4 }, { 0.3, 0.6 }, { 0.7, 0.6 }, { 0.5, 0.65 } }
  local win = ui.window
  local wpos, wsize
  if win and win.Visible then
    wpos, wsize = win.AbsolutePosition, win.AbsoluteSize
  end
  for _, c in ipairs(cands) do
    local x, y = vp.X * c[1], vp.Y * c[2]
    local inside = false
    if wpos and wsize then
      if x >= wpos.X and x <= wpos.X + wsize.X and y >= wpos.Y and y <= wpos.Y + wsize.Y then inside = true end
    end
    if not inside then return math.floor(x), math.floor(y) end
  end
  return math.floor(vp.X * 0.5), math.floor(vp.Y * 0.45)
end

-- ---------- 移动端（安卓）格挡按钮触发 ----------
local function isMobileDevice()
  local dev = LP:GetAttribute("Device")
  if dev == "Mobile" then return true end
  if dev == "Desktop" then return false end
  local ok, touch = pcall(function() return UIS.TouchEnabled and not UIS.KeyboardEnabled end)
  return ok and touch == true
end

local function fireGuiSignal(sig)
  if sig == nil then return false end
  if type(firesignal) == "function" then
    local ok = pcall(firesignal, sig)
    if ok then return true end
  end
  local okc, conns = pcall(function() return getconnections(sig) end)
  if okc and type(conns) == "table" then
    local n = 0
    for _, c in ipairs(conns) do
      local fn = c and c.Function
      if type(fn) == "function" then
        n += 1
        task.defer(function() pcall(fn) end)
      end
    end
    return n > 0
  end
  return false
end

local cachedBlockBtn, cachedBlockBtnAt = nil, 0
local function findMobileBlockButton()
  if cachedBlockBtn and cachedBlockBtn.Parent and os.clock() - cachedBlockBtnAt < 3 then
    return cachedBlockBtn
  end
  local picked, fallback
  local ok, tagged = pcall(function() return CollectionService:GetTagged("BlockButton") end)
  if ok and type(tagged) == "table" then
    for _, b in ipairs(tagged) do
      if typeof(b) == "Instance" and b:IsA("GuiButton") then
        local vis = false
        pcall(function() vis = b.Visible end)
        if vis then
          if b.Name == "Block" then picked = b; break end
          if not fallback then fallback = b end
        end
      end
    end
    if not picked then picked = fallback end
  end
  if not picked then
    local pg = LP:FindFirstChild("PlayerGui")
    if pg then
      for _, d in ipairs(pg:GetDescendants()) do
        if d:IsA("GuiButton") and d.Name == "Block" then
          local vis = false
          pcall(function() vis = d.Visible end)
          if vis then picked = d; break end
        end
      end
    end
  end
  cachedBlockBtn, cachedBlockBtnAt = picked, os.clock()
  return picked
end

local function sendBlockInput()
  local ok = pcall(function()
    if isMobileDevice() then
      local btn = findMobileBlockButton()
      if btn then
        -- SwordsController 移动端监听 BlockButton 的 MouseButton1Down / Up
        fireGuiSignal(btn.MouseButton1Down)
        task.delay(0.05, function()
          pcall(function() fireGuiSignal(btn.MouseButton1Up) end)
        end)
        return
      end
      -- 未找到按钮时退回下面的模拟输入（部分安卓环境可响应鼠标事件）
    end
    local bind = getBlockBind()
    if bind == "MouseButton1" or bind == "MouseButton2" then
      local button = (bind == "MouseButton2") and 1 or 0
      local x, y = pickClickPoint()
      VIM:SendMouseButtonEvent(x, y, button, true, game, 1)
      task.delay(0.05, function()
        pcall(function() VIM:SendMouseButtonEvent(x, y, button, false, game, 1) end)
      end)
    else
      local kc = Enum.KeyCode[bind]
      if kc then
        VIM:SendKeyEvent(true, kc, false, game)
        task.delay(0.05, function()
          pcall(function() VIM:SendKeyEvent(false, kc, false, game) end)
        end)
      end
    end
  end)
  if ok then State.parryCount += 1 end
  State.lastParryAt = os.clock()
  return ok
end

local performParry = sendBlockInput

addConn(RunService.Heartbeat:Connect(function()
  if S.stop or not cfg.autoParry then return end
  local ch, hum, hrp = getChar()
  if not (ch and hum and hrp and hum.Health > 0 and ch.Parent == WS.Alive) then return end
  local now = os.clock()
  if now - State.lastParryAt < 0.25 then return end
  local balls = getRealBalls()
  if #balls == 0 then return end
  local myPos = hrp.Position
  local ping = currentPingMs()
  local range = getParryRange()
  for _, ball in ipairs(balls) do
    local target = ball:GetAttribute("target")
    local p = ball.Position
    local v = ball.AssemblyLinearVelocity
    local speed = v.Magnitude
    local r = myPos - p
    local vv = v:Dot(v)
    if vv > 1 and speed > 1 then
      local tHit = r:Dot(v) / vv
      local closest = p + v * math.max(tHit, 0)
      local dmin = (closest - myPos).Magnitude
      local lead = ping / 1000 + (cfg.parryExtra or 0.15) + math.clamp(6 / speed, 0.015, 0.2)
      local threat = (target == LP.Name and dmin <= range + 0.5) or dmin <= 3.5
      if threat and tHit >= 0.02 and tHit <= lead then
        sendBlockInput()
        local ballRef = ball
        task.delay(0.12, function()
          if S.stop or not cfg.autoParry then return end
          local ch2, hum2, hrp2 = getChar()
          if not (ch2 and hum2 and hrp2 and hum2.Health > 0 and ch2.Parent == WS.Alive) then return end
          if ballRef.Parent ~= WS.Balls or ballRef:GetAttribute("realBall") == false then return end
          local p2 = ballRef.Position
          local v2 = ballRef.AssemblyLinearVelocity
          local r2 = hrp2.Position - p2
          local vv2 = v2:Dot(v2)
          if vv2 > 1 and r2:Dot(v2) > 0 then
            local t2 = r2:Dot(v2) / vv2
            local dmin2 = (p2 + v2 * math.max(t2, 0) - hrp2.Position).Magnitude
            local target2 = ballRef:GetAttribute("target")
            local threat2 = (target2 == LP.Name and dmin2 <= getParryRange() + 0.5) or dmin2 <= 3.5
            if threat2 and t2 >= 0.04 then
              sendBlockInput()
            end
          end
        end)
        break
      end
    end
  end
end))

-- ============================================================
-- 6. 主循环：数值 / 防跌落 / 状态
-- ============================================================
local statTarget, statEsp, statMap, statMode, statAlive, statBall, statState, statHealth

local function updateStats()
  refreshTargets()
  if statTarget then
    statTarget.Text = State.targetPlayer and State.targetPlayer.Name or "—"
  end
  if statEsp then
    if ui.state.lang == "zh" then
      statEsp.Text = string.format("%d 人 · %d 球", State.espVisible, State.ballVisible)
    else
      statEsp.Text = string.format("%d players · %d balls", State.espVisible, State.ballVisible)
    end
  end

  local ch, hum, hrp = getChar()
  local myPos = hrp and hrp.Position or nil
  local nearest = nil
  if myPos then
    for _, ball in ipairs(getRealBalls()) do
      local info = ballInfo(ball, myPos)
      if not nearest or info.dist < nearest.dist then nearest = info end
    end
  end
  if statBall then
    if nearest then
      local tgt = nearest.target
      if tgt == nil or tgt == "" then tgt = "-" end
      if tgt == LP.Name then tgt = (ui.state.lang == "zh" and "你" or "YOU") end
      statBall.Text = string.format("%.0fm · %.0f · %s", nearest.dist, nearest.speed, tostring(tgt))
    else
      statBall.Text = "—"
    end
  end
  if statMap then statMap.Text = tostring(WS:GetAttribute("CurrentlySelectedMap") or "—") end
  if statMode then statMode.Text = tostring(WS:GetAttribute("CurrentlySelectedMode") or "—") end
  if statAlive then statAlive.Text = tostring(#WS.Alive:GetChildren()) end
  if statState then
    local alive = ch ~= nil and ch.Parent == WS.Alive and hum ~= nil and hum.Health > 0
    if ui.state.lang == "zh" then
      statState.Text = alive and "存活" or (ch and ch.Parent == WS.Dead and "阵亡/观战" or "大厅")
    else
      statState.Text = alive and "Alive" or (ch and ch.Parent == WS.Dead and "Dead/Spectate" or "Lobby")
    end
  end
  if statHealth then
    statHealth.Text = hum and string.format("%d / 100", math.floor(hum.Health)) or "—"
  end
  pcall(function() ui:refreshStatus() end)
end

task.spawn(function()
  while not S.stop do
    task.wait(0.4)
    if S.stop then break end
    local ch, hum, hrp = getChar()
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
    if cfg.antiFall and hrp and hum and hum.Health > 0 and hrp.Position.Y < -80 then
      local p = State.savedCFrame and State.savedCFrame.Position or spawnPos()
      teleportPos(p)
    end
    updateStats()
  end
end)

-- 角色重生处理
local function onCharacter(ch)
  State.safeAnchor = false
  task.wait(0.25)
  local hum = ch:FindFirstChildOfClass("Humanoid")
  if hum then
    State.lastSpeed = cfg.walkSpeed
    State.lastJump = cfg.jumpPower
    pcall(function()
      hum.WalkSpeed = cfg.walkSpeed
      hum.UseJumpPower = true
      hum.JumpPower = cfg.jumpPower
    end)
  end
  if cfg.fly then
    task.wait(0.1)
    startFly()
  end
end
addConn(LP.CharacterAdded:Connect(function(ch) task.spawn(onCharacter, ch) end))
if LP.Character then task.spawn(onCharacter, LP.Character) end
installNoclipHook()

-- ============================================================
-- 7. 界面卡片
-- ============================================================
-- 卡片 1：自动 Blade（主要功能，置顶）
local cardAuto = ui:card(ui.homeFrame, 340, 1, "autoSection", "autoTitle")
ui:chip(cardAuto, 14, 54, 312, "autoParry", "chipAutoBlade")
ui:label(cardAuto, 14, 92, 312, 44, "autoHint", { Bold = false, Size = 9, Color = C.muted, Wrap = true, Top = true })

-- 卡片 2：角色与移动
local cardChar = ui:card(ui.homeFrame, 340, 2, "charSection", "charTitle")
ui:slider(cardChar, 14, 54, 312, "walkSpeed", 16, 120, 1, function(v) return tostring(math.floor(v)) end, "slSpeed")
ui:slider(cardChar, 14, 92, 312, "jumpPower", 50, 200, 5, function(v) return tostring(math.floor(v)) end, "slJump")
ui:chip(cardChar, 14, 136, 98, "infJump", "chipInfJump")
ui:chip(cardChar, 121, 136, 98, "noclip", "chipNoclip")
ui:chip(cardChar, 228, 136, 98, "fly", "chipFly", function(v)
  if v then startFly() else stopFly() end
end)
ui:chip(cardChar, 14, 168, 98, "antiFall", "chipAntiFall")

-- 卡片 3：传送与坐标
local cardTp = ui:card(ui.homeFrame, 340, 3, "tpSection", "tpTitle")
ui:button(cardTp, 14, 54, 98, 28, "btnSpawn", true, tpSpawn)
ui:button(cardTp, 121, 54, 98, 28, "btnSky", false, tpSky)
ui:button(cardTp, 228, 54, 98, 28, "btnCenter", false, tpCenter)
ui:button(cardTp, 14, 90, 98, 28, "btnSave", false, savePos)
ui:button(cardTp, 121, 90, 98, 28, "btnReturn", false, returnPos)
ui:button(cardTp, 228, 90, 98, 28, "btnNext", false, nextTarget)
ui:button(cardTp, 14, 126, 312, 28, "btnTp", true, tpTarget)
statTarget = ui:stat(cardTp, 14, 160, "statTarget")

-- 卡片 4：透视与追踪
local cardVis = ui:card(ui.homeFrame, 340, 4, "visSection", "visTitle")
ui:chip(cardVis, 14, 54, 150, "espPlayers", "chipEsp")
ui:chip(cardVis, 174, 54, 150, "espBall", "chipBall")
statEsp = ui:stat(cardVis, 14, 94, "statEsp")
ui:button(cardVis, 14, 134, 150, 28, "btnClearEsp", false, clearAllEsp)
ui:label(cardVis, 174, 130, 152, 40, "visHint", { Bold = false, Size = 9, Color = C.muted, Wrap = true, Top = true })

-- 卡片 5：对局信息
local cardInfo = ui:card(ui.homeFrame, 340, 5, "infoSection", "infoTitle")
statMap = ui:stat(cardInfo, 14, 52, "statMap")
statMode = ui:stat(cardInfo, 180, 52, "statMode")
statAlive = ui:stat(cardInfo, 14, 104, "statAlive")
statBall = ui:stat(cardInfo, 180, 104, "statBall")
statState = ui:stat(cardInfo, 14, 156, "statState")
statHealth = ui:stat(cardInfo, 180, 156, "statHealth")

-- ============================================================
-- 8. 会话清理 / 对外接口
-- ============================================================
local actions = {
  setFly = setFly, tpSpawn = tpSpawn, tpCenter = tpCenter, tpSky = tpSky,
  savePos = savePos, returnPos = returnPos, nextTarget = nextTarget, tpTarget = tpTarget,
  clearAllEsp = clearAllEsp, updateStats = updateStats,
  performParry = performParry, sendBlockInput = sendBlockInput, getBlockBind = getBlockBind,
  getRealBalls = getRealBalls, ballInfo = ballInfo, getParryRange = getParryRange,
}

S.cleanup = function()
  S.stop = true
  stopFly()
  pcall(removeNoclipHook)
  for _, c in ipairs(S.conns) do pcall(function() c:Disconnect() end) end
  table.clear(S.conns)
  clearPlayerEsp()
  clearBallEsp()
  pcall(function() ui:destroy() end)
end
getgenv().__BB_SESSION = S
getgenv().BB_HUB = { ui = ui, cfg = cfg, state = State, actions = actions, session = S }

updateStats()
print("[BB] AURA UI ready · place " .. tostring(game.PlaceId))
return true
]======]
PAID_SRC.nds = [======[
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
]======]

PAID_SRC.mm2 = [======[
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
]======]

PAID_SRC.arsenal = [======[
-- ============================================================
-- AURA v1.0 · 兵工厂 · 统一界面版
-- 作者：辞
-- 界面：460×320 小面板 · 顶部标题栏(AURA 兵工厂) + 左侧菱形导航栏
--       + 右侧纵向滚动卡片；主页/设置 双页；折叠为可拖动 AURA 标志
-- 适配：安卓 / PC 注入器（gethui 优先 / 鼠标+触摸 / UIScale 自适应）
-- 功能：ESP 透视 / Aimbot 自瞄（隔墙检测 LOS）/ 自动开火
-- 热键：F2 ESP · F3 自瞄 · F4 自动开火 · F5 卸载
-- ============================================================
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RF = game:GetService("ReplicatedFirst")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local WS = game:GetService("Workspace")
local LP = Players.LocalPlayer
local env = (type(getgenv) == "function" and getgenv()) or _G

if env.__AURA and type(env.__AURA) == "table" and env.__AURA.stop then
    pcall(env.__AURA.stop)
end
if env.__JB_CHEAT and type(env.__JB_CHEAT) == "table" and env.__JB_CHEAT.stopFn then
    pcall(env.__JB_CHEAT.stopFn)
end

-- ============================================================
-- 配置
-- ============================================================
local cfg = {
    esp = true, box = true, health = true, name = true, tracer = true, headdot = true, mates = true,
    aimbot = true, autofire = true, los = true, teamCheck = true,
    fov = 25, smooth = 1, maxDist = 600, fireAngle = 1.2,
}

local S = {
    stop = false,
    collapsed = false,
    lang = "zh",
    page = "home",
    currentTarget = nil,
    targetAng = nil,
    drawn = 0,
    conns = {},
    drawings = {},
    espObjs = {},
    chips = {},
    sliders = {},
    langChips = {},
    cards = {},
    navItems = {},
    logoPos = nil,
    winPos = nil,
    vp = nil,
    scale = 1,
}
local api = { cfg = cfg, state = S }
env.__AURA = api

local function addConn(c)
    table.insert(S.conns, c)
    return c
end

-- ============================================================
-- 语言表
-- ============================================================
local T = {
    zh = {
        navHome = "主页", navSettings = "设置",
        visualLabel = "VISUAL · 视觉", espTitle = "ESP 透视",
        chipEsp = "ESP 总开关", chipBox = "方框", chipHealth = "血条", chipName = "名称",
        chipTracer = "连线", chipHeaddot = "头点", chipMates = "队友",
        espHint = "每帧投影 · 墙后可见",
        visibleNow = "VISIBLE NOW", marked = "名玩家已被标记",
        combatLabel = "COMBAT · 战斗", aimTitle = "Aimbot 自瞄",
        chipAim = "自瞄", chipAutoFire = "自动开火", chipLos = "隔墙检测",
        slFov = "FOV 视野", slSmooth = "SMOOTH 平滑", slDist = "DIST 距离", slFire = "FIRE 开火角",
        aimHint = "锁定头部 · 隔墙不锁 · 仅对手",
        statusLabel = "STATUS · 状态", statusTitle = "实时状态",
        rowGun = "武器", rowAmmo = "弹药", rowTarget = "目标", rowKills = "击杀",
        stateAlive = "存活", stateSpectate = "观战",
        systemLabel = "SYSTEM · 系统", systemTitle = "操作",
        btnDeploy = "快速部署", btnCollapse = "收起", btnSettings = "设置", btnUnload = "卸载脚本",
        hotkeysHint = "F2 ESP · F3 自瞄\nF4 开火 · F5 卸载",
        scrollHint = "上下滚动查看更多卡片 ↓",
        settingsLabel = "SETTINGS · 设置", settingsTitle = "设置",
        langLabel = "语言", langHint = "界面文案即时切换",
        aboutLabel = "ABOUT · 关于", aboutTitle = "关于",
        rowVersion = "版本", versionVal = "AURA v1.0",
        rowAuthor = "作者", authorVal = "辞",
        rowGame = "平台", gameVal = "Roblox",
        notesLabel = "NOTES · 小字", notesTitle = "小字",
        notesText = "客户端叠加层 · 仅本地测试\nESP / Aimbot / Wall Check\n作者：辞 · AURA v1.0\nF2 ESP · F3 自瞄 · F4 开火 · F5 卸载",
        langZh = "中文", langEn = "English",
        onlineShort = "%d 在线",
        titleSuffix = "兵工厂",
    },
    en = {
        navHome = "Home", navSettings = "Settings",
        visualLabel = "VISUAL", espTitle = "ESP Overlay",
        chipEsp = "ESP", chipBox = "Box", chipHealth = "Health", chipName = "Name",
        chipTracer = "Tracer", chipHeaddot = "Head", chipMates = "Mates",
        espHint = "Per-frame projection · through walls",
        visibleNow = "VISIBLE NOW", marked = "players tracked",
        combatLabel = "COMBAT", aimTitle = "Aimbot",
        chipAim = "Aim", chipAutoFire = "Auto Fire", chipLos = "Wall Check",
        slFov = "FOV", slSmooth = "SMOOTH", slDist = "DIST", slFire = "FIRE Angle",
        aimHint = "Head lock · no wall lock · enemies only",
        statusLabel = "STATUS", statusTitle = "Live Status",
        rowGun = "Weapon", rowAmmo = "Ammo", rowTarget = "Target", rowKills = "Kills",
        stateAlive = "Alive", stateSpectate = "Spectating",
        systemLabel = "SYSTEM", systemTitle = "Actions",
        btnDeploy = "Quick Deploy", btnCollapse = "Minimize", btnSettings = "Settings", btnUnload = "Unload",
        hotkeysHint = "F2 ESP · F3 Aim\nF4 Fire · F5 Unload",
        scrollHint = "Scroll for more cards ↓",
        settingsLabel = "SETTINGS", settingsTitle = "Settings",
        langLabel = "Language", langHint = "UI text switches instantly",
        aboutLabel = "ABOUT", aboutTitle = "About",
        rowVersion = "Version", versionVal = "AURA v1.0",
        rowAuthor = "Author", authorVal = "辞",
        rowGame = "Platform", gameVal = "Roblox",
        notesLabel = "NOTES", notesTitle = "Notes",
        notesText = "Client overlay · local testing only\nESP / Aimbot / Wall Check\nAuthor: 辞 · AURA v1.0\nF2 ESP · F3 Aim · F4 Fire · F5 Unload",
        langZh = "中文", langEn = "English",
        onlineShort = "%d online",
        titleSuffix = "兵工厂",
    },
}
local function Tt(key)
    local t = T[S.lang]
    return t[key] or T.zh[key] or tostring(key)
end

-- ============================================================
-- 游戏状态 / Input 接口
-- ============================================================
local State, Input
do
    local ok1, m = pcall(require, RF.Client.Utility.State)
    if ok1 and type(m) == "table" then State = m end
    local ok2, m2 = pcall(require, RF.Client.Utility.Input)
    if ok2 and type(m2) == "table" then Input = m2 end
end

local COL_ENEMY = Color3.fromRGB(255, 70, 70)
local COL_MATE = Color3.fromRGB(90, 255, 140)
local COL_HEAD = Color3.fromRGB(255, 220, 90)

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

-- ============================================================
-- 绘制（Drawing API）
-- ============================================================
local function mk(kind)
    local ok, d = pcall(function() return Drawing.new(kind) end)
    if ok and d then table.insert(S.drawings, d) end
    return d
end
local function setp(obj, props)
    if not obj then return end
    for k, v in pairs(props) do pcall(function() obj[k] = v end) end
end

local function getEspObjs(pl)
    local t = S.espObjs[pl]
    if not t then
        t = {
            box = mk("Square"),
            hpBg = mk("Square"),
            hp = mk("Square"),
            txt = mk("Text"),
            tracer = mk("Line"),
            head = mk("Circle"),
        }
        S.espObjs[pl] = t
    end
    return t
end
local function hideEsp(t)
    for _, d in pairs(t) do pcall(function() d.Visible = false end) end
end

-- ============================================================
-- 实体 / 战斗逻辑
-- ============================================================
local function isAlivePlayer(pl)
    local ok, v = pcall(function() return pl.Status and pl.Status.Alive and pl.Status.Alive.Value == true end)
    if ok and v then return true end
    local ch = pl.Character
    if not ch then return false end
    local h = ch:FindFirstChildOfClass("Humanoid")
    return h ~= nil and h.Health > 0
end
local function isEnemy(pl)
    if pl == LP then return false end
    if not cfg.teamCheck then return true end
    local t = LP.Team
    return t == nil or pl.Team ~= t
end
local function headPart(pl)
    local ch = pl.Character
    if not ch then return nil end
    return ch:FindFirstChild("Head") or ch:FindFirstChild("HeadHB") or ch:FindFirstChild("HumanoidRootPart")
end
local function rootPart(pl)
    local ch = pl.Character
    if not ch then return nil end
    return ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("LowerTorso") or ch:FindFirstChild("Torso")
end
local function healthOf(pl)
    local ch = pl.Character
    if not ch then return 0, 100 end
    local h = ch:FindFirstChildOfClass("Humanoid")
    if h then return h.Health, math.max(h.MaxHealth, 1) end
    return 0, 100
end
local function canShootLocal()
    if not isAlivePlayer(LP) then return false end
    if not State then return false end
    local gun = State.gun
    if typeof(gun) ~= "Instance" or not gun.Parent then return false end
    if State.equipped == "melee" or State.equipped == "none" then return false end
    if State.reloading or State.DISABLED then return false end
    return true
end

-- 隔墙检测：从摄像机到目标头部做射线，排除全部角色，只检测场景遮挡
local losParams = RaycastParams.new()
losParams.FilterType = Enum.RaycastFilterType.Exclude
losParams.IgnoreWater = true
local function hasLOS(targetPos)
    local cam = WS.CurrentCamera
    if not cam then return false end
    local origin = cam.CFrame.Position
    local exclude = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character then table.insert(exclude, p.Character) end
    end
    if cam.Parent then table.insert(exclude, cam) end
    losParams.FilterDescendantsInstances = exclude
    local dir = targetPos - origin
    local ok, res = pcall(WS.Raycast, WS, origin, dir, losParams)
    if not ok or not res then return true end
    local inst = res.Instance
    if inst and not inst.CanCollide and inst.Transparency >= 0.95 then
        return true
    end
    return res.Distance >= dir.Magnitude - 1
end

local weFired = false
local function setFiring(on)
    if on == weFired then return end
    weFired = on
    if on then
        if Input and Input.Trigger and Input.Binds then pcall(Input.Trigger, Input.Binds.Mouse1, true) end
        if State and State.Held1 ~= true then State.Held1 = true end
    else
        if Input and Input.Trigger and Input.Binds then pcall(Input.Trigger, Input.Binds.Mouse1, false) end
        if State then State.Held1 = false end
    end
end
api.setFiring = setFiring

local function findTarget(cam)
    local camPos = cam.CFrame.Position
    local look = cam.CFrame.LookVector
    local best, bestAng, bestPos = nil, math.rad(cfg.fov), nil
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LP and isEnemy(pl) and isAlivePlayer(pl) then
            local hp = headPart(pl)
            if hp then
                local pos = hp.Position
                local delta = pos - camPos
                local dist = delta.Magnitude
                if dist > 1 and dist <= cfg.maxDist then
                    local ang = math.acos(math.clamp(look:Dot(delta.Unit), -1, 1))
                    if ang < bestAng then
                        if (not cfg.los) or hasLOS(pos) then
                            bestAng = ang
                            best = pl
                            bestPos = pos
                        end
                    end
                end
            end
        end
    end
    return best, bestAng, bestPos
end

-- ============================================================
-- UI 基础
-- ============================================================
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

-- 跨注入器/跨端：优先 gethui()，回退 PlayerGui
local function getGuiParent()
    local ok, h = pcall(function()
        if type(gethui) == "function" then return gethui() end
        return nil
    end)
    if ok and h then return h end
    return LP:WaitForChild("PlayerGui", 10)
end
local guiParent = getGuiParent()
for _, parent in ipairs({ guiParent, LP:FindFirstChild("PlayerGui") }) do
    if parent then
        for _, old in ipairs(parent:GetChildren()) do
            if old.Name == "AuraV1UI" or old.Name == "AuraV2UI" then old:Destroy() end
        end
    end
end
local screen = make("ScreenGui", {
    Name = "AuraV1UI",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 9999,
}, guiParent)
pcall(function()
    if type(protectgui) == "function" then protectgui(screen) end
end)

local textBinds = {}
local function bindText(obj, key)
    table.insert(textBinds, { obj = obj, key = key })
    obj.Text = Tt(key)
    return obj
end

local beginWinDrag, minimize, expand

-- 统一界面尺寸
local HEADER_H, SIDEBAR_W = 46, 104
local W, H = 460, 320
local CARD_W, CARD_H = 340, 214
local LOGO_W, LOGO_H = 84, 34

local window = make("Frame", {
    Name = "Window",
    Parent = screen,
    Size = UDim2.new(0, W, 0, H),
    Position = UDim2.new(0, 40, 0, 40),
    BackgroundColor3 = C.bg,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    Active = true,
}, screen)
corner(window, 16)
stroke(window, C.border, 1)
local uiScale = Instance.new("UIScale")
uiScale.Scale = 1
uiScale.Parent = window

-- ---------------- Header（高 46） ----------------
local header = make("Frame", {
    Parent = window,
    Size = UDim2.new(1, 0, 0, HEADER_H),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Active = true,
}, window)

local dragZone = make("Frame", {
    Name = "DragZone",
    Parent = header,
    Position = UDim2.new(0, 0, 0, 0),
    Size = UDim2.new(0, W - 190, 0, HEADER_H),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Active = true,
}, header)

local brandDot = make("Frame", {
    Parent = dragZone,
    Position = UDim2.new(0, 14, 0, (HEADER_H - 14) / 2),
    Size = UDim2.new(0, 6, 0, 14),
    BackgroundColor3 = C.mint,
    BorderSizePixel = 0,
}, dragZone)
corner(brandDot, 3)
make("TextLabel", {
    Parent = dragZone,
    Position = UDim2.new(0, 25, 0, (HEADER_H - 32) / 2),
    Size = UDim2.new(0, 70, 0, 32),
    BackgroundTransparency = 1,
    Text = "AURA",
    TextColor3 = C.text,
    Font = Enum.Font.GothamBold,
    TextSize = 20,
    TextXAlignment = Enum.TextXAlignment.Left,
}, dragZone)
-- 主标题后的“兵工厂”
make("TextLabel", {
    Parent = dragZone,
    Position = UDim2.new(0, 92, 0, (HEADER_H - 18) / 2),
    Size = UDim2.new(0, 70, 0, 18),
    BackgroundTransparency = 1,
    Text = "兵工厂",
    TextColor3 = C.muted,
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
}, dragZone)

-- 在线人数胶囊
local statePill = make("Frame", {
    Parent = header,
    Position = UDim2.new(0, W - 14 - 52 - 6 - 10 - 96, 0, (HEADER_H - 22) / 2),
    Size = UDim2.new(0, 96, 0, 22),
    BackgroundColor3 = C.mintSoft,
    BorderSizePixel = 0,
}, header)
corner(statePill, 11)
local stateDot = make("Frame", {
    Parent = statePill,
    Position = UDim2.new(0, 8, 0.5, -2.5),
    Size = UDim2.new(0, 5, 0, 5),
    BackgroundColor3 = C.mint,
    BorderSizePixel = 0,
}, statePill)
corner(stateDot, 2.5)
local statePillLabel = make("TextLabel", {
    Parent = statePill,
    Position = UDim2.new(0, 17, 0, 0),
    Size = UDim2.new(1, -20, 1, 0),
    BackgroundTransparency = 1,
    Text = "",
    TextColor3 = C.dark,
    Font = Enum.Font.GothamBold,
    TextSize = 9,
    TextXAlignment = Enum.TextXAlignment.Left,
}, statePill)

-- 右上角：最小化 / 关闭（均折叠为 AURA 标志，保留展开能力）
local function headBtn(x, text, onClick)
    local b = make("TextButton", {
        Parent = header,
        Position = UDim2.new(0, x, 0, (HEADER_H - 26) / 2),
        Size = UDim2.new(0, 26, 0, 26),
        BackgroundColor3 = C.soft,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = text,
        TextColor3 = C.muted,
        Font = Enum.Font.GothamBold,
        TextSize = 14,
    }, header)
    corner(b, 8)
    stroke(b, C.border, 1)
    b.MouseEnter:Connect(function() b.BackgroundColor3 = C.card end)
    b.MouseLeave:Connect(function() b.BackgroundColor3 = C.soft end)
    b.MouseButton1Click:Connect(function() if onClick then pcall(onClick) end end)
    return b
end
local closeBtn = headBtn(W - 14 - 26, "×", function() minimize() end)
local collapseBtn = headBtn(W - 14 - 52 - 6, "–", function() minimize() end)

-- 标题栏底部分隔线
make("Frame", {
    Parent = header,
    Position = UDim2.new(0, 0, 1, -1),
    Size = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = C.border,
    BorderSizePixel = 0,
}, header)

-- ---------------- 左侧导航栏 ----------------
local sidebar = make("Frame", {
    Name = "Sidebar",
    Parent = window,
    Position = UDim2.new(0, 0, 0, HEADER_H),
    Size = UDim2.new(0, SIDEBAR_W, 1, -HEADER_H),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Active = true,
}, window)

local navHome, navSettings, navHomeLabel, navSettingsLabel
local function navBtn(order, page, key)
    local b = make("TextButton", {
        Parent = sidebar,
        Position = UDim2.new(0, 4, 0, 10 + (order - 1) * 34),
        Size = UDim2.new(0, SIDEBAR_W - 8, 0, 30),
        BackgroundColor3 = C.soft,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "",
    }, sidebar)
    corner(b, 8)
    local diamond = make("Frame", {
        Parent = b,
        Position = UDim2.new(0, 15, 0.5, 0),
        Size = UDim2.new(0, 9, 0, 9),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Rotation = 45,
        BackgroundColor3 = C.soft,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    }, b)
    local ds = stroke(diamond, C.faint, 1.2)
    local l = make("TextLabel", {
        Parent = b,
        Position = UDim2.new(0, 28, 0, 0),
        Size = UDim2.new(1, -32, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
        TextColor3 = C.muted,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, b)
    bindText(l, key)
    b.MouseEnter:Connect(function()
        if S.page ~= page then l.TextColor3 = C.text end
    end)
    b.MouseLeave:Connect(function() refreshNav(true) end)
    table.insert(S.navItems, { btn = b, diamond = diamond, stroke = ds, label = l, key = page })
    b.MouseButton1Click:Connect(function() setPage(page) end)
    return b, l
end
navHome, navHomeLabel = navBtn(1, "home", "navHome")
navSettings, navSettingsLabel = navBtn(2, "settings", "navSettings")

-- 边栏底线
make("Frame", {
    Parent = sidebar,
    Position = UDim2.new(1, -1, 0, 0),
    Size = UDim2.new(0, 1, 1, 0),
    BackgroundColor3 = C.border,
    BorderSizePixel = 0,
}, sidebar)

-- 底部作者信息
local profile = make("Frame", {
    Parent = sidebar,
    Position = UDim2.new(0, 0, 1, -52),
    Size = UDim2.new(1, -1, 0, 46),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Active = true,
}, sidebar)
make("Frame", {
    Parent = profile,
    Position = UDim2.new(0, 0, 0, 0),
    Size = UDim2.new(1, -10, 0, 1),
    BackgroundColor3 = C.border,
    BorderSizePixel = 0,
}, profile)
local profileAvatar = make("Frame", {
    Parent = profile,
    Position = UDim2.new(0, 12, 0.5, -12),
    Size = UDim2.new(0, 24, 0, 24),
    BackgroundColor3 = C.dark,
    BorderSizePixel = 0,
}, profile)
corner(profileAvatar, 12)
make("TextLabel", {
    Parent = profileAvatar,
    Position = UDim2.new(0, 0, 0, 0),
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundTransparency = 1,
    Text = "A",
    TextColor3 = C.card,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Center,
    TextYAlignment = Enum.TextYAlignment.Center,
}, profileAvatar)
local profileAuthor = make("TextLabel", {
    Parent = profile,
    Position = UDim2.new(0, 42, 0.5, -12),
    Size = UDim2.new(1, -48, 0, 24),
    BackgroundTransparency = 1,
    Text = Tt("authorVal"),
    TextColor3 = C.text,
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
}, profile)

-- ---------------- 页面容器（右侧纵向滚动） ----------------
local function makeScroller(parent)
    local sf = make("ScrollingFrame", {
        Parent = parent,
        Position = UDim2.new(0, SIDEBAR_W + 4, 0, HEADER_H + 6),
        Size = UDim2.new(1, -(SIDEBAR_W + 4 + 8), 1, -(HEADER_H + 6 + 10)),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = C.border,
        ScrollBarImageTransparency = 0.2,
        ClipsDescendants = true,
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
    }, parent)
    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Vertical
    layout.Padding = UDim.new(0, 10)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
    layout.Parent = sf
    return sf
end
local homeFrame = makeScroller(window)

-- ============================================================
-- 通用控件（与 AURA_UI 统一样式）
-- ============================================================
local function makeSmallLabel(parent, key)
    local l = make("TextLabel", {
        Parent = parent, Position = UDim2.new(0, 14, 0, 9), Size = UDim2.new(0, 200, 0, 11),
        BackgroundTransparency = 1, Text = "",
        TextColor3 = C.faint, Font = Enum.Font.GothamBold, TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, parent)
    return bindText(l, key)
end
local function makeTitleLabel(parent, key)
    local l = make("TextLabel", {
        Parent = parent, Position = UDim2.new(0, 14, 0, 20), Size = UDim2.new(0, 240, 0, 26),
        BackgroundTransparency = 1, Text = "",
        TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 19,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, parent)
    return bindText(l, key)
end
local function makeCard(parent, w, order, labelKey, titleKey)
    local card = make("Frame", {
        Parent = parent,
        LayoutOrder = order,
        Size = UDim2.new(0, w, 0, CARD_H),
        BackgroundColor3 = C.card,
        BorderSizePixel = 0,
        -- PC：卡片空白/文字区域可拖动整窗；触屏：False 以保留纵向滑动
        Active = not UIS.TouchEnabled,
    }, parent)
    corner(card, 14)
    stroke(card, C.border, 1)
    if labelKey then makeSmallLabel(card, labelKey) end
    if titleKey then makeTitleLabel(card, titleKey) end
    table.insert(S.cards, card)
    return card
end
local function makeChip(parent, x, y, w, key, labelKey, onChanged)
    local b = make("TextButton", {
        Parent = parent,
        Position = UDim2.new(0, x, 0, y),
        Size = UDim2.new(0, w, 0, 26),
        BackgroundColor3 = C.soft,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "",
        TextColor3 = C.muted,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        ClipsDescendants = true,
    }, parent)
    corner(b, 9)
    local s = stroke(b, C.border, 1)
    local function refresh()
        local on = cfg[key]
        b.Text = Tt(labelKey)
        b.BackgroundColor3 = on and C.dark or C.soft
        b.TextColor3 = on and C.card or C.muted
        s.Color = on and C.dark or C.border
    end
    b.MouseButton1Click:Connect(function()
        cfg[key] = not cfg[key]
        refresh()
        if onChanged then pcall(onChanged, cfg[key]) end
    end)
    S.chips[key] = { btn = b, refresh = refresh }
    refresh()
    return b
end
local function makeBtn(parent, x, y, w, h, labelKey, dark, onClick)
    local b = make("TextButton", {
        Parent = parent,
        Position = UDim2.new(0, x, 0, y),
        Size = UDim2.new(0, w, 0, h),
        BackgroundColor3 = dark and C.dark or C.soft,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "",
        TextColor3 = dark and C.card or C.text,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        ClipsDescendants = true,
    }, parent)
    corner(b, 9)
    stroke(b, dark and C.dark or C.border, 1)
    bindText(b, labelKey)
    b.MouseEnter:Connect(function()
        b.BackgroundColor3 = dark and C.darkHover or C.card
    end)
    b.MouseLeave:Connect(function()
        b.BackgroundColor3 = dark and C.dark or C.soft
    end)
    b.MouseButton1Click:Connect(function()
        if onClick then pcall(onClick) end
    end)
    return b
end
local function makeSlider(parent, x, y, w, key, min, max, step, fmt, labelKey)
    local box = make("Frame", {
        Parent = parent,
        Position = UDim2.new(0, x, 0, y),
        Size = UDim2.new(0, w, 0, 38),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    }, parent)
    local lab = make("TextLabel", {
        Parent = box,
        Position = UDim2.new(0, 0, 0, 0),
        Size = UDim2.new(0, w * 0.58, 0, 14),
        BackgroundTransparency = 1,
        Text = "",
        TextColor3 = C.muted,
        Font = Enum.Font.GothamBold,
        TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, box)
    table.insert(textBinds, { obj = lab, key = labelKey })
    lab.Text = Tt(labelKey)
    local val = make("TextLabel", {
        Parent = box,
        Position = UDim2.new(0, w * 0.42, 0, 0),
        Size = UDim2.new(0, w * 0.58, 0, 14),
        BackgroundTransparency = 1,
        Text = "",
        TextColor3 = C.text,
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, box)
    local track = make("Frame", {
        Parent = box,
        Position = UDim2.new(0, 0, 0, 20),
        Size = UDim2.new(1, 0, 0, 4),
        BackgroundColor3 = C.soft,
        BorderSizePixel = 0,
    }, box)
    corner(track, 2)
    local fill = make("Frame", {
        Parent = track,
        Position = UDim2.new(0, 0, 0, 0),
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = C.dark,
        BorderSizePixel = 0,
    }, track)
    corner(fill, 2)
    local knob = make("Frame", {
        Parent = box,
        Position = UDim2.new(0, 0, 0, 17),
        Size = UDim2.new(0, 10, 0, 10),
        BackgroundColor3 = C.dark,
        BorderSizePixel = 0,
    }, box)
    corner(knob, 5)
    local hit = make("Frame", {
        Parent = box,
        Position = UDim2.new(0, 0, 0, 10),
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Active = true,
    }, box)
    local function refresh()
        local v = cfg[key]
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
        cfg[key] = math.clamp(v, min, max)
        refresh()
    end
    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            applyX(input.Position.X)
        end
    end)
    addConn(UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            applyX(input.Position.X)
        end
    end))
    addConn(UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))
    refresh()
    table.insert(S.sliders, { refresh = refresh })
end

-- ============================================================
-- 主页卡片（右侧纵向滚动）
-- ============================================================
-- 1) ESP
local cardEsp = makeCard(homeFrame, CARD_W, 1, "visualLabel", "espTitle")
makeChip(cardEsp, 14, 54, 96, "esp", "chipEsp")
makeChip(cardEsp, 116, 54, 56, "box", "chipBox")
makeChip(cardEsp, 178, 54, 56, "health", "chipHealth")
makeChip(cardEsp, 240, 54, 56, "name", "chipName")
makeChip(cardEsp, 14, 86, 56, "tracer", "chipTracer")
makeChip(cardEsp, 76, 86, 56, "headdot", "chipHeaddot")
makeChip(cardEsp, 138, 86, 56, "mates", "chipMates")
local espHint = make("TextLabel", {
    Parent = cardEsp, Position = UDim2.new(0, 14, 0, 118), Size = UDim2.new(1, -28, 0, 14),
    BackgroundTransparency = 1, Text = "", TextColor3 = C.muted,
    Font = Enum.Font.GothamMedium, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
}, cardEsp)
bindText(espHint, "espHint")
local visNow = make("TextLabel", {
    Parent = cardEsp, Position = UDim2.new(0, 14, 0, 140), Size = UDim2.new(0, 100, 0, 11),
    BackgroundTransparency = 1, Text = "", TextColor3 = C.faint,
    Font = Enum.Font.GothamBold, TextSize = 8, TextXAlignment = Enum.TextXAlignment.Left,
}, cardEsp)
bindText(visNow, "visibleNow")
local espCountLabel = make("TextLabel", {
    Parent = cardEsp, Position = UDim2.new(0, 14, 0, 152), Size = UDim2.new(0, 60, 0, 32),
    BackgroundTransparency = 1, Text = "0", TextColor3 = C.text,
    Font = Enum.Font.GothamBold, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Left,
}, cardEsp)
local markedLabel = make("TextLabel", {
    Parent = cardEsp, Position = UDim2.new(0, 56, 0, 162), Size = UDim2.new(0, 180, 0, 20),
    BackgroundTransparency = 1, Text = "", TextColor3 = C.muted,
    Font = Enum.Font.GothamMedium, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
}, cardEsp)
bindText(markedLabel, "marked")

-- 2) Aimbot
local cardAim = makeCard(homeFrame, CARD_W, 2, "combatLabel", "aimTitle")
makeChip(cardAim, 14, 54, 68, "aimbot", "chipAim", function(on) if not on then setFiring(false) end end)
makeChip(cardAim, 88, 54, 86, "autofire", "chipAutoFire", function(on) if not on then setFiring(false) end end)
makeChip(cardAim, 180, 54, 86, "los", "chipLos")
makeSlider(cardAim, 14, 90, 146, "fov", 5, 90, 1, function(v) return string.format("%d°", v) end, "slFov")
makeSlider(cardAim, 170, 90, 146, "smooth", 1, 10, 1, function(v) return string.format("%d×", v) end, "slSmooth")
makeSlider(cardAim, 14, 134, 146, "maxDist", 50, 1500, 10, function(v) return string.format("%d", v) end, "slDist")
makeSlider(cardAim, 170, 134, 146, "fireAngle", 0.3, 5, 0.1, function(v) return string.format("%.1f°", v) end, "slFire")
local aimHint = make("TextLabel", {
    Parent = cardAim, Position = UDim2.new(0, 14, 0, 180), Size = UDim2.new(1, -28, 0, 14),
    BackgroundTransparency = 1, Text = "", TextColor3 = C.muted,
    Font = Enum.Font.GothamMedium, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
}, cardAim)
bindText(aimHint, "aimHint")

-- 3) 实时状态（头像 + 名称 + 数据）
local cardSt = makeCard(homeFrame, CARD_W, 3, "statusLabel", "statusTitle")
local avatarFrame = make("Frame", {
    Parent = cardSt, Position = UDim2.new(0, 14, 0, 54), Size = UDim2.new(0, 40, 0, 40),
    BackgroundColor3 = C.soft, BorderSizePixel = 0, ClipsDescendants = true,
}, cardSt)
corner(avatarFrame, 10)
stroke(avatarFrame, C.border, 1)
local avatarImg = make("ImageLabel", {
    Parent = avatarFrame, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
    Image = "", ScaleType = Enum.ScaleType.Crop, BorderSizePixel = 0,
}, avatarFrame)
corner(avatarImg, 10)
local avatarLetter = make("TextLabel", {
    Parent = avatarFrame, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
    Text = string.upper(string.sub(LP.Name, 1, 1)), TextColor3 = C.muted,
    Font = Enum.Font.GothamBold, TextSize = 16,
}, avatarFrame)
local avatarName = make("TextLabel", {
    Parent = cardSt, Position = UDim2.new(0, 60, 0, 52), Size = UDim2.new(0, 240, 0, 18),
    BackgroundTransparency = 1, Text = LP.Name, TextColor3 = C.text,
    Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
}, cardSt)
local avatarSub = make("TextLabel", {
    Parent = cardSt, Position = UDim2.new(0, 60, 0, 70), Size = UDim2.new(0, 240, 0, 14),
    BackgroundTransparency = 1, Text = "—", TextColor3 = C.muted,
    Font = Enum.Font.GothamMedium, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
}, cardSt)
local function makeStat(parent, x, y, labelKey)
    local l = make("TextLabel", {
        Parent = parent, Position = UDim2.new(0, x, 0, y), Size = UDim2.new(0, 150, 0, 11),
        BackgroundTransparency = 1, Text = "", TextColor3 = C.faint,
        Font = Enum.Font.GothamBold, TextSize = 8, TextXAlignment = Enum.TextXAlignment.Left,
    }, parent)
    bindText(l, labelKey)
    return make("TextLabel", {
        Parent = parent, Position = UDim2.new(0, x, 0, y + 12), Size = UDim2.new(0, 150, 0, 18),
        BackgroundTransparency = 1, Text = "—", TextColor3 = C.text,
        Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, parent)
end
local stGun = makeStat(cardSt, 14, 100, "rowGun")
local stAmmo = makeStat(cardSt, 176, 100, "rowAmmo")
local stTarget = makeStat(cardSt, 14, 136, "rowTarget")
local stKills = makeStat(cardSt, 176, 136, "rowKills")
local stHint = make("TextLabel", {
    Parent = cardSt, Position = UDim2.new(0, 14, 0, 174), Size = UDim2.new(1, -28, 0, 26),
    BackgroundTransparency = 1, Text = "", TextColor3 = C.muted,
    Font = Enum.Font.GothamMedium, TextSize = 8, TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true,
}, cardSt)
bindText(stHint, "hotkeysHint")

-- 4) 操作
local cardAct = makeCard(homeFrame, CARD_W, 4, "systemLabel", "systemTitle")
local scrollHint = make("TextLabel", {
    Parent = cardAct, Position = UDim2.new(0, 14, 0, 54), Size = UDim2.new(1, -28, 0, 13),
    BackgroundTransparency = 1, Text = "", TextColor3 = C.muted,
    Font = Enum.Font.GothamMedium, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
}, cardAct)
bindText(scrollHint, "scrollHint")

-- ============================================================
-- 设置页（右侧纵向滚动）
-- ============================================================
local settingsFrame = makeScroller(window)
settingsFrame.Visible = false

local cardLang = makeCard(settingsFrame, CARD_W, 1, "settingsLabel", "settingsTitle")
local langLabel = make("TextLabel", {
    Parent = cardLang, Position = UDim2.new(0, 14, 0, 56), Size = UDim2.new(0, 120, 0, 14),
    BackgroundTransparency = 1, Text = "", TextColor3 = C.muted,
    Font = Enum.Font.GothamBold, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
}, cardLang)
bindText(langLabel, "langLabel")
local function makeLangChip(x, w, code, labelKey)
    local b = make("TextButton", {
        Parent = cardLang,
        Position = UDim2.new(0, x, 0, 76),
        Size = UDim2.new(0, w, 0, 32),
        BackgroundColor3 = C.soft,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "",
        TextColor3 = C.muted,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
    }, cardLang)
    corner(b, 10)
    local s = stroke(b, C.border, 1)
    local function refresh()
        local on = S.lang == code
        b.Text = T[code][labelKey]
        b.BackgroundColor3 = on and C.dark or C.soft
        b.TextColor3 = on and C.card or C.muted
        s.Color = on and C.dark or C.border
    end
    b.MouseButton1Click:Connect(function()
        if S.lang ~= code then
            S.lang = code
            applyLang()
        end
    end)
    table.insert(S.langChips, { refresh = refresh })
    refresh()
    return b
end
makeLangChip(14, 130, "zh", "langZh")
makeLangChip(154, 130, "en", "langEn")
local langHint = make("TextLabel", {
    Parent = cardLang, Position = UDim2.new(0, 14, 0, 122), Size = UDim2.new(1, -28, 0, 14),
    BackgroundTransparency = 1, Text = "", TextColor3 = C.muted,
    Font = Enum.Font.GothamMedium, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
}, cardLang)
bindText(langHint, "langHint")

local cardAbout = makeCard(settingsFrame, CARD_W, 2, "aboutLabel", "aboutTitle")
local aboutRows = {}
local function makeAboutRow(y, labelKey, valueText, accent)
    local l = make("TextLabel", {
        Parent = cardAbout, Position = UDim2.new(0, 14, 0, y), Size = UDim2.new(0, 80, 0, 22),
        BackgroundTransparency = 1, Text = "", TextColor3 = C.muted,
        Font = Enum.Font.GothamMedium, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
    }, cardAbout)
    bindText(l, labelKey)
    return make("TextLabel", {
        Parent = cardAbout, Position = UDim2.new(0, 100, 0, y), Size = UDim2.new(0, 226, 0, 22),
        BackgroundTransparency = 1, Text = valueText, TextColor3 = accent or C.text,
        Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right,
    }, cardAbout)
end
aboutRows.version = makeAboutRow(64, "rowVersion", Tt("versionVal"), C.mint)
aboutRows.author = makeAboutRow(94, "rowAuthor", Tt("authorVal"))
aboutRows.game = makeAboutRow(124, "rowGame", Tt("gameVal"))

local cardNotes = makeCard(settingsFrame, CARD_W, 3, "notesLabel", "notesTitle")
local notesText = make("TextLabel", {
    Parent = cardNotes,
    Position = UDim2.new(0, 14, 0, 56),
    Size = UDim2.new(1, -28, 0, 130),
    BackgroundTransparency = 1,
    Text = "",
    TextColor3 = C.muted,
    Font = Enum.Font.GothamMedium,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    TextWrapped = true,
}, cardNotes)
bindText(notesText, "notesText")
make("TextLabel", {
    Parent = cardNotes, Position = UDim2.new(0, 14, 0, 190), Size = UDim2.new(1, -28, 0, 14),
    BackgroundTransparency = 1, Text = "AURA v1.0", TextColor3 = C.faint,
    Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
}, cardNotes)

-- ============================================================
-- 导航 / 语言
-- ============================================================
function refreshNav(instant)
    for _, item in ipairs(S.navItems) do
        local active = S.page == item.key
        item.label.TextColor3 = active and C.text or C.muted
        item.diamond.BackgroundTransparency = active and 0 or 1
        item.diamond.BackgroundColor3 = C.dark
        item.stroke.Color = active and C.dark or C.faint
        item.btn.BackgroundColor3 = C.soft
        item.btn.BackgroundTransparency = active and 0 or 1
    end
end
function setPage(page, instant)
    S.page = (page == "settings") and "settings" or "home"
    local home = S.page == "home"
    homeFrame.Visible = home
    settingsFrame.Visible = not home
    refreshNav(instant)
end

function applyLang()
    for _, b in ipairs(textBinds) do b.obj.Text = Tt(b.key) end
    for _, c in pairs(S.chips) do c.refresh() end
    for _, s in ipairs(S.sliders) do s.refresh() end
    for _, lc in ipairs(S.langChips) do lc.refresh() end
    aboutRows.version.Text = Tt("versionVal")
    aboutRows.author.Text = Tt("authorVal")
    aboutRows.game.Text = Tt("gameVal")
    profileAuthor.Text = Tt("authorVal")
    refreshNav(true)
    updateStatus()
end
api.setLang = function(code)
    S.lang = (code == "en") and "en" or "zh"
    applyLang()
end

-- ============================================================
-- 折叠标志（固定不动 · 可拖动 · 单击展开）
-- ============================================================
local logo = make("Frame", {
    Name = "AuraLogo",
    Parent = screen,
    Size = UDim2.new(0, LOGO_W, 0, LOGO_H),
    Position = UDim2.new(0, 100, 0, 100),
    BackgroundColor3 = C.dark,
    BorderSizePixel = 0,
    Visible = false,
    Active = true,
}, screen)
corner(logo, 17)
stroke(logo, C.mint, 1.2)
local logoScale = Instance.new("UIScale")
logoScale.Scale = 1
logoScale.Parent = logo
local logoDot = make("Frame", {
    Parent = logo,
    Position = UDim2.new(0, 11, 0.5, -3),
    Size = UDim2.new(0, 6, 0, 6),
    BackgroundColor3 = C.mint,
    BorderSizePixel = 0,
}, logo)
corner(logoDot, 3)
make("TextLabel", {
    Parent = logo,
    Position = UDim2.new(0, 23, 0, 0),
    Size = UDim2.new(1, -23, 1, 0),
    BackgroundTransparency = 1,
    Text = "AURA",
    TextColor3 = C.card,
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
}, logo)

-- ============================================================
-- 响应式布局（安卓 / PC 适配）
-- ============================================================
local function viewportSize()
    local cam = WS.CurrentCamera
    if cam then return cam.ViewportSize end
    return Vector2.new(1920, 1080)
end
local function clampWindow()
    local vp = S.vp or viewportSize()
    local sc = S.scale or 1
    local p = S.winPos or Vector2.new(0, 0)
    local x = math.clamp(p.X, 0, math.max(0, vp.X - W * sc))
    local y = math.clamp(p.Y, 0, math.max(0, vp.Y - H * sc))
    S.winPos = Vector2.new(x, y)
    window.Position = UDim2.new(0, x, 0, y)
end
local function clampLogoPos()
    local vp = S.vp or viewportSize()
    local sc = S.scale or 1
    local p = S.logoPos or Vector2.new(0, 0)
    local x = math.clamp(p.X, 2, math.max(2, vp.X - LOGO_W * sc - 2))
    local y = math.clamp(p.Y, 2, math.max(2, vp.Y - LOGO_H * sc - 2))
    S.logoPos = Vector2.new(x, y)
    logo.Position = UDim2.new(0, x, 0, y)
end
local function applyResponsive()
    local vp = viewportSize()
    S.vp = vp
    local sc = math.clamp(math.min(vp.X / (W + 36), vp.Y / (H + 32)), 0.62, 1)
    S.scale = sc
    uiScale.Scale = sc
    logoScale.Scale = sc
    if not S.winPos then
        S.winPos = Vector2.new((vp.X - W * sc) / 2, (vp.Y - H * sc) / 2)
    end
    clampWindow()
    if S.logoPos then clampLogoPos() end
end

function minimize()
    S.collapsed = true
    window.Visible = false
    logo.Visible = true
    if not S.logoPos then
        local vp = S.vp or viewportSize()
        local sc = S.scale or 1
        S.logoPos = Vector2.new(vp.X - LOGO_W * sc - 16, 16)
    end
    clampLogoPos()
end
function expand()
    S.collapsed = false
    logo.Visible = false
    window.Visible = true
end
api.minimize = minimize
api.expand = expand
collapseBtn.MouseButton1Click:Connect(minimize)
closeBtn.MouseButton1Click:Connect(minimize)

-- 标志拖拽（支持鼠标 + 触摸；松手定住）
local logoDrag = { active = false, moved = false, startPos = Vector3.zero, origin = Vector2.zero }
logo.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        logoDrag.active = true
        logoDrag.moved = false
        logoDrag.startPos = input.Position
        logoDrag.origin = S.logoPos or Vector2.new(logo.AbsolutePosition.X, logo.AbsolutePosition.Y)
    end
end)
addConn(UIS.InputChanged:Connect(function(input)
    if not logoDrag.active then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        local delta = input.Position - logoDrag.startPos
        if delta.Magnitude > 6 then logoDrag.moved = true end
        if logoDrag.moved then
            S.logoPos = Vector2.new(logoDrag.origin.X + delta.X, logoDrag.origin.Y + delta.Y)
            clampLogoPos()
        end
    end
end))
addConn(UIS.InputEnded:Connect(function(input)
    if not logoDrag.active then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        logoDrag.active = false
        if not logoDrag.moved then
            expand()
        else
            clampLogoPos()
        end
    end
end))

-- ============================================================
-- 整窗拖动：窗口背景 / 标题栏 / 侧栏空白 / 卡片空白 均可拖
-- ============================================================
local winDrag = { active = false, startPos = nil, origin = Vector2.zero }
function beginWinDrag(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        winDrag.active = true
        winDrag.startPos = input.Position
        winDrag.origin = S.winPos or Vector2.new(window.AbsolutePosition.X, window.AbsolutePosition.Y)
    end
end
window.InputBegan:Connect(beginWinDrag)
header.InputBegan:Connect(beginWinDrag)
dragZone.InputBegan:Connect(beginWinDrag)
sidebar.InputBegan:Connect(beginWinDrag)
profile.InputBegan:Connect(beginWinDrag)
for _, card in ipairs(S.cards) do
    card.InputBegan:Connect(function(input) beginWinDrag(input) end)
end
for _, sf in ipairs({ homeFrame, settingsFrame }) do
    sf.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then beginWinDrag(input) end
    end)
end
addConn(UIS.InputChanged:Connect(function(input)
    if not winDrag.active then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        if input.UserInputType == Enum.UserInputType.MouseMovement and not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
            winDrag.active = false
            return
        end
        local delta = input.Position - winDrag.startPos
        S.winPos = Vector2.new(winDrag.origin.X + delta.X, winDrag.origin.Y + delta.Y)
        clampWindow()
    end
end))
addConn(UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        winDrag.active = false
    end
end))

-- ============================================================
-- 操作卡片按钮
-- ============================================================
local function quickDeploy()
    local pgui = LP:FindFirstChild("PlayerGui")
    if not pgui then return end
    local play = pgui:FindFirstChild("Menew_Main")
    play = play and play:FindFirstChild("Container") and play.Container:FindFirstChild("Play")
    if play and play:IsA("GuiButton") and firesignal then pcall(firesignal, play.MouseButton1Click) end
    task.delay(1.2, function()
        local gui = pgui:FindFirstChild("GUI")
        local ts = gui and gui:FindFirstChild("TeamSelection")
        local btns = ts and ts:FindFirstChild("Buttons")
        if not btns then return end
        for _, name in ipairs({ "Rd", "Blu", "Grn", "Ylw" }) do
            local b = btns:FindFirstChild(name)
            local lock = b and b:FindFirstChild("lock")
            if b and lock and not lock.Visible and firesignal then
                pcall(firesignal, b.MouseButton1Down)
                break
            end
        end
    end)
end

local function stop()
    if S.stop then return end
    S.stop = true
    pcall(setFiring, false)
    pcall(function() RunService:UnbindFromRenderStep("AuraV1_Render") end)
    for _, c in ipairs(S.conns) do pcall(function() c:Disconnect() end) end
    for _, d in ipairs(S.drawings) do pcall(function() d:Remove() end) end
    table.clear(S.conns)
    table.clear(S.drawings)
    table.clear(S.espObjs)
    pcall(function() screen:Destroy() end)
    if env.__AURA == api then env.__AURA = nil end
end
api.stop = stop

makeBtn(cardAct, 14, 80, 312, 32, "btnDeploy", true, quickDeploy)
makeBtn(cardAct, 14, 120, 100, 28, "btnCollapse", false, minimize)
makeBtn(cardAct, 120, 120, 100, 28, "btnSettings", false, function() setPage("settings") end)
makeBtn(cardAct, 226, 120, 100, 28, "btnUnload", false, stop)
local actHint = make("TextLabel", {
    Parent = cardAct, Position = UDim2.new(0, 14, 0, 158), Size = UDim2.new(1, -28, 0, 40),
    BackgroundTransparency = 1, Text = "", TextColor3 = C.muted,
    Font = Enum.Font.GothamMedium, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true,
}, cardAct)
bindText(actHint, "hotkeysHint")

-- ============================================================
-- 玩家头像加载（异步，失败时显示名字首字母）
-- ============================================================
local avatarReady = false
task.spawn(function()
    local ok, img = pcall(function()
        return Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
    end)
    if ok and type(img) == "string" and img ~= "" and not S.stop then
        avatarImg.Image = img
        avatarLetter.Visible = false
        avatarReady = true
    end
end)
api.avatarReady = function() return avatarReady end

-- ============================================================
-- 热键
-- ============================================================
addConn(UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    local k = input.KeyCode
    local function flip(key)
        cfg[key] = not cfg[key]
        local c = S.chips[key]
        if c then c.refresh() end
        return cfg[key]
    end
    if k == Enum.KeyCode.F2 then
        local on = flip("esp")
        if not on then for _, o in pairs(S.espObjs) do hideEsp(o) end end
    elseif k == Enum.KeyCode.F3 then
        local on = flip("aimbot")
        if not on then setFiring(false) end
    elseif k == Enum.KeyCode.F4 then
        local on = flip("autofire")
        if not on then setFiring(false) end
    elseif k == Enum.KeyCode.F5 then
        stop()
    end
end))

-- ============================================================
-- 状态面板刷新
-- ============================================================
local statusAcc = 0
function updateStatus()
    statePillLabel.Text = string.format(Tt("onlineShort"), #Players:GetPlayers())
    espCountLabel.Text = tostring(S.drawn)
    avatarName.Text = LP.Name
    local alive = isAlivePlayer(LP)
    avatarSub.Text = ((LP.Team and LP.Team.Name) or "—") .. " · " .. (alive and Tt("stateAlive") or Tt("stateSpectate"))
    avatarSub.TextColor3 = alive and C.mint or C.muted
    if State then
        local gun = State.gun
        stGun.Text = typeof(gun) == "Instance" and gun.Name or tostring(State.equipped or "—")
        stAmmo.Text = tostring(State.ammocount or 0)
        stKills.Text = tostring(LP.Status and LP.Status.SessionKills and LP.Status.SessionKills.Value or 0)
    end
    if S.currentTarget then
        stTarget.Text = string.format("%s %.1f°", S.currentTarget.Name, math.deg(S.targetAng or 0))
    else
        stTarget.Text = "—"
    end
end

-- ============================================================
-- 渲染循环
-- ============================================================
local lastVp = nil
local function renderStep(dt)
    if S.stop then return end
    local cam = WS.CurrentCamera
    if not cam then return end
    if cam.ViewportSize ~= lastVp then
        lastVp = cam.ViewportSize
        applyResponsive()
    end
    local vp = cam.ViewportSize
    local cx = vp.X / 2

    -- 自瞄
    local target, tAng, tPos = nil, nil, nil
    if cfg.aimbot and canShootLocal() then
        target, tAng, tPos = findTarget(cam)
        if target and tPos then
            local camPos = cam.CFrame.Position
            local want = CFrame.new(camPos, tPos)
            if cfg.smooth and cfg.smooth > 1 then
                cam.CFrame = cam.CFrame:Lerp(want, 1 / cfg.smooth)
            else
                cam.CFrame = want
            end
            if cfg.autofire and tAng <= math.rad(cfg.fireAngle) then
                setFiring(true)
            else
                setFiring(false)
            end
        else
            setFiring(false)
        end
    else
        setFiring(false)
    end
    S.currentTarget = target
    S.targetAng = tAng

    -- ESP
    for _, o in pairs(S.espObjs) do hideEsp(o) end
    S.drawn = 0
    if cfg.esp then
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= LP and isAlivePlayer(pl) and (cfg.mates or isEnemy(pl)) then
                local ch = pl.Character
                local hp = ch and (ch:FindFirstChild("Head") or ch:FindFirstChild("HeadHB"))
                local rp = rootPart(pl)
                if hp and rp then
                    local topPos = hp.Position + Vector3.new(0, 0.8, 0)
                    local botPos = rp.Position - Vector3.new(0, 3.2, 0)
                    local topScreen, topOn = cam:WorldToViewportPoint(topPos)
                    local botScreen, botOn = cam:WorldToViewportPoint(botPos)
                    if topOn and botOn and topScreen.Z > 0 and botScreen.Z > 0 then
                        local objs = getEspObjs(pl)
                        local h = math.max(botScreen.Y - topScreen.Y, 12)
                        local w = h * 0.58
                        local left = topScreen.X - w / 2
                        local topY = topScreen.Y
                        local enemy = isEnemy(pl)
                        local col = enemy and COL_ENEMY or COL_MATE
                        local dist = (hp.Position - cam.CFrame.Position).Magnitude
                        S.drawn += 1

                        if cfg.box then
                            setp(objs.box, { Visible = true, Position = Vector2.new(left, topY), Size = Vector2.new(w, h), Color = col, Thickness = 1, Filled = false })
                        end
                        if cfg.health then
                            local curHp, maxHp = healthOf(pl)
                            local frac = math.clamp(curHp / maxHp, 0, 1)
                            local bx = left + w + 4
                            setp(objs.hpBg, { Visible = true, Position = Vector2.new(bx, topY), Size = Vector2.new(3, h), Color = Color3.fromRGB(20, 20, 20), Thickness = 0, Filled = true, Transparency = 0.35 })
                            setp(objs.hp, { Visible = true, Position = Vector2.new(bx, topY + h * (1 - frac)), Size = Vector2.new(3, h * frac), Color = curHp / maxHp > 0.5 and Color3.fromRGB(80, 255, 120) or Color3.fromRGB(255, 90, 60), Thickness = 0, Filled = true, Transparency = 0 })
                        end
                        if cfg.name then
                            setp(objs.txt, { Visible = true, Text = string.format("%s  %dm  [%s]", pl.Name, math.floor(dist), (pl.Team and pl.Team.Name) or "?"), Size = 13, Position = Vector2.new(topScreen.X, topY - 16), Color = col, Center = true, Outline = true, OutlineColor = Color3.new(0, 0, 0) })
                        end
                        if cfg.tracer then
                            setp(objs.tracer, { Visible = true, From = Vector2.new(cx, vp.Y - 1), To = Vector2.new(topScreen.X, topY), Color = col, Thickness = 1, Transparency = 0.5 })
                        end
                        if cfg.headdot then
                            setp(objs.head, { Visible = true, Position = Vector2.new(topScreen.X, topY + 6), Radius = 2, Color = COL_HEAD, Filled = true, Thickness = 0, Transparency = 0 })
                        end
                    end
                end
            end
        end
    end

    statusAcc += dt
    if statusAcc >= 0.15 then
        statusAcc = 0
        updateStatus()
    end
end

local lastClock = os.clock()
RunService:BindToRenderStep("AuraV1_Render", Enum.RenderPriority.Camera.Value + 10, function()
    local now = os.clock()
    local dt = math.clamp(now - lastClock, 0, 0.1)
    lastClock = now
    renderStep(dt)
end)

applyResponsive()
setPage("home", true)
applyLang()
print("[AURA v1.0] loaded · unified UI (AURA 兵工厂) · author: 辞")
return "AURA v1.0 loaded"
]======]

-- ---------- 清理上一轮会话 ----------
local oldSession = (getgenv and getgenv().__AURA_LAUNCHER_SESSION) or nil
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

-- ---------- 文案 ----------
local strings = {
  zh = {
    freeSection = "FREE · 免费版", freeTitle = "免费版脚本中心",
    freeDesc = "免费版脚本收集中转站：收录通用 ESP / 飞行 / 移速，以及 15 款游戏共 45 个网络公开脚本，支持一键搜索。",
    freeFoot = "点击后自动下载并运行，随后关闭本启动页",
    btnFree = "进入免费版", btnLoading = "下载中…",
    statLib = "脚本数量", statStatus = "当前状态",
    valLib = "45 个脚本 · 15 款游戏", valReady = "就绪", valLoading = "加载中…", valError = "加载失败",

    paidSection = "PAID · 付费版", paidTitle = "付费版脚本中心",
    paidDesc = "付费版内嵌 4 款游戏脚本（Blade Ball / Natural Disaster Survival / Murder Mystery 2 / Arsenal）：自动校验白名单 → 识别当前游戏 → 自动导入对应脚本；未支持的游戏自动跳转免费版。",
    tagBeta = "白名单 · 内测",
    paidReady = "状态：等待验证",
    paidChecking = "状态：校验白名单…",
    paidDenied = "状态：账号未授权",
    paidDetecting = "状态：白名单通过，检测游戏…",
    paidImporting = "状态：正在导入 %s…",
    paidFallback = "状态：游戏未支持，跳转免费版…",
    paidFailed = "状态：导入失败",
    paidFoot = "白名单账号：PB_cyt（演示）· 自动识别并导入",
    btnPaid = "进入付费版", btnPaidBusy = "校验中…",

    toastDenied = "白名单校验失败：账号 %s 未授权！",
    toastFallback = "当前游戏暂不支持付费版，正在跳转免费版…",
    toastImportFail = "付费版脚本导入失败：%s",
    toastVerifiedTitle = "AURA · 付费版认证",
    toastVerifiedLine = "您已是付费版用户，通过验证",
    toastVerifiedGame = "当前游戏：%s",
    toastFail = "免费版加载失败：%s",
    toastTitle = "AURA · 提示",
    notesText = "AURA 启动页 · 免费版 / 付费版（白名单内测）\n作者：辞 · AURA v1.0",
  },
  en = {
    freeSection = "FREE", freeTitle = "Free Script Hub",
    freeDesc = "Free script relay hub: universal ESP / Fly / Speed plus 45 public online scripts across 15 games, with one-tap search.",
    freeFoot = "Downloads and runs, then closes this launcher",
    btnFree = "Enter Free", btnLoading = "Downloading...",
    statLib = "Library", statStatus = "State",
    valLib = "45 scripts · 15 games", valReady = "Ready", valLoading = "Loading...", valError = "Load failed",

    paidSection = "PAID", paidTitle = "Paid Script Hub",
    paidDesc = "Paid edition embeds 4 game scripts (Blade Ball / Natural Disaster Survival / Murder Mystery 2 / Arsenal): whitelist check → detect current game → auto-import the matching script; unsupported games jump back to the free hub.",
    tagBeta = "Whitelist · Beta",
    paidReady = "State: waiting for check",
    paidChecking = "State: checking whitelist...",
    paidDenied = "State: account not authorized",
    paidDetecting = "State: whitelist passed, detecting game...",
    paidImporting = "State: importing %s...",
    paidFallback = "State: game unsupported, opening free hub...",
    paidFailed = "State: import failed",
    paidFoot = "Whitelist demo: PB_cyt · auto-detect and import",
    btnPaid = "Enter Paid", btnPaidBusy = "Checking...",

    toastDenied = "Whitelist check failed: account %s is not authorized!",
    toastFallback = "This game is not supported in the paid edition yet. Opening the free hub...",
    toastImportFail = "Paid script import failed: %s",
    toastVerifiedTitle = "AURA · Paid Verified",
    toastVerifiedLine = "You are a paid user, verification passed",
    toastVerifiedGame = "Current game: %s",
    toastFail = "Free hub failed to load: %s",
    toastTitle = "AURA · Notice",
    notesText = "AURA Launcher · Free / Paid (whitelist demo)\nAuthor: 辞 · AURA v1.0",
  },
}

local ui = AuraUI.new({
  version = "AURA v1.0 · 启动页",
  author = "辞",
  game = "全游戏通用",
  lang = "zh",
  width = 460,
  height = 340,
  config = {},
  strings = strings,
  name = "AuraLauncherUI",
})

-- ---------- 小工具 ----------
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
-- 屏幕右下角提示条
-- ============================================================
local toast = Instance.new("Frame")
toast.Name = "AuraLauncherToast"
toast.Parent = ui.screen
toast.AnchorPoint = Vector2.new(1, 1)
toast.Size = UDim2.new(0, 300, 0, 50)
toast.BackgroundColor3 = C.dark
toast.BorderSizePixel = 0
toast.Visible = false
toast.ZIndex = 80
toast.Active = false
corner(toast, 12)
local toastStroke = stroke(toast, C.mint, 1)
toastStroke.Transparency = 0.45

local toastDot = Instance.new("Frame")
toastDot.Parent = toast
toastDot.Position = UDim2.new(0, 13, 0.5, -4)
toastDot.Size = UDim2.new(0, 8, 0, 8)
toastDot.BackgroundColor3 = C.mint
toastDot.BorderSizePixel = 0
corner(toastDot, 4)

local toastTitle = Instance.new("TextLabel")
toastTitle.Parent = toast
toastTitle.Position = UDim2.new(0, 29, 0, 7)
toastTitle.Size = UDim2.new(1, -40, 0, 12)
toastTitle.BackgroundTransparency = 1
toastTitle.Text = ""
toastTitle.TextColor3 = C.faint
toastTitle.Font = Enum.Font.GothamBold
toastTitle.TextSize = 8
toastTitle.TextXAlignment = Enum.TextXAlignment.Left

local toastMsg = Instance.new("TextLabel")
toastMsg.Parent = toast
toastMsg.Position = UDim2.new(0, 29, 0, 19)
toastMsg.Size = UDim2.new(1, -40, 0, 24)
toastMsg.BackgroundTransparency = 1
toastMsg.Text = ""
toastMsg.TextColor3 = C.card
toastMsg.Font = Enum.Font.GothamBold
toastMsg.TextSize = 11
toastMsg.TextXAlignment = Enum.TextXAlignment.Left
toastMsg.TextTruncate = Enum.TextTruncate.AtEnd

local TOAST_SHOWN = UDim2.new(1, -18, 1, -18)
local TOAST_HIDDEN = UDim2.new(1, 330, 1, -18)
local toastToken = 0
local toastTween = nil

local function showToast(msg, isError, hold)
  if not toast or not toast.Parent then return end
  toastToken = toastToken + 1
  local token = toastToken
  if toastTween then pcall(function() toastTween:Cancel() end) end
  local accent = isError and C.red or C.mint
  toastTitle.Text = ui:_t("toastTitle")
  toastMsg.Text = msg
  toastDot.BackgroundColor3 = accent
  toastStroke.Color = accent
  toast.Visible = true
  toast.Position = TOAST_HIDDEN
  toastTween = TweenService:Create(toast, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = TOAST_SHOWN })
  pcall(function() toastTween:Play() end)
  task.delay(hold or 2.8, function()
    if toastToken ~= token then return end
    if not toast or not toast.Parent then return end
    toastTween = TweenService:Create(toast, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = TOAST_HIDDEN })
    pcall(function() toastTween:Play() end)
    task.delay(0.24, function()
      if toastToken == token and toast and toast.Parent then toast.Visible = false end
    end)
  end)
end

-- ============================================================
-- 付费版验证成功提示（独立 ScreenGui，关闭启动页后仍在屏幕右下角显示）
-- ============================================================
local function showPaidVerifiedToast(gameName)
  local parent = ui.screen and ui.screen.Parent
  if not parent then return end
  local old = parent:FindFirstChild("AuraPaidVerifiedToast")
  if old then pcall(function() old:Destroy() end) end

  local sg = Instance.new("ScreenGui")
  sg.Name = "AuraPaidVerifiedToast"
  sg.ResetOnSpawn = false
  sg.IgnoreGuiInset = true
  sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
  sg.DisplayOrder = 10001
  sg.Parent = parent

  local box = Instance.new("Frame")
  box.Name = "Box"
  box.Parent = sg
  box.AnchorPoint = Vector2.new(1, 1)
  box.Size = UDim2.new(0, 320, 0, 66)
  box.Position = UDim2.new(1, 340, 1, -18)
  box.BackgroundColor3 = C.dark
  box.BorderSizePixel = 0
  box.Active = false
  corner(box, 12)
  local bs = stroke(box, C.mint, 1)
  bs.Transparency = 0.4

  local dot = Instance.new("Frame")
  dot.Parent = box
  dot.Position = UDim2.new(0, 14, 0.5, -4)
  dot.Size = UDim2.new(0, 8, 0, 8)
  dot.BackgroundColor3 = C.mint
  dot.BorderSizePixel = 0
  corner(dot, 4)

  local t1 = Instance.new("TextLabel")
  t1.Parent = box
  t1.Position = UDim2.new(0, 30, 0, 8)
  t1.Size = UDim2.new(1, -44, 0, 12)
  t1.BackgroundTransparency = 1
  t1.Text = ui:_t("toastVerifiedTitle")
  t1.TextColor3 = C.faint
  t1.Font = Enum.Font.GothamBold
  t1.TextSize = 8
  t1.TextXAlignment = Enum.TextXAlignment.Left

  local t2 = Instance.new("TextLabel")
  t2.Parent = box
  t2.Position = UDim2.new(0, 30, 0, 21)
  t2.Size = UDim2.new(1, -44, 0, 18)
  t2.BackgroundTransparency = 1
  t2.Text = ui:_t("toastVerifiedLine")
  t2.TextColor3 = C.card
  t2.Font = Enum.Font.GothamBold
  t2.TextSize = 12
  t2.TextXAlignment = Enum.TextXAlignment.Left
  t2.TextTruncate = Enum.TextTruncate.AtEnd

  local t3 = Instance.new("TextLabel")
  t3.Parent = box
  t3.Position = UDim2.new(0, 30, 0, 42)
  t3.Size = UDim2.new(1, -44, 0, 16)
  t3.BackgroundTransparency = 1
  t3.Text = string.format(ui:_t("toastVerifiedGame"), tostring(gameName or "—"))
  t3.TextColor3 = C.mint
  t3.Font = Enum.Font.GothamBold
  t3.TextSize = 10
  t3.TextXAlignment = Enum.TextXAlignment.Left
  t3.TextTruncate = Enum.TextTruncate.AtEnd

  local shown = UDim2.new(1, -18, 1, -18)
  local hidden = UDim2.new(1, 340, 1, -18)
  local inTween = TweenService:Create(box, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = shown })
  pcall(function() inTween:Play() end)

  task.delay(4.8, function()
    if not sg or not sg.Parent then return end
    local outTween = TweenService:Create(box, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = hidden })
    pcall(function() outTween:Play() end)
    task.delay(0.28, function()
      if sg and sg.Parent then pcall(function() sg:Destroy() end) end
    end)
  end)
end

-- ============================================================
-- 通用执行工具
-- ============================================================
local function normalizeName(s)
  return tostring(s or ""):lower()
end

local function isWhitelisted(name)
  local target = normalizeName(name)
  if target == "" then return false end
  for _, n in ipairs(WHITELIST) do
    if normalizeName(n) == target then return true end
  end
  return false
end

local function fetchSource(url)
  local okHttp, src = pcall(function() return game:HttpGet(url, true) end)
  if not okHttp or type(src) ~= "string" or #src == 0 then
    local ok2, src2 = pcall(function() return game:HttpGet(url) end)
    if ok2 and type(src2) == "string" and #src2 > 0 then
      src = src2
      okHttp = true
    end
  end
  if okHttp and type(src) == "string" and #src > 0 then return src, nil end
  return nil, src
end

local function compileAndRun(src, chunkName)
  if type(loadstring) ~= "function" then return false, "loadstring unavailable" end
  if type(src) ~= "string" or #src == 0 then return false, "empty source" end
  local fn, cerr = loadstring(src, chunkName)
  if not fn then return false, cerr or "loadstring failed" end
  local ok, err = pcall(fn)
  if not ok then return false, err end
  return true, nil
end

local function runRemote(url, chunkName)
  local src, ferr = fetchSource(url)
  if not src then return false, ferr end
  return compileAndRun(src, chunkName)
end

-- ============================================================
-- 选项逻辑
-- ============================================================
local freeBtn, statFreeCount, statStatus, paidBtn, paidStatus
local loading = false
local paidBusy = false
local closed = false
local statusKey = "valReady"
local statusErr = false
local paidState = { kind = "ready", extra = "" }
local session

local function setStatus(key, isErr)
  statusKey = key
  statusErr = isErr == true
  if statStatus then
    statStatus.Text = ui:_t(key)
    statStatus.TextColor3 = statusErr and C.red or C.text
  end
end

local PAID_STATUS_KEY = {
  ready = "paidReady",
  checking = "paidChecking",
  denied = "paidDenied",
  detecting = "paidDetecting",
  importing = "paidImporting",
  fallback = "paidFallback",
  failed = "paidFailed",
}

local function refreshPaidStatus()
  if not paidStatus then return end
  local key = PAID_STATUS_KEY[paidState.kind] or "paidReady"
  local text = ui:_t(key)
  if paidState.kind == "importing" then
    text = string.format(text, tostring(paidState.extra or ""))
  end
  paidStatus.Text = text
  local isErr = (paidState.kind == "denied" or paidState.kind == "failed")
  paidStatus.TextColor3 = isErr and C.red or C.text
end

local function closeLauncher()
  if closed then return end
  closed = true
  if getgenv then
    local cur = getgenv().__AURA_LAUNCHER_SESSION
    if cur == session then getgenv().__AURA_LAUNCHER_SESSION = nil end
  end
  pcall(function() ui:destroy() end)
end

local function failFree(msgKey, errText)
  loading = false
  if freeBtn then freeBtn.Text = ui:_t("btnFree") end
  setStatus("valError", true)
  local text = string.format(ui:_t(msgKey), tostring(errText):sub(1, 44))
  showToast(text, true, 3.2)
end

local function failPaid(msgKey, errText)
  paidBusy = false
  if paidBtn then paidBtn.Text = ui:_t("btnPaid") end
  paidState.kind = "failed"
  refreshPaidStatus()
  local text = string.format(ui:_t(msgKey), tostring(errText):sub(1, 44))
  showToast(text, true, 3.2)
end

local function runFree()
  if loading or closed then return end
  loading = true
  if freeBtn then freeBtn.Text = ui:_t("btnLoading") end
  setStatus("valLoading", false)
  task.spawn(function()
    local ok, err = runRemote(FREE_URL, "=AURA_Hub_Free")
    if ok then
      closeLauncher()
    else
      failFree("toastFail", err)
    end
  end)
end

local function runPaid()
  if paidBusy or closed then return end
  paidBusy = true
  if paidBtn then paidBtn.Text = ui:_t("btnPaidBusy") end
  paidState.kind = "checking"
  refreshPaidStatus()

  task.spawn(function()
    -- 1) 执行脚本之前：先检测白名单
    local playerName = LP.Name
    if not isWhitelisted(playerName) then
      paidBusy = false
      if paidBtn then paidBtn.Text = ui:_t("btnPaid") end
      paidState.kind = "denied"
      refreshPaidStatus()
      showToast(string.format(ui:_t("toastDenied"), tostring(playerName)), true, 3.4)
      return
    end

    -- 2) 自动检测当前游戏
    paidState.kind = "detecting"
    refreshPaidStatus()
    task.wait(0.12)

    local placeId = game.PlaceId
    local info = PAID_GAMES[placeId]
    if not info then
      -- 3a) 未支持的游戏：自动跳转免费版
      paidState.kind = "fallback"
      refreshPaidStatus()
      showToast(ui:_t("toastFallback"), false, 2.2)
      task.wait(0.35)
      local ok, err = runRemote(FREE_URL, "=AURA_Hub_Free")
      if ok then
        closeLauncher()
      else
        failPaid("toastFail", err)
      end
      return
    end

    -- 3b) 支持的游戏：自动导入对应的内嵌游戏脚本
    paidState.kind = "importing"
    paidState.extra = info.label
    refreshPaidStatus()
    task.wait(0.1)

    local okGame, errGame = compileAndRun(PAID_SRC[info.key], "=PAID_" .. info.key)
    if not okGame then
      failPaid("toastImportFail", errGame)
      return
    end

    -- 进入付费版成功：右下角弹出认证提示 + 当前游戏名（独立 ScreenGui，关闭启动页后保留）
    showPaidVerifiedToast(info.name)

    paidBusy = false
    closeLauncher()
  end)
end

-- ============================================================
-- 卡片：免费版 / 付费版
-- ============================================================
local cardFree = ui:card(ui.homeFrame, 340, 1, "freeSection", "freeTitle")
ui:label(cardFree, 14, 54, 312, 40, "freeDesc", { Bold = false, Size = 10, Color = C.muted, Wrap = true, Top = true })
statFreeCount = ui:stat(cardFree, 14, 98, "statLib")
statStatus = ui:stat(cardFree, 176, 98, "statStatus")
freeBtn = ui:button(cardFree, 14, 148, 312, 36, "btnFree", true, runFree)
ui:label(cardFree, 14, 190, 312, 14, "freeFoot", { Bold = false, Size = 9, Color = C.faint })

local cardPaid = ui:card(ui.homeFrame, 340, 2, "paidSection", "paidTitle")
local pill = Instance.new("Frame")
pill.Parent = cardPaid
pill.Position = UDim2.new(0, 340 - 14 - 88, 0, 23)
pill.Size = UDim2.new(0, 88, 0, 20)
pill.BackgroundColor3 = C.soft
pill.BorderSizePixel = 0
corner(pill, 10)
ui:label(pill, 0, 0, 88, 20, "tagBeta", { Bold = true, Size = 9, Color = C.red, Align = Enum.TextXAlignment.Center })
ui:label(cardPaid, 14, 54, 312, 40, "paidDesc", { Bold = false, Size = 10, Color = C.muted, Wrap = true, Top = true })
paidStatus = ui:label(cardPaid, 14, 98, 312, 20, "paidReady", { Bold = true, Size = 10, Color = C.text })
paidBtn = ui:button(cardPaid, 14, 148, 312, 36, "btnPaid", false, runPaid)
ui:label(cardPaid, 14, 190, 312, 14, "paidFoot", { Bold = false, Size = 9, Color = C.faint })

-- ---------- 动态文案同步 ----------
local baseSetLang = ui.setLang
local function syncDynamic()
  if statFreeCount then statFreeCount.Text = ui:_t("valLib") end
  setStatus(statusKey, statusErr)
  refreshPaidStatus()
end

ui.setLang = function(self, code)
  baseSetLang(self, code)
  syncDynamic()
end

syncDynamic()

-- ---------- 调试 / 清理接口 ----------
session = { cleanup = closeLauncher }
if getgenv then getgenv().__AURA_LAUNCHER_SESSION = session end

return {
  ui = ui,
  session = session,
  runFree = runFree,
  runPaid = runPaid,
  closeLauncher = closeLauncher,
  freeBtn = freeBtn,
  paidBtn = paidBtn,
  toast = toast,
  toastMsg = toastMsg,
  statStatus = statStatus,
  statFreeCount = statFreeCount,
  paidStatus = paidStatus,
  showPaidVerifiedToast = showPaidVerifiedToast,
  whitelist = WHITELIST,
  isWhitelisted = isWhitelisted,
}