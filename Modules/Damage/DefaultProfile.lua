--------------------------------------------------------------
-- DoctorBox  Modules/Damage/DefaultProfile.lua
--
--   把 Light Damage 里「当前在用」的那套配置（档案「默认」）烤成
--   本模块的默认值，装好 DoctorBox 之后伤害统计就是熟悉的样子。
--
--   抓取来源：WTF\Account\XB86221762\SavedVariables\LightDamage.lua
--             LightDamageGlobal.profiles["默认"]（activeProfile）
--   抓取时间：2026-12-05
--
--   两件事：
--     ① 刷新 ns.defaults —— 新装的用户 / 新建档案直接继承这套；
--     ② 一次性把当前档案也刷成这套（DoctorBoxDB.damagePresetStamp 只做一次），
--        之后玩家在设置面板里改的东西不会被覆盖。
--------------------------------------------------------------
local _, __dbx = ...
local ns = __dbx.Namespace_Damage
local A  = __dbx.addon

-- 原样搬过来的配置（同一个 profile 结构，键名不用改）
local PRESET = {
["useBlizzMeter"] = true,
["split"] = {
["splitDir"] = "TB",
["showOverall"] = true,
["primaryPos"] = 1,
["splitShowOutdoor"] = false,
["overallShowRaid"] = true,
["splitShowMPlus"] = true,
["overallShowMPlus"] = true,
["primaryMode"] = "damage",
["enabled"] = true,
["overallDir"] = "LR",
["tbRatio"] = 0.55,
["secondaryMode"] = "healing",
["overallShowDungeon"] = true,
["lrRatio"] = 0.5,
["splitShowRaid"] = true,
["overallShowOutdoor"] = true,
["splitShowDungeon"] = true,
["currentPos"] = 1,
},
["profileSchema"] = 2,
["sceneWorkspaces"] = {
["dungeon"] = {
["windowWidth"] = 404.1656188964844,
["relPoint"] = "TOPLEFT",
["point"] = "TOPLEFT",
["windowHeight"] = 286.6665344238281,
["layoutId"] = "migrated_dungeon",
["x"] = 25.83363914489746,
["y"] = -10.83326816558838,
},
["outdoor"] = {
["windowWidth"] = 368.33251953125,
["relPoint"] = "TOPLEFT",
["point"] = "TOPLEFT",
["windowHeight"] = 262.5,
["layoutId"] = "migrated_mplus",
["x"] = 25.83363914489746,
["y"] = -10.83326816558838,
},
["arena"] = {
["windowWidth"] = 404.1656188964844,
["relPoint"] = "TOPLEFT",
["point"] = "TOPLEFT",
["windowHeight"] = 286.6665344238281,
["layoutId"] = "migrated_arena",
["x"] = 25.83363723754883,
["y"] = -10.83326816558838,
},
["raid"] = {
["windowWidth"] = 391.6657409667969,
["relPoint"] = "TOPLEFT",
["point"] = "TOPLEFT",
["windowHeight"] = 250.0000457763672,
["layoutId"] = "migrated_raid",
["x"] = 25.83363914489746,
["y"] = -10.83326816558838,
},
["mplus"] = {
["windowWidth"] = 404.1656188964844,
["relPoint"] = "TOPLEFT",
["point"] = "TOPLEFT",
["windowHeight"] = 286.6665344238281,
["layoutId"] = "migrated_mplus",
["x"] = 25.83363914489746,
["y"] = -10.83326816558838,
},
["battleground"] = {
["windowWidth"] = 404.1656188964844,
["relPoint"] = "TOPLEFT",
["point"] = "TOPLEFT",
["windowHeight"] = 286.6665344238281,
["layoutId"] = "migrated_battleground",
["x"] = 25.83363723754883,
["y"] = -10.83326816558838,
},
},
["fade"] = {
["enableAnim"] = true,
["barsNeverInInstance"] = false,
["animDuration"] = 0.5,
["fadeBars"] = false,
["unfadeOnHover"] = true,
["barsWhen"] = "ooc",
["bodyNeverInInstance"] = false,
["bodyWhen"] = "ooc",
["barsAlpha"] = 0.3,
["bodyAlpha"] = 0.15,
["delay"] = 1.5,
["fadeBody"] = false,
},
["fullRunSettings"] = {
["dungeon"] = true,
["outdoor"] = false,
["arena"] = true,
["raid"] = true,
["mplus"] = true,
["battleground"] = true,
},
["layoutDefs"] = {
["migrated_mplus"] = {
["migratedScene"] = "mplus",
["createdOrder"] = 1,
["id"] = "migrated_mplus",
["isPreset"] = false,
["cols"] = 2,
["name"] = "1.x migrated - mplus",
["cells"] = {
{
["c0"] = 1,
["stat"] = "damage",
["r0"] = 1,
["r1"] = 1,
["range"] = "follow",
["c1"] = 1,
},
{
["c0"] = 1,
["stat"] = "healing",
["r0"] = 2,
["r1"] = 2,
["range"] = "follow",
["c1"] = 1,
},
{
["c0"] = 2,
["stat"] = "damage",
["r0"] = 1,
["r1"] = 1,
["range"] = "total",
["c1"] = 2,
},
{
["c0"] = 2,
["stat"] = "healing",
["r0"] = 2,
["r1"] = 2,
["range"] = "total",
["c1"] = 2,
},
},
["colR"] = {
0.5,
0.5,
},
["rows"] = 2,
["rowR"] = {
0.55,
0.45,
},
},
["migrated_arena"] = {
["migratedScene"] = "arena",
["createdOrder"] = 4,
["id"] = "migrated_arena",
["isPreset"] = false,
["cols"] = 2,
["name"] = "1.x migrated - arena",
["cells"] = {
{
["c0"] = 1,
["stat"] = "damage",
["r0"] = 1,
["r1"] = 1,
["range"] = "follow",
["c1"] = 1,
},
{
["c0"] = 1,
["stat"] = "healing",
["r0"] = 2,
["r1"] = 2,
["range"] = "follow",
["c1"] = 1,
},
{
["c0"] = 2,
["stat"] = "damage",
["r0"] = 1,
["r1"] = 1,
["range"] = "total",
["c1"] = 2,
},
{
["c0"] = 2,
["stat"] = "healing",
["r0"] = 2,
["r1"] = 2,
["range"] = "total",
["c1"] = 2,
},
},
["colR"] = {
0.5,
0.5,
},
["rows"] = 2,
["rowR"] = {
0.55,
0.45,
},
},
["migrated_dungeon"] = {
["migratedScene"] = "dungeon",
["createdOrder"] = 3,
["id"] = "migrated_dungeon",
["isPreset"] = false,
["cols"] = 2,
["name"] = "1.x migrated - dungeon",
["cells"] = {
{
["c0"] = 1,
["stat"] = "damage",
["r0"] = 1,
["r1"] = 1,
["range"] = "follow",
["c1"] = 1,
},
{
["c0"] = 1,
["stat"] = "healing",
["r0"] = 2,
["r1"] = 2,
["range"] = "follow",
["c1"] = 1,
},
{
["c0"] = 2,
["stat"] = "damage",
["r0"] = 1,
["r1"] = 1,
["range"] = "total",
["c1"] = 2,
},
{
["c0"] = 2,
["stat"] = "healing",
["r0"] = 2,
["r1"] = 2,
["range"] = "total",
["c1"] = 2,
},
},
["colR"] = {
0.5,
0.5,
},
["rows"] = 2,
["rowR"] = {
0.55,
0.45,
},
},
["migrated_raid"] = {
["migratedScene"] = "raid",
["createdOrder"] = 2,
["id"] = "migrated_raid",
["isPreset"] = false,
["cols"] = 2,
["name"] = "1.x migrated - raid",
["cells"] = {
{
["c0"] = 1,
["stat"] = "damage",
["r0"] = 1,
["r1"] = 1,
["range"] = "follow",
["c1"] = 1,
},
{
["c0"] = 1,
["stat"] = "healing",
["r0"] = 2,
["r1"] = 2,
["range"] = "follow",
["c1"] = 1,
},
{
["c0"] = 2,
["stat"] = "damage",
["r0"] = 1,
["r1"] = 1,
["range"] = "total",
["c1"] = 2,
},
{
["c0"] = 2,
["stat"] = "healing",
["r0"] = 2,
["r1"] = 2,
["range"] = "total",
["c1"] = 2,
},
},
["colR"] = {
0.5,
0.5,
},
["rows"] = 2,
["rowR"] = {
0.55,
0.45,
},
},
["migrated_battleground"] = {
["migratedScene"] = "battleground",
["createdOrder"] = 5,
["id"] = "migrated_battleground",
["isPreset"] = false,
["cols"] = 2,
["name"] = "1.x migrated - battleground",
["cells"] = {
{
["c0"] = 1,
["stat"] = "damage",
["r0"] = 1,
["r1"] = 1,
["range"] = "follow",
["c1"] = 1,
},
{
["c0"] = 1,
["stat"] = "healing",
["r0"] = 2,
["r1"] = 2,
["range"] = "follow",
["c1"] = 1,
},
{
["c0"] = 2,
["stat"] = "damage",
["r0"] = 1,
["r1"] = 1,
["range"] = "total",
["c1"] = 2,
},
{
["c0"] = 2,
["stat"] = "healing",
["r0"] = 2,
["r1"] = 2,
["range"] = "total",
["c1"] = 2,
},
},
["colR"] = {
0.5,
0.5,
},
["rows"] = 2,
["rowR"] = {
0.55,
0.45,
},
},
["migrated_outdoor"] = {
["migratedScene"] = "outdoor",
["createdOrder"] = 6,
["id"] = "migrated_outdoor",
["isPreset"] = false,
["cols"] = 2,
["name"] = "1.x migrated - outdoor",
["cells"] = {
{
["r0"] = 1,
["range"] = "follow",
["c1"] = 1,
["c0"] = 1,
["stat"] = "damage",
["r1"] = 1,
},
{
["r0"] = 1,
["range"] = "total",
["c1"] = 2,
["c0"] = 2,
["stat"] = "damage",
["r1"] = 1,
},
},
["colR"] = {
0.5,
0.5,
},
["rows"] = 1,
["rowR"] = {
1,
},
},
},
["detailDisplay"] = {
["barGap"] = 1,
["fontColor"] = {
1,
1,
1,
1,
},
["barColorMode"] = "default",
["barHeight"] = 20,
["barColor"] = {
0,
0.65,
1,
0.92,
},
["barVOffset"] = 0,
["font"] = "Fonts\\ARKai_T.ttf",
["barThickness"] = 20,
["fontOutline"] = "OUTLINE",
["fontSizeBase"] = 10,
["barTexture"] = "Interface\\Buttons\\WHITE8X8",
["barAlpha"] = 0.92,
["fontShadow"] = false,
},
["mythicPlus"] = {
["enabled"] = true,
["autoSegment"] = true,
["genOverallRaid"] = true,
["genOverallDungeon"] = true,
["cleanTrashDungeon"] = true,
["cleanTrashRaid"] = true,
["genOverallMPlus"] = true,
["cleanTrashMPlus"] = true,
["autoCleanTrash"] = false,
},
["detailWindow"] = {
["height"] = 420,
["width"] = 380,
},
["smartRefresh"] = {
["combatInterval"] = 0.3,
["idleInterval"] = 2,
},
["layoutSchema"] = 3,
["sharedWorkspace"] = {
["y"] = 129.1668548583984,
["relPoint"] = "LEFT",
["point"] = "LEFT",
["windowWidth"] = 404.1656188964844,
["x"] = 24.1669864654541,
["windowHeight"] = 286.6665344238281,
},
["collapse"] = {
["enableAnim"] = true,
["neverInInstance"] = true,
["animDuration"] = 0.4,
["delay"] = 1.5,
["alpha"] = 0.5,
["autoCollapse"] = false,
},
["window"] = {
["visible"] = true,
["themeColor"] = {
0,
0.85,
0.85,
0.05,
},
["point"] = "TOPLEFT",
["scale"] = 1,
["bgColor"] = {
0,
0.7019608020782471,
0.7019608020782471,
0,
},
["sceneAnchor"] = "TOPLEFT",
["configScale"] = 1,
["rememberSceneSize"] = false,
["ovrBgColor"] = {
1,
1,
1,
0.05,
},
["alpha"] = 0.92,
["width"] = 404.1656188964844,
["y"] = -10.83326816558838,
["relPoint"] = "TOPLEFT",
["height"] = 286.6665344238281,
["x"] = 25.83363723754883,
["locked"] = false,
["sceneSizes"] = {
},
},
["display"] = {
["headerFontColor"] = {
0.55,
0.55,
0.55,
0.9,
},
["fontColor"] = {
1,
1,
1,
0.93,
},
["showRealm"] = false,
["tabFont"] = "Fonts\\ARKai_T.ttf",
["barHeight"] = 19,
["tabLabelStyle"] = "full",
["headerFontSize"] = 9,
["fontOutline"] = "OUTLINE",
["titleFontColor"] = {
1,
1,
1,
0.93,
},
["alwaysShowSelf"] = true,
["nameFontColor"] = {
1,
1,
1,
1,
},
["nameFont"] = "Fonts\\ARKai_T.ttf",
["titleFontSize"] = 10,
["barTexture"] = "Interface\\Buttons\\WHITE8X8",
["showRank"] = true,
["bottomBarModes"] = {
["enemyDamageTaken"] = false,
["deaths"] = true,
["avoidableDamageTaken"] = false,
["interrupts"] = true,
["dispels"] = false,
["healing"] = true,
["damageTaken"] = false,
["damage"] = true,
},
["nameFontSize"] = 13,
["font"] = "Fonts\\ARKai_T.ttf",
["useShortTabs"] = false,
["barAlpha"] = 0.85,
["tabFontShadow"] = false,
["nameColorMode"] = "class",
["iconPack"] = "default",
["barVOffset"] = 0,
["textColor"] = {
1,
1,
1,
},
["barThickness"] = 19,
["showSpecIcon"] = true,
["showPerSecond"] = true,
["headerFont"] = "Fonts\\ARKai_T.ttf",
["tabInactiveFontColor"] = {
0.55,
0.55,
0.55,
0.9,
},
["showPercent"] = true,
["classColors"] = true,
["mode"] = "overview",
["fontSizeBase"] = 13,
["fontShadow"] = false,
["headerFontShadow"] = false,
["barGap"] = 1,
["damageTakenToggleColors"] = {
["enemyInactive"] = {
0.5,
0.3,
0.3,
1,
},
["enemyActive"] = {
1,
0.4,
0.4,
1,
},
["friendlyActive"] = {
0.3,
1,
0.3,
1,
},
["friendlyInactive"] = {
0.3,
0.5,
0.3,
1,
},
},
["titleFontOutline"] = "OUTLINE",
["nameFontOutline"] = "OUTLINE",
["dataTitleColors"] = {
["dispels"] = {
0,
0.65,
1,
1,
},
["enemyDamageTaken"] = {
1,
0.3,
0.3,
1,
},
["avoidableDamageTaken"] = {
1,
0.65,
0.1,
1,
},
["interrupts"] = {
0,
0.65,
1,
1,
},
["deaths"] = {
0,
0.65,
1,
1,
},
["healing"] = {
0.4,
1,
0.4,
1,
},
["damageTaken"] = {
1,
0.3,
0.3,
1,
},
["damage"] = {
1,
0.82,
0,
1,
},
},
["tabActiveFontColor"] = {
1,
1,
1,
1,
},
["textColorMode"] = "white",
["tabFontOutline"] = "OUTLINE",
["nameFontShadow"] = false,
["tabFontSize"] = 9,
["headerFontOutline"] = "OUTLINE",
["titleFontShadow"] = false,
["language"] = "auto",
["bottomBarSchema"] = 1,
["titleFont"] = "Fonts\\ARKai_T.ttf",
},
["cleanTrashSettings"] = {
["dungeon"] = false,
["outdoor"] = false,
["arena"] = false,
["raid"] = false,
["mplus"] = false,
["battleground"] = false,
},
["tracking"] = {
["maxSegments"] = 50,
["minCombatTime"] = 2,
["deathLogSize"] = 15,
["historyDisplayLimit"] = 50,
["autoReset"] = false,
["mergePlayerPets"] = true,
},
["shareWindowGeometry"] = true,
}

