-- ============================================================
-- AURA 脚本中心 · 免费版
-- 作者：辞
-- 基础界面沿用 AURA_UI v1.0 的配色、组件与交互风格
--
-- 定位：脚本收集中转站（免费版）
--   · 免费版只收录网络公开脚本；付费版脚本不在本文件内
--   · 两大分区：通用 / 其他游戏（15 款游戏，每款至少 2 个脚本）
--   · 顶部搜索栏：输入关键词后点击「搜索」或按回车，一键搜索
--   · 点击卡片右侧「载入」会在线拉取并执行对应公开脚本
--   · 设置页：中 / 英文实时切换、关于、小字说明
--   · 适配安卓 / PC：优先 gethui()，回退 PlayerGui；拖动、折叠图标、自适应缩放
--
-- 用法：
--   用执行器直接运行本文件（单文件自包含，UI 已内嵌）
--
-- 以后往免费版加脚本（两种写法，二选一）：
--   1) 网络脚本：填 url
--      { id="bf_xxx", game="bloxfruits", title="…", titleEn="…",
--        desc="…", descEn="…", tags={"整合"}, by="作者/仓库",
--        url="https://raw.githubusercontent.com/…/xxx.lua" }
--   2) 内联源码：把脚本正文放进 source
--      { id="bf_yyy", game="bloxfruits", title="…", titleEn="…",
--        desc="…", descEn="…", tags={"整合"}, by="作者",
--        source = [=[ 这里粘贴 Lua 源码 ]=] }
--   game 可填 "universal"（通用）或 GAME_META 里的游戏 id
--
-- 网络脚本来源（免费版）：
--   Aether Hub（MIT）、Sky Hub、Redz Hub、Vynixius、Vynixius-Scripts、
--   Griffin(idonthaveoneatm)、Kytherion Hub、UltimateSkidder59、lynxwoo、
--   robloxscripter109、Tokyo X、Doggue Hub、117、Stratxgy、VapeVoidware、
--   saninarchawee、Sander Hub、g3st1、辞 · AURA（飞行面板）
-- ============================================================

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local WS = game:GetService("Workspace")
local LP = Players.LocalPlayer

-- ============================================================
-- 配色（沿用 AURA UI）
-- ============================================================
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
-- 文案（中 / 英）
-- ============================================================
local STRINGS = {
    zh = {
        brandSub = "脚本中心",
        badgeFree = "免费版",
        navAll = "全部", navUniversal = "通用", navGames = "其他游戏", navSettings = "设置",
        onlineShort = "%d 在线",
        searchPh = "搜索脚本 / 游戏 / 关键词…",
        searchBtn = "搜索",
        searchClear = "清空",
        searchResult = "搜索 “%s” · %d 个结果",
        groupCount = "%d 个脚本",
        sidebarCount = "%d 脚本 · %d 游戏",
        netScript = "网络脚本",
        load = "载入", loading = "载入中…", reload = "再次载入", retry = "重试",
        toastOk = "已载入：%s",
        toastErr = "失败：%s",
        noResult = "没有找到匹配的脚本",
        noResultHint = "换个关键词，或点下面的热门搜索：",
        settingsLabel = "SETTINGS · 设置", settingsTitle = "设置",
        langLabel = "语言", langHint = "界面文案与脚本标题即时切换",
        langZh = "中文", langEn = "English",
        aboutLabel = "ABOUT · 关于", aboutTitle = "关于",
        rowVersion = "版本", rowAuthor = "作者", rowPlatform = "平台", rowCount = "收录", rowSource = "来源",
        versionVal = "AURA 脚本中心 · 免费版",
        authorVal = "辞",
        platformVal = "Roblox · Android / PC",
        countVal = "%d 个脚本 · %d 款游戏",
        sourceVal = "网络公开脚本（免费版）",
        notesLabel = "NOTES · 小字", notesTitle = "小字",
        notesText = "AURA 脚本中心 · 免费版\n作者：辞\n\n免费版仅收录网络公开脚本，付费版脚本不在此列表。\n点击卡片右侧「载入」会在线拉取并执行对应公开脚本；脚本均由第三方作者提供，请自行确认来源。\n\n往列表加脚本：在文件顶部 CATALOG 中按格式追加 url 或 source 条目即可。",
    },
    en = {
        brandSub = "Script Hub",
        badgeFree = "免费版",
        navAll = "All", navUniversal = "Universal", navGames = "Games", navSettings = "Settings",
        onlineShort = "%d online",
        searchPh = "Search scripts / games / keywords...",
        searchBtn = "Search",
        searchClear = "Clear",
        searchResult = "Search “%s” · %d results",
        groupCount = "%d scripts",
        sidebarCount = "%d scripts · %d games",
        netScript = "Online",
        load = "Load", loading = "Loading...", reload = "Reload", retry = "Retry",
        toastOk = "Loaded: %s",
        toastErr = "Failed: %s",
        noResult = "No matching scripts",
        noResultHint = "Try another keyword or tap a hot search:",
        settingsLabel = "SETTINGS", settingsTitle = "Settings",
        langLabel = "Language", langHint = "UI text and script titles switch instantly",
        langZh = "中文", langEn = "English",
        aboutLabel = "ABOUT", aboutTitle = "About",
        rowVersion = "Version", rowAuthor = "Author", rowPlatform = "Platform", rowCount = "Library", rowSource = "Source",
        versionVal = "AURA Script Hub · 免费版",
        authorVal = "辞",
        platformVal = "Roblox · Android / PC",
        countVal = "%d scripts · %d games",
        sourceVal = "Public online scripts (free edition)",
        notesLabel = "NOTES", notesTitle = "Notes",
        notesText = "AURA Script Hub · 免费版\nAuthor: 辞\n\nThis free edition only lists public online scripts; paid-edition scripts are not included.\nTap “Load” on a card to fetch and run the corresponding public script. Scripts are provided by third-party authors; check the source yourself before running.\n\nTo add a script, append an entry with url or source to CATALOG at the top of this file.",
    },
}

-- ============================================================
-- 目录：分类
-- ============================================================
local GAME_META = {
    universal = { name = "通用", en = "Universal" },
    bloxfruits = { name = "Blox Fruits", en = "Blox Fruits" },
    bladeball = { name = "Blade Ball", en = "Blade Ball" },
    rivals = { name = "Rivals", en = "Rivals" },
    arsenal = { name = "Arsenal", en = "Arsenal" },
    mm2 = { name = "Murder Mystery 2", en = "Murder Mystery 2" },
    ps99 = { name = "Pet Simulator 99", en = "Pet Simulator 99" },
    dahood = { name = "Da Hood", en = "Da Hood" },
    bedwars = { name = "BedWars", en = "BedWars" },
    jailbreak = { name = "Jailbreak", en = "Jailbreak" },
    doors = { name = "Doors", en = "Doors" },
    towerofhell = { name = "Tower of Hell", en = "Tower of Hell" },
    prisonlife = { name = "Prison Life", en = "Prison Life" },
    scp3008 = { name = "3008", en = "3008" },
    brookhaven = { name = "Brookhaven RP", en = "Brookhaven RP" },
    fisch = { name = "Fisch", en = "Fisch" },
}

local GAME_ORDER = {
    "bloxfruits", "bladeball", "rivals", "arsenal", "mm2", "ps99", "dahood", "bedwars",
    "jailbreak", "doors", "towerofhell", "prisonlife", "scp3008", "brookhaven", "fisch",
}

-- ============================================================
-- 目录：脚本条目（免费版 · 网络公开脚本）
--   url / source 二选一；source 为内联源码（等用户发脚本时使用）
-- ============================================================
local AETHER = "https://raw.githubusercontent.com/nguyenthetri2k1/aether-hub/main/hub/scripts/"
local SKYHUB = "https://raw.githubusercontent.com/yofriendfromschool1/Sky-Hub/main/games/"
local GRIFFIN = "https://raw.githubusercontent.com/idonthaveoneatm/lua/normal/games/"
local VYNIXIUS = "https://raw.githubusercontent.com/RegularVynixu/Vynixius/main/"

