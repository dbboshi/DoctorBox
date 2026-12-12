--------------------------------------------------------------
-- DoctorBox  Core/Bootstrap.lua
--   主体：命名空间、存档、模块注册表、事件、斜杠命令
--
--   设计原则：
--     · DoctorBox 只做“外壳”，不实现任何业务功能；
--     · 每个模块自带完整实现，通过 RegisterModule 挂进来；
--     · 模块默认同时加载（代码在 .toc 里），但可以被“单独关闭”，
--       关闭后不创建界面、不吃事件、不占性能。
--------------------------------------------------------------
local ADDON_NAME, __dbx = ...

local A = {}
DoctorBox = A
__dbx.addon = A
A.private = __dbx

A.name        = "DoctorBox"
-- 版本号的唯一来源是 .toc 的 ## Version。
-- 这里不再写死字符串：写死就意味着"改一处忘一处"，
-- 而版本号同时参与装备数据版本判定，一旦不同步会引发无谓的重抓。
A.version     = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version"))
    or (type(GetAddOnMetadata) == "function" and GetAddOnMetadata(ADDON_NAME, "Version"))
    or "0.0.0"
A.author      = "大饼博士"
A.PREFIX      = "|cffd4a44cDoctorBox|r: "
A.isRetail    = (WOW_PROJECT_ID == WOW_PROJECT_MAINLINE)

A.modules      = {}          -- id -> module
A.moduleOrder  = {}          -- 按 order 排序的 id 列表
A.activeModule = nil

--------------------------------------------------------------
-- 存档
--------------------------------------------------------------
local DB_DEFAULTS = {
    modules = {
        loot   = true,
        damage = true,
    },
    window = {
        scale    = 1.0,
        point    = "CENTER",
        relPoint = "CENTER",
        x        = 0,
        y        = 0,
        width    = 1120,
        height   = 720,
    },
    activeModule = "loot",
    -- 账号级另存的快捷键（DoctorBoxDB 是账号级的，换角色也带着走）
    hotkeys = {},
    damage = {
        docked = true,   -- 伤害统计窗口是否停靠在模块区
    },
}

local function CopyDefaults(src, dst)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            CopyDefaults(v, dst[k])
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

function A:InitDB()
    if type(DoctorBoxDB) ~= "table" then DoctorBoxDB = {} end
    CopyDefaults(DB_DEFAULTS, DoctorBoxDB)
    self.db = DoctorBoxDB
    return DoctorBoxDB
end

--------------------------------------------------------------
-- 存档：模块内部仍用它们原本的变量名，实际保存的是 DoctorBox 自己的
-- 变量（DoctorBoxLoot* / DoctorBoxDamage*）。退出时把引用同步一次，
-- 防止模块在运行中把这个全局整个换成新表。
--------------------------------------------------------------
function A:SyncSavedVariables()
    local G = _G
    if G.DoctorLootDB and DoctorBoxLootChar ~= G.DoctorLootDB then
        DoctorBoxLootChar = G.DoctorLootDB
    end
    if G.DoctorLootSharedDB and DoctorBoxLootShared ~= G.DoctorLootSharedDB then
        DoctorBoxLootShared = G.DoctorLootSharedDB
    end
    if G.LifaMpLoopDB and DoctorBoxLootLoop ~= G.LifaMpLoopDB then
        DoctorBoxLootLoop = G.LifaMpLoopDB
    end
    if G.LightDamageGlobal and DoctorBoxDamageGlobal ~= G.LightDamageGlobal then
        DoctorBoxDamageGlobal = G.LightDamageGlobal
    end
    if G.LightDamageDB and DoctorBoxDamageChar ~= G.LightDamageDB then
        DoctorBoxDamageChar = G.LightDamageDB
    end
end

--------------------------------------------------------------
-- 小工具
--------------------------------------------------------------
function A:Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage(self.PREFIX .. tostring(msg))
end

-- 12.x 的 secret value：任何参与判断/运算前先过一遍
function A:IsSecret(v)
    if v == nil then return false end
    if issecretvalue == nil then return false end
    local ok, secret = pcall(issecretvalue, v)
    return ok and secret and true or false
end

--------------------------------------------------------------
-- 快捷键：模块自己的存档是角色级的，换角色就丢；
-- 外壳这边按账号再存一份，登录时补回给模块。
--------------------------------------------------------------
function A:GetHotkey(id)
    local hk = self.db and self.db.hotkeys
    return hk and hk[id] or nil
end

function A:SetHotkey(id, key)
    if not self.db then return end
    self.db.hotkeys = self.db.hotkeys or {}
    -- 清空时存 false 而不是 nil：nil 等于“没存过”，登录时会被默认值填回来
    if key and key ~= "" then
        self.db.hotkeys[id] = key
    else
        self.db.hotkeys[id] = false
    end
end