--------------------------------------------------------------
-- 把 PRESET 里的值强制盖到目标表上（数组整体替换，映射递归合并）
--------------------------------------------------------------
local function IsMap(t)
    for k in pairs(t) do
        if type(k) ~= "number" then return true end
    end
    return false
end

local function Apply(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) == "table" and IsMap(v) then
                Apply(dst[k], v)
            else
                dst[k] = CopyTable(v)
            end
        else
            dst[k] = v
        end
    end
end

-- ① 默认值
if ns.defaults then Apply(ns.defaults, PRESET) end

-- ② 老存档（DoctorBox 自己的伤害统计档案）一次性对齐到这套配置
local STAMP = 1

local function ApplyToActiveProfile()
    if not A.db then return end
    if (A.db.damagePresetStamp or 0) >= STAMP then return end
    if type(LightDamageGlobal) ~= "table" or type(LightDamageGlobal.profiles) ~= "table" then
        return
    end
    local name = LightDamageDB and LightDamageDB.activeProfile
    local profile = name and LightDamageGlobal.profiles[name]
    if type(profile) ~= "table" or not ns.defaults then return end

    -- 先做一份完整的“默认值 + PRESET”，再整体替换档案内容。
    -- 注意要原地改这张表：ns.db 是指向它的代理，换表会让引用失效。
    local fresh = CopyTable(ns.defaults)
    for k in pairs(profile) do profile[k] = nil end
    for k, v in pairs(fresh) do profile[k] = v end

    A.db.damagePresetStamp = STAMP

    -- 让已经建好的窗口按新配置重排（位置/尺寸/字体都会跟着变）
    if ns.UI then
        pcall(function()
            if ns.UI.ApplySceneWorkspace then ns.UI:ApplySceneWorkspace() end
            if ns.UI.Refresh then ns.UI:Refresh() end
        end)
    end
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    C_Timer.After(0.4, function() pcall(ApplyToActiveProfile) end)
end)
