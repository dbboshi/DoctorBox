--------------------------------------------------------------
-- DoctorBox  UI/Settings.lua
--   外壳自己的设置页：模块开关 / 窗口缩放 / 关于
--   （模块内部的设置仍在各自页签里，互不影响）
--------------------------------------------------------------
local _, __dbx = ...
local A = __dbx.addon
local T = A.Theme
local L = A.L

local WHITE = "Interface\\Buttons\\WHITE8X8"

local function Header(parent, text, y)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(STANDARD_TEXT_FONT, 13, "")
    fs:SetPoint("TOPLEFT", 4, y)
    fs:SetText(text)
    fs:SetTextColor(T.textGold[1], T.textGold[2], T.textGold[3])
    local line = T.Hairline(parent, "ARTWORK", T.gold[1], T.gold[2], T.gold[3], 0.28)
    line:SetPoint("TOPLEFT", 4, y - 20)
    line:SetPoint("TOPRIGHT", -4, y - 20)
    return fs
end

local function Desc(parent, text, y, width)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(STANDARD_TEXT_FONT, 11, "")
    fs:SetPoint("TOPLEFT", 4, y)
    fs:SetWidth(width or 520)
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    fs:SetTextColor(T.textDim[1], T.textDim[2], T.textDim[3])
    return fs
end

local function Toggle(parent, width)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width or 44, 20)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.bg:SetColorTexture(0.10, 0.11, 0.13, 1)
    b.knob = b:CreateTexture(nil, "ARTWORK")
    b.knob:SetSize(14, 14)
    b.knob:SetPoint("LEFT", 3, 0)
    b.knob:SetColorTexture(0.55, 0.55, 0.60, 1)
    b.on = false
    function b:SetOnState(on)
        self.on = on and true or false
        if self.on then
            self.bg:SetColorTexture(T.gold[1], T.gold[2], T.gold[3], 0.55)
            self.knob:ClearAllPoints()
            self.knob:SetPoint("RIGHT", -3, 0)
            self.knob:SetColorTexture(1, 0.94, 0.78, 1)
        else
            self.bg:SetColorTexture(0.10, 0.11, 0.13, 1)
            self.knob:ClearAllPoints()
            self.knob:SetPoint("LEFT", 3, 0)
            self.knob:SetColorTexture(0.55, 0.55, 0.60, 1)
        end
    end
    return b
end

