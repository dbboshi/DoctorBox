--------------------------------------------------------------
-- DoctorBox  UI/Main.lua
--   主窗口：顶栏（logo / 标题 / 设置 / 关闭）+ 左侧竖排模块栏 + 右侧模块区
--
--   模块区是一个“容器”：各模块把自己的主框架 SetParent 进来撑满，
--   所以模块内部逻辑（页签、滚动、下拉）完全不用改。
--------------------------------------------------------------
local _, __dbx = ...
local A = __dbx.addon
local T = A.Theme
local L = A.L

local RAIL_W      = 152
local TITLE_H     = 44
local EDGE        = 8
local RAIL_BTN_W  = 126
local RAIL_BTN_H  = 84   -- 长英文模块名会折两行，按钮留足高度，避免压到图标

local SETTINGS_ID = "__settings"

local DEFAULT_W, DEFAULT_H = 1120, 720
local MIN_W, MIN_H         = 960, 640

local main, rail, content

--------------------------------------------------------------
-- 几何保存
--------------------------------------------------------------
local function SaveGeometry()
    if not main or not A.db then return end
    local w = A.db.window
    local point, _, relPoint, x, y = main:GetPoint()
    w.point, w.relPoint, w.x, w.y = point, relPoint, x or 0, y or 0
    w.width, w.height = math.floor(main:GetWidth() + 0.5), math.floor(main:GetHeight() + 0.5)
end

local savePending = false
local function SaveGeometrySoon()
    if savePending then return end
    savePending = true
    C_Timer.After(0.4, function()
        savePending = false
        SaveGeometry()
    end)
end

--------------------------------------------------------------
-- 左侧竖排模块按钮
--------------------------------------------------------------
local railButtons = {}
local railPool = {}

local function StyleRailButton(btn, selected)
    if selected then
        btn.bg:SetColorTexture(T.gold[1], T.gold[2], T.gold[3], 0.15)
        btn.bar:Show()
        btn.label:SetTextColor(T.textGold[1], T.textGold[2], T.textGold[3])
        btn.icon:SetDesaturated(false)
        btn.icon:SetVertexColor(1, 1, 1)
    else
        btn.bg:SetColorTexture(1, 1, 1, 0.028)
        btn.bar:Hide()
        btn.label:SetTextColor(T.text[1], T.text[2], T.text[3])
        btn.icon:SetDesaturated(true)
        btn.icon:SetVertexColor(0.80, 0.80, 0.85)
    end
end

-- 模块名现在是插件原名（LightDamageRebuild 这类英文很长）。
-- 字号固定 12，不缩字；超宽就按按钮宽度自动换行，向上生长。
-- 注意：不要在这里做 GetStringWidth 测量循环——它在初始化阶段会抛错，
-- 一旦抛错整个 RefreshRail 中断，左侧栏就会整块空白。
local function SetRailLabel(btn, text)
    btn.label:SetText(text or "")
end

local function CreateRailButton(parent, id, iconTexture, text)
    -- 不具名：RefreshRail 会复用这些按钮，具名框架重复创建会直接报错
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(RAIL_BTN_W, RAIL_BTN_H)
    btn.id = id

    btn.bg = btn:CreateTexture(nil, "BACKGROUND")
    btn.bg:SetAllPoints()

    btn.hl = btn:CreateTexture(nil, "HIGHLIGHT")
    btn.hl:SetAllPoints()
    btn.hl:SetColorTexture(1, 1, 1, 0.05)

    btn.bar = btn:CreateTexture(nil, "ARTWORK")
    btn.bar:SetWidth(3)
    btn.bar:SetPoint("TOPLEFT", 0, -6)
    btn.bar:SetPoint("BOTTOMLEFT", 0, 6)
    btn.bar:SetColorTexture(T.gold[1], T.gold[2], T.gold[3], 0.95)
    btn.bar:Hide()

    local iconFrame = CreateFrame("Frame", nil, btn, "BackdropTemplate")
    iconFrame:SetSize(30, 30)
    iconFrame:SetPoint("TOP", 0, -10)
    iconFrame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    iconFrame:SetBackdropColor(0, 0, 0, 0.5)
    iconFrame:SetBackdropBorderColor(T.gold[1], T.gold[2], T.gold[3], 0.30)

    btn.icon = iconFrame:CreateTexture(nil, "ARTWORK")
    btn.icon:SetPoint("TOPLEFT", 2, -2)
    btn.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    btn.icon:SetTexture(iconTexture)
    btn.iconFrame = iconFrame

    btn.label = btn:CreateFontString(nil, "OVERLAY")
    btn.label:SetFont(STANDARD_TEXT_FONT, 12, "")
    -- 固定宽度 + 自动换行：长英文名折成两行，字号不变
    btn.label:SetWidth(RAIL_BTN_W - 10)
    btn.label:SetPoint("BOTTOM", 0, 8)
    btn.label:SetJustifyH("CENTER")
    btn.label:SetJustifyV("BOTTOM")
    SetRailLabel(btn, text)

    btn:SetScript("OnClick", function(self)
        if self.id == SETTINGS_ID then
            A:SelectSettings()
        else
            A:SelectModule(self.id)
        end
    end)
    btn:SetScript("OnEnter", function(self)
        if A.activePanel ~= self.id then
            self.bg:SetColorTexture(1, 1, 1, 0.055)
            self.label:SetTextColor(1, 1, 1)
        end
        if self.tooltip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.tooltipTitle or "", 1, 0.88, 0.55)
            GameTooltip:AddLine(self.tooltip, 0.82, 0.82, 0.86, true)
            GameTooltip:Show()
        end
    end)
    btn:SetScript("OnLeave", function(self)
        StyleRailButton(self, A.activePanel == self.id)
        GameTooltip:Hide()
    end)
    return btn