local CATALOG = {
    -- ---------- 通用（Aether Hub · MIT） ----------
    { id = "u_fullbright", game = "universal", title = "全亮视野", titleEn = "Fullbright",
      desc = "提亮场景并关闭雾效与阴影，看清暗处。",
      descEn = "Brightens the scene and removes fog and shadows.",
      tags = { "视觉", "亮度" }, by = "Aether Hub", url = AETHER .. "fullbright.lua" },
    { id = "u_speed", game = "universal", title = "移速提升", titleEn = "Speed Boost",
      desc = "将行走速度设为 32，可按脚本内注释自行修改。",
      descEn = "Sets walk speed to 32; edit the value inside the script if needed.",
      tags = { "移动", "速度" }, by = "Aether Hub", url = AETHER .. "speed.lua" },
    { id = "u_jump", game = "universal", title = "跳跃增强", titleEn = "Jump Boost",
      desc = "切换到 JumpPower 模式，并把跳跃力度提升到 75。",
      descEn = "Switches to JumpPower and raises jump power to 75.",
      tags = { "移动", "跳跃" }, by = "Aether Hub", url = AETHER .. "jump.lua" },
    { id = "u_noclip", game = "universal", title = "无碰撞", titleEn = "NoClip",
      desc = "关闭本地角色碰撞，再次运行脚本即可恢复。",
      descEn = "Turns off collision for your character; run again to restore it.",
      tags = { "移动", "穿墙" }, by = "Aether Hub", url = AETHER .. "noclip.lua" },
    { id = "u_esp", game = "universal", title = "玩家 ESP", titleEn = "Player ESP",
      desc = "用 Highlight 轮廓标记其他玩家，无需外部资源。",
      descEn = "Outlines other players with Highlight instances, no external assets.",
      tags = { "视觉", "ESP" }, by = "Aether Hub", url = AETHER .. "esp.lua" },
    { id = "u_fly", game = "universal", title = "飞行", titleEn = "Fly",
      desc = "AURA 飞行面板：飞行总开关、速度层数、上限速度与按住升降。",
      descEn = "AURA fly panel: master toggle, speed layers, max speed and hold-to-lift controls.",
      tags = { "移动", "飞行" }, by = "辞 · AURA",
      url = "https://raw.githubusercontent.com/shuangzuishuai/Aura-sciptr/refs/heads/main/Fly_AuraUI.lua" },
    { id = "u_antiafk", game = "universal", title = "防挂机", titleEn = "Anti-AFK",
      desc = "空闲时发送轻量输入脉冲，保持会话在线。",
      descEn = "Sends a light input pulse when the client idles.",
      tags = { "工具", "挂机" }, by = "Aether Hub", url = AETHER .. "antiafk.lua" },
    { id = "u_teleport", game = "universal", title = "鼠标传送", titleEn = "Click Teleport",
      desc = "把角色传送到鼠标当前指向的位置。",
      descEn = "Moves your character to the current mouse target.",
      tags = { "工具", "传送" }, by = "Aether Hub", url = AETHER .. "teleport.lua" },
    { id = "u_fpsboost", game = "universal", title = "帧率优化", titleEn = "FPS Boost",
      desc = "降低场景渲染开销，不改动游戏数值。",
      descEn = "Lowers visual cost without touching gameplay values.",
      tags = { "工具", "帧率" }, by = "Aether Hub", url = AETHER .. "fpsboost.lua" },
    { id = "u_rejoin", game = "universal", title = "重新加入", titleEn = "Rejoin",
      desc = "重新连接当前游戏房间。",
      descEn = "Reconnects to the current place.",
      tags = { "工具", "重连" }, by = "Aether Hub", url = AETHER .. "rejoin.lua" },

    -- ---------- Blox Fruits ----------
    { id = "bf_skyhub", game = "bloxfruits", title = "Sky Hub · Blox Fruits 整合", titleEn = "Sky Hub · Blox Fruits",
      desc = "Sky Hub 的 Blox Fruits 整合菜单，包含常用自动与移动类模块。",
      descEn = "Sky Hub's Blox Fruits menu with common automation and movement modules.",
      tags = { "整合", "自动" }, by = "Sky Hub", url = SKYHUB .. "bloxfruits.lua" },
    { id = "bf_redz", game = "bloxfruits", title = "Redz Hub · Blox Fruits", titleEn = "Redz Hub · Blox Fruits",
      desc = "Redz 中心脚本，支持 Blox Fruits（同时兼容 Meme Sea 等游戏）。",
      descEn = "Redz hub script supporting Blox Fruits (also compatible with Meme Sea).",
      tags = { "整合", "Redz" }, by = "tlredz",
      url = "https://raw.githubusercontent.com/tlredz/Scripts/refs/heads/main/main.luau" },

    -- ---------- Blade Ball ----------
    { id = "bb_skyhub", game = "bladeball", title = "Sky Hub · Blade Ball 整合", titleEn = "Sky Hub · Blade Ball",
      desc = "Sky Hub 的 Blade Ball 整合菜单，含自动招架与战斗辅助模块。",
      descEn = "Sky Hub's Blade Ball menu with auto parry and combat modules.",
      tags = { "整合", "招架" }, by = "Sky Hub", url = SKYHUB .. "bladeball.lua" },
    { id = "bb_tokyox", game = "bladeball", title = "Tokyo X · Blade Ball 自动招架", titleEn = "Tokyo X · Blade Ball Auto Parry",
      desc = "支持自动招架、锁定目标，并可选择多种招架方式。",
      descEn = "Auto parry, target lock and multiple selectable parry methods.",
      tags = { "招架", "自动" }, by = "Tokyo X",
      url = "https://raw.githubusercontent.com/hyuxalt/tokyoX/refs/heads/main/loader" },
    { id = "bb_doggue", game = "bladeball", title = "Doggue Hub · Blade Ball", titleEn = "Doggue Hub · Blade Ball",
      desc = "Doggue Hub 的 Blade Ball 自动招架与战斗脚本。",
      descEn = "Doggue Hub's Blade Ball auto parry and combat script.",
      tags = { "招架", "战斗" }, by = "Doggue Hub",
      url = "https://raw.githubusercontent.com/jaelll-lll/Doggue-Hub/main/loader.lua" },

    -- ---------- Rivals ----------
    { id = "rv_skyhub", game = "rivals", title = "Sky Hub · Rivals 整合", titleEn = "Sky Hub · Rivals",
      desc = "Sky Hub 的 Rivals 整合菜单，含锁定与战斗辅助模块。",
      descEn = "Sky Hub's Rivals menu with lock-on and combat modules.",
      tags = { "整合", "锁定" }, by = "Sky Hub", url = SKYHUB .. "rivals.lua" },
    { id = "rv_lynx", game = "rivals", title = "Rivals · Silent Aim 套件", titleEn = "Rivals · Silent Aim Suite",
      desc = "包含 Silent Aim、Triggerbot、Aimbot 与皮肤更改。",
      descEn = "Includes Silent Aim, Triggerbot, Aimbot and skin changer.",
      tags = { "自瞄", "Silent Aim" }, by = "lynxwoo",
      url = "https://raw.githubusercontent.com/lynxwoo/UniversalScript/refs/heads/main/Rivals" },
    { id = "rv_skin", game = "rivals", title = "Rivals Tool Customizer", titleEn = "Rivals Tool Customizer",
      desc = "自定义 Rivals 中武器的外观与皮肤。",
      descEn = "Customizes the look and skins of weapons in Rivals.",
      tags = { "皮肤", "外观" }, by = "robloxscripter109",
      url = "https://raw.githubusercontent.com/robloxscripter109/rivals-skin-changer/refs/heads/main/Rivals%20Skin%20Changer.Lua" },

    -- ---------- Arsenal ----------
    { id = "ar_skyhub", game = "arsenal", title = "Sky Hub · Arsenal 整合", titleEn = "Sky Hub · Arsenal",
      desc = "Sky Hub 的 Arsenal 整合菜单，含自瞄与战斗辅助模块。",
      descEn = "Sky Hub's Arsenal menu with aim and combat modules.",
      tags = { "整合", "自瞄" }, by = "Sky Hub", url = SKYHUB .. "arsenal.lua" },
    { id = "ar_kytherion", game = "arsenal", title = "Kytherion · Arsenal 无 Key 脚本", titleEn = "Kytherion · Arsenal Keyless",
      desc = "包含 Aimbot 与 Box ESP 的 Arsenal 辅助脚本。",
      descEn = "Arsenal helper with Aimbot and Box ESP.",
      tags = { "自瞄", "ESP" }, by = "Kytherion Hub",
      url = "https://raw.githubusercontent.com/LeeMc123-dev/Arsenal/refs/heads/main/Arsenal.lua" },
    { id = "ar_ult", game = "arsenal", title = "Arsenal Script · 自瞄与 ESP", titleEn = "Arsenal Script · Aimbot & ESP",
      desc = "带可调 FOV 的 Aimbot、Silent Aim 与 ESP（盒子、追踪线、血条）。",
      descEn = "Aimbot with adjustable FOV, Silent Aim and ESP (box, tracers, health bars).",
      tags = { "自瞄", "Silent Aim", "ESP" }, by = "UltimateSkidder59",
      url = "https://raw.githubusercontent.com/UltimateSkidder59/Arsenal-Script/main/script.lua" },

    -- ---------- Murder Mystery 2 ----------
    { id = "mm2_skyhub", game = "mm2", title = "Sky Hub · Murder Mystery 2 整合", titleEn = "Sky Hub · Murder Mystery 2",
      desc = "Sky Hub 的 Murder Mystery 2 整合菜单，含角色与战斗辅助。",
      descEn = "Sky Hub's Murder Mystery 2 menu with role and combat helpers.",
      tags = { "整合", "MM2" }, by = "Sky Hub", url = SKYHUB .. "murdermystery2.lua" },
    { id = "mm2_esp", game = "mm2", title = "Griffin · MM2 Simple ESP", titleEn = "Griffin · MM2 Simple ESP",
      desc = "按杀手 / 警长 / 平民身份显示的简化透视，可选 Chams。",
      descEn = "Simple role-aware ESP for Murder Mystery 2 with optional chams.",
      tags = { "ESP", "身份透视" }, by = "griffindoescooking",
      url = GRIFFIN .. "MurderMystery2/simpleESP.lua" },

    -- ---------- Pet Simulator 99 ----------
    { id = "ps99_skyhub", game = "ps99", title = "Sky Hub · Pet Simulator 99 整合", titleEn = "Sky Hub · Pet Simulator 99",
      desc = "Sky Hub 的 Pet Simulator 99 整合菜单。",
      descEn = "Sky Hub's Pet Simulator 99 menu.",
      tags = { "整合", "PS99" }, by = "Sky Hub", url = SKYHUB .. "petsimulator99.lua" },
    { id = "ps99_solara", game = "ps99", title = "Griffin · PS99 自动农场", titleEn = "Griffin · PS99 Auto Farm",
      desc = "Pet Simulator 99 的自动农场与收集辅助脚本（Solara 版本）。",
      descEn = "Pet Simulator 99 auto farm and collection helper (Solara version).",
      tags = { "自动", "农场" }, by = "griffindoescooking",
      url = GRIFFIN .. "PetSimulator99/SolaraVersion.lua" },
    { id = "ps99_rank", game = "ps99", title = "Griffin · PS99 自动升级", titleEn = "Griffin · PS99 Auto Ranker",
      desc = "自动挂机提升 Rank 等级的辅助脚本。",
      descEn = "Automatically grinds to raise your Rank.",
      tags = { "自动", "挂机" }, by = "griffindoescooking",
      url = GRIFFIN .. "PetSimulator99/autoRanker.lua" },

    -- ---------- Da Hood ----------
    { id = "dh_skyhub", game = "dahood", title = "Sky Hub · Da Hood 整合", titleEn = "Sky Hub · Da Hood",
      desc = "Sky Hub 的 Da Hood 整合菜单，含战斗与移动辅助模块。",
      descEn = "Sky Hub's Da Hood menu with combat and movement modules.",
      tags = { "整合", "战斗" }, by = "Sky Hub", url = SKYHUB .. "dahood.lua" },
    { id = "dh_117", game = "dahood", title = "117 Da Hood GUI v8.3", titleEn = "117 Da Hood GUI v8.3",
      desc = "117 制作的 Da Hood 多功能面板，含移速、跳跃等选项。",
      descEn = "Multi-feature Da Hood panel by 117 with speed, jump and more.",
      tags = { "面板", "移速" }, by = "117",
      url = "https://raw.githubusercontent.com/x7q4mz91/117-Dahood-GUI/317bbe87f92b154af76ab3df70c63e5b6142a152/117-Dahood-GUI" },
    { id = "dh_lock", game = "dahood", title = "DH-Lua-Lock 自瞄锁定", titleEn = "DH-Lua-Lock Aimlock",
      desc = "面向 Da Hood 与 Hood Customs 的自瞄锁定模块，可调 FOV。",
      descEn = "Aimlock module for Da Hood and Hood Customs with adjustable FOV.",
      tags = { "自瞄", "锁定" }, by = "Stratxgy",
      url = "https://raw.githubusercontent.com/Stratxgy/DH-Lua-Lock/refs/heads/main/Main.lua" },

    -- ---------- BedWars ----------
    { id = "bw_skyhub", game = "bedwars", title = "Sky Hub · BedWars 整合", titleEn = "Sky Hub · BedWars",
      desc = "Sky Hub 的 BedWars 整合菜单，含战斗与资源辅助模块。",
      descEn = "Sky Hub's BedWars menu with combat and resource modules.",
      tags = { "整合", "战斗" }, by = "Sky Hub", url = SKYHUB .. "bedwars.lua" },
    { id = "bw_vape", game = "bedwars", title = "Voidware · BedWars", titleEn = "Voidware · BedWars",
      desc = "Voidware 的 BedWars 无 Key 功能面板。",
      descEn = "Voidware's keyless BedWars menu.",
      tags = { "整合", "无Key" }, by = "VapeVoidware",
      url = "https://raw.githubusercontent.com/VapeVoidware/vapevoidware/main/NewMainScript.lua" },

    -- ---------- Jailbreak ----------
    { id = "jb_skyhub", game = "jailbreak", title = "Sky Hub · Jailbreak 整合", titleEn = "Sky Hub · Jailbreak",
      desc = "Sky Hub 的 Jailbreak 整合菜单。",
      descEn = "Sky Hub's Jailbreak menu.",
      tags = { "整合", "JB" }, by = "Sky Hub", url = SKYHUB .. "jailbreak.lua" },
    { id = "jb_vyn", game = "jailbreak", title = "Vynixius · Jailbreak", titleEn = "Vynixius · Jailbreak",
      desc = "Vynixius 系列的 Jailbreak 多功能脚本。",
      descEn = "The Vynixius Jailbreak multi-tool script.",
      tags = { "整合", "Vynixius" }, by = "RegularVynixu", url = VYNIXIUS .. "Jailbreak/Script.lua" },

    -- ---------- Doors ----------
    { id = "dr_skyhub", game = "doors", title = "Sky Hub · Doors 整合", titleEn = "Sky Hub · Doors",
      desc = "Sky Hub 的 Doors 整合菜单。",
      descEn = "Sky Hub's Doors menu.",
      tags = { "整合", "Doors" }, by = "Sky Hub", url = SKYHUB .. "doors.lua" },
    { id = "dr_vyn", game = "doors", title = "Vynixius · Doors", titleEn = "Vynixius · Doors",
      desc = "Vynixius 系列的 Doors 多功能辅助脚本。",
      descEn = "The Vynixius Doors helper script.",
      tags = { "整合", "Vynixius" }, by = "RegularVynixu", url = VYNIXIUS .. "Doors/Script.lua" },

    -- ---------- Tower of Hell ----------
    { id = "toh_skyhub", game = "towerofhell", title = "Sky Hub · Tower of Hell 整合", titleEn = "Sky Hub · Tower of Hell",
      desc = "Sky Hub 的 Tower of Hell 整合菜单。",
      descEn = "Sky Hub's Tower of Hell menu.",
      tags = { "整合", "跑酷" }, by = "Sky Hub", url = SKYHUB .. "towerofhell.lua" },
    { id = "toh_vyn", game = "towerofhell", title = "Vynixius · Tower of Hell", titleEn = "Vynixius · Tower of Hell",
      desc = "Vynixius 系列的 Tower of Hell 闯关辅助脚本。",
      descEn = "The Vynixius Tower of Hell helper script.",
      tags = { "整合", "跑酷" }, by = "RegularVynixu", url = VYNIXIUS .. "Tower%20of%20Hell/Script.lua" },

    -- ---------- Prison Life ----------
    { id = "pl_skyhub", game = "prisonlife", title = "Sky Hub · Prison Life 整合", titleEn = "Sky Hub · Prison Life",
      desc = "Sky Hub 的 Prison Life 整合菜单。",
      descEn = "Sky Hub's Prison Life menu.",
      tags = { "整合", "Prison" }, by = "Sky Hub", url = SKYHUB .. "prisonlife.lua" },
    { id = "pl_vyn", game = "prisonlife", title = "Vynixius · Prison Life", titleEn = "Vynixius · Prison Life",
      desc = "Vynixius 系列的 Prison Life 多功能脚本。",
      descEn = "The Vynixius Prison Life multi-tool script.",
      tags = { "整合", "Vynixius" }, by = "RegularVynixu", url = VYNIXIUS .. "Prison%20Life/Script.lua" },

    -- ---------- 3008 ----------
    { id = "s3008_skyhub", game = "scp3008", title = "Sky Hub · 3008 整合", titleEn = "Sky Hub · 3008",
      desc = "Sky Hub 的 3008 整合菜单。",
      descEn = "Sky Hub's 3008 menu.",
      tags = { "整合", "生存" }, by = "Sky Hub", url = SKYHUB .. "3008.lua" },
    { id = "s3008_sanin", game = "scp3008", title = "SCP-3008 · LocalPlayer Hub", titleEn = "SCP-3008 · LocalPlayer Hub",
      desc = "包含生存、物品搬运与保护等功能的 3008 本地脚本。",
      descEn = "SCP-3008 helper with survival, item carrying and protection tools.",
      tags = { "生存", "物品" }, by = "saninarchawee",
      url = "https://raw.githubusercontent.com/saninarchawee-prog/Scp-3008/refs/heads/main/lua" },

    -- ---------- Brookhaven RP ----------
    { id = "bh_skyhub", game = "brookhaven", title = "Sky Hub · Brookhaven RP 整合", titleEn = "Sky Hub · Brookhaven RP",
      desc = "Sky Hub 的 Brookhaven RP 整合菜单。",
      descEn = "Sky Hub's Brookhaven RP menu.",
      tags = { "整合", "RP" }, by = "Sky Hub", url = SKYHUB .. "brookhavenrp.lua" },
    { id = "bh_sander", game = "brookhaven", title = "Sander XY · Brookhaven", titleEn = "Sander XY · Brookhaven",
      desc = "Brookhaven 综合娱乐脚本：房屋、车辆、嘉年华与传送等。",
      descEn = "Brookhaven fun script with house, car, carnival and teleport tools.",
      tags = { "娱乐", "传送" }, by = "Sander Hub",
      url = "https://raw.githubusercontent.com/kigredns/testUIDK/refs/heads/main/panel.lua" },

    -- ---------- Fisch ----------
    { id = "fisch_griffin", game = "fisch", title = "Griffin · Fisch 自动钓鱼", titleEn = "Griffin · Fisch Auto Fish",
      desc = "支持自动抛竿、收线、摇杆与完美收杆的 Fisch 脚本。",
      descEn = "Fisch script with auto cast, reel, shake and perfect catch.",
      tags = { "钓鱼", "自动" }, by = "griffindoescooking",
      url = GRIFFIN .. "Fisch/source.lua" },
    { id = "fisch_g3st1", game = "fisch", title = "Fisch Script · 钓鱼辅助面板", titleEn = "Fisch Script · Fishing Panel",
      desc = "提供自定义卷线轮尺寸、自动摇杆（Auto Shake）等钓鱼选项。",
      descEn = "Fishing panel with custom reel size and auto shake options.",
      tags = { "钓鱼", "自动" }, by = "g3st1",
      url = "https://raw.githubusercontent.com/g3st1/fisch-script/main/Main.lua" },
}

