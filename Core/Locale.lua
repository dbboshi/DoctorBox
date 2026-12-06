--------------------------------------------------------------
-- DoctorBox  Core/Locale.lua
--   外壳自己的文案表（模块内部有各自的本地化，互不干扰）
--
--   与 DoctorLoot 一致的做法：只改表里的内容、不换表本身，
--   所以文件开头 `local L = DoctorBox.L` 抓到的永远是同一张表。
--------------------------------------------------------------
local _, __dbx = ...
local A = __dbx.addon

A.L = A.L or {}
local L = A.L

local function Merge(dst, src)
    for k, v in pairs(src) do dst[k] = v end
end

function A:BuildLocale()
    local locales = __dbx.locales or {}
    local want = "enUS"
    if GetLocale and GetLocale() == "zhCN" then want = "zhCN"
    elseif GetLocale and GetLocale() == "zhTW" then want = "zhTW" end

    wipe(L)
    Merge(L, locales.enUS or {})
    if want ~= "enUS" and locales[want] then Merge(L, locales[want]) end
    self.locale = want
    return L
end