end

--- 重建左侧模块栏（模块增删 / 开关后调用）
--- 按钮按模块 id 复用，只重建布局，不重复 CreateFrame
function A:RefreshRail()
    if not rail then return end
    wipe(railButtons)

    local used = {}
    local y = 0
    for _, id in ipairs(self.moduleOrder) do
        if self:IsModuleEnabled(id) then
            local m = self.modules[id]
            local text = self:ModuleName(id)
            local btn = railPool[id]
            if not btn then
                btn = CreateRailButton(rail, id, m.icon or T.ICON_GEAR, text)
                railPool[id] = btn
            end
            btn.icon:SetTexture(m.icon or T.ICON_GEAR)
            SetRailLabel(btn, text)
            btn.tooltipTitle = text
            btn.tooltip = m.desc or (m.descKey and L[m.descKey]) or nil
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", 12, -(y * (RAIL_BTN_H + 6)) - 8)
            btn:Show()
            railButtons[#railButtons + 1] = btn
            used[id] = true
            y = y + 1
        end
    end
    for id, btn in pairs(railPool) do
        if not used[id] then btn:Hide() end
    end

    -- 设置按钮固定在底部
    if not self.railSettingsBtn then
        local b = CreateRailButton(rail, SETTINGS_ID, T.ICON_GEAR, L["TAB_SETTINGS"])
        b.iconFrame:SetSize(22, 22)
        b.iconFrame:SetPoint("TOP", 0, -5)
        b.label:SetPoint("BOTTOM", 0, 6)
        b:SetHeight(46)
        self.railSettingsBtn = b
    end
    self.railSettingsBtn:ClearAllPoints()
    self.railSettingsBtn:SetPoint("BOTTOMLEFT", 12, 40)
    self.railSettingsBtn:Show()

    self:RefreshRailSelection()
end

function A:RefreshRailSelection()
    for _, b in ipairs(railButtons) do
        StyleRailButton(b, A.activePanel == b.id)
    end
    if self.railSettingsBtn then
        StyleRailButton(self.railSettingsBtn, A.activePanel == SETTINGS_ID)
    end
end

--------------------------------------------------------------
-- 面板切换
--------------------------------------------------------------
local function HideActiveModule()
    local id = A.activeModule
    if not id then return end
    local m = A.modules[id]
    if m and m.Hide then pcall(m.Hide, m) end
end

function A:SelectModule(id)
    local m = self.modules[id]
    if not m then return end
    if not self:IsModuleEnabled(id) then
        self:Print((self.L["MODULE_OFF_HINT"]))
        return
    end

    if self.activeModule == id and self.activePanel == id and self._moduleReady then
        return
    end

    HideActiveModule()
    if self.settingsPanel then self.settingsPanel:Hide() end

    self.activeModule = id
    self.activePanel = id
    self._onSettings = false
    self.db.activeModule = id

    local ok, err = pcall(function()
        if not m.Ensure or m:Ensure() then
            m:Attach(self.content)
            m:Show()
        end
    end)
    if not ok then
        self:Print("|cffff5555" .. tostring(err) .. "|r")
        self._moduleReady = false
    else
        self._moduleReady = true
    end

    self:RefreshRailSelection()
end

function A:SelectSettings()
    HideActiveModule()
    self.activeModule = nil
    self.activePanel = SETTINGS_ID
    self._moduleReady = false
    self._onSettings = true
    if self.BuildSettingsPanel then
        self.settingsPanel = self:BuildSettingsPanel(self.content)
    end
    if self.settingsPanel then self.settingsPanel:Show() end
    self:RefreshRailSelection()
end

--------------------------------------------------------------
-- 窗口
--------------------------------------------------------------
local function CreateTitleBar(f)
    local bar = CreateFrame("Frame", nil, f)
    bar:SetPoint("TOPLEFT", 6, -6)
    bar:SetPoint("TOPRIGHT", -6, -6)
    bar:SetHeight(TITLE_H)
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    -- 注意：不能直接塞 f.StartMoving，那样 self 会变成标题栏（拖不动）
    bar:SetScript("OnDragStart", function() f:StartMoving() end)
    bar:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
        SaveGeometry()
    end)
    f.titleBar = bar

    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    T.Gradient(bg, { 0.180, 0.192, 0.224, 1 }, { 0.070, 0.075, 0.090, 1 })

    local line = T.Hairline(bar, "ARTWORK", T.gold[1], T.gold[2], T.gold[3], 0.38)
    line:SetPoint("BOTTOMLEFT")
    line:SetPoint("BOTTOMRIGHT")

    local logo = T.IconFrame(bar, 26, T.LOGO, 0.70)
    logo:SetPoint("LEFT", 10, 0)
    bar.logo = logo

    local title = bar:CreateFontString(nil, "OVERLAY")
    title:SetFont(STANDARD_TEXT_FONT, 16, "")
    -- 主标题与副标题用“上一行的下边”串联：
    -- 之前一个挂 logo 上边、一个挂 logo 下边，字体行高一变就压在一起
    title:SetPoint("TOPLEFT", bar, "TOPLEFT", 46, -7)
    title:SetJustifyH("LEFT")
    title:SetWordWrap(false)
    title:SetText(L["ADDON_NAME"] or "DoctorBox")
    title:SetTextColor(0.98, 0.90, 0.70)
    bar.title = title

    local sub = bar:CreateFontString(nil, "OVERLAY")
    sub:SetFont(STANDARD_TEXT_FONT, 10, "")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 1, -2)
    sub:SetJustifyH("LEFT")
    sub:SetWordWrap(false)
    sub:SetText(string.format(L["VERSION_FORMAT"] or "v%s", A.version, L["ADDON_SUBTITLE"] or ""))
    sub:SetTextColor(0.50, 0.50, 0.56)
    bar.sub = sub

    local close = T.IconButton(bar, 26, "Interface\\Buttons\\UI-Panel-MinimizeButton-Up", function() A:Close() end, nil)
    close:SetPoint("RIGHT", -6, 0)
    local ct = close:CreateFontString(nil, "OVERLAY")
    ct:SetFont(STANDARD_TEXT_FONT, 15, "")
    ct:SetPoint("CENTER", 0, 0)
    ct:SetText("X")
    ct:SetTextColor(0.72, 0.72, 0.78)
    close.icon:Hide()
    close:SetScript("OnEnter", function()
        ct:SetTextColor(1, 0.35, 0.35)
    end)
    close:SetScript("OnLeave", function()
        ct:SetTextColor(0.72, 0.72, 0.78)
    end)
    bar.close = close

    local gear = T.IconButton(bar, 26, T.ICON_GEAR, function() A:SelectSettings() end, L["TAB_SETTINGS"])
    gear:SetPoint("RIGHT", close, "LEFT", -4, 0)
    bar.gear = gear

    -- 重载界面：与右侧两个按钮同尺寸(26)、同间距(4)，紧贴齿轮左边
    local reload = T.IconButton(bar, 26, "Interface\\Buttons\\UI-RefreshButton",
        function() ReloadUI() end, L["TAB_RELOAD"] or "重载界面")
    reload:SetPoint("RIGHT", gear, "LEFT", -4, 0)
    bar.reload = reload
