--------------------------------------------------------------
-- DoctorBox  Modules/LightDamageRebuild/Adapter.lua
--   把原 Light Damage 接管成 DoctorBox 的第二个模块「伤害统计」
--
--   形态与原插件一致：统计窗口始终是屏幕上的独立浮动窗口，
--   不塞进 DoctorBox。模块区里只放它的设置面板。
--
--   点统计窗口标题栏的齿轮 → 打开 DoctorBox 并切到「伤害统计」设置页。
--------------------------------------------------------------
local _, __dbx = ...
local A = __dbx.addon
local T = A.Theme
local ns = __dbx.Namespace_Damage

local M = A:RegisterModule({
    id      = "damage",
    order   = 2,
    icon    = T.ICON_DAMAGE,
    descKey = "MODULE_DAMAGE_DESC",
    name    = function() return A.L["MODULE_DAMAGE"] end,
})

local wrapper, toolbar, body, toggleBtn
local InstallHooks

local function Meter()
    return ns.UI and ns.UI.frame
end

local function MeterShown()
    local f = Meter()
    return f ~= nil and f:IsShown()
end

--------------------------------------------------------------
-- 设置面板（原 LightDamageConfig）搬进模块区
--------------------------------------------------------------
local function PrepareConfigPanel()
    if not ns.Config then return nil end
    if not ns.Config.panel and ns.Config.Build then
        local ok = pcall(ns.Config.Build, ns.Config)
        if not ok then return nil end
    end
    local panel = ns.Config.panel
    if not panel or not body then return nil end

    if panel:GetParent() ~= body then
        panel:SetParent(body)
        if A.RemoveSpecialFrame then A:RemoveSpecialFrame("LightDamageConfig") end
        local title = ns.Config._configTitle
        if title then
            title:SetScript("OnDragStart", nil)
            title:SetScript("OnDragStop", nil)
            title:EnableMouse(false)
        end
        -- 面板自带的 X 不该把模块区关成空白，改成回到统计说明
        if ns.Config.closeBtn then
            ns.Config.closeBtn:SetScript("OnClick", function() M:Show() end)
        end
        if panel.SetClampedToScreen then panel:SetClampedToScreen(false) end
    end
    panel:ClearAllPoints()
    panel:SetPoint("CENTER", body, "CENTER", 0, 0)
    -- 面板是固定 760×560 的；模块区被拖小时整体缩一点，避免压到顶栏
    local bw, bh = body:GetWidth() or 0, body:GetHeight() or 0
    local scale = 1
    if bw > 0 and bh > 0 then
        scale = math.min(1, (bw - 12) / 760, (bh - 12) / 560)
        if scale < 0.8 then scale = 0.8 end
    end
    panel:SetScale(scale)
    return panel
end

--------------------------------------------------------------
-- 顶栏
--------------------------------------------------------------
local function UpdateToggleLabel()
    if not toggleBtn then return end
    toggleBtn.label:SetText(MeterShown()
        and (A.L["DAMAGE_HIDE_METER"] or "隐藏统计窗口")
        or (A.L["DAMAGE_SHOW_METER"] or "显示统计窗口"))
end

local function ToggleMeter()
    if not ns.UI or not Meter() then return end
    pcall(ns.UI.Toggle, ns.UI)
    UpdateToggleLabel()
end

