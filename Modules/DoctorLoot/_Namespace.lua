--------------------------------------------------------------
-- DoctorBox  Modules/DoctorLoot/_Namespace.lua
--   装备手册模块的私有命名空间 + 独立存档别名。
--
--   本目录下所有文件原本属于独立插件 DoctorLoot，文件头都是
--   `local _, addon = ...`。迁移进来后统一改为从本表取 addon，
--   这样两个模块各自拥有独立的 addon/ns 表，互不覆盖。
--
--   ★ 存档别名必须在 SavedVariables 真正载入之后再做。
--     之前写在文件加载阶段（`DoctorLootDB = DoctorBoxLootChar or {}`），
--     那一刻 DoctorBox* 还是 nil，于是抱住一张新建的空表；等客户端把
--     存档赋给 DoctorBoxLootChar 时，两个名字已经指向不同的表 ——
--     结果就是"存档明明有数据，插件每次登录都读不到"，
--     表现出来就是装备池反复重抓、快捷键与窗口位置丢失。
--     现在改为 ADDON_LOADED（SV 已就绪）时绑定，并以 SV 全局为准。
--------------------------------------------------------------
local ADDON_NAME, __dbx = ...
__dbx.Namespace_Equipment = __dbx.Namespace_Equipment or {}

local function BindSavedVariables()
    -- 账号级
    if type(DoctorBoxLootShared) == "table" then
        DoctorLootSharedDB = DoctorBoxLootShared
    else
        DoctorBoxLootShared = DoctorLootSharedDB or {}
        DoctorLootSharedDB  = DoctorBoxLootShared
    end
    -- 角色级
    if type(DoctorBoxLootChar) == "table" then
        DoctorLootDB = DoctorBoxLootChar
    else
        DoctorBoxLootChar = DoctorLootDB or {}
        DoctorLootDB      = DoctorBoxLootChar
    end
    -- 旧版 LifaMpLoop 的遗留变量，只用于一次性迁移
    if type(DoctorBoxLootLoop) == "table" then
        LifaMpLoopDB = DoctorBoxLootLoop
    end
end
__dbx.BindEquipmentSavedVariables = BindSavedVariables

local boot = CreateFrame("Frame")
boot:RegisterEvent("ADDON_LOADED")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" then
        if name ~= ADDON_NAME then return end
        self:UnregisterEvent("ADDON_LOADED")
    else
        -- 兜底：万一 ADDON_LOADED 时存档还没就绪
        self:UnregisterAllEvents()
    end
    BindSavedVariables()

    -- 万一 InitDB 早于本次绑定跑过（addon.db 抓到的是旧的那张空表），
    -- 把它指回真正绑定的表；GetPool 还有一层账号级兜底，双保险。
    local mod = __dbx.Namespace_Equipment
    if mod and mod.db and mod.db ~= DoctorLootDB then
        mod.db = DoctorLootDB
    end
end)
