--------------------------------------------------------------
-- DoctorBox  Core/Minimap.lua
--   小地图按钮 + 暴雪「插件收纳」入口（两个模块共用，只此一个）
--
--   收录兼容：优先走 LibDBIcon-1.0。
--   HidingBar 这类收纳插件的做法是监听 LibDBIcon 的
--   "LibDBIcon_IconCreated" 回调（见 HidingBar.lua 的 hb:ldbi_add），
--   所以只要注册进 LibDBIcon，按钮创建那一刻就会被自动收进按钮堆，
--   不用等它去扫 Minimap 的子框架（那一路对创建时机很敏感）。
--   没有 LibDBIcon 时才退回自建按钮；那种按钮靠 HidingBar 扫描
--   Minimap 子框架（尺寸 >16 且接近正方形）同样会被收到。
--------------------------------------------------------------
local _, __dbx = ...
local A = __dbx.addon
local T = A.Theme
local L = A.L

local DB_NAME = "DoctorBox"
local RADIUS = 80
local fallbackBtn

--------------------------------------------------------------
-- 公用回调
--------------------------------------------------------------
local function OnIconClick(_, mouseButton)
    if mouseButton == "RightButton" then
        A:OpenSettings()
    else
        A:Toggle()
    end
end

local function OnIconTooltip(tt)
    tt:AddLine(L["ADDON_NAME"] or DB_NAME, 1, 0.88, 0.55)
    for line in string.gmatch(L["MINIMAP_TIP"] or "", "[^\n]+") do
        tt:AddLine(line, 0.82, 0.82, 0.86)
    end
end

--------------------------------------------------------------
-- 自建按钮（没有 LibDBIcon 时的退路）
--------------------------------------------------------------
local function Atan2(y, x)
    if math.atan2 then return math.atan2(y, x) end
    if x > 0 then return math.atan(y / x) end
    if x < 0 and y >= 0 then return math.atan(y / x) + math.pi end
    if x < 0 and y < 0 then return math.atan(y / x) - math.pi end
    if x == 0 and y > 0 then return math.pi / 2 end
    if x == 0 and y < 0 then return -math.pi / 2 end
    return 0
end

local function UpdateFallbackPosition()
    if not fallbackBtn then return end
    local angle = (A.db.minimap and (A.db.minimap.angle or A.db.minimap.minimapPos)) or 215
    local rad = math.rad(angle)
    fallbackBtn:ClearAllPoints()
    fallbackBtn:SetPoint("CENTER", Minimap, "CENTER", math.cos(rad) * RADIUS, math.sin(rad) * RADIUS)
end

local function CreateFallbackButton()
    local b = CreateFrame("Button", "DoctorBoxMinimapButton", Minimap)
    b:SetSize(32, 32)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(Minimap:GetFrameLevel() + 8)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")

    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")

    b.ring = b:CreateTexture(nil, "OVERLAY")
    b.ring:SetPoint("TOPLEFT", -1, 1)
    b.ring:SetPoint("BOTTOMRIGHT", 1, -1)
    b.ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", 6, -6)
    b.icon:SetPoint("BOTTOMRIGHT", -6, 6)
    b.icon:SetTexture(T.LOGO)
    b.icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)

    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    b.hl:SetAllPoints(b.icon)
    b.hl:SetColorTexture(1, 1, 1, 0.18)

    b:SetScript("OnClick", function(self, mouseButton)
        OnIconClick(self, mouseButton)
    end)

    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        OnIconTooltip(GameTooltip)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local dragging = false
    b:SetScript("OnDragStart", function(self)
        dragging = true
        self:SetScript("OnUpdate", function()
            if not dragging then return end
            local mx, my = Minimap:GetCenter()
            local scale = Minimap:GetEffectiveScale()
            local px, py = GetCursorPosition()
            px, py = px / scale, py / scale
            local angle = math.deg(Atan2(py - my, px - mx))
            A.db.minimap.angle = angle
            A.db.minimap.minimapPos = angle
            UpdateFallbackPosition()
        end)
    end)
    b:SetScript("OnDragStop", function(self)
        dragging = false
        self:SetScript("OnUpdate", nil)
    end)

    return b
end

--------------------------------------------------------------
-- 初始化
--------------------------------------------------------------
function A:InitMinimap()
    if self.minimapButton or self.minimapLib then return end

    if type(self.db.minimap) ~= "table" then self.db.minimap = {} end
    local db = self.db.minimap
    db.minimapPos = db.minimapPos or db.angle or 215
    db.angle = db.minimapPos
    if db.hide == nil then db.hide = false end

    -- 1) LibDBIcon：HidingBar 通过回调直接收走，最稳
    local lib = LibStub and LibStub("LibDBIcon-1.0", true)
    if lib and not lib:IsRegistered(DB_NAME) then
        local ok = pcall(lib.Register, lib, DB_NAME, {
            type = "launcher",
            label = "DoctorBox",
            icon = T.LOGO,
            OnClick = OnIconClick,
            OnTooltipShow = OnIconTooltip,
        }, db)
        if ok then
            self.minimapLib = lib
            return
        end
    end

    -- 2) 退路：自建标准小地图按钮（HidingBar 扫描 Minimap 子框架时也能收到）
    fallbackBtn = CreateFallbackButton()
    UpdateFallbackPosition()
    if db.hide then fallbackBtn:Hide() end
    self.minimapButton = fallbackBtn
end

--- 显示 / 隐藏小地图按钮（/db icon）
function A:ToggleMinimapButton()
    local db = self.db and self.db.minimap
    if not db then return end
    db.hide = not db.hide

    if self.minimapLib then
        if db.hide then
            pcall(self.minimapLib.Hide, self.minimapLib, DB_NAME)
        else
            pcall(self.minimapLib.Show, self.minimapLib, DB_NAME)
        end
    elseif fallbackBtn then
        if db.hide then fallbackBtn:Hide() else fallbackBtn:Show() end
    end
end

--------------------------------------------------------------
-- 暴雪「插件收纳」面板（.toc 里登记的函数名）
--------------------------------------------------------------
function DoctorBox_OnCompartmentClick()
    A:Toggle()
end

function DoctorBox_OnCompartmentEnter(anchor)
    local owner = anchor or (A.minimapButton or UIParent)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    OnIconTooltip(GameTooltip)
    GameTooltip:Show()
end

function DoctorBox_OnCompartmentLeave()
    GameTooltip:Hide()
end
