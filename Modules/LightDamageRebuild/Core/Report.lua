--------------------------------------------------------------
-- DoctorBox  Modules/LightDamageRebuild/Core/Report.lua
--   把「当前副本整体伤害」发到聊天频道（标题栏的小喇叭按钮）
--
--   点击小喇叭弹出频道菜单，由玩家自己选：公屏 / 工会 / 小队 / 团队 / 副本。
--   不再自动判断频道——想发哪儿就发哪儿，不可用的频道会灰掉。
--
--   数据来源与界面完全一致：
--     · kind == "api"   → C_DamageMeter 的 Overall 会话（combatSources）
--     · kind == "local" → Analysis:GetSorted(segment, "damage")
--------------------------------------------------------------
local addonName, __dbx = ...
local ns = __dbx.Namespace_Damage
local L = ns.L

local Report = {}
ns.Report = Report

local MAX_LINES  = 40       -- 默认全量输出（40 是团队上限），实际有多少发多少
local COOLDOWN   = 2        -- 防连点
local MAX_LINE_BYTES = 200   -- 单行上限（中文 3 字节/字，约 60 字）
local SEND_GAP   = 0.33     -- 多行之间的间隔，太密会被客户端判为刷屏

local lastSent = 0

-- 前向声明：数据源相关的工具函数定义在下方「数据源」区，
-- 但 BuildLines 在上面就要用到（Lua 里直接引用后面才声明的 local 会变成全局查找）
local SourceName

local function IsCN()
    local loc = GetLocale and GetLocale() or "enUS"
    return loc == "zhCN" or loc == "zhTW"
end

--- 数字格式：直接复用插件界面那套缩写（中文 万/亿，西文 K/M/B），
---   自己再算一遍必然和面板上的数字对不上。
local function ShortNum(v)
    if v == nil then return "0" end
    if ns.AbbrevNumber then
        local ok, text = pcall(ns.AbbrevNumber, v)
        if ok and text then return text end
    end
    return tostring(math.floor((tonumber(v) or 0) + 0.5))
end

local function ShortTime(sec)
    sec = math.floor((tonumber(sec) or 0) + 0.5)
    if sec <= 0 then return "-" end
    if IsCN() then
        return string.format("%d分%02d秒", math.floor(sec / 60), sec % 60)
    end
    return string.format("%dm%02ds", math.floor(sec / 60), sec % 60)
end

--------------------------------------------------------------
-- 取数据
--------------------------------------------------------------
--- 模式 → 暴雪统计类型（damage / healing）
local function DmType(mode)
    local map = ns.UI and ns.UI.MODE_TO_DM
    if map and map[mode] then return map[mode] end
    local E = Enum and Enum.DamageMeterType
    if not E then return nil end
    return (mode == "healing") and E.HealingDone or E.DamageDone
end

local function CollectFromAPI(gateway, src, mode)
    local dmType = DmType(mode)
    if not dmType then return nil end

    local ok, session = pcall(gateway.GetRawSession, gateway, src.sessionType, src.sessionID, dmType)
    if not ok or type(session) ~= "table" then return nil end
    if gateway.IsTableAccessible and not gateway:IsTableAccessible(session) then return nil end

    local okSrc, sources = pcall(function() return session.combatSources end)
    if not okSrc or type(sources) ~= "table" then return nil end

    local list, total = {}, 0
    for i = 1, #sources do
        local s = sources[i]
        local readable = (not gateway.IsTableAccessible) or gateway:IsTableAccessible(s)
        if readable then
            local amount = s.totalAmount
            -- 12.x 的 secret value 不能参与运算，取不到就跳过这一条
            if amount ~= nil and ((not gateway.IsAccessible) or gateway:IsAccessible(amount)) then
                local name = s.name
                if gateway.IsAccessible and not gateway:IsAccessible(name) then name = nil end
                local perSec = s.amountPerSecond
                if perSec ~= nil and gateway.IsAccessible and not gateway:IsAccessible(perSec) then
                    perSec = nil
                end
                list[#list + 1] = {
                    name   = tostring(name or "?"),
                    amount = amount,
                    perSec = perSec,
                }
                total = total + amount
            end
        end
    end
    if #list == 0 then return nil end
    return list, total
end

