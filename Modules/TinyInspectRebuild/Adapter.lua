--------------------------------------------------------------
-- DoctorBox  Modules/TinyInspectRebuild/Adapter.lua
--   把 TinyInspect-Remake 接管成第三个模块「TinyInspectRebuild」
--
--   做法与另外两个模块一致：
--     · 原插件的代码一行不重写，只接管它的三张设置页（通用 / 观察面板 /
--       物品等级），SetParent 到模块区，加一条页签栏切换；
--     · 设置页改由 DoctorBox 呈现（Options.lua 已取消注册到暴雪设置面板）。
--   原插件是"被动增强"（装等/附魔/宝石/小队观察），没有自己的主窗口，
--   所以这个模块页就是它的功能设置页。
--------------------------------------------------------------
local _, __dbx = ...
local A = __dbx.addon
local T = A.Theme
local ns = __dbx.Namespace_TinyInspect

local MODULE_ID = "tinyinspect"

local M = A:RegisterModule({
    id      = MODULE_ID,
    order   = 3,
    icon    = "Interface\\Icons\\INV_Misc_Spyglass_02",
    descKey = "MODULE_TINY_DESC",
    name    = function() return A.L["MODULE_TINY"] or "TinyInspectRebuild" end,
})

local body, tabs, currentIndex = nil, {}, 1

local function StyleTab(btn, active)
    if active then
        btn.bg:SetColorTexture(T.gold[1], T.gold[2], T.gold[3], 0.16)
        btn.label:SetTextColor(T.textGold[1], T.textGold[2], T.textGold[3])
    else
        btn.bg:SetColorTexture(1, 1, 1, 0.03)
        btn.label:SetTextColor(T.text[1], T.text[2], T.text[3])
    end
end

local function ShowPage(index)
    local pages = ns.OptionsPagesOrdered or {}
    if not pages[index] then return end
    currentIndex = index
    for i, page in ipairs(pages) do page:SetShown(i == index) end
    for i, btn in ipairs(tabs) do
        StyleTab(btn, i == index)
        btn.line:SetShown(i == index)
    end
end

local function EnsureUI(host)
    if body then
        if host and body:GetParent() ~= host then body:SetParent(host) end
        return body
    end
    local pages = ns.OptionsPagesOrdered or {}
    if #pages == 0 then return nil end

    body = CreateFrame("Frame", nil, host)
    body:SetAllPoints(host)

    -- 页签栏
    local bar = CreateFrame("Frame", nil, body)
    bar:SetPoint("TOPLEFT", 0, 0)
    bar:SetPoint("TOPRIGHT", 0, 0)
    bar:SetHeight(28)

    local names = {
        (ns.L and ns.L.General) or "通用",
        (ns.L and ns.L.InspectPanel) or "观察面板",
        (ns.L and ns.L.ItemLevel) or "物品等级",
    }
    local x = 0
    for i, page in ipairs(pages) do
        local b = CreateFrame("Button", nil, bar)
        b:SetSize(112, 26)
        b:SetPoint("TOPLEFT", x, -1)
        x = x + 116

        b.bg = b:CreateTexture(nil, "BACKGROUND")
        b.bg:SetAllPoints()
        b.line = b:CreateTexture(nil, "ARTWORK")
        b.line:SetHeight(2)
        b.line:SetPoint("BOTTOMLEFT")
        b.line:SetPoint("BOTTOMRIGHT")
        b.line:SetColorTexture(T.gold[1], T.gold[2], T.gold[3], 0.9)
        b.line:Hide()

        b.label = b:CreateFontString(nil, "OVERLAY")
        b.label:SetFont(STANDARD_TEXT_FONT, 12, "")
        b.label:SetPoint("CENTER")

        local index = i
        b:SetScript("OnClick", function() ShowPage(index) end)
        b:SetScript("OnEnter", function(self) if currentIndex ~= index then self.label:SetTextColor(1, 1, 1) end end)
        b:SetScript("OnLeave", function(self) StyleTab(self, currentIndex == index) end)
        tabs[i] = b

        -- 把原插件的页面搬进来
        page:SetParent(body)
        page:ClearAllPoints()
        page:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -34)
        page:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", 0, 0)
        page:Hide()
    end

    -- 页签文字（语言表可能晚于本文件生成，这里再刷一次）
    for i, b in ipairs(tabs) do b.label:SetText(names[i]) end
    ShowPage(currentIndex)
    return body
end

function M:Ensure()
    if not ns.OptionsPagesOrdered then return false end
    if not body and A.content then pcall(EnsureUI, A.content) end
    return body ~= nil
end

function M:Attach(host)
    if host then EnsureUI(host) end
    if body and host and body:GetParent() ~= host then body:SetParent(host) end
end

function M:Show()
    if not body and A.content then EnsureUI(A.content) end
    if not body then return end
    body:Show()
    ShowPage(currentIndex)
end

function M:Hide()
    local pages = ns.OptionsPagesOrdered or {}
    for _, page in ipairs(pages) do page:Hide() end
    if body then body:Hide() end
end

--------------------------------------------------------------
-- 模块开关
--   原插件没有总开关，且功能全都读 TinyInspectRemakeDB.Enable*/Show*。
--   做法：关模块 = 把这些布尔开关整体快照后置 false；开模块 = 还原快照。
--   名单不手写，直接扫 ns.DefaultDB —— 原插件 40+ 个开关，手写必漏。
--------------------------------------------------------------
local function MasterKeys()
    local out = {}
    local defaults = ns.DefaultDB
    if type(defaults) == "table" then
        for key, value in pairs(defaults) do
            if type(value) == "boolean" then out[#out + 1] = key end
        end
    end
    return out
end

local function TriggerRefresh()
    pcall(function()
        if LibEvent and LibEvent.trigger then
            LibEvent:trigger("GEAR_DURABILITY_DISPLAY_CHANGED")
        end
    end)
end

--- 让功能真正停下（可重复调用，快照只记第一次）
local function ApplyDisabledState()
    local db = TinyInspectRemakeDB
    if type(db) ~= "table" then return end
    local keys = MasterKeys()
    if #keys == 0 then return end
    if type(db._dbxDisabledSnapshot) ~= "table" then
        local snapshot = {}
        for _, key in ipairs(keys) do snapshot[key] = db[key] end
        db._dbxDisabledSnapshot = snapshot
    end
    for _, key in ipairs(keys) do db[key] = false end
    TriggerRefresh()
end

local function RestoreEnabledState()
    local db = TinyInspectRemakeDB
    if type(db) ~= "table" then return end
    local snapshot = db._dbxDisabledSnapshot
    if type(snapshot) ~= "table" then return end
    for key, value in pairs(snapshot) do db[key] = value end
    db._dbxDisabledSnapshot = nil
    TriggerRefresh()
end

function M:OnDisable()
    self:Hide()
    ApplyDisabledState()
end

function M:OnEnable()
    RestoreEnabledState()
end

--------------------------------------------------------------
-- 登录时补一次：模块在设置里被关掉时，外壳不会调用 OnDisable，
-- 只有"运行中点开关"才会调——所以必须在这里自己判一次，
-- 否则存档里开关仍是关模块之前的值，功能照常生效（用户就是这么撞上的）。
--------------------------------------------------------------
local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    C_Timer.After(0.8, function()
        local box = _G.DoctorBox
        if box and box.IsModuleEnabled and not box:IsModuleEnabled(MODULE_ID) then
            ApplyDisabledState()
        end
    end)
end)
