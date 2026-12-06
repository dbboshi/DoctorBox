--------------------------------------------------------------
-- DoctorBox  Core/Locales/enUS.lua
--------------------------------------------------------------
local _, __dbx = ...
__dbx.locales = __dbx.locales or {}
__dbx.locales.enUS = {
    ADDON_NAME       = "DoctorBox",
    ADDON_SUBTITLE   = "All-in-one Toolbox",
    VERSION_FORMAT   = "v%s · %s",

    MODULE_LOOT      = "Loot Handbook",
    MODULE_DAMAGE    = "Damage Meter",
    TAB_SETTINGS     = "Settings",

    MODULE_LOOT_DESC   = "Mythic+ / raid loot browser with watchlist and bonus-roll history.",
    MODULE_DAMAGE_DESC = "Live damage meter with history, deaths, interrupts and dispels.",

    SETTINGS_TITLE        = "DoctorBox Settings",
    SETTINGS_MODULES      = "Modules",
    SETTINGS_MODULES_DESC = "Every module is independent: a disabled module creates no frames and opens no windows.",
    SETTINGS_WINDOW       = "Window",
    SETTINGS_SCALE        = "UI Scale",
    SETTINGS_RESET        = "Reset window position and size",
    SETTINGS_ABOUT        = "About",
    ABOUT_BODY            = "DoctorBox is a modular addon shell.\nLoot Handbook is based on DoctorLoot by 大饼博士.\nDamage Meter is based on Light Damage by Yishi.\nThanks to both authors for open sourcing their work.",

    MODULE_ENABLED   = "Enabled",
    MODULE_DISABLED  = "Disabled",
    MODULE_OFF_HINT  = "Module is disabled. Re-enable it in Settings.",

    DAMAGE_VIEW_STATS  = "Meter",
    DAMAGE_VIEW_CONFIG = "Options",
    DAMAGE_SETTINGS_TITLE = "Options",
    DAMAGE_SEPARATE_HINT  = "The meter floats on screen; closing this window keeps it visible",
    DAMAGE_SHOW_METER     = "Show meter",
    DAMAGE_HIDE_METER     = "Hide meter",
    DAMAGE_DOCK        = "Dock",
    DAMAGE_FLOAT       = "Float",
    DAMAGE_DOCK_TIP    = "The meter is docked inside DoctorBox and hides with the main window.",
    DAMAGE_FLOAT_TIP   = "The meter floats on screen and stays visible in combat.",

    MINIMAP_TIP      = "Left click: open DoctorBox\nRight click: settings\nDrag: move the button",
    COMPARTMENT_TIP  = "Open DoctorBox",

    SLASH_HELP  = "Usage: /db open · /db loot · /db damage · /db reset",
    RESET_DONE  = "Window position and size reset.",
    LOAD_ERROR  = "UI failed to initialize. Please report the Lua error.",
}