local function BuildChrome(host)
    wrapper = CreateFrame("Frame", nil, host)
    wrapper:SetAllPoints(host)

    toolbar = CreateFrame("Frame", nil, wrapper)
    toolbar:SetPoint("TOPLEFT", 0, 0)
    toolbar:SetPoint("TOPRIGHT", 0, 0)
    toolbar:SetHeight(32)

    local line = T.Hairline(toolbar, "ARTWORK", 1, 1, 1, 0.07)
    line:SetPoint("BOTTOMLEFT")
    line:SetPoint("BOTTOMRIGHT")

    local title = toolbar:CreateFontString(nil, "OVERLAY")
    title:SetFont(STANDARD_TEXT_FONT, 13, "")
    title:SetPoint("LEFT", 6, 0)
    title:SetText((A.L["MODULE_DAMAGE"] or "LightDamageRebuild") .. " · " .. (A.L["DAMAGE_SETTINGS_TITLE"] or "设置"))
    title:SetTextColor(0.92, 0.92, 0.96)

    local hint = toolbar:CreateFontString(nil, "OVERLAY")
    hint:SetFont(STANDARD_TEXT_FONT, 11, "")
    hint:SetPoint("LEFT", title, "RIGHT", 12, 0)
    hint:SetText(A.L["DAMAGE_SEPARATE_HINT"] or "")
    hint:SetTextColor(T.textDim[1], T.textDim[2], T.textDim[3])

    toggleBtn = T.Button(toolbar, 118, 22, A.L["DAMAGE_SHOW_METER"] or "显示统计窗口", ToggleMeter)
    toggleBtn:SetPoint("RIGHT", -6, 0)
    toggleBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(A.L["DAMAGE_SEPARATE_HINT"] or "", 1, 0.88, 0.55)
        GameTooltip:AddLine(A.L["DAMAGE_FLOAT_TIP"] or "", 0.82, 0.82, 0.86, true)
        GameTooltip:Show()
    end)
    toggleBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)

    body = CreateFrame("Frame", nil, wrapper)
    body:SetPoint("TOPLEFT", 0, -34)
    body:SetPoint("BOTTOMRIGHT", 0, 0)

    wrapper.toolbar, wrapper.body = toolbar, body
    M.wrapper = wrapper
end

--------------------------------------------------------------
-- 模块生命周期
--------------------------------------------------------------
function M:Ensure()
    if not ns.UI then return false end
    if not ns.UI.frame and ns.UI.EnsureCreated then
        pcall(ns.UI.EnsureCreated, ns.UI)
    end
    return true
end

function M:Attach(host)
    self:Ensure()
    InstallHooks()
    if not wrapper then BuildChrome(host) end
    if wrapper:GetParent() ~= host then wrapper:SetParent(host) end
    wrapper:SetAllPoints(host)
    wrapper:Show()
    UpdateToggleLabel()
end

function M:Show()
    if not wrapper then return end
    wrapper:Show()
    local panel = PrepareConfigPanel()
    if panel then panel:Show() end
    UpdateToggleLabel()
end

function M:Hide()
    -- 只收模块区，屏幕上的统计窗口不动
    if wrapper then wrapper:Hide() end
    local panel = ns.Config and ns.Config.panel
    if panel then panel:Hide() end
end

function M:OnDisable()
    self:Hide()
    local f = Meter()
    if f then f:Hide() end
end

function M:OnEnable()
    self:Ensure()
    local f = Meter()
    if f and ns.db and ns.db.window and ns.db.window.visible ~= false then f:Show() end
end

--------------------------------------------------------------
-- 与模块内原有入口的对接
--------------------------------------------------------------
InstallHooks = function()
    local ui = ns.UI
    if not ui or ui._dbxHooks then return end
    ui._dbxHooks = true

    -- 统计窗口标题栏的齿轮：切到 DoctorBox 的「伤害统计」设置页；
    -- 已经在那一页时再点 = 关掉整个 DoctorBox（和配置面板 Toggle 的行为保持一致）
    if ui.cfgBtn then
        ui.cfgBtn:SetScript("OnClick", function()
            if DoctorBox and DoctorBox.ToggleModule then
                DoctorBox:ToggleModule("damage")
            elseif DoctorBox and DoctorBox.Open then
                DoctorBox:Open("damage")
            end
        end)
    end

    -- /ld config 之类：配置面板已经住在模块区里，得先把外壳打开
    if ns.Config and ns.Config.Toggle and not ns.Config._dbxWrapped then
        ns.Config._dbxWrapped = true
        local origToggle = ns.Config.Toggle
        ns.Config.Toggle = function(self, ...)
            if self._previewActive then return origToggle(self, ...) end
            -- 用 ToggleModule：开着伤害统计设置页时再点一次就是关掉整个 DoctorBox
            if DoctorBox and DoctorBox.ToggleModule then
                DoctorBox:ToggleModule("damage")
            elseif DoctorBox and DoctorBox.Open then
                DoctorBox:Open("damage")
            end
            -- 只有窗口还在显示时才刷新模块内容（刚被关掉时没必要）
            if M.wrapper and DoctorBox and DoctorBox.frame and DoctorBox.frame:IsShown() then
                M:Show()
            end
        end
    end
