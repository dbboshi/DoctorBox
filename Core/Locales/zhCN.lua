--------------------------------------------------------------
-- DoctorBox  Core/Locales/zhCN.lua
--------------------------------------------------------------
local _, __dbx = ...
__dbx.locales = __dbx.locales or {}
__dbx.locales.zhCN = {
    ADDON_NAME       = "DoctorBox",
    ADDON_SUBTITLE   = "整合工具箱",
    VERSION_FORMAT   = "v%s · %s",

    MODULE_LOOT      = "DoctorLoot",
    MODULE_DAMAGE    = "LightDamageRebuild",
    MODULE_TINY      = "TinyInspectRebuild",
    TAB_SETTINGS     = "设置",
    TAB_RELOAD       = "重载界面（/reload）",

    MODULE_LOOT_DESC   = "大秘境 / 团队副本装备速查，含关注列表与 ROLL 币记录。",
    MODULE_DAMAGE_DESC = "实时伤害统计、历史战斗记录与死亡 / 打断 / 驱散统计。",
    MODULE_TINY_DESC   = "装等观察：物品等级、附魔与宝石、小队/团队装等、鼠标装等与观察面板增强。",

    SETTINGS_TITLE        = "DoctorBox 设置",
    SETTINGS_MODULES      = "模块开关（/reload后生效）",
    SETTINGS_MODULES_DESC = "每个模块完全独立：关掉后不创建任何界面，也不会打开独立窗口，其余模块照常工作。",
    SETTINGS_WINDOW       = "窗口",
    SETTINGS_SCALE        = "界面缩放",
    SETTINGS_RESET        = "重置窗口位置与大小",
    SETTINGS_ABOUT        = "关于",
    ABOUT_BODY            =  [[DoctorBox 是一个模块化整合插件外壳：把自研或已停更的插件收进来，统一窗口、统一设置、统一存档。作者：大饼博士
    · DoctorLoot —— 装备手册（作者：大饼博士）
    · LightDamageRebuild —— 伤害统计，在原 Light Damage（作者：Yishi）基础上重建
    · TinyInspectRebuild —— 装等观察，基于 TinyInspect-Remake（作者：星野绫-罗宁）]],

    MODULE_ENABLED   = "已启用",
    MODULE_DISABLED  = "已关闭",
    MODULE_OFF_HINT  = "模块已关闭，可在「设置」里重新打开。",

    DAMAGE_VIEW_STATS  = "统计",
    DAMAGE_VIEW_CONFIG = "设置",
    DAMAGE_SETTINGS_TITLE = "设置",
    DAMAGE_SEPARATE_HINT  = "统计窗口独立浮在游戏画面上，关闭本窗口不会收起它",
    DAMAGE_SHOW_METER     = "显示统计窗口",
    DAMAGE_HIDE_METER     = "隐藏统计窗口",
    DAMAGE_DOCK        = "停靠",
    DAMAGE_FLOAT       = "浮动",
    DAMAGE_DOCK_TIP    = "统计窗口内嵌在 DoctorBox 里，关闭主窗口时一起收起。",
    DAMAGE_FLOAT_TIP   = "统计窗口独立浮在屏幕上，战斗中常驻显示。",

    MINIMAP_TIP      = "左键：打开 DoctorBox\n右键：打开设置\n拖动：调整小地图按钮位置",
    COMPARTMENT_TIP  = "打开 DoctorBox",

    SLASH_HELP  = "用法：/db 打开窗口 · /db loot DoctorLoot · /db damage LightDamageRebuild · /db ti TinyInspectRebuild · /db reset 重置窗口",
    RESET_DONE  = "窗口位置与大小已重置。",
    LOAD_ERROR  = "界面初始化失败，请把报错发给我。",
}
