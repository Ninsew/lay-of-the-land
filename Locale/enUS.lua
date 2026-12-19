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
L["HELP_REPORT"] = "/lotl report - a one-line report about this place, ready to copy"
L["REPORT_TITLE"] = "Report about this place"
L["HELP_DEBUG"] = "/lotl debug - toggle debug output"
L["HELP_TOAST"] = "/lotl toast - show the biome banner now; /lotl toast on | off"
L["HELP_CONFIRMED"] = "/lotl confirmed - list the biomes your buffs have proven, ready to copy"
L["CONFIRMED_NONE"] = "Nothing confirmed yet. Wear a biome item where it is active and stay there for a few seconds."
L["CONFIRMED_TITLE_FMT"] = "What your buffs have shown: %d"
L["SHARE_REMINDER_FMT"] = "New findings about biomes from your buffs: %d. Type /lotl confirmed to share them and help check the biome list."
L["OPT_HEADER_SHARE"] = "Biome list"
L["OPT_SHARE"] = "Remind me to share"
L["OPT_SHARE_TIP"] = "A chat line at login when your buffs have shown something new about a biome. The addon never sends anything by itself."
L["OPT_NEW_PLACE"] = "Tell me when the list is wrong"
L["OPT_NEW_PLACE_TIP"] = "A chat line when a buff proves a biome the list does not have for a place. The place is remembered either way."
L["COPY_HINT"] = "Ctrl+C to copy, Esc to close. Click the link to select it."
L["COPY_SEND_TO"] = "Send it here:"
L["HELP_FORGET"] = "/lotl forget - forget biomes learned from your buffs"
L["FORGOT_PLACES"] = "Forgot the biomes learned from your buffs."
L["CONFIRM_NEW_PLACE_FMT"] = "The game says this place is %s, but the biome list does not. Saved for next time. Please share it: /lotl confirmed"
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
L["SOURCE_GAME"] = "From a buff the game shows"
L["BIOME_CONFIRMED_FMT"] = "%s (confirmed)"
L["ITEM_CONFIRMED_FMT"] = "%s - active, confirmed by the game"
L["ITEM_ACTIVE_FMT"] = "%s - should be active"
L["ITEM_NEEDS_FMT"] = "%s - needs %s"
L["ITEM_UNKNOWN_FMT"] = "%s - needs %s (biome here unknown)"
L["HINT_MOVE"] = "Shift+drag to move"
L["HINT_LOCKED"] = "Locked (/lotl unlock to move)"
L["HINT_RIGHTCLICK"] = "Right-click: settings"

-- Item tooltip line (prefixed with the addon name)
L["TOOLTIP_CONFIRMED_FMT"] = "Active here (%s), confirmed by the game"
L["TOOLTIP_ACTIVE_FMT"] = "Should be active here (%s)"
L["TOOLTIP_INACTIVE_FMT"] = "Inactive here, needs %s"
L["TOOLTIP_SET_FMT"] = "Set bonus (%s) needs %d pieces"
L["TOOLTIP_UNKNOWN_FMT"] = "Needs %s (biome here unknown)"

