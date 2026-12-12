--------------------------------------------------------------
-- DoctorBox  Modules/LightDamageRebuild/_Namespace.lua
--   伤害统计模块的私有命名空间（原 Light Damage）+ 独立存档别名。
--
--   Light Damage 原本用 LightDamageGlobal / LightDamageDB，
--   DoctorBox 改用 DoctorBoxDamage*，与独立版互不干扰。
--
--   ★ 同 Equipment：别名必须等 SavedVariables 载入后再绑（ADDON_LOADED），
--     在文件加载阶段绑会抱住一张空表，导致每次登录都读不到配置档案。
--------------------------------------------------------------
local ADDON_NAME, __dbx = ...
__dbx.Namespace_Damage = __dbx.Namespace_Damage or {}

local function BindSavedVariables()
    -- 账号级（配置档案）
    if type(DoctorBoxDamageGlobal) == "table" then
        LightDamageGlobal = DoctorBoxDamageGlobal
    else
        DoctorBoxDamageGlobal = LightDamageGlobal or {}
        LightDamageGlobal     = DoctorBoxDamageGlobal
    end
    -- 角色级（战斗历史）
    if type(DoctorBoxDamageChar) == "table" then
        LightDamageDB = DoctorBoxDamageChar
    else
        DoctorBoxDamageChar = LightDamageDB or {}
        LightDamageDB       = DoctorBoxDamageChar
    end
end
__dbx.BindDamageSavedVariables = BindSavedVariables

local boot = CreateFrame("Frame")
boot:RegisterEvent("ADDON_LOADED")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" then
        if name ~= ADDON_NAME then return end
        self:UnregisterEvent("ADDON_LOADED")
    else
        self:UnregisterAllEvents()
    end
    BindSavedVariables()
end)