local HOT_SEARCHES = {
    { label = "ESP", q = "ESP", w = 44 },
    { label = "飞行", q = "飞行", w = 44 },
    { label = "自动", q = "自动", w = 44 },
    { label = "招架", q = "招架", w = 44 },
    { label = "钓鱼", q = "钓鱼", w = 44 },
    { label = "Blox Fruits", q = "Blox Fruits", w = 86 },
}

-- ============================================================
-- 基础工具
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

local function getGuiParent()
    local ok, h = pcall(function()
        if type(gethui) == "function" then return gethui() end
        return nil
    end)
    if ok and h then return h end
    return LP:WaitForChild("PlayerGui", 10)
end

local function trim(s)
    s = tostring(s or "")
    s = s:gsub("^%s+", "")
    s = s:gsub("%s+$", "")
    return s
end

-- 预处理：按游戏分组
local BY_GAME = {}
for _, e in ipairs(CATALOG) do
    local list = BY_GAME[e.game]
    if not list then list = {}; BY_GAME[e.game] = list end
    table.insert(list, e)
end

-- ============================================================
-- Hub
-- ============================================================
local Hub = {}
Hub.__index = Hub

local W, H = 500, 372
local HEADER_H, SIDEBAR_W = 46, 104
local CARD_W = 372
local SEARCH_Y = HEADER_H + 6
local CONTENT_Y = SEARCH_Y + 34 + 6
local LOGO_W, LOGO_H = 104, 34

