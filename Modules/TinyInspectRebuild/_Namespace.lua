--------------------------------------------------------------
-- DoctorBox  Modules/TinyInspectRebuild/_Namespace.lua
--   原 TinyInspect-Remake（作者：星野绫-罗宁）的私有命名空间 + 独立存档别名
--
--   原插件直接用全局 TinyInspectRemakeDB；DoctorBox 统一用自己的
--   SavedVariables 持有（DoctorBoxTinyInspect），在 ADDON_LOADED 之后
--   把别名指过去。文件加载阶段就绑会抱住一张空表 —— 与装备/伤害模块
--   踩过的是同一个坑（见 Modules/DoctorLoot/_Namespace.lua 的说明）。
--------------------------------------------------------------
local ADDON_NAME, __dbx = ...
local ns = __dbx.Namespace_TinyInspect
if type(ns) ~= "table" then
    ns = {}
    __dbx.Namespace_TinyInspect = ns
end

ns.addonName = ADDON_NAME
ns.version = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version"))
    or "0.0.0"
ns.L = ns.L or {}

local function BindSavedVariables()
    if type(DoctorBoxTinyInspect) ~= "table" then DoctorBoxTinyInspect = {} end
    -- 原插件所有代码都按这个全局名读写，指过去即可，不必逐文件改
    TinyInspectRemakeDB = DoctorBoxTinyInspect
    if ns.db ~= DoctorBoxTinyInspect then ns.db = DoctorBoxTinyInspect end
end
__dbx.BindTinyInspectSavedVariables = BindSavedVariables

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
end)