local function CollectFromAnalysis(src, mode)
    if not (ns.Analysis and ns.Analysis.GetSorted) then return nil end
    local ok, sorted = pcall(ns.Analysis.GetSorted, ns.Analysis, src.segment, mode or "damage")
    if not ok or type(sorted) ~= "table" or #sorted == 0 then return nil end

    local list, total = {}, 0
    for _, e in ipairs(sorted) do
        local amount = tonumber(e.value) or 0
        if amount > 0 then
            list[#list + 1] = {
                name   = tostring(e.name or "?"),
                amount = amount,
                perSec = tonumber(e.perSec),
            }
            total = total + amount
        end
    end
    if #list == 0 then return nil end
    return list, total
end

function Report:BuildLines()
    local ui = ns.UI
    if not ui or not ui.GetDisplaySource then return nil end

    local def = self:GetSource()
    local ok, src = pcall(ui.GetDisplaySource, ui, def.range)
    if not ok or type(src) ~= "table" then return nil end

    local list, total
    if src.sessionType or src.sessionID then
        local gateway = ns.DamageMeterGateway
        if gateway then list, total = CollectFromAPI(gateway, src, def.mode) end
    end
    if not list then list, total = CollectFromAnalysis(src, def.mode) end
    if not list or #list == 0 then return nil end

    table.sort(list, function(a, b) return (a.amount or 0) > (b.amount or 0) end)

    local dur = tonumber(src.duration) or 0
    -- 地名：副本 / 团本 / 场景用副本名；野外用更精确的小地名
    -- （GetInstanceInfo 在野外只给大陆名"东部王国"，GetZoneText 才是"诅咒之地"这种）
    local zone
    local inInstance, instanceType = select(1, IsInInstance())
    if not inInstance or instanceType == "none" then
        zone = GetZoneText and GetZoneText() or nil
    end
    if type(zone) ~= "string" or zone == "" then
        zone = select(1, GetInstanceInfo())
    end
    if type(zone) ~= "string" or zone == "" then
        zone = (GetZoneText and GetZoneText()) or ""
    end

    -- 魔兽聊天是单行协议，一条消息里塞不下换行：
    -- 想"一人一行"只能拆成多条依次发（见 SendLines）。
    -- 每行也绝对不能出现裸 "|"：它是转义引导符，会让客户端拒发
    -- （Invalid escape code in chat message）。
    local lines = {}
    lines[1] = string.format("[DoctorBox] %s  %s %s / %s",
        zone, SourceName(def), ShortNum(total), ShortTime(dur))

    -- 打断 / 驱散 / 死亡 是"次数"，没有每秒，也不适合给百分比
    local isCount = ns.UI and ns.UI.COUNT_MODES and ns.UI.COUNT_MODES[def.mode]

    for i = 1, math.min(#list, MAX_LINES) do
        local e = list[i]
        local line
        if isCount then
            line = string.format("%d. %s  %s%s", i, e.name,
                ShortNum(e.amount), L.COUNT_SUFFIX or "")
        else
            local pct = (total > 0) and (e.amount / total * 100) or 0
            local rate = e.perSec or (dur > 0 and (e.amount / dur) or nil)
            line = string.format("%d. %s  %s  %.0f%%%s", i, e.name, ShortNum(e.amount), pct,
                rate and ("  " .. ShortNum(rate) .. "/s") or "")
        end
        -- 单行超长（名字特别长）就整行丢掉，绝不按字节截断中文
        if #line <= MAX_LINE_BYTES then
            lines[#lines + 1] = line
        end
    end

    if #lines < 2 then return nil end
    return lines
end

--------------------------------------------------------------
-- 频道
--------------------------------------------------------------
local CHANNELS = {
    { id = "GUILD",         key = "REPORT_CH_GUILD",    fallback = "Guild" },
    { id = "PARTY",         key = "REPORT_CH_PARTY",    fallback = "Party" },
    { id = "RAID",          key = "REPORT_CH_RAID",     fallback = "Raid" },
    { id = "INSTANCE_CHAT", key = "REPORT_CH_INSTANCE", fallback = "Instance" },
}

local CHANNEL_BY_ID = {}
for _, ch in ipairs(CHANNELS) do CHANNEL_BY_ID[ch.id] = ch end

--------------------------------------------------------------
-- 数据源 = 统计类型 × 统计范围
--   类型取插件支持的全部统计项（伤害/治疗/承伤/敌方承伤/可规避/打断/驱散/死亡），
--   范围只有"总计"和"当前"两种，所以 8×2 = 16 个可选来源。
--   选项太多，界面上收成两级：主菜单显示当前值，悬停展开二级面板。
--------------------------------------------------------------
local MODES = {
    "damage", "healing", "damageTaken", "enemyDamageTaken",
    "avoidableDamageTaken", "interrupts", "dispels", "deaths",
}

local RANGES = {
    { key = "total",   label = "REPORT_RANGE_TOTAL" },
    { key = "current", label = "REPORT_RANGE_CUR" },
}

local LEGACY_SOURCES = {
    totalDamage    = "damage:total",
    currentDamage  = "damage:current",
    totalHealing   = "healing:total",
    currentHealing = "healing:current",
}

local function ModeName(mode)
    local key = ns.MODE_NAMES and ns.MODE_NAMES[mode]
    return (key and L[key]) or L[mode] or tostring(mode)
end

local function RangeName(rangeKey)
    for _, r in ipairs(RANGES) do
        if r.key == rangeKey then return L[r.label] or r.key end
    end
    return tostring(rangeKey)
end

SourceName = function(src)
    -- 中文直接拼（总计伤害），西文加空格（Total Damage）
    return string.format(L.REPORT_SOURCE_FORMAT or "%s%s", RangeName(src.range), ModeName(src.mode))
end

--- "damage:total" → mode, range（兼容早期存的 totalDamage 之类）
local function ParseKey(key)
    if type(key) == "string" then
        local mode, range = key:match("^([%a]+):(%a+)$")
        if mode and range then return mode, range end
        local mapped = LEGACY_SOURCES[key]
        if mapped then return ParseKey(mapped) end
    end
    return "damage", "total"
end

--- 当前选中的数据源（默认"总计伤害"），存在账号级存档里
function Report:GetSource()
    if not self.sourceKey then
        local A = __dbx.addon
        self.sourceKey = (A and A.db and A.db.damageReportSource) or "damage:total"
    end
    local mode, range = ParseKey(self.sourceKey)
    return { key = mode .. ":" .. range, mode = mode, range = range }
end

function Report:SetSource(key)
    local mode, range = ParseKey(key)
    self.sourceKey = mode .. ":" .. range
    local A = __dbx.addon
    if A and A.db then A.db.damageReportSource = self.sourceKey end
end

local function ChannelName(id)
    local ch = CHANNEL_BY_ID[id]
    if not ch then return tostring(id) end
    return L[ch.key] or ch.fallback
end

--- 这个频道现在能不能用（不能用就在菜单里灰掉）
--- 队伍里到底有几个真实玩家。
---   追随者地下城之类场景 IsInGroup() 可能为 true（NPC 也算），
---   但往 PARTY / RAID 发消息客户端会直接报「你现在没有在一个队伍中」，
---   所以这里用人数判断，而不是 IsInGroup()。
local function RealGroupMembers()
    local n = (GetNumGroupMembers and GetNumGroupMembers()) or 0
    return n > 1 and n or 0
end

local function ChannelAvailable(id)
    if id == "GUILD" then return IsInGuild() and true or false end
    if id == "PARTY" then
        local subs = (GetNumSubgroupMembers and GetNumSubgroupMembers()) or 0
        return (subs > 0 and not IsInRaid()) and true or false
    end
    if id == "RAID" then return (IsInRaid() and RealGroupMembers() > 0) and true or false end
    if id == "INSTANCE_CHAT" then
        return (select(1, IsInInstance()) and RealGroupMembers() > 0) and true or false
    end
    return false
end

local function Say(text)
    print("|cff4cb8e8DoctorBox|r " .. text)
end

-- 12.x 的聊天发送接口是 C_ChatInfo.SendChatMessage；
-- 裸全局 SendChatMessage 已不可靠（调用会失败）。两条都留，优先前者。
local function GetChatSender()
    if C_ChatInfo and C_ChatInfo.SendChatMessage then return C_ChatInfo.SendChatMessage end
    return SendChatMessage
end

--------------------------------------------------------------
-- 发送
--------------------------------------------------------------
local sending = false
local sendToken = 0

local function WarnSendFailure(err, channel)
    -- 把真实报错一并打出来，下次能直接定位
    Say((L.REPORT_FAILED or "Could not send the message.")
        .. " |cff888888" .. tostring(err) .. "|r")
    if channel ~= "GUILD" then
        local hint = L.REPORT_CH_NEED_GROUP
        if hint then Say(hint) end
    end
end

--- 逐条发送：魔兽聊天单行，想分行只能一条条发
local function SendLines(lines, channel, sender)
    sendToken = sendToken + 1
    local token = sendToken
    local index = 0
    sending = true

    local function step()
        -- 期间又发了一次 → 旧队列作废
        if token ~= sendToken then
            sending = false
            return
        end

        index = index + 1
        local line = lines[index]
        if not line then
            sending = false
            return
        end

        local ok, err = pcall(sender, line, channel)
        if not ok then
            sending = false
            WarnSendFailure(err, channel)
            return
        end

        -- 第一行真的发出去了再告诉玩家"已发送"，避免先报成功再报失败
        if index == 1 then
            Say(string.format(L.REPORT_SENT_TO or "Sent to %s.", ChannelName(channel)))
        end

        if lines[index + 1] then
            C_Timer.After(SEND_GAP, step)
        else
            sending = false
        end
    end

    step()
end

function Report:Send(channel)
    channel = channel or "PARTY"
    if not ChannelAvailable(channel) then
        Say(string.format(L.REPORT_CH_UNAVAILABLE or "%s is not available right now.",
            ChannelName(channel)))
        return
    end

    local now = GetTime()
    if sending or now - lastSent < COOLDOWN then return end

    local lines = self:BuildLines()
    if not lines then
        Say(L.REPORT_NO_DATA or "Nothing to report yet.")
        return
    end

    local sender = GetChatSender()
    if not sender then
        Say(L.REPORT_NO_API or "Chat API unavailable.")
        return
    end

    lastSent = now
    SendLines(lines, channel, sender)
end

--------------------------------------------------------------
-- 频道菜单（点击小喇叭弹出）
--------------------------------------------------------------
local ROW_H, ROW_GAP, MENU_W = 22, 1, 150
local HEADER_H  = 24
local SECTION_H = 18

-- 二级面板（数据源）
local SUB_ROW_H, SUB_GAP, SUB_COL_W = 22, 1, 112
local SUB_PAD, SUB_HEADER_H = 6, 20

local menuFrame, menuCatcher, menuRows, srcRow, menuHooked, menuEscHooked
local subFrame, subCells, subHideToken = nil, nil, 0

local function CloseMenu()
    if subFrame then subFrame:Hide() end
    if menuFrame then menuFrame:Hide() end
end

local function SubHeight()
    return SUB_HEADER_H + #MODES * (SUB_ROW_H + SUB_GAP) + 4
end

local function SubWidth()
    return SUB_PAD * 2 + #RANGES * SUB_COL_W
end

local function RefreshMenuState()
    -- 频道可用性
    for _, row in ipairs(menuRows or {}) do
        if ChannelAvailable(row.ch.id) then
            row.label:SetTextColor(0.92, 0.92, 0.96)
            row.mark:Hide()          -- 频道行右边的 "*" 只表示"当前不可用"
        else
            row.label:SetTextColor(0.40, 0.40, 0.45)
            row.mark:Show()
        end
    end

    -- 主菜单那一行显示当前数据源
    local cur = Report:GetSource()
    if srcRow then
        srcRow.label:SetText(SourceName(cur))
        srcRow.label:SetTextColor(0.92, 0.92, 0.96)
    end

    -- 二级面板选中态
    for _, cell in ipairs(subCells or {}) do
        local on = (cell.mode == cur.mode and cell.range == cur.range)
        cell.label:SetTextColor(on and 1.0 or 0.85, on and 0.88 or 0.85, on and 0.55 or 0.90)
        if on then cell.mark:Show() else cell.mark:Hide() end
    end
end

--- 菜单高度：标题 + 频道区 + 分割线 + 数据源标题 + 当前值一行
local function MenuHeight()
    return HEADER_H
        + #CHANNELS * (ROW_H + ROW_GAP)
        + 8
        + SECTION_H
        + ROW_H
        + 4
end

local function NewRow(parent, y, label, marker)
    local b = CreateFrame("Button", nil, parent)
    b:SetPoint("TOPLEFT", 3, y)
    b:SetPoint("TOPRIGHT", -3, y)
    b:SetHeight(ROW_H)

    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    b.hl:SetAllPoints()
    b.hl:SetColorTexture(1, 1, 1, 0.08)

    b.label = b:CreateFontString(nil, "OVERLAY")
    b.label:SetFont(STANDARD_TEXT_FONT, 12, "")
    b.label:SetPoint("LEFT", 8, 0)
    b.label:SetText(label)

    b.mark = b:CreateFontString(nil, "OVERLAY")
    b.mark:SetFont(STANDARD_TEXT_FONT, 10, "")
    b.mark:SetPoint("RIGHT", -9, 0)
    b.mark:SetText(marker or "")
    b.mark:SetTextColor(1.0, 0.88, 0.55)
    b.mark:Hide()

    return b
end

--------------------------------------------------------------
-- 二级面板：数据源（总计 / 当前 × 全部统计项）
--------------------------------------------------------------
local function CreateSubmenu()
    if subFrame then return subFrame end

    local f = CreateFrame("Frame", "DoctorBoxDamageSourceMenu", UIParent, "BackdropTemplate")
    f:SetFrameStrata("TOOLTIP")
    f:SetFrameLevel((menuFrame and menuFrame:GetFrameLevel() or 1) + 10)
    f:SetSize(SubWidth(), SubHeight())
    f:SetClampedToScreen(true)
    f:SetBackdrop({
        bgFile   = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    f:SetBackdropColor(0.05, 0.05, 0.07, 0.98)
    f:SetBackdropBorderColor(0.72, 0.56, 0.28, 0.90)
    f:EnableMouse(true)
    f:Hide()

    -- 两列表头
    for c, r in ipairs(RANGES) do
        local cap = f:CreateFontString(nil, "OVERLAY")
        cap:SetFont(STANDARD_TEXT_FONT, 10, "")
        cap:SetPoint("TOPLEFT", SUB_PAD + (c - 1) * SUB_COL_W + 6, -5)
        cap:SetText(L[r.label] or r.key)
        cap:SetTextColor(0.55, 0.55, 0.60)
    end

    subCells = {}
    for i, mode in ipairs(MODES) do
        local y = -(SUB_HEADER_H + (i - 1) * (SUB_ROW_H + SUB_GAP))
        for c, r in ipairs(RANGES) do
            local b = CreateFrame("Button", nil, f)
            b:SetPoint("TOPLEFT", SUB_PAD + (c - 1) * SUB_COL_W, y)
            b:SetSize(SUB_COL_W - 4, SUB_ROW_H)
            b.mode, b.range = mode, r.key

            b.hl = b:CreateTexture(nil, "HIGHLIGHT")
            b.hl:SetAllPoints()
            b.hl:SetColorTexture(1, 1, 1, 0.08)

            b.label = b:CreateFontString(nil, "OVERLAY")
            b.label:SetFont(STANDARD_TEXT_FONT, 12, "")
            b.label:SetPoint("LEFT", 6, 0)
            b.label:SetText(ModeName(mode))

            b.mark = b:CreateFontString(nil, "OVERLAY")
            b.mark:SetFont(STANDARD_TEXT_FONT, 9, "")
            b.mark:SetPoint("RIGHT", -6, 0)
            b.mark:SetText("●")
            b.mark:SetTextColor(1.0, 0.88, 0.55)
            b.mark:Hide()

            b:SetScript("OnClick", function(self)
                Report:SetSource(self.mode .. ":" .. self.range)
                if subFrame then subFrame:Hide() end   -- 选完收起二级面板
                RefreshMenuState()
            end)

            subCells[#subCells + 1] = b
        end
    end

    f:SetScript("OnEnter", function()
        subHideToken = subHideToken + 1      -- 取消待执行的收起
    end)
    f:SetScript("OnLeave", function()
        subHideToken = subHideToken + 1
        local token = subHideToken
        C_Timer.After(0.15, function()
            if token ~= subHideToken then return end
            if subFrame and subFrame:IsShown() and not subFrame:IsMouseOver() then
                subFrame:Hide()
            end
        end)
    end)

    subFrame = f
    return f
end

local function ShowSubmenu()
    local f = CreateSubmenu()
    subHideToken = subHideToken + 1
    RefreshMenuState()

    f:ClearAllPoints()
    local rowRight = (srcRow and srcRow:GetRight()) or 0
    local uiWidth = UIParent:GetWidth() or 1920
    if rowRight + SubWidth() + 12 > uiWidth then
        f:SetPoint("TOPRIGHT", srcRow, "TOPLEFT", -2, 4)
    else
        f:SetPoint("TOPLEFT", srcRow, "TOPRIGHT", 2, 4)
    end
    f:Show()
end

local function CreateMenu()
    if menuFrame then return menuFrame end

    -- 点空白处关掉：铺一层全屏背板，放在菜单下面
    menuCatcher = CreateFrame("Frame", nil, UIParent)
    menuCatcher:SetAllPoints(UIParent)
    menuCatcher:SetFrameStrata("FULLSCREEN_DIALOG")
    menuCatcher:EnableMouse(true)
    menuCatcher:Hide()
    menuCatcher:SetScript("OnMouseDown", CloseMenu)
    menuCatcher:SetScript("OnMouseWheel", CloseMenu)

    local f = CreateFrame("Frame", "DoctorBoxDamageChannelMenu", UIParent, "BackdropTemplate")
    f:SetFrameStrata("TOOLTIP")
    f:SetClampedToScreen(true)
    f:SetSize(MENU_W, MenuHeight())
    f:SetBackdrop({
        bgFile   = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    f:SetBackdropColor(0.05, 0.05, 0.07, 0.97)
    f:SetBackdropBorderColor(0.72, 0.56, 0.28, 0.90)
    f:EnableMouse(true)     -- 吃掉落在菜单空白处的点击，避免误关
    f:Hide()
    f:SetScript("OnHide", function()
        if subFrame then subFrame:Hide() end
        if menuCatcher then menuCatcher:Hide() end
    end)

    local title = f:CreateFontString(nil, "OVERLAY")
    title:SetFont(STANDARD_TEXT_FONT, 11, "")
    title:SetPoint("TOPLEFT", 10, -7)
    title:SetText(L.REPORT_MENU_TITLE or "Send to")
    title:SetTextColor(0.72, 0.56, 0.28)

    -- 频道区
    local y = -HEADER_H
    menuRows = {}
    for i, ch in ipairs(CHANNELS) do
        local b = NewRow(f, y, ChannelName(ch.id), "*")
        b.ch = ch
        b.mark:SetTextColor(0.45, 0.45, 0.50)   -- 这里的 mark 是"当前不可用"标记
        b:SetScript("OnClick", function(self)
            CloseMenu()
            Report:Send(self.ch.id)
        end)
        menuRows[i] = b
        y = y - (ROW_H + ROW_GAP)
    end

    -- 分割线
    y = y - 4
    local divider = f:CreateTexture(nil, "ARTWORK")
    divider:SetColorTexture(0.72, 0.56, 0.28, 0.25)
    divider:SetPoint("TOPLEFT", 8, y)
    divider:SetPoint("TOPRIGHT", -8, y)
    divider:SetHeight(1)
    y = y - 4

    -- 数据源小标题
    local section = f:CreateFontString(nil, "OVERLAY")
    section:SetFont(STANDARD_TEXT_FONT, 10, "")
    section:SetPoint("TOPLEFT", 10, y - 3)
    section:SetText(L.REPORT_MENU_SOURCE or "Source")
    section:SetTextColor(0.55, 0.55, 0.60)
    y = y - SECTION_H

    -- 当前数据源（悬停展开二级面板）
    srcRow = NewRow(f, y, "", ">>")
    srcRow.mark:Show()
    srcRow.mark:SetTextColor(0.72, 0.56, 0.28)
    srcRow:SetScript("OnEnter", ShowSubmenu)
    srcRow:SetScript("OnLeave", function()
        subHideToken = subHideToken + 1
        local token = subHideToken
        C_Timer.After(0.15, function()
            if token ~= subHideToken then return end
            if subFrame and subFrame:IsShown()
                and not subFrame:IsMouseOver() and not srcRow:IsMouseOver() then
                subFrame:Hide()
            end
        end)
    end)
    srcRow:SetScript("OnClick", ShowSubmenu)   -- 点击也能展开
    f.srcRow = srcRow

    -- ESC 也能关掉（UISpecialFrames 是客户端的标准出口）
    if not menuEscHooked then
        menuEscHooked = true
        table.insert(UISpecialFrames, "DoctorBoxDamageChannelMenu")
    end

    -- 统计窗口收起来时，别把菜单留在屏幕上
    if ns.UI and ns.UI.frame and not menuHooked then
        menuHooked = true
        ns.UI.frame:HookScript("OnHide", CloseMenu)
    end

    menuFrame = f
    return f
end

--- 在光标下方弹出「频道 + 数据源」菜单
function Report:OpenMenu(anchor)
    local f = CreateMenu()
    RefreshMenuState()

    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    f:ClearAllPoints()
    if x and y and scale and scale > 0 then
        x, y = x / scale, y / scale
        -- 往下让开标题栏那一排按钮（标题栏高 22，再留点空隙）
        f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x + 4, y - 26)
    else
        f:SetPoint("TOPRIGHT", anchor or UIParent, "BOTTOMRIGHT", 12, -4)
    end

    if menuCatcher then menuCatcher:Show() end
    f:Show()
end

function Report:IsMenuShown()
    return menuFrame and menuFrame:IsShown() or false
end