--------------------------------------------------------------
-- 模块注册
--------------------------------------------------------------
-- def = {
--   id       : "loot"
--   name     : function() return L["MODULE_LOOT"] end  -- 或字符串
--   icon     : 纹理路径
--   order    : 1
--   descKey  : 说明文字（设置页用）
--   --- 由各模块 Adapter 补上的方法 ---
--   Ensure() / Attach(host) / Detach() / OnActivate() / OnDeactivate()
-- }
function A:RegisterModule(def)
    if type(def) ~= "table" or not def.id then return nil end
    def.order = def.order or (#self.moduleOrder + 1)
    self.modules[def.id] = def
    self.moduleOrder[#self.moduleOrder + 1] = def.id
    table.sort(self.moduleOrder, function(a, b)
        local ma, mb = self.modules[a], self.modules[b]
        return (ma.order or 99) < (mb.order or 99)
    end)
    return def
end

function A:GetModule(id)
    return self.modules[id]
end

function A:ModuleName(id)
    local m = self.modules[id]
    if not m then return id end
    if type(m.name) == "function" then
        local ok, v = pcall(m.name)
        return ok and v or id
    end
    return m.name or id
end

function A:IsModuleEnabled(id)
    return self.db and self.db.modules and self.db.modules[id] ~= false
end

function A:SetModuleEnabled(id, enabled)
    if not self.db then return end
    self.db.modules[id] = enabled and true or false
    if not enabled then
        local m = self.modules[id]
        if m and m.OnDisable then pcall(m.OnDisable) end
        if self.activeModule == id and self.activePanel == id then
            -- 切到第一个仍然启用的模块
            for _, mid in ipairs(self.moduleOrder) do
                if self:IsModuleEnabled(mid) and mid ~= id then
                    self:SelectModule(mid)
                    break
                end
            end
        end
    else
        local m = self.modules[id]
        if m and m.OnEnable then pcall(m.OnEnable) end
    end
    if self.RefreshRail then self:RefreshRail() end
    if self.RefreshSettingsPage then self:RefreshSettingsPage() end
end

--------------------------------------------------------------
-- 事件
--------------------------------------------------------------
local bus = CreateFrame("Frame")
bus:RegisterEvent("ADDON_LOADED")
bus:RegisterEvent("PLAYER_LOGIN")
bus:RegisterEvent("PLAYER_LOGOUT")
bus:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        A:InitDB()
        A:BuildLocale()
        bus:UnregisterEvent("ADDON_LOADED")
    elseif event == "PLAYER_LOGOUT" then
        A:SyncSavedVariables()
    elseif event == "PLAYER_LOGIN" then
        if not A.db then A:InitDB(); A:BuildLocale() end
        -- 各模块的存档 / 数据都在它们自己的 PLAYER_LOGIN 里初始化，
        -- 外壳晚半秒再建界面，才能拿到已经就绪的模块状态。
        C_Timer.After(0.6, function()
            if A.InitUI and not A.frame then
                local ok, err = pcall(A.InitUI, A)
                if not ok then A:Print("|cffff5555" .. tostring(err) .. "|r") end
            end
            pcall(A.InitMinimap, A)
            -- 独立版还开着的话：存档已经分开了，但会重复挂事件、多出一个小地图按钮
            local checker = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
            if checker then
                for _, name in ipairs({ "DoctorLoot", "LightDamage", "TinyInspect-Remake" }) do
                    local ok, loaded = pcall(checker, name)
                    if ok and loaded then
                        A:Print("|cffffaa00检测到独立版 " .. name ..
                            " 也在启用状态：存档已经和 DoctorBox 分开，但会重复挂事件、多一个按钮，建议到插件列表里禁用它。|r")
                    end
                end
            end
        end)
        C_Timer.After(0.9, function() pcall(A.RewireModules, A) end)
        bus:UnregisterEvent("PLAYER_LOGIN")
    end
end)

--------------------------------------------------------------
-- 斜杠命令
--------------------------------------------------------------
SLASH_DOCTORBOX1 = "/db"
SLASH_DOCTORBOX2 = "/doctorbox"
SLASH_DOCTORBOX3 = "/dbox"
SlashCmdList["DOCTORBOX"] = function(msg)
    msg = strtrim(msg or ""):lower()
    local L = DoctorBox.L or {}
    if msg == "" or msg == "toggle" then
        A:Toggle()
    elseif msg == "loot" or msg == "equipment" then
        A:Open("loot")
    elseif msg == "damage" or msg == "dps" or msg == "meter" then
        A:Open("damage")
    elseif msg == "tinyinspect" or msg == "ti" or msg == "tiny" then
        A:Open("tinyinspect")
    elseif msg == "settings" or msg == "config" then
        A:OpenSettings()
    elseif msg == "icon" or msg == "minimap" then
        A:ToggleMinimapButton()
    elseif msg == "reset" then
        A:ResetWindow()
    else
        A:Print(L["SLASH_HELP"] or "用法：/db 打开窗口 · /db loot · /db damage · /db reset")
    end
end

--------------------------------------------------------------
-- UISpecialFrames 小工具（ESC 关闭）
--   模块自带窗口原本也在里面，嵌进外壳后必须摘掉，
--   否则 ESC 只会关掉半个界面，留下空白模块区。
--------------------------------------------------------------
function A:RemoveSpecialFrame(name)
    for i = #UISpecialFrames, 1, -1 do
        if UISpecialFrames[i] == name then table.remove(UISpecialFrames, i) end
    end
end

function A:AddSpecialFrame(name)
    for _, v in ipairs(UISpecialFrames) do
        if v == name then return end
    end
    table.insert(UISpecialFrames, name)
end

--------------------------------------------------------------
-- 模块原生入口重定向
--   装备手册原本是 /dl，伤害统计原本是 /ld。
--   保留它们的子命令，但“无参数”时统一打开 DoctorBox 对应页签。
--------------------------------------------------------------
function A:RewireModules()
    local LD = _G.DoctorLoot

    -- 装备手册：把 ToggleMainFrame 指向外壳，避免模块内部逻辑
    -- （拾取提醒、小地图按钮、角色面板页签）把独立窗口叫出来
    if LD and LD.ToggleMainFrame and not LD._dbxRewired then
        LD._dbxRewired = true
        local original = LD.ToggleMainFrame
        LD._dbxOriginalToggle = original
        LD.ToggleMainFrame = function(self2, tabIndex)
            -- 不带页签 = 快捷键 / 角色面板页签：开着就关掉整个 DoctorBox
            if not tabIndex and A.frame and A.frame:IsShown() and A.activePanel == "loot" then
                A:Close()
                return
            end
            A:Open("loot")
            if tabIndex and self2 and self2.SelectTab and self2.mainFrame then
                pcall(function() self2:SelectTab(tabIndex) end)
            end
        end
        -- 独立窗口自己带关闭按钮，嵌进外壳后 ESC 不该只关掉一半
        if LD.mainFrame and LD.mainFrame.closeBtn then
            LD.mainFrame.closeBtn:HookScript("OnClick", function() A:Close() end)
        end
    end

    -- 伤害统计：/ld 无参数时打开外壳，其余子命令原样交给原版
    local origLD = SlashCmdList["LD"]
    if origLD and not __dbx.rehookedLD then
        __dbx.rehookedLD = true
        SlashCmdList["LD"] = function(msg)
            if msg == nil or strtrim(msg) == "" then
                A:ToggleModule("damage")
            else
                origLD(msg)
            end
        end
        SlashCmdList["LDCS"] = function(msg)
            if msg == nil or strtrim(msg) == "" then
                A:ToggleModule("damage")
            else
                origLD(msg)
            end
        end
    end

    local origDL = SlashCmdList["DOCTORLOOT"]
    if origDL and not __dbx.rehookedDL then
        __dbx.rehookedDL = true
        SlashCmdList["DOCTORLOOT"] = function(msg)
            if msg == nil or strtrim(msg) == "" then
                A:ToggleModule("loot")
            else
                origDL(msg)
            end
        end
    end

    -- 模块注册进 UISpecialFrames 的独立窗口一律摘掉，
    -- 让 ESC 只关闭 DoctorBox 整体。
    self:RemoveSpecialFrame("DoctorLootMainFrame")
    self:RemoveSpecialFrame("LightDamageConfig")
    self:AddSpecialFrame("DoctorBoxMainFrame")
end

--------------------------------------------------------------
-- 对外接口（窗口由 UI/Main.lua 实现）
--------------------------------------------------------------
local function EnsureUI()
    if not A.frame and A.InitUI then pcall(A.InitUI, A) end
    return A.frame ~= nil
end

function A:Open(moduleId)
    if not EnsureUI() then return end
    self.frame:Show()
    if moduleId and self.modules[moduleId] and self:IsModuleEnabled(moduleId) then
        self:SelectModule(moduleId)
    elseif self._onSettings and self.SelectSettings then
        self:SelectSettings()
    elseif not self.activeModule or not self:IsModuleEnabled(self.activeModule) then
        for _, mid in ipairs(self.moduleOrder) do
            if self:IsModuleEnabled(mid) then self:SelectModule(mid); break end
        end
    end
end

function A:OpenSettings()
    if not EnsureUI() then return end
    self.frame:Show()
    if self.SelectSettings then self:SelectSettings() end
end

function A:Toggle()
    if not EnsureUI() then return end
    if self.frame:IsShown() then self:Close() else self:Open(self.activeModule) end
end

function A:Close()
    if self.frame then self.frame:Hide() end
end

--- 已经在看这个模块时再点一次 = 收起整个窗口（快捷键走这条路）
function A:ToggleModule(id)
    if not EnsureUI() then return end
    if self.frame:IsShown() and self.activePanel == id then
        self:Close()
    else
        self:Open(id)
    end
end

function A:ResetWindow()
    if self.ResetWindowGeometry then self:ResetWindowGeometry() end
    self:Print(self.L["RESET_DONE"] or "窗口位置已重置")
end