function Hub.new()
    local self = setmetatable({}, Hub)
    self.W, self.H = W, H
    self.HEADER_H, self.SIDEBAR_W = HEADER_H, SIDEBAR_W
    self.CARD_W = CARD_W
    self.LOGO_W, self.LOGO_H = LOGO_W, LOGO_H
    self.version = "AURA 脚本中心 · 免费版"
    self.author = "辞"
    self.game = "Roblox"
    self.name = "AURA_Hub_Free"
    self.state = {
        page = "all", lang = "zh", query = "", applied = "",
        collapsed = false, winPos = nil, logoPos = nil, vp = nil, scale = 1,
    }
    self.conns = {}
    self.textBinds = {}
    self.langChips = {}
    self.navItems = {}
    self.cardRefs = {}
    self.runState = {}
    self.toastToken = 0

    self:_buildScreen()
    self:_buildHeader()
    self:_buildSidebar()
    self:_buildSearch()
    self:_buildScrollers()
    self:_buildSettings()
    self:_buildToast()
    self:_buildLogo()
    self:_bindDrag()
    self:applyResponsive()
    self:setPage("all", true)
    self:setLang("zh")
    return self
end

function Hub:_addConn(c)
    table.insert(self.conns, c)
    return c
end

function Hub:_t(key)
    local t = STRINGS[self.state.lang] or STRINGS.zh
    local v = t[key]
    if v == nil then v = STRINGS.zh[key] end
    if v == nil then return tostring(key) end
    return v
end

function Hub:bindText(obj, key)
    table.insert(self.textBinds, { obj = obj, key = key })
    obj.Text = self:_t(key)
    return obj
end

function Hub:_entryTitle(entry)
    if self.state.lang == "en" and entry.titleEn and entry.titleEn ~= "" then return entry.titleEn end
    return entry.title
end

function Hub:_entryDesc(entry)
    if self.state.lang == "en" and entry.descEn and entry.descEn ~= "" then return entry.descEn end
    return entry.desc
end

-- ============================================================
-- 窗口骨架
-- ============================================================
function Hub:_buildScreen()
    local parent = getGuiParent()
    for _, p in ipairs({ parent, LP:FindFirstChild("PlayerGui") }) do
        if p then
            for _, old in ipairs(p:GetChildren()) do
                if old.Name == self.name or old.Name == "AuraHubFreeUI" then old:Destroy() end
            end
        end
    end
    self.screen = make("ScreenGui", {
        Name = self.name, ResetOnSpawn = false, IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 9999,
    }, parent)
    pcall(function() if type(protectgui) == "function" then protectgui(self.screen) end end)
    self.window = make("Frame", {
        Name = "Window", Parent = self.screen, Size = UDim2.new(0, self.W, 0, self.H),
        Position = UDim2.new(0, 40, 0, 40), BackgroundColor3 = C.bg, BorderSizePixel = 0,
        ClipsDescendants = true, Active = true,
    }, self.screen)
    corner(self.window, 16)
    stroke(self.window, C.border, 1)
    self.uiScale = Instance.new("UIScale")
    self.uiScale.Scale = 1
    self.uiScale.Parent = self.window
