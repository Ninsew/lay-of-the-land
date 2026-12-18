-- Lay of the Land: English strings. This is the only file with UI text.
-- Other locales go in their own file and only override the keys they translate.
local _, ns = ...

local L = setmetatable({}, {
    __index = function(t, key)
        return key -- missing string: show the key rather than erroring
    end,
})
ns.L = L

L["ADDON_NAME"] = "Lay of the Land"
L["CHAT_PREFIX"] = "|cff6fbf4aLay of the Land:|r"

-- Biome display names
L["BIOME_forest"] = "Forest"
L["BIOME_marsh"] = "Marsh"
L["BIOME_wasteland"] = "Wasteland"
L["BIOME_desert"] = "Desert"
L["BIOME_snow"] = "Snow"
L["BIOME_mountain"] = "Mountain"
L["BIOME_haunted"] = "Haunted"
L["BIOME_underground"] = "Underground"
L["BIOME_city"] = "City"
L["BIOME_volcanic"] = "Volcanic"
L["BIOME_UNKNOWN"] = "Unknown biome"

-- Slash command output
L["HELP_HEADER"] = "Commands:"
L["HELP_OPEN"] = "/lotl - open settings"
L["HELP_LOCK"] = "/lotl lock | unlock - lock or unlock the indicator"
L["HELP_RESET"] = "/lotl reset - reset the indicator position"
L["HELP_WHERE"] = "/lotl where - print your location details (for bug reports)"
L["HELP_REPORT"] = "/lotl report - print a one-line report string"
L["HELP_DEBUG"] = "/lotl debug - toggle debug output"
L["HELP_TOAST"] = "/lotl toast - show the biome banner now; /lotl toast on | off"
L["LOCKED"] = "Indicator locked."
L["UNLOCKED"] = "Indicator unlocked. Shift+drag to move it."
L["POSITION_RESET"] = "Indicator position reset."
L["DEBUG_ON"] = "Debug output on."
L["DEBUG_OFF"] = "Debug output off."
L["TOASTS_ON"] = "Biome banner on zone change: on."
L["TOASTS_OFF"] = "Biome banner on zone change: off."
L["SETTINGS_NOT_READY"] = "Settings are not available yet."
L["WHERE_FMT"] = "Map %s (%s) | Zone: %s | Subzone: %s | Instance: %s (%s)"
L["NONE"] = "none"
L["WHERE_BIOMES_FMT"] = "Biomes: %s | from: %s (%s, %s)"

-- Pill tooltip
L["SOURCE_TABLE"] = "From map data"
L["SOURCE_NONE"] = "No biome data for this place"
L["TOOLTIP_LIKELY"] = "~ means the biome comes from map data that has not been confirmed in game yet."
L["ITEM_ACTIVE_FMT"] = "%s - active"
L["ITEM_NEEDS_FMT"] = "%s - needs %s"
L["ITEM_UNKNOWN_FMT"] = "%s - needs %s (biome here unknown)"
L["HINT_MOVE"] = "Shift+drag to move"
L["HINT_LOCKED"] = "Locked (/lotl unlock to move)"
L["HINT_RIGHTCLICK"] = "Right-click: settings"

-- Toast
L["TOAST_NOW_ACTIVE_FMT"] = "%s is now active"
L["TOAST_NOW_INACTIVE_FMT"] = "%s is now inactive"

-- Words the game uses for each biome in item tooltips (enUS).
-- Matched case-insensitively against tooltip lines. Provisional until the
-- probe shows the exact tooltip wording. Locale files loaded after this one
-- replace the entries they know.
ns.BiomeWords = {
    forest = { "forest" },
    marsh = { "marsh" },
    wasteland = { "wasteland" },
    desert = { "desert" },
    snow = { "snow" },
    mountain = { "mountain" },
    haunted = { "haunted" },
    underground = { "underground" },
    city = { "city" },
    volcanic = { "volcanic" },
}