--------------------------------------------------------------
-- 构建设置页（只建一次，之后靠 RefreshSettingsPage 刷新状态）
--------------------------------------------------------------
function A:BuildSettingsPanel(parent)
    if self.settingsPanel then return self.settingsPanel end

    local p = CreateFrame("Frame", nil, parent)
    p:SetAllPoints(parent)
    p:Hide()
    self.settingsPanel = p

    local scroll = CreateFrame("ScrollFrame", "DoctorBoxSettingsScroll", p, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 24, -20)
    scroll:SetPoint("BOTTOMRIGHT", -34, 16)
    local inner = CreateFrame("Frame", nil, scroll)
    inner:SetSize(700, 560)
    scroll:SetScrollChild(inner)
    p.scroll = scroll
    p.inner = inner

    local pw = (parent and parent:GetWidth() and parent:GetWidth() > 0) and parent:GetWidth() or 900
    local width = math.max(520, pw - 70)

    local title = inner:CreateFontString(nil, "OVERLAY")
    title:SetFont(STANDARD_TEXT_FONT, 18, "")
    title:SetPoint("TOPLEFT", 4, -4)
    title:SetText(L["SETTINGS_TITLE"])
    title:SetTextColor(0.98, 0.90, 0.70)

    ------------------------------------------------------------
    -- 模块开关
    ------------------------------------------------------------
    Header(inner, L["SETTINGS_MODULES"], -46)
    Desc(inner, L["SETTINGS_MODULES_DESC"], -76, width)

    p.moduleRows = {}
    local y = -108
    for _, id in ipairs(self.moduleOrder) do
        local m = self.modules[id]
        local row = CreateFrame("Frame", nil, inner, "BackdropTemplate")
        row:SetPoint("TOPLEFT", 4, y)
        row:SetPoint("TOPRIGHT", -4, y)
        row:SetHeight(64)
        row:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
        row:SetBackdropColor(1, 1, 1, 0.022)
        row:SetBackdropBorderColor(1, 1, 1, 0.05)

        local icon = T.IconFrame(row, 34, m.icon or T.ICON_GEAR, 0.30)
        icon:SetPoint("LEFT", 10, 0)

        local name = row:CreateFontString(nil, "OVERLAY")
        name:SetFont(STANDARD_TEXT_FONT, 13, "")
        name:SetPoint("TOPLEFT", icon, "TOPRIGHT", 10, -6)
        name:SetText(self:ModuleName(id))
        name:SetTextColor(0.92, 0.92, 0.96)

        local desc = row:CreateFontString(nil, "OVERLAY")
        desc:SetFont(STANDARD_TEXT_FONT, 11, "")
        desc:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -4)
        desc:SetWidth(math.max(320, width - 220))
        desc:SetJustifyH("LEFT")
        desc:SetText(m.desc or (m.descKey and L[m.descKey]) or "")
        desc:SetTextColor(T.textDim[1], T.textDim[2], T.textDim[3])

        local state = row:CreateFontString(nil, "OVERLAY")
        state:SetFont(STANDARD_TEXT_FONT, 10, "")
        state:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -70, 10)

        local sw = Toggle(row, 44)
        sw:SetPoint("RIGHT", -12, 0)
        sw:SetOnState(self:IsModuleEnabled(id))
        sw:SetScript("OnClick", function(self2)
            local nowEnabled = not A:IsModuleEnabled(id)
            A:SetModuleEnabled(id, nowEnabled)
            self2:SetOnState(nowEnabled)
            A:RefreshSettingsPage()
        end)

        p.moduleRows[id] = { row = row, state = state, sw = sw }
        y = y - 74
    end

    ------------------------------------------------------------
    -- 窗口
    ------------------------------------------------------------
    y = y - 14
    Header(inner, L["SETTINGS_WINDOW"], y)
    y = y - 38

    local scaleLabel = inner:CreateFontString(nil, "OVERLAY")
    scaleLabel:SetFont(STANDARD_TEXT_FONT, 12, "")
    scaleLabel:SetPoint("TOPLEFT", 6, y)
    scaleLabel:SetText(L["SETTINGS_SCALE"])
    scaleLabel:SetTextColor(T.text[1], T.text[2], T.text[3])

    local slider = CreateFrame("Slider", nil, inner)
    slider:SetOrientation("HORIZONTAL")
    slider:SetPoint("TOPLEFT", 150, y + 2)
    slider:SetSize(220, 16)
    slider:SetMinMaxValues(0.7, 1.3)
    slider:SetValueStep(0.05)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    slider:SetThumbTexture(WHITE)
    local thumb = slider:GetThumbTexture()
    thumb:SetSize(10, 16)
    thumb:SetColorTexture(T.gold[1], T.gold[2], T.gold[3], 0.85)
    local track = slider:CreateTexture(nil, "BACKGROUND")
    track:SetPoint("LEFT", -2, 0)
    track:SetPoint("RIGHT", 2, 0)
    track:SetHeight(4)
    track:SetColorTexture(0.10, 0.11, 0.14, 1)
    slider:SetValue(A.db.window.scale or 1.0)
    slider.value = inner:CreateFontString(nil, "OVERLAY")
    slider.value:SetFont(STANDARD_TEXT_FONT, 11, "")
    slider.value:SetPoint("LEFT", slider, "RIGHT", 10, 0)
    slider.value:SetTextColor(T.textGold[1], T.textGold[2], T.textGold[3])

    local function UpdateScaleLabel(v)
        slider.value:SetText(string.format("%d%%", math.floor((v or 1) * 100 + 0.5)))
    end
    UpdateScaleLabel(slider:GetValue())
    slider:SetScript("OnValueChanged", function(self2, v)
        v = math.floor((v or 1) * 20 + 0.5) / 20
        UpdateScaleLabel(v)
        A.db.window.scale = v
        if A.frame then A.frame:SetScale(v) end
    end)

    y = y - 46
    local reset = T.Button(inner, 200, 24, L["SETTINGS_RESET"], function()
        A:ResetWindowGeometry()
        slider:SetValue(1.0)
        UpdateScaleLabel(1.0)
    end)
    reset:SetPoint("TOPLEFT", 6, y)

    ------------------------------------------------------------
    -- 关于
    ------------------------------------------------------------
    y = y - 56
    Header(inner, L["SETTINGS_ABOUT"], y)
    local about = inner:CreateFontString(nil, "OVERLAY")
    about:SetFont(STANDARD_TEXT_FONT, 11, "")
    about:SetPoint("TOPLEFT", 6, y - 30)
    about:SetWidth(math.max(420, width - 20))
    about:SetJustifyH("LEFT")
    about:SetText(string.format("DoctorBox %s\n%s", A.version, L["ABOUT_BODY"]))
    about:SetTextColor(T.textDim[1], T.textDim[2], T.textDim[3])
    -- 关于文字的行数会随模块增减变化，内容高度要跟着算，否则最后一行被裁掉
    inner:SetHeight(math.max(560, math.abs(y - 30) + about:GetStringHeight() + 40))

    p:HookScript("OnShow", function()
        -- 尺寸可能变了，让滚动内容跟上
        inner:SetWidth(math.max(560, p:GetWidth() - 60))
        A:RefreshSettingsPage()
    end)

    self:RefreshSettingsPage()
    return p
end

function A:RefreshSettingsPage()
    local p = self.settingsPanel
    if not p or not p.moduleRows then return end
    for id, row in pairs(p.moduleRows) do
        local enabled = self:IsModuleEnabled(id)
        row.sw:SetOnState(enabled)
        row.state:SetText(enabled and ("|cff4caf50" .. (L["MODULE_ENABLED"]) .. "|r")
            or ("|cff888888" .. (L["MODULE_DISABLED"]) .. "|r"))
    end
end