end

function A:InitUI()
    if self.frame then return self.frame end

    local f = CreateFrame("Frame", "DoctorBoxMainFrame", UIParent, "BackdropTemplate")
    self.frame = f
    f:SetSize(self.db.window.width or DEFAULT_W, self.db.window.height or DEFAULT_H)
    f:SetPoint(self.db.window.point or "CENTER", UIParent, self.db.window.relPoint or "CENTER",
        self.db.window.x or 0, self.db.window.y or 0)
    f:SetScale(self.db.window.scale or 1.0)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:SetFrameStrata("HIGH")
    f:SetResizable(true)
    if f.SetResizeBounds then
        f:SetResizeBounds(MIN_W, MIN_H, 1600, 1000)
    elseif f.SetMinResize then
        f:SetMinResize(MIN_W, MIN_H)
    end
    T.DressWindow(f)

    CreateTitleBar(f)

    ------------------------------------------------------------
    -- 左侧竖排模块栏
    ------------------------------------------------------------
    rail = CreateFrame("Frame", nil, f)
    rail:SetPoint("TOPLEFT", 6, -(6 + TITLE_H + 2))
    rail:SetPoint("BOTTOMLEFT", 6, 6)
    rail:SetWidth(RAIL_W)
    f.rail = rail

    rail.bg = rail:CreateTexture(nil, "BACKGROUND")
    rail.bg:SetAllPoints()
    rail.bg:SetColorTexture(T.railBg[1], T.railBg[2], T.railBg[3], 0.92)

    local railBorder = CreateFrame("Frame", nil, rail, "BackdropTemplate")
    railBorder:SetAllPoints()
    railBorder:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    railBorder:SetBackdropBorderColor(1, 1, 1, 0.06)

    rail.divider = T.Hairline(rail, "ARTWORK", 1, 1, 1, 0.08)
    rail.divider:SetPoint("BOTTOMLEFT", 8, 92)
    rail.divider:SetPoint("BOTTOMRIGHT", -8, 92)

    rail.version = rail:CreateFontString(nil, "OVERLAY")
    rail.version:SetFont(STANDARD_TEXT_FONT, 9, "")
    rail.version:SetPoint("BOTTOM", 0, 14)
    rail.version:SetText(string.format("v%s", A.version))
    rail.version:SetTextColor(0.38, 0.38, 0.43)

    ------------------------------------------------------------
    -- 右侧模块区
    ------------------------------------------------------------
    content = CreateFrame("Frame", nil, f)
    content:SetPoint("TOPLEFT", rail, "TOPRIGHT", EDGE, 0)
    content:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -EDGE, EDGE)
    f.content = content
    self.content = content

    content.bg = content:CreateTexture(nil, "BACKGROUND")
    content.bg:SetAllPoints()
    content.bg:SetColorTexture(T.contentBg[1], T.contentBg[2], T.contentBg[3], 0.55)

    ------------------------------------------------------------
    -- 右下角缩放柄
    ------------------------------------------------------------
    local grip = CreateFrame("Button", nil, f)
    grip:SetSize(20, 20)
    grip:SetPoint("BOTTOMRIGHT", -4, 4)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetScript("OnMouseDown", function()
        f:StartSizing("BOTTOMRIGHT")
    end)
    grip:SetScript("OnMouseUp", function()
        f:StopMovingOrSizing()
        SaveGeometry()
    end)
    f.grip = grip

    f:SetScript("OnSizeChanged", function()
        SaveGeometrySoon()
    end)

    ------------------------------------------------------------
    -- 显示 / 隐藏时，把内嵌模块一起挂起 / 恢复
    ------------------------------------------------------------
    f:HookScript("OnHide", function()
        local id = A.activeModule
        if id then
            local m = A.modules[id]
            if m and m.Hide then pcall(m.Hide, m) end
        end
        if A.settingsPanel then A.settingsPanel:Hide() end
    end)
    f:HookScript("OnShow", function()
        local id = A.activeModule
        if id and A.modules[id] and A.modules[id].Show and A._moduleReady then
            pcall(A.modules[id].Show, A.modules[id])
        end
    end)

    -- 侧栏单独保护：即使某个按钮出错，也不能让整个 InitUI 中断（否则左栏整块空白）
    local railOK, railErr = pcall(self.RefreshRail, self)
    if not railOK then
        A:Print("|cffff5555侧栏刷新失败：|r" .. tostring(railErr))
    end

    -- 恢复上次的页签
    local wanted = self.db.activeModule
    if wanted and self.modules[wanted] and self:IsModuleEnabled(wanted) then
        self:SelectModule(wanted)
    else
        for _, id in ipairs(self.moduleOrder) do
            if self:IsModuleEnabled(id) then self:SelectModule(id); break end
        end
    end

    f:Hide()

    -- ESC 关闭
    self:AddSpecialFrame("DoctorBoxMainFrame")

    return f
end

function A:ResetWindowGeometry()
    if not self.frame then return end
    local w = self.db.window
    w.point, w.relPoint, w.x, w.y = "CENTER", "CENTER", 0, 0
    w.width, w.height = DEFAULT_W, DEFAULT_H
    w.scale = 1.0
    self.frame:ClearAllPoints()
    self.frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    self.frame:SetSize(DEFAULT_W, DEFAULT_H)
    self.frame:SetScale(1.0)
end

--- 兼容：Bootstrap 里调的 ResetWindow 别名
A.ResetWindow = function(self) self:ResetWindowGeometry(); self:Print(self.L["RESET_DONE"]) end
