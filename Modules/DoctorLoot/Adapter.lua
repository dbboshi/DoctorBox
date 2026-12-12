--------------------------------------------------------------
-- DoctorBox  Modules/DoctorLoot/Adapter.lua
--   把原 DoctorLoot 主窗口接管成 DoctorBox 的第一个模块「装备手册」
--
--   做法：不改 DoctorLoot 的任何内部逻辑，只把它的主框架
--         SetParent 到模块区并撑满，于是页签 / 列表 / 下拉全部照旧。
--------------------------------------------------------------
local _, __dbx = ...
local A = __dbx.addon
local T = A.Theme

-- DoctorLoot/Core.lua 第一行就把自己挂到 DoctorLoot 全局
local LD = _G.DoctorLoot or __dbx.Namespace_Equipment

local M = A:RegisterModule({
    id      = "loot",
    order   = 1,
    icon    = T.ICON_LOOT,
    descKey = "MODULE_LOOT_DESC",
    name    = function() return A.L["MODULE_LOOT"] end,
})

-- 外壳已经有小地图按钮，模块自己的那个不要了
LD.InitMinimapButton = nil

-- 模块被关掉时不建界面（登录时也不会偷偷创建一整套框架）
if LD.InitUI and not LD._dbxInitWrapped then
    LD._dbxInitWrapped = true
    local origInitUI = LD.InitUI
    LD.InitUI = function(self, ...)
        if DoctorBox and DoctorBox.IsModuleEnabled and not DoctorBox:IsModuleEnabled("loot") then
            return nil
        end
        return origInitUI(self, ...)
    end
end

local function CurrentFrame()
    return LD and LD.mainFrame
end

function M:Ensure()
    if not LD then return false end
    if not LD.mainFrame and LD.InitUI and LD.db then
        pcall(LD.InitUI, LD)
    end
    return CurrentFrame() ~= nil
end

function M:Attach(host)
    local f = CurrentFrame()
    if not f or not host then return end

    if f:GetParent() ~= host then
        f:SetParent(host)
    end
    f:SetMovable(false)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
    f:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 0, 0)
    if f.SetClampedToScreen then f:SetClampedToScreen(false) end

    -- 嵌进外壳后，模块自己的关闭按钮交给我们处理
    if f.closeBtn then f.closeBtn:Hide() end
    -- 顶栏标题换成模块名，避免和外壳标题重复
    if f.titleText then f.titleText:SetText(A:ModuleName("loot")) end
    if f.subTitle then
        -- 模块内不显示版本号，统一由 DoctorBox 管理
        f.subTitle:SetText(LD.L and LD.L["ADDON_NAME"] or "")
    end
end

function M:Show()
    local f = CurrentFrame()
    if not f then return end
    self:Attach(A.content or f:GetParent())
    f:Show()
end

function M:Hide()
    local f = CurrentFrame()
    if f then f:Hide() end
end

function M:OnDisable()
    self:Hide()
end

function M:OnEnable()
    self:Ensure()
end

--------------------------------------------------------------
-- 快捷键：补一道“账号级”持久化
--
--   DoctorLoot 把 hotkey 存在角色级存档（DoctorBoxLootChar）里，换角色就没了；
--   外壳的 DoctorBoxDB 是账号级的，所以在这里双向同步：
--     · 登录后第一次 ApplyHotkey 时，如果模块存档里没有就从账号级补回来；
--     · 每次改完（设置页按了键 / 点清除）都写回账号级。
--   只在登录后补一次，避免用户点“清除”之后又被自动加回去。
--------------------------------------------------------------
local hotkeyRestored = false

-- 从原 DoctorLoot 存档（WTF/.../DoctorLoot.lua 的 db.hotkey）迁过来的默认值：
-- 老插件里绑的是 "]"（右方括号）。没存过快捷键时用它兜底。
LD.DEFAULT_HOTKEY = "]"

if LD.ApplyHotkey and not LD._dbxHotkeyWrapped then
    LD._dbxHotkeyWrapped = true
    local origApplyHotkey = LD.ApplyHotkey
    LD.ApplyHotkey = function(self, ...)
        if not hotkeyRestored then
            hotkeyRestored = true
            local stored = A:GetHotkey("loot")
            if stored == nil then stored = LD.DEFAULT_HOTKEY end
            if stored and stored ~= false
                and (not self.db.hotkey or self.db.hotkey == "") then
                self.db.hotkey = stored
            end
        end
        local result = origApplyHotkey(self, ...)
        A:SetHotkey("loot", self.db and self.db.hotkey)
        return result
    end
end

--------------------------------------------------------------
-- 登录时补一次快捷键应用。
--   原插件只在设置页里调用 ApplyHotkey（按键捕获 / 清除按钮），
--   全新安装时模块存档里根本没有 hotkey，包装层虽然会用 "]" 兜底，
--   但没有人去触发它 —— 结果就是首次安装后没有呼出键。
--   登录后主动调一次：包装层按「账号存档 → "]"」的顺序取值，
--   用户点过"清除"（存档里是 false）也不会被强行加回来。
--------------------------------------------------------------
local hotkeyBoot = CreateFrame("Frame")
hotkeyBoot:RegisterEvent("PLAYER_LOGIN")
hotkeyBoot:SetScript("OnEvent", function(self, event)
    self:UnregisterEvent(event)
    C_Timer.After(0.5, function()
        if DoctorBox and DoctorBox.IsModuleEnabled
            and not DoctorBox:IsModuleEnabled("loot") then
            return
        end
        if LD and LD.ApplyHotkey then
            pcall(LD.ApplyHotkey, LD)
        end
    end)
end)

--------------------------------------------------------------
-- 切换语言会整个重建 DoctorLoot 主界面（新框架挂回 UIParent 中央）。
-- 包一层重建函数，重建完立刻把新框架重新挂回模块区。
--------------------------------------------------------------
if LD.RebuildUIForLanguage and not LD._dbxRebuildWrapped then
    LD._dbxRebuildWrapped = true
    local origRebuild = LD.RebuildUIForLanguage
    LD.RebuildUIForLanguage = function(self, ...)
        local result = origRebuild(self, ...)
        if A.frame and A.activeModule == "loot" then
            pcall(function()
                M:Attach(A.content)
                M:Show()
            end)
        end
        if A.RemoveSpecialFrame then A:RemoveSpecialFrame("DoctorLootMainFrame") end
        return result
    end
end