-- Settings panel
L["OPT_SUBTITLE"] = "Shows which biome you are in and whether your biome gear is active."
L["OPT_HEADER_PILL"] = "Minimap indicator"
L["OPT_SHOW_PILL"] = "Show indicator"
L["OPT_SHOW_PILL_TIP"] = "The small bar under the minimap with your biomes and biome gear."
L["OPT_LOCK_PILL"] = "Lock position"
L["OPT_LOCK_PILL_TIP"] = "When unlocked, Shift+drag the indicator to move it."
L["OPT_SHOW_NAMES"] = "Show biome names"
L["OPT_SHOW_NAMES_TIP"] = "Turn off to show only the colored squares."
L["OPT_SHOW_DOTS"] = "Show gear icons"
L["OPT_SHOW_DOTS_TIP"] = "One icon per equipped biome item: green border when active, grey when not."
L["OPT_SHOW_CHECKS"] = "Show check marks"
L["OPT_SHOW_CHECKS_TIP"] = "A check mark on the gear icon when the game's own buff shows that the bonus is on."
L["OPT_BACKGROUND"] = "Show background"
L["OPT_BACKGROUND_TIP"] = "Turn off to show only the text and icons, without the dark box and its border."
L["OPT_HEADER_ZONE"] = "Zone name on the minimap"
L["OPT_ZONE"] = "Show biomes in its tooltip"
L["OPT_ZONE_TIP"] = "Point at the zone name by the minimap to see your biomes. Handy if you hide the indicator."
L["OPT_ZONE_GEAR"] = "Show biome gear there too"
L["OPT_ZONE_GEAR_TIP"] = "One line per equipped biome item in the same tooltip: active here, or what it needs."
L["ZONE_BIOMES_FMT"] = "Biomes: %s"
L["SECONDS_FMT"] = "%.1f s"
L["OPT_SCALE"] = "Scale"
L["OPT_RESET_POSITION"] = "Reset position"
L["OPT_GROW"] = "Grows: %s"
L["OPT_GROW_TIP"] = "Which way the indicator grows when biomes or gear icons are added. Click to change. The other edge stays where it is."
L["GROW_CENTER"] = "Centered"
L["GROW_RIGHT"] = "To the right"
L["GROW_LEFT"] = "To the left"
L["OPT_HEADER_BANNER"] = "Biome banner"
L["OPT_TOASTS"] = "Show on zone change"
L["OPT_TOASTS_TIP"] = "Shows your biomes under the zone name when you enter a zone."
L["OPT_TOASTS_COMBAT"] = "Also in combat"
L["OPT_TOASTS_COMBAT_TIP"] = "Off by default, so the banner never covers a fight."
L["OPT_TOAST_GEAR"] = "Mention gear changes"
L["OPT_TOAST_GEAR_TIP"] = "Adds a line when a biome item you wear turns on or off."
L["OPT_TOAST_SWAPS"] = "Mention swap hints"
L["OPT_TOAST_SWAPS_TIP"] = "Adds a line when a biome item in your bags would be active here. Needs swap hints to be on."
L["OPT_TOAST_HOLD"] = "Stays for"
L["OPT_TOAST_SOUND"] = "Play a sound"
L["OPT_TOAST_SOUND_TIP"] = "Plays a short sound with the banner."
L["OPT_PREVIEW_BANNER"] = "Preview banner"
L["OPT_HEADER_TOOLTIP"] = "Item tooltips"
L["OPT_TOOLTIP_LINE"] = "Add biome status line"
L["OPT_TOOLTIP_LINE_TIP"] = "Adds \"Should be active here\" or \"Inactive here, needs ...\" to biome items."
L["OPT_FOOTER"] = "Biome data: Wowhead (WoW: Forever 1.60.1). Wrong biome? Type /lotl report."

-- Toast
L["TOAST_NOW_ACTIVE_FMT"] = "%s is now active"
L["TOAST_NOW_INACTIVE_FMT"] = "%s is now inactive"
L["TOAST_SWAP_FMT"] = "%s in your bags is active here"

L["SWAP_TITLE"] = "Swap hint"
L["SWAP_EQUIP_FMT"] = "Equip %s (active here)"
L["SWAP_REPLACES_FMT"] = "instead of %s (needs %s)"
L["SWAP_CLICK"] = "Click to swap. Out of combat only."
L["SWAP_CLICK_MANY"] = "Click to make all these swaps. Out of combat only."
L["SWAP_IN_COMBAT"] = "Can't swap gear in combat."
L["SWAP_DONE_FMT"] = "Equipped %s."
L["OPT_HEADER_MAP"] = "World map"
L["OPT_MAP"] = "Show biomes of the hovered zone"
L["OPT_MAP_TIP"] = "Adds the biomes under the area name when you point at a place on the world map. Works with OpenMap too."
L["OPT_HEADER_SWAP"] = "Swap hints"
L["OPT_SWAP"] = "Suggest biome items from bags"
L["OPT_SWAP_TIP"] = "Shows a button next to the indicator when a biome item in your bags is active here and the biome item you wear in that slot is not. Click to swap, out of combat only. Never automatic. The button is hidden when the indicator is."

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
