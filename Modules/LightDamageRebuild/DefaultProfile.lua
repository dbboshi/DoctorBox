--------------------------------------------------------------
-- DoctorBox  Modules/LightDamageRebuild/DefaultProfile.lua
--
--   把 Light Damage 里「当前在用」的那套配置（档案「默认」）烤成
--   本模块的默认值，装好 DoctorBox 之后伤害统计就是熟悉的样子。
--
--   抓取来源：WTF\Account\XB86221762\SavedVariables\DoctorBox.lua
--             DoctorBoxDamageGlobal.profiles["默认"]（activeProfile）
--   抓取时间：2026-12-12（客户端 12.1.7）
--   重新烘焙：python .workbuddy/tools/bake-default-profile.py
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
  ["cleanTrashSettings"] = {["arena"] = false, ["battleground"] = false, ["dungeon"] = false, ["mplus"] = false, ["outdoor"] = false, ["raid"] = false,},
  ["collapse"] = {["alpha"] = 0.5, ["animDuration"] = 0.4, ["autoCollapse"] = false, ["delay"] = 1.5, ["enableAnim"] = true, ["neverInInstance"] = true,},
  ["detailDisplay"] = {
    ["barAlpha"] = 0.92,
    ["barColor"] = {0, 0.65, 1, 0.92,},
    ["barColorMode"] = "default",
    ["barGap"] = 1,
    ["barHeight"] = 20,
    ["barTexture"] = "Interface\\Buttons\\WHITE8X8",
    ["barThickness"] = 20,
    ["barVOffset"] = 0,
    ["font"] = "Fonts\\ARKai_T.ttf",
    ["fontColor"] = {1, 1, 1, 1,},
    ["fontOutline"] = "OUTLINE",
    ["fontShadow"] = false,
    ["fontSizeBase"] = 10,
  },
  ["detailWindow"] = {["height"] = 420, ["width"] = 380,},
  ["display"] = {
    ["alwaysShowSelf"] = false,
    ["barAlpha"] = 0.85,
    ["barGap"] = 1,
    ["barHeight"] = 19,
    ["barTexture"] = "Interface\\Buttons\\WHITE8X8",
    ["barThickness"] = 19,
    ["barVOffset"] = 0,
    ["bottomBarModes"] = {
      ["avoidableDamageTaken"] = false,
      ["damage"] = true,
      ["damageTaken"] = false,
      ["deaths"] = true,
      ["dispels"] = false,
      ["enemyDamageTaken"] = false,
      ["healing"] = true,
      ["interrupts"] = true,
    },
    ["bottomBarSchema"] = 1,
    ["classColors"] = true,
    ["damageTakenToggleColors"] = {
      ["enemyActive"] = {1, 0.4, 0.4, 1,},
      ["enemyInactive"] = {0.5, 0.3, 0.3, 1,},
      ["friendlyActive"] = {0.3, 1, 0.3, 1,},
      ["friendlyInactive"] = {0.3, 0.5, 0.3, 1,},
    },
    ["dataTitleColors"] = {
      ["avoidableDamageTaken"] = {1, 0.65, 0.1, 1,},
      ["damage"] = {1, 0.82, 0, 1,},
      ["damageTaken"] = {1, 0.3, 0.3, 1,},
      ["deaths"] = {0, 0.65, 1, 1,},
      ["dispels"] = {0, 0.65, 1, 1,},
      ["enemyDamageTaken"] = {1, 0.3, 0.3, 1,},
      ["healing"] = {0.4, 1, 0.4, 1,},
      ["interrupts"] = {0, 0.65, 1, 1,},
    },
    ["font"] = "Fonts\\ARKai_T.ttf",
    ["fontColor"] = {1, 1, 1, 0.93,},
    ["fontOutline"] = "OUTLINE",
    ["fontShadow"] = false,
    ["fontSizeBase"] = 13,
    ["headerFont"] = "Fonts\\ARKai_T.ttf",
    ["headerFontColor"] = {0.55, 0.55, 0.55, 0.9,},
    ["headerFontOutline"] = "OUTLINE",
    ["headerFontShadow"] = false,
    ["headerFontSize"] = 9,
    ["iconPack"] = "default",
    ["language"] = "auto",
    ["mode"] = "overview",
    ["nameColorMode"] = "class",
    ["nameFont"] = "Fonts\\ARKai_T.ttf",
    ["nameFontColor"] = {1, 1, 1, 1,},
    ["nameFontOutline"] = "OUTLINE",
    ["nameFontShadow"] = false,
    ["nameFontSize"] = 13,
    ["showPerSecond"] = true,
    ["showPercent"] = true,
    ["showRank"] = true,
    ["showRealm"] = false,
    ["showSpecIcon"] = true,
    ["tabActiveFontColor"] = {1, 1, 1, 1,},
    ["tabFont"] = "Fonts\\ARKai_T.ttf",
    ["tabFontOutline"] = "OUTLINE",
    ["tabFontShadow"] = false,
    ["tabFontSize"] = 9,
    ["tabInactiveFontColor"] = {0.55, 0.55, 0.55, 0.9,},
    ["tabLabelStyle"] = "full",
    ["textColor"] = {1, 1, 1,},
    ["textColorMode"] = "white",
    ["titleFont"] = "Fonts\\ARKai_T.ttf",
    ["titleFontColor"] = {1, 1, 1, 0.93,},
    ["titleFontOutline"] = "OUTLINE",
    ["titleFontShadow"] = false,
    ["titleFontSize"] = 10,
    ["useShortTabs"] = false,
  },
  ["fade"] = {
    ["animDuration"] = 0.5,
    ["barsAlpha"] = 0.3,
    ["barsNeverInInstance"] = false,
    ["barsWhen"] = "ooc",
    ["bodyAlpha"] = 0.15,
    ["bodyNeverInInstance"] = false,
    ["bodyWhen"] = "ooc",
    ["delay"] = 1.5,
    ["enableAnim"] = true,
    ["fadeBars"] = false,
    ["fadeBody"] = false,
    ["unfadeOnHover"] = true,
  },
  ["fullRunSettings"] = {["arena"] = true, ["battleground"] = true, ["dungeon"] = true, ["mplus"] = true, ["outdoor"] = false, ["raid"] = true,},
  ["layoutDefs"] = {
    ["custom_1797059789_4090"] = {
      ["cells"] = {
        {["c0"] = 1, ["c1"] = 1, ["r0"] = 1, ["r1"] = 1, ["range"] = "follow", ["stat"] = "damage",},
        {["c0"] = 1, ["c1"] = 1, ["r0"] = 2, ["r1"] = 2, ["range"] = "total", ["stat"] = "damage",},
        {["c0"] = 1, ["c1"] = 1, ["r0"] = 3, ["r1"] = 3, ["range"] = "total", ["stat"] = "healing",},
      },
      ["colR"] = {1,},
      ["cols"] = 1,
      ["createdOrder"] = 7,
      ["id"] = "custom_1797059789_4090",
      ["isPreset"] = false,
      ["name"] = "自定义布局-经典三栏",
      ["rowR"] = {0.374220112826997, 0.374220112826997, 0.2515597743460059,},
      ["rows"] = 3,
    },
    ["migrated_mplus"] = {
      ["cells"] = {
        {["c0"] = 1, ["c1"] = 1, ["r0"] = 1, ["r1"] = 1, ["range"] = "follow", ["stat"] = "damage",},
        {["c0"] = 1, ["c1"] = 1, ["r0"] = 2, ["r1"] = 2, ["range"] = "follow", ["stat"] = "healing",},
        {["c0"] = 2, ["c1"] = 2, ["r0"] = 1, ["r1"] = 1, ["range"] = "total", ["stat"] = "damage",},
        {["c0"] = 2, ["c1"] = 2, ["r0"] = 2, ["r1"] = 2, ["range"] = "total", ["stat"] = "healing",},
      },
      ["colR"] = {0.5, 0.5,},
      ["cols"] = 2,
      ["createdOrder"] = 1,
      ["id"] = "migrated_mplus",
      ["isPreset"] = false,
      ["migratedScene"] = "mplus",
      ["name"] = "1.x migrated - mplus",
      ["rowR"] = {0.5, 0.5,},
      ["rows"] = 2,
    },
    ["migrated_outdoor"] = {
      ["cells"] = {
        {["c0"] = 1, ["c1"] = 1, ["r0"] = 1, ["r1"] = 1, ["range"] = "follow", ["stat"] = "damage",},
        {["c0"] = 2, ["c1"] = 2, ["r0"] = 1, ["r1"] = 1, ["range"] = "total", ["stat"] = "damage",},
      },
      ["colR"] = {0.5, 0.5,},
      ["cols"] = 2,
      ["createdOrder"] = 6,
      ["id"] = "migrated_outdoor",
      ["isPreset"] = false,
      ["name"] = "自定义配置-经典DPS双栏",
      ["rowR"] = {1,},
      ["rows"] = 1,
    },
  },
  ["layoutSchema"] = 3,
  ["mythicPlus"] = {
    ["autoCleanTrash"] = false,
    ["autoSegment"] = true,
    ["cleanTrashDungeon"] = true,
    ["cleanTrashMPlus"] = true,
    ["cleanTrashRaid"] = true,
    ["enabled"] = true,
    ["genOverallDungeon"] = true,
    ["genOverallMPlus"] = true,
    ["genOverallRaid"] = true,
  },
  ["profileSchema"] = 2,
  ["sceneWorkspaces"] = {
    ["arena"] = {
      ["layoutId"] = "migrated_mplus",
      ["point"] = "TOPLEFT",
      ["relPoint"] = "TOPLEFT",
      ["windowHeight"] = 286.6665344238281,
      ["windowWidth"] = 404.1656188964844,
      ["x"] = 25.83363723754883,
      ["y"] = -10.83326816558838,
    },
    ["battleground"] = {
      ["layoutId"] = "migrated_mplus",
      ["point"] = "TOPLEFT",
      ["relPoint"] = "TOPLEFT",
      ["windowHeight"] = 286.6665344238281,
      ["windowWidth"] = 404.1656188964844,
      ["x"] = 25.83363723754883,
      ["y"] = -10.83326816558838,
    },
    ["dungeon"] = {
      ["layoutId"] = "migrated_mplus",
      ["point"] = "TOPLEFT",
      ["relPoint"] = "TOPLEFT",
      ["windowHeight"] = 286.6665344238281,
      ["windowWidth"] = 404.1656188964844,
      ["x"] = 25.83363914489746,
      ["y"] = -10.83326816558838,
    },
    ["mplus"] = {
      ["layoutId"] = "migrated_mplus",
      ["point"] = "TOPLEFT",
      ["relPoint"] = "TOPLEFT",
      ["windowHeight"] = 286.6665344238281,
      ["windowWidth"] = 404.1656188964844,
      ["x"] = 25.83363914489746,
      ["y"] = -10.83326816558838,
    },
    ["outdoor"] = {
      ["layoutId"] = "migrated_mplus",
      ["point"] = "TOPLEFT",
      ["relPoint"] = "TOPLEFT",
      ["windowHeight"] = 358.3334045410156,
      ["windowWidth"] = 336.6659545898438,
      ["x"] = 25.83363914489746,
      ["y"] = -10.83326816558838,
    },
    ["raid"] = {
      ["layoutId"] = "migrated_mplus",
      ["point"] = "TOPLEFT",
      ["relPoint"] = "TOPLEFT",
      ["windowHeight"] = 250.0000457763672,
      ["windowWidth"] = 391.6657409667969,
      ["x"] = 25.83363914489746,
      ["y"] = -10.83326816558838,
    },
  },
  ["shareWindowGeometry"] = true,
  ["sharedWorkspace"] = {["point"] = "TOPLEFT", ["relPoint"] = "TOPLEFT", ["windowHeight"] = 285, ["windowWidth"] = 401.6666870117188, ["x"] = 10.00033283233643, ["y"] = -9.999855995178223,},
  ["smartRefresh"] = {["combatInterval"] = 0.3, ["idleInterval"] = 2,},
  ["split"] = {
    ["currentPos"] = 1,
    ["enabled"] = true,
    ["lrRatio"] = 0.5,
    ["overallDir"] = "LR",
    ["overallShowDungeon"] = true,
    ["overallShowMPlus"] = true,
    ["overallShowOutdoor"] = true,
    ["overallShowRaid"] = true,
    ["primaryMode"] = "damage",
    ["primaryPos"] = 1,
    ["secondaryMode"] = "healing",
    ["showOverall"] = true,
    ["splitDir"] = "TB",
    ["splitShowDungeon"] = true,
    ["splitShowMPlus"] = true,
    ["splitShowOutdoor"] = false,
    ["splitShowRaid"] = true,
    ["tbRatio"] = 0.55,
  },
  ["tracking"] = {["autoReset"] = false, ["deathLogSize"] = 15, ["historyDisplayLimit"] = 50, ["maxSegments"] = 50, ["mergePlayerPets"] = true, ["minCombatTime"] = 2,},
  ["useBlizzMeter"] = true,
  ["window"] = {
    ["alpha"] = 0.92,
    ["bgColor"] = {0, 0.7019608020782471, 0.7019608020782471, 0,},
    ["configScale"] = 1,
    ["height"] = 286.6665344238281,
    ["locked"] = false,
    ["ovrBgColor"] = {1, 1, 1, 0.05,},
    ["point"] = "TOPLEFT",
    ["relPoint"] = "TOPLEFT",
    ["rememberSceneSize"] = false,
    ["scale"] = 1,
    ["sceneAnchor"] = "TOPLEFT",
    ["sceneSizes"] = {},
    ["themeColor"] = {0, 0.85, 0.85, 0.05,},
    ["visible"] = true,
    ["width"] = 404.1656188964844,
    ["x"] = 25.83363723754883,
    ["y"] = -10.83326816558838,
  },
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