end

-- 加载时就接好：哪怕用户从没打开过「伤害统计」页签，
-- 统计窗口标题栏的齿轮也应该是打开 DoctorBox，而不是弹一个独立配置窗
InstallHooks()

--------------------------------------------------------------
-- 窗口位置 / 尺寸：按账号记住
--
--   LightDamage 自己的几何存在档案里（sharedWorkspace / sceneWorkspaces），
--   换档案、换角色、模块重建时都可能回不到原位。这里在 DoctorBoxDB
--   （账号级）另存一份：登录后套用，玩家每次拖动/缩放结束时更新。
--------------------------------------------------------------
local rectArmed = false

local function CaptureWindowRect()
    if not rectArmed or not A.db then return end
    local f = Meter()
    if not f then return end
    local point, _, relPoint, x, y = f:GetPoint()
    if not point then return end
    local w = A.db.damageWindow
    if type(w) ~= "table" then w = {}; A.db.damageWindow = w end
    w.point, w.relPoint, w.x, w.y = point, relPoint, x or 0, y or 0
    w.width, w.height = f:GetWidth(), f:GetHeight()
end

local function ApplyWindowRect()
    local f = Meter()
    local w = A.db and A.db.damageWindow
    if not f or type(w) ~= "table" or not w.point then return false end
    f:ClearAllPoints()
    f:SetPoint(w.point, UIParent, w.relPoint or w.point, w.x or 0, w.y or 0)
    if w.width and w.height then f:SetSize(w.width, w.height) end
    return true
end

--- 第一次运行时：把模块自己记的那份几何抄进 DoctorBoxDB
local function SeedFromWorkspace()
    if not A.db or not (ns.Layouts and ns.Layouts.GetGeometryWorkspace) then return false end
    local ok, ws = pcall(ns.Layouts.GetGeometryWorkspace, ns.Layouts,
        (ns.state and ns.state.sceneKey) or "outdoor")
    if not ok or type(ws) ~= "table" or not ws.point then return false end
    A.db.damageWindow = {
        point = ws.point,
        relPoint = ws.relPoint or ws.point,
        x = ws.x or 0,
        y = ws.y or 0,
        width = ws.windowWidth or ws.width,
        height = ws.windowHeight or ws.height,
    }
    return A.db.damageWindow.width ~= nil
end

local function InstallRectPersistence()
    local ui = ns.UI
    if not ui or ui._dbxRectHook then return end
    ui._dbxRectHook = true
    -- 拖动 / 缩放结束时模块会调它，正好用来记录最终位置
    local origPersist = ui.PersistWorkspaceGeometry
    if origPersist then
        ui.PersistWorkspaceGeometry = function(self, ...)
            origPersist(self, ...)
            CaptureWindowRect()
        end
    end
end

InstallRectPersistence()

local rectBoot = CreateFrame("Frame")
rectBoot:RegisterEvent("PLAYER_LOGIN")
rectBoot:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    C_Timer.After(1.0, function()
        -- 模块已就绪后再套用，避免被它自己的 Build / 场景重排覆盖
        if ns.UI and not ns.UI.frame and ns.UI.EnsureCreated then
            pcall(ns.UI.EnsureCreated, ns.UI)
        end
        local applied = ApplyWindowRect()
        if not applied then
            -- 第一次用：先把模块自己记的那份几何抄过来，再套用一次，
            -- 免得这次登录又被它的 Build 顺序坑一遍
            if SeedFromWorkspace() then applied = ApplyWindowRect() end
        end
        rectArmed = true
        if not applied then CaptureWindowRect() end
    end)
end)

--------------------------------------------------------------
-- 模块被关掉时不建界面：LightDamage 自己在登录后会调 EnsureCreated，
-- 这里加一道闸，关了模块就一套框架都不创建。
--------------------------------------------------------------
if ns.UI and ns.UI.EnsureCreated and not ns.UI._dbxEnsureWrapped then
    ns.UI._dbxEnsureWrapped = true
    local origEnsure = ns.UI.EnsureCreated
    ns.UI.EnsureCreated = function(self, ...)
        if DoctorBox and DoctorBox.IsModuleEnabled and not DoctorBox:IsModuleEnabled("damage") then
            return nil
        end
        return origEnsure(self, ...)
    end
end