end

function Hub:_buildHeader()
    local HH = self.HEADER_H
    self.header = make("Frame", { Parent = self.window, Size = UDim2.new(1, 0, 0, HH), BackgroundTransparency = 1, BorderSizePixel = 0, Active = true }, self.window)
    self.dragZone = make("Frame", {
        Name = "DragZone", Parent = self.header, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(0, self.W - 190, 0, HH),
        BackgroundTransparency = 1, BorderSizePixel = 0, Active = true,
    }, self.header)
    local dot = make("Frame", { Parent = self.dragZone, Position = UDim2.new(0, 14, 0, (HH - 14) / 2), Size = UDim2.new(0, 6, 0, 14), BackgroundColor3 = C.mint, BorderSizePixel = 0 }, self.dragZone)
    corner(dot, 3)
    make("TextLabel", {
        Parent = self.dragZone, Position = UDim2.new(0, 25, 0, (HH - 32) / 2), Size = UDim2.new(0, 66, 0, 32),
        BackgroundTransparency = 1, Text = "AURA", TextColor3 = C.text, Font = Enum.Font.GothamBold,
        TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left,
    }, self.dragZone)
    self:bindText(make("TextLabel", {
        Parent = self.dragZone, Position = UDim2.new(0, 90, 0, 0), Size = UDim2.new(0, 60, 0, HH),
        BackgroundTransparency = 1, Text = "", TextColor3 = C.muted, Font = Enum.Font.GothamBold,
        TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
    }, self.dragZone), "brandSub")
    local badge = make("Frame", { Parent = self.dragZone, Position = UDim2.new(0, 152, 0, (HH - 18) / 2), Size = UDim2.new(0, 48, 0, 18), BackgroundColor3 = C.mintSoft, BorderSizePixel = 0 }, self.dragZone)
    corner(badge, 9)
    self:bindText(make("TextLabel", {
        Parent = badge, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1, Text = "", TextColor3 = C.dark, Font = Enum.Font.GothamBold,
        TextSize = 9, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
    }, badge), "badgeFree")

    -- 在线人数胶囊
    local pill = make("Frame", { Parent = self.header, Position = UDim2.new(0, self.W - 14 - 52 - 6 - 10 - 96, 0, (HH - 22) / 2), Size = UDim2.new(0, 96, 0, 22), BackgroundColor3 = C.mintSoft, BorderSizePixel = 0 }, self.header)
    corner(pill, 11)
    local pdot = make("Frame", { Parent = pill, Position = UDim2.new(0, 8, 0.5, -2.5), Size = UDim2.new(0, 5, 0, 5), BackgroundColor3 = C.mint, BorderSizePixel = 0 }, pill)
    corner(pdot, 2.5)
    self.statePillLabel = make("TextLabel", {
        Parent = pill, Position = UDim2.new(0, 17, 0, 0), Size = UDim2.new(1, -20, 1, 0),
        BackgroundTransparency = 1, Text = "", TextColor3 = C.dark, Font = Enum.Font.GothamBold,
        TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, pill)

    -- 最小化 / 关闭（折叠为 AURA 标志，保留展开能力）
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
    self.closeBtn = headBtn(self.W - 14 - 26, "×", function() self:minimize() end)
    self.collapseBtn = headBtn(self.W - 14 - 52 - 6, "–", function() self:minimize() end)

    make("Frame", { Parent = self.header, Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.border, BorderSizePixel = 0 }, self.header)
end

-- ============================================================
-- 左侧导航
-- ============================================================
function Hub:_buildSidebar()
    local HH, SW, Hh = self.HEADER_H, self.SIDEBAR_W, self.H
    self.sidebar = make("Frame", {
        Name = "Sidebar", Parent = self.window, Position = UDim2.new(0, 0, 0, HH),
        Size = UDim2.new(0, SW, 1, -HH), BackgroundTransparency = 1, BorderSizePixel = 0, Active = true,
    }, self.window)

    local function navBtn(order, page, key)
        local b = make("TextButton", {
            Parent = self.sidebar, Position = UDim2.new(0, 4, 0, 8 + (order - 1) * 34), Size = UDim2.new(0, SW - 8, 0, 30),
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
            Parent = b, Position = UDim2.new(0, 28, 0, 0), Size = UDim2.new(1, -30, 1, 0),
            BackgroundTransparency = 1, Text = "", TextColor3 = C.muted, Font = Enum.Font.GothamBold,
            TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, b)
        self:bindText(l, key)
        b.MouseEnter:Connect(function()
            if self.state.page ~= page then l.TextColor3 = C.text end
        end)
        b.MouseLeave:Connect(function() self:refreshNav(true) end)
        b.MouseButton1Click:Connect(function() self:goPage(page) end)
        table.insert(self.navItems, { btn = b, diamond = diamond, stroke = ds, label = l, key = page })
        return b
    end

    navBtn(1, "all", "navAll")
    navBtn(2, "universal", "navUniversal")
    navBtn(3, "games", "navGames")
    navBtn(4, "settings", "navSettings")

    -- 收录统计
    self.sidebarCount = make("TextLabel", {
        Parent = self.sidebar, Position = UDim2.new(0, 14, 0, 150), Size = UDim2.new(0, SW - 20, 0, 14),
        BackgroundTransparency = 1, Text = "", TextColor3 = C.faint, Font = Enum.Font.GothamBold,
        TextSize = 8, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, self.sidebar)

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

-- ============================================================
-- 搜索栏
-- ============================================================
function Hub:_buildSearch()
    local barW = W - (SIDEBAR_W + 4 + 8)
    self.searchBar = make("Frame", {
        Name = "SearchBar", Parent = self.window, Position = UDim2.new(0, SIDEBAR_W + 4, 0, SEARCH_Y),
        Size = UDim2.new(0, barW, 0, 34), BackgroundColor3 = C.card, BorderSizePixel = 0,
    }, self.window)
    corner(self.searchBar, 10)
    stroke(self.searchBar, C.border, 1)

    self.searchBox = make("TextBox", {
        Parent = self.searchBar, Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(0, 268, 1, 0),
        BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", PlaceholderText = "",
        PlaceholderColor3 = C.faint, TextColor3 = C.text, Font = Enum.Font.GothamMedium,
        TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
        ClipsDescendants = true,
    }, self.searchBar)

    self.clearBtn = make("TextButton", {
        Parent = self.searchBar, Position = UDim2.new(0, 284, 0, 8), Size = UDim2.new(0, 24, 0, 18),
        BackgroundColor3 = C.soft, BorderSizePixel = 0, AutoButtonColor = false, Text = "×",
        TextColor3 = C.muted, Font = Enum.Font.GothamBold, TextSize = 12,
    }, self.searchBar)
    corner(self.clearBtn, 6)
    stroke(self.clearBtn, C.border, 1)
    self.clearBtn.MouseEnter:Connect(function() self.clearBtn.BackgroundColor3 = C.card end)
    self.clearBtn.MouseLeave:Connect(function() self.clearBtn.BackgroundColor3 = C.soft end)
    self.clearBtn.MouseButton1Click:Connect(function() self:clearSearch() end)

    self.searchBtn = make("TextButton", {
        Parent = self.searchBar, Position = UDim2.new(0, 314, 0, 5), Size = UDim2.new(0, 62, 0, 24),
        BackgroundColor3 = C.dark, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
        TextColor3 = C.card, Font = Enum.Font.GothamBold, TextSize = 10, ClipsDescendants = true,
    }, self.searchBar)
    corner(self.searchBtn, 8)
    stroke(self.searchBtn, C.dark, 1)
    self:bindText(self.searchBtn, "searchBtn")
    self.searchBtn.MouseEnter:Connect(function() self.searchBtn.BackgroundColor3 = C.darkHover end)
    self.searchBtn.MouseLeave:Connect(function() self.searchBtn.BackgroundColor3 = C.dark end)
    self.searchBtn.MouseButton1Click:Connect(function() self:doSearch() end)

    self.searchBox.FocusLost:Connect(function(enterPressed)
        if enterPressed then self:doSearch() end
    end)
end

function Hub:doSearch()
    local q = trim(self.searchBox.Text)
    self.searchBox.Text = q
    self.state.query = q
    self.state.applied = q
    if self.state.page == "settings" then
        self:setPage("all", true)
    else
        self:renderList()
    end
end

function Hub:clearSearch()
    self.searchBox.Text = ""
    self.state.query = ""
    self.state.applied = ""
    self:renderList()
end

-- ============================================================
-- 滚动区
-- ============================================================
function Hub:_newScroller(parent, y)
    local sf = make("ScrollingFrame", {
        Parent = parent, Position = UDim2.new(0, SIDEBAR_W + 4, 0, y),
        Size = UDim2.new(1, -(SIDEBAR_W + 4 + 8), 1, -(y + 8)),
        BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 2, ScrollBarImageColor3 = C.border, ScrollBarImageTransparency = 0.2,
        ClipsDescendants = true, ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
    }, parent)
    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Vertical
    layout.Padding = UDim.new(0, 8)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
    layout.Parent = sf
    return sf
end

function Hub:_buildScrollers()
    self.homeFrame = self:_newScroller(self.window, CONTENT_Y)
    self.settingsFrame = self:_newScroller(self.window, HEADER_H + 6)
    self.settingsFrame.Visible = false
end

-- ============================================================
-- 通用小控件
-- ============================================================
function Hub:label(parent, x, y, w, h, key, props)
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

function Hub:smallLabel(parent, x, key)
    return self:label(parent, x or 14, 9, 200, 11, key, { Bold = true, Size = 9, Color = C.faint })
end

function Hub:titleLabel(parent, x, key)
    return self:label(parent, x or 14, 20, 240, 26, key, { Bold = true, Size = 19, Color = C.text })
end

function Hub:_card(parent, order, height)
    local card = make("Frame", {
        Parent = parent, LayoutOrder = order, Size = UDim2.new(0, CARD_W, 0, height or 88),
        BackgroundColor3 = C.card, BorderSizePixel = 0, Active = false, ClipsDescendants = true,
    }, parent)
    corner(card, 12)
    stroke(card, C.border, 1)
    return card
end

function Hub:aboutRow(parent, y, labelKey, valueKey, accent)
    self:label(parent, 14, y, 84, 22, labelKey, { Bold = false, Size = 10, Color = C.muted })
    local val = make("TextLabel", {
        Parent = parent, Position = UDim2.new(0, 100, 0, y), Size = UDim2.new(0, CARD_W - 114, 0, 22),
        BackgroundTransparency = 1, Text = "", TextColor3 = accent or C.text,
        Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, parent)
    if valueKey then
        self:bindText(val, valueKey)
    end
    return val
end

-- ============================================================
-- 列表渲染
-- ============================================================
local function entryMatches(entry, query)
    if query == "" then return true end
    local meta = GAME_META[entry.game] or { name = entry.game, en = entry.game }
    local hay = table.concat({
        entry.title or "", entry.titleEn or "",
        entry.desc or "", entry.descEn or "",
        entry.by or "", meta.name or "", meta.en or "",
        table.concat(entry.tags or {}, " "),
    }, " "):lower()
    for token in query:lower():gmatch("%S+") do
        if not hay:find(token, 1, true) then return false end
    end
    return true
end

function Hub:_clearList()
    for _, ch in ipairs(self.homeFrame:GetChildren()) do
        if ch:IsA("GuiObject") then ch:Destroy() end
    end
    self.cardRefs = {}
end

function Hub:_addGroupHeader(order, gid, count)
    local meta = GAME_META[gid] or { name = gid, en = gid }
    local nameText = (self.state.lang == "en" and meta.en) or meta.name
    local head = make("Frame", {
        Parent = self.homeFrame, LayoutOrder = order, Size = UDim2.new(0, CARD_W, 0, 24),
        BackgroundTransparency = 1, BorderSizePixel = 0, Active = false,
    }, self.homeFrame)
    local bar = make("Frame", { Parent = head, Position = UDim2.new(0, 2, 0, 6), Size = UDim2.new(0, 3, 0, 12), BackgroundColor3 = C.mint, BorderSizePixel = 0 }, head)
    corner(bar, 1.5)
    make("TextLabel", {
        Parent = head, Position = UDim2.new(0, 11, 0, 0), Size = UDim2.new(0, CARD_W - 120, 0, 24),
        BackgroundTransparency = 1, Text = nameText, TextColor3 = C.text, Font = Enum.Font.GothamBold,
        TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, head)
    make("TextLabel", {
        Parent = head, Position = UDim2.new(0, CARD_W - 110, 0, 0), Size = UDim2.new(0, 100, 0, 24),
        BackgroundTransparency = 1, Text = string.format(self:_t("groupCount"), count),
        TextColor3 = C.faint, Font = Enum.Font.GothamBold, TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, head)
    return head
end

function Hub:_addSearchSummary(order, q, count)
    local card = make("Frame", {
        Parent = self.homeFrame, LayoutOrder = order, Size = UDim2.new(0, CARD_W, 0, 34),
        BackgroundColor3 = C.mintSoft, BorderSizePixel = 0, Active = false,
    }, self.homeFrame)
    corner(card, 10)
    stroke(card, C.border, 1)
    make("TextLabel", {
        Parent = card, Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(0, CARD_W - 82, 0, 34),
        BackgroundTransparency = 1, Text = string.format(self:_t("searchResult"), q, count),
        TextColor3 = C.dark, Font = Enum.Font.GothamBold, TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, card)
    local b = make("TextButton", {
        Parent = card, Position = UDim2.new(0, CARD_W - 64, 0, 6), Size = UDim2.new(0, 52, 0, 22),
        BackgroundColor3 = C.card, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
        TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 9,
    }, card)
    corner(b, 7)
    stroke(b, C.border, 1)
    b.Text = self:_t("searchClear")
    b.MouseButton1Click:Connect(function() self:clearSearch() end)
    return card
end

function Hub:_addEmptyState(order)
    local card = self:_card(self.homeFrame, order, 96)
    make("TextLabel", {
        Parent = card, Position = UDim2.new(0, 14, 0, 12), Size = UDim2.new(0, CARD_W - 28, 0, 18),
        BackgroundTransparency = 1, Text = self:_t("noResult"), TextColor3 = C.text,
        Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
    }, card)
    make("TextLabel", {
        Parent = card, Position = UDim2.new(0, 14, 0, 33), Size = UDim2.new(0, CARD_W - 28, 0, 14),
        BackgroundTransparency = 1, Text = self:_t("noResultHint"), TextColor3 = C.muted,
        Font = Enum.Font.GothamMedium, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
    }, card)
    local x = 14
    for _, h in ipairs(HOT_SEARCHES) do
        local b = make("TextButton", {
            Parent = card, Position = UDim2.new(0, x, 0, 56), Size = UDim2.new(0, h.w, 0, 24),
            BackgroundColor3 = C.soft, BorderSizePixel = 0, AutoButtonColor = false, Text = h.label,
            TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 9,
        }, card)
        corner(b, 8)
        stroke(b, C.border, 1)
        local q = h.q
        b.MouseButton1Click:Connect(function()
            self.searchBox.Text = q
            self:doSearch()
        end)
        x = x + h.w + 6
    end
    return card
end

function Hub:_styleBtn(id)
    local ref = self.cardRefs[id]
    if not ref then return end
    local btn = ref.btn
    local st = self.runState[id]
    if st == "loading" then
        btn.Text = self:_t("loading")
        btn.BackgroundColor3 = C.soft
        btn.TextColor3 = C.muted
        ref.stroke.Color = C.border
    elseif st == "ok" then
        btn.Text = self:_t("reload")
        btn.BackgroundColor3 = C.mint
        btn.TextColor3 = C.card
        ref.stroke.Color = C.mint
    elseif st == "err" then
        btn.Text = self:_t("retry")
        btn.BackgroundColor3 = C.red
        btn.TextColor3 = C.card
        ref.stroke.Color = C.red
    else
        btn.Text = self:_t("load")
        btn.BackgroundColor3 = C.dark
        btn.TextColor3 = C.card
        ref.stroke.Color = C.dark
    end
end

function Hub:_addScriptCard(entry, order)
    local meta = GAME_META[entry.game] or { name = entry.game, en = entry.game }
    local card = self:_card(self.homeFrame, order, 88)

    -- 来源小字
    make("TextLabel", {
        Parent = card, Position = UDim2.new(0, 14, 0, 9), Size = UDim2.new(0, CARD_W - 28 - 86, 0, 11),
        BackgroundTransparency = 1, Text = self:_t("netScript") .. " · " .. tostring(entry.by or meta.name),
        TextColor3 = C.faint, Font = Enum.Font.GothamBold, TextSize = 8,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, card)

    -- 标题
    make("TextLabel", {
        Parent = card, Position = UDim2.new(0, 14, 0, 22), Size = UDim2.new(0, CARD_W - 14 - 94, 0, 22),
        BackgroundTransparency = 1, Text = self:_entryTitle(entry), TextColor3 = C.text,
        Font = Enum.Font.GothamBold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, card)

    -- 描述
    make("TextLabel", {
        Parent = card, Position = UDim2.new(0, 14, 0, 47), Size = UDim2.new(1, -28, 0, 24),
        BackgroundTransparency = 1, Text = self:_entryDesc(entry), TextColor3 = C.muted,
        Font = Enum.Font.GothamMedium, TextSize = 9, TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    }, card)

    -- 标签
    make("TextLabel", {
        Parent = card, Position = UDim2.new(0, 14, 0, 73), Size = UDim2.new(0, CARD_W - 28, 0, 10),
        BackgroundTransparency = 1, Text = table.concat(entry.tags or {}, " · "), TextColor3 = C.faint,
        Font = Enum.Font.GothamMedium, TextSize = 8, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, card)

    -- 载入按钮
    local btn = make("TextButton", {
        Parent = card, Position = UDim2.new(0, CARD_W - 14 - 80, 0, 22), Size = UDim2.new(0, 80, 0, 26),
        BackgroundColor3 = C.dark, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
        TextColor3 = C.card, Font = Enum.Font.GothamBold, TextSize = 10, ClipsDescendants = true,
    }, card)
    corner(btn, 8)
    local btnStroke = stroke(btn, C.dark, 1)
    self.cardRefs[entry.id] = { btn = btn, stroke = btnStroke }
    btn.MouseEnter:Connect(function()
        if self.runState[entry.id] == nil then btn.BackgroundColor3 = C.darkHover end
    end)
    btn.MouseLeave:Connect(function() self:_styleBtn(entry.id) end)
    btn.MouseButton1Click:Connect(function() self:runEntry(entry) end)
    self:_styleBtn(entry.id)
    return card
end

function Hub:renderList()
    self:_clearList()
    local order = 0
    local function nextOrder()
        order = order + 1
        return order
    end

    local q = self.state.applied or ""
    local isSearch = q ~= ""
    local pool = {}

    if isSearch then
        for _, e in ipairs(CATALOG) do
            if entryMatches(e, q) then table.insert(pool, e) end
        end
    else
        local wantUniversal = self.state.page == "all" or self.state.page == "universal"
        local wantGames = self.state.page == "all" or self.state.page == "games"
        for _, e in ipairs(CATALOG) do
            if e.game == "universal" then
                if wantUniversal then table.insert(pool, e) end
            elseif wantGames then
                table.insert(pool, e)
            end
        end
    end

    if isSearch then
        self:_addSearchSummary(nextOrder(), q, #pool)
    end
    if #pool == 0 then
        self:_addEmptyState(nextOrder())
        self.homeFrame.CanvasPosition = Vector2.zero
        return
    end

    local grouped = {}
    for _, e in ipairs(pool) do
        local t = grouped[e.game]
        if not t then t = {}; grouped[e.game] = t end
        table.insert(t, e)
    end

    local groupOrder = { "universal" }
    for _, gid in ipairs(GAME_ORDER) do table.insert(groupOrder, gid) end
    for _, gid in ipairs(groupOrder) do
        local list = grouped[gid]
        if list and #list > 0 then
            self:_addGroupHeader(nextOrder(), gid, #list)
            for _, e in ipairs(list) do
                self:_addScriptCard(e, nextOrder())
            end
        end
    end
    self.homeFrame.CanvasPosition = Vector2.zero
end

-- ============================================================
-- 载入 / 执行网络脚本
-- ============================================================
function Hub:runEntry(entry)
    if self.runState[entry.id] == "loading" then return end
    self.runState[entry.id] = "loading"
    self:_styleBtn(entry.id)

    -- 若脚本本身在主线程停留很久，1.2 秒后先把按钮恢复为可用状态
    task.delay(1.2, function()
        if self.runState[entry.id] == "loading" then
            self.runState[entry.id] = "ok"
            self:_styleBtn(entry.id)
            self:toast(string.format(self:_t("toastOk"), self:_entryTitle(entry)), true)
        end
    end)

    task.spawn(function()
        local ok, err = pcall(function()
            if type(loadstring) ~= "function" then
                error("loadstring unavailable", 0)
            end
            local fn, cerr
            if type(entry.source) == "string" and #entry.source > 0 then
                fn, cerr = loadstring(entry.source, "=" .. entry.id)
            elseif type(entry.run) == "function" then
                entry.run(entry)
                return
            elseif type(entry.url) == "string" and #entry.url > 0 then
                local okHttp, src = pcall(function() return game:HttpGet(entry.url, true) end)
                if not okHttp or type(src) ~= "string" or #src == 0 then
                    local okHttp2, src2 = pcall(function() return game:HttpGet(entry.url) end)
                    if okHttp2 and type(src2) == "string" and #src2 > 0 then
                        src = src2
                        okHttp = true
                    else
                        error("HttpGet failed: " .. tostring(src), 0)
                    end
                end
                fn, cerr = loadstring(src, "=" .. entry.id)
            else
                error("no url / source", 0)
            end
            if not fn then
                error(cerr or "loadstring failed", 0)
            end
            fn()
        end)
        if ok then
            self.runState[entry.id] = "ok"
            self:_styleBtn(entry.id)
            self:toast(string.format(self:_t("toastOk"), self:_entryTitle(entry)), true)
        else
            self.runState[entry.id] = "err"
            self:_styleBtn(entry.id)
            self:toast(string.format(self:_t("toastErr"), tostring(err):sub(1, 56)), false)
        end
    end)
end

-- ============================================================
-- 提示条
-- ============================================================
function Hub:_buildToast()
    self.toastBox = make("Frame", {
        Parent = self.window, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12),
        Size = UDim2.new(0, 260, 0, 28), BackgroundColor3 = C.dark, BorderSizePixel = 0,
        Visible = false, ZIndex = 60, Active = false,
    }, self.window)
    corner(self.toastBox, 9)
    self.toastLabel = make("TextLabel", {
        Parent = self.toastBox, Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(1, -20, 1, 0),
        BackgroundTransparency = 1, Text = "", TextColor3 = C.card, Font = Enum.Font.GothamBold,
        TextSize = 10, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd,
    }, self.toastBox)
end

function Hub:toast(msg, ok)
    self.toastToken = self.toastToken + 1
    local token = self.toastToken
    self.toastLabel.Text = msg
    self.toastBox.BackgroundColor3 = ok and C.dark or C.red
    self.toastBox.Visible = true
    task.delay(2.4, function()
        if self.toastToken == token then self.toastBox.Visible = false end
    end)
end

-- ============================================================
-- 设置页
-- ============================================================
function Hub:_buildSettings()
    -- 语言
    local cardLang = self:_card(self.settingsFrame, 1, 150)
    self:smallLabel(cardLang, 14, "settingsLabel")
    self:titleLabel(cardLang, 14, "settingsTitle")
    self:label(cardLang, 14, 56, 140, 14, "langLabel", { Bold = true, Size = 10, Color = C.muted })

    local function langChip(x, w, code, labelKey)
        local b = make("TextButton", {
            Parent = cardLang, Position = UDim2.new(0, x, 0, 76), Size = UDim2.new(0, w, 0, 32),
            BackgroundColor3 = C.soft, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
            TextColor3 = C.muted, Font = Enum.Font.GothamBold, TextSize = 12,
        }, cardLang)
        corner(b, 10)
        local s = stroke(b, C.border, 1)
        local refresh
        refresh = function()
            local on = self.state.lang == code
            b.Text = (STRINGS[code] and STRINGS[code][labelKey]) or labelKey
            b.BackgroundColor3 = on and C.dark or C.soft
            b.TextColor3 = on and C.card or C.muted
            s.Color = on and C.dark or C.border
        end
        b.MouseButton1Click:Connect(function()
            if self.state.lang ~= code then self:setLang(code) end
        end)
        table.insert(self.langChips, { refresh = refresh })
        refresh()
        return b
    end
    langChip(14, 166, "zh", "langZh")
    langChip(190, 166, "en", "langEn")
    self:label(cardLang, 14, 120, CARD_W - 28, 14, "langHint", { Bold = false, Size = 9, Color = C.muted })

    -- 关于
    local cardAbout = self:_card(self.settingsFrame, 2, 210)
    self:smallLabel(cardAbout, 14, "aboutLabel")
    self:titleLabel(cardAbout, 14, "aboutTitle")
    self:aboutRow(cardAbout, 62, "rowVersion", "versionVal", C.mint)
    self:aboutRow(cardAbout, 90, "rowAuthor", "authorVal")
    self:aboutRow(cardAbout, 118, "rowPlatform", "platformVal")
    self.countRow = self:aboutRow(cardAbout, 146, "rowCount", nil)
    self:aboutRow(cardAbout, 174, "rowSource", "sourceVal")

    -- 小字
    local cardNotes = self:_card(self.settingsFrame, 3, 214)
    self:smallLabel(cardNotes, 14, "notesLabel")
    self:titleLabel(cardNotes, 14, "notesTitle")
    local notes = self:label(cardNotes, 14, 56, CARD_W - 28, 128, "notesText", { Bold = false, Size = 10, Color = C.muted, Wrap = true, Top = true })
    notes.TextXAlignment = Enum.TextXAlignment.Left
    self:bindText(make("TextLabel", {
        Parent = cardNotes, Position = UDim2.new(0, 14, 0, 192), Size = UDim2.new(0, CARD_W - 28, 0, 14),
        BackgroundTransparency = 1, Text = "", TextColor3 = C.faint, Font = Enum.Font.GothamBold,
        TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
    }, cardNotes), "versionVal")
end

-- ============================================================
-- 折叠标志
-- ============================================================
function Hub:_buildLogo()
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
        BackgroundTransparency = 1, Text = "AURA 免费版", TextColor3 = C.card, Font = Enum.Font.GothamBold,
        TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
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
-- 整窗拖动
-- ============================================================
function Hub:_inSearchBar(pos)
    if not self.searchBar or not self.searchBar.Visible then return false end
    local ap, as = self.searchBar.AbsolutePosition, self.searchBar.AbsoluteSize
    return pos.X >= ap.X and pos.X <= ap.X + as.X and pos.Y >= ap.Y and pos.Y <= ap.Y + as.Y
end

function Hub:_beginWinDrag(input)
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
    if self:_inSearchBar(input.Position) then return end
    self.winDrag = self.winDrag or { active = false, startPos = nil, origin = Vector2.zero }
    self.winDrag.active = true
    self.winDrag.startPos = input.Position
    self.winDrag.origin = self.state.winPos or Vector2.new(self.window.AbsolutePosition.X, self.window.AbsolutePosition.Y)
end

function Hub:_bindDrag()
    self.window.InputBegan:Connect(function(input) self:_beginWinDrag(input) end)
    self.header.InputBegan:Connect(function(input) self:_beginWinDrag(input) end)
    self.dragZone.InputBegan:Connect(function(input) self:_beginWinDrag(input) end)
    self.sidebar.InputBegan:Connect(function(input) self:_beginWinDrag(input) end)
    self.profile.InputBegan:Connect(function(input) self:_beginWinDrag(input) end)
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

-- ============================================================
-- 页面 / 语言 / 导航
-- ============================================================
function Hub:refreshNav()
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

function Hub:setPage(page, instant)
    local valid = (page == "universal" or page == "games" or page == "settings") and page or "all"
    self.state.page = valid
    local settings = valid == "settings"
    self.homeFrame.Visible = not settings
    self.searchBar.Visible = not settings
    self.settingsFrame.Visible = settings
    self:refreshNav()
    if not settings then self:renderList() end
    if instant then
        if settings then self.settingsFrame.CanvasPosition = Vector2.zero end
    end
end

function Hub:goPage(page)
    if self.searchBox.Text ~= "" then self.searchBox.Text = "" end
    self.state.query = ""
    self.state.applied = ""
    self:setPage(page)
end

function Hub:setLang(code)
    self.state.lang = (code == "en") and "en" or "zh"
    for _, b in ipairs(self.textBinds) do b.obj.Text = self:_t(b.key) end
    for _, c in ipairs(self.langChips) do c.refresh() end
    self.searchBox.PlaceholderText = self:_t("searchPh")
    if self.sidebarCount then
        self.sidebarCount.Text = string.format(self:_t("sidebarCount"), #CATALOG, #GAME_ORDER)
    end
    if self.countRow then
        self.countRow.Text = string.format(self:_t("countVal"), #CATALOG, #GAME_ORDER)
    end
    self:refreshNav()
    self:refreshStatus()
    if self.state.page ~= "settings" then
        self:renderList()
    end
end

-- ============================================================
-- 响应式（安卓 / PC）
-- ============================================================
function Hub:_viewportSize()
    local cam = WS.CurrentCamera
    if cam then return cam.ViewportSize end
    return Vector2.new(1920, 1080)
end

function Hub:_clampWindow()
    local vp = self.state.vp or self:_viewportSize()
    local sc = self.state.scale or 1
    local p = self.state.winPos or Vector2.new(0, 0)
    local x = math.clamp(p.X, 0, math.max(0, vp.X - self.W * sc))
    local y = math.clamp(p.Y, 0, math.max(0, vp.Y - self.H * sc))
    self.state.winPos = Vector2.new(x, y)
    self.window.Position = UDim2.new(0, x, 0, y)
end

function Hub:_clampLogo()
    local vp = self.state.vp or self:_viewportSize()
    local sc = self.state.scale or 1
    local p = self.state.logoPos or Vector2.new(0, 0)
    local x = math.clamp(p.X, 2, math.max(2, vp.X - self.LOGO_W * sc - 2))
    local y = math.clamp(p.Y, 2, math.max(2, vp.Y - self.LOGO_H * sc - 2))
    self.state.logoPos = Vector2.new(x, y)
    self.logo.Position = UDim2.new(0, x, 0, y)
end

function Hub:applyResponsive()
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

function Hub:minimize()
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

function Hub:expand()
    self.state.collapsed = false
    self.logo.Visible = false
    self.window.Visible = true
end

function Hub:refreshStatus()
    self.statePillLabel.Text = string.format(self:_t("onlineShort"), #Players:GetPlayers())
end

function Hub:destroy()
    if self.state.stop then return end
    self.state.stop = true
    for _, c in ipairs(self.conns) do pcall(function() c:Disconnect() end) end
    table.clear(self.conns)
    pcall(function() self.screen:Destroy() end)
    if _G.AuraHubFree == self then _G.AuraHubFree = nil end
end

-- ============================================================
-- 启动
-- ============================================================
local oldHub = _G.AuraHubFree
if type(oldHub) == "table" and type(oldHub.destroy) == "function" then
    pcall(function() oldHub:destroy() end)
end

local hub = Hub.new()
hub:_addConn(Players.PlayerAdded:Connect(function() pcall(function() hub:refreshStatus() end) end))
hub:_addConn(Players.PlayerRemoving:Connect(function() pcall(function() hub:refreshStatus() end) end))
hub:refreshStatus()
_G.AuraHubFree = hub
return hub
