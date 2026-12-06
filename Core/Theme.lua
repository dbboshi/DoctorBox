--------------------------------------------------------------
-- DoctorBox  Core/Theme.lua
--   统一配色与绘制辅助：深色玻璃底 + 暗金描边（沿用 DoctorLoot 的观感）
--------------------------------------------------------------
local _, __dbx = ...
local A = __dbx.addon

local T = {}
A.Theme = T

T.gold      = { 0.741, 0.616, 0.365 }
T.textGold  = { 1.000, 0.840, 0.420 }
T.textDim   = { 0.520, 0.525, 0.570 }
T.text      = { 0.760, 0.765, 0.800 }
T.white     = { 1, 1, 1 }

T.bgTop     = { 0.086, 0.092, 0.110, 1.00 }
T.bgBottom  = { 0.024, 0.026, 0.033, 1.00 }
T.railBg    = { 0.031, 0.034, 0.043, 1.00 }
T.contentBg = { 0.043, 0.047, 0.058, 1.00 }

T.LOGO = "Interface\\AddOns\\DoctorBox\\Media\\logo.tga"
T.ICON_LOOT   = "Interface\\Icons\\INV_Misc_Book_06"
T.ICON_DAMAGE = "Interface\\Icons\\Ability_Warrior_SavageBlow"
T.ICON_GEAR   = "Interface\\Icons\\Trade_Engineering"

local WHITE = "Interface\\Buttons\\WHITE8X8"

--------------------------------------------------------------
-- 渐变（12.x 支持 SetGradient；失败退回纯色）
--------------------------------------------------------------
function T.Gradient(tex, c1, c2)
    if tex.SetGradient and CreateColor then
        local ok = pcall(tex.SetGradient, tex, "VERTICAL",
            CreateColor(c1[1], c1[2], c1[3], c1[4] or 1),
            CreateColor(c2[1], c2[2], c2[3], c2[4] or 1))
        if ok then return tex end
    end
    tex:SetColorTexture(
        (c1[1] + c2[1]) / 2, (c1[2] + c2[2]) / 2, (c1[3] + c2[3]) / 2,
        ((c1[4] or 1) + (c2[4] or 1)) / 2)
    return tex
end

function T.Hairline(parent, layer, r, g, b, a)
    local t = parent:CreateTexture(nil, layer or "ARTWORK")
    t:SetHeight(1)
    t:SetColorTexture(r or 1, g or 1, b or 1, a or 0.06)
    return t
end

--- 一块带 1px 描边的深色面板
function T.Panel(parent, r, g, b, a, borderAlpha)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    f:SetBackdropColor(r or 0.03, g or 0.033, b or 0.042, a or 0.95)
    f:SetBackdropBorderColor(T.gold[1], T.gold[2], T.gold[3], borderAlpha or 0.35)
    return f
end

--- 带金边的方形图标（logo / 模块图标通用）
function T.IconFrame(parent, size, texture, borderAlpha)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    f:SetSize(size, size)
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    f:SetBackdropColor(0, 0, 0, 0.55)
    f:SetBackdropBorderColor(T.gold[1], T.gold[2], T.gold[3], borderAlpha or 0.65)
    local tex = f:CreateTexture(nil, "ARTWORK")
    tex:SetPoint("TOPLEFT", 2, -2)
    tex:SetPoint("BOTTOMRIGHT", -2, 2)
    tex:SetTexture(texture)
    f.icon = tex
    return f
end

--------------------------------------------------------------
-- 无模板按钮（避免 UIPanelButtonTemplate 在不同版本上的样式差异）
--------------------------------------------------------------
function T.Button(parent, width, height, text, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, height)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.bg:SetColorTexture(1, 1, 1, 0.035)
    b.border = T.Hairline(b, "ARTWORK", 1, 1, 1, 0.10)
    b.border:SetPoint("TOPLEFT"); b.border:SetPoint("BOTTOMRIGHT")

    b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.label:SetPoint("CENTER", 0, 0)
    b.label:SetText(text or "")
    b.label:SetTextColor(T.text[1], T.text[2], T.text[3])

    b:SetScript("OnEnter", function(self)
        self.bg:SetColorTexture(T.gold[1], T.gold[2], T.gold[3], 0.16)
        self.border:SetColorTexture(T.gold[1], T.gold[2], T.gold[3], 0.55)
        self.label:SetTextColor(T.textGold[1], T.textGold[2], T.textGold[3])
    end)
    b:SetScript("OnLeave", function(self)
        self.bg:SetColorTexture(1, 1, 1, 0.035)
        self.border:SetColorTexture(1, 1, 1, 0.10)
        self.label:SetTextColor(T.text[1], T.text[2], T.text[3])
    end)
    b:SetScript("OnClick", onClick)
    return b
end

--- 图标按钮（顶栏的齿轮 / 关闭用）
function T.IconButton(parent, size, iconTexture, onClick, tooltip)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", 4, -4)
    b.icon:SetPoint("BOTTOMRIGHT", -4, 4)
    b.icon:SetTexture(iconTexture)
    b.icon:SetVertexColor(0.72, 0.72, 0.78)
    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    b.hl:SetAllPoints()
    b.hl:SetColorTexture(T.gold[1], T.gold[2], T.gold[3], 0.22)
    b:SetScript("OnEnter", function(self) self.icon:SetVertexColor(1, 0.86, 0.55) end)
    b:SetScript("OnLeave", function(self) self.icon:SetVertexColor(0.72, 0.72, 0.78) end)
    b:SetScript("OnClick", onClick)
    if tooltip then
        b:SetScript("OnEnter", function(self)
            self.icon:SetVertexColor(1, 0.86, 0.55)
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:SetText(tooltip, 1, 0.88, 0.55)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function(self)
            self.icon:SetVertexColor(0.72, 0.72, 0.78)
            GameTooltip:Hide()
        end)
    end
    return b
end

--- 把窗口做成“深色玻璃 + 暗金描边 + 内衬线”
function T.DressWindow(f)
    f:SetBackdrop({
        bgFile   = WHITE,
        edgeFile = WHITE,
        edgeSize = 1,
        insets   = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    f:SetBackdropColor(0.043, 0.047, 0.058, 0.985)
    f:SetBackdropBorderColor(T.gold[1], T.gold[2], T.gold[3], 0.55)

    f.bgGradient = f:CreateTexture(nil, "BACKGROUND")
    f.bgGradient:SetPoint("TOPLEFT", 1, -1)
    f.bgGradient:SetPoint("BOTTOMRIGHT", -1, 1)
    T.Gradient(f.bgGradient, T.bgTop, T.bgBottom)

    f.innerLine = CreateFrame("Frame", nil, f, "BackdropTemplate")
    f.innerLine:SetPoint("TOPLEFT", 5, -5)
    f.innerLine:SetPoint("BOTTOMRIGHT", -5, 5)
    f.innerLine:SetBackdrop({ edgeFile = WHITE, edgeSize = 1 })
    f.innerLine:SetBackdropBorderColor(1, 1, 1, 0.045)
    f.innerLine:SetFrameLevel(f:GetFrameLevel())
    return f
end
