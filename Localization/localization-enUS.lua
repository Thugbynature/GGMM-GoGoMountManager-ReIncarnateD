local L = LibStub("AceLocale-3.0"):NewLocale("GoGoMount_Manager", "enUS", true)
if not L then return end

L["CLEAR_ALL_ZONES"] = "Clear All Zone Selections"
L["CLEAR_GLOBAL_EXCLUDES"] = "Clear All Global Excludes"
L["CLEAR_GLOBAL_FAVORITES"] = "Clear All Global Favorites"
L["CLEAR_SELECTED_ZONE"] = "Clear Selected Zone Selections"
L["COPY_PROFILE"] = "Copy Profile Globals to Selected Zone"
L["ENABLE_PASSENGER_SETTINGS"] = "Enable Passenger Mount Selection"
L["ENABLE_ZONE_SETTINGS"] = "Enable Zone Based Mounts"
L["Flying"] = "Flying"
L["GLOBAL_CLEAR"] = [=[Left Click: Preferred Mount
Right Click: Exclude Mount]=]
L["GLOBAL_ENABLE"] = "Preferred Mount"
L["GLOBAL_EXCLUDE"] = "Excluded Mount"
L["GLOBAL_HELPERS_HEADER"] = "Global Helpers"
L["GOGOMOUNT_BUTTON_TOOLTIP"] = [=[GoGoMount Manager Options Menu
Shift-Click: Toggle Zone Preferred Mounts]=]
L["Ground"] = "Ground"
L["Hidden"] = "Hidden"
L["Only usable"] = "Only usable"
L["Preferred Mounts"] = "Preferred Mounts"
L["Passenger"] = "Passenger"
L["PASSENGER_HEADER"] = "Passenger Mounts"
L["Reset filters"] = "Reset filters"
L["Transform"] = "Transform"
L["Underwater"] = "Underwater"
L["Water Walking"] = "Water Walking"
L["ZONE_CLEAR"] = [=[Left Click: Zone Preferred Mount
Right Click: Zone Exclude Mount]=]
L["ZONE_ENABLE"] = "Zone Preferred Mount"
L["ZONE_EXCLUDE"] = "Zone Excluded Mount"
L["ZONE_HELPERS_HEADER"] = "Zone Helpers"
L["ZONE_SETTINGS_HEADER"] = "Zone Settings"

-- Settings Panel & Tooltips
L["SETTINGS_TAB_NAME"] = "Settings"
L["FORCE_RANDOM_NAME"] = "Avoid repeating recently summoned mounts"
L["FORCE_RANDOM_DESC"] = "When enabled, GoGoMount Manager remembers your recently summoned mounts and tries to pick a different mount from your available pool on each random summon."
L["HISTORY_SIZE_NAME"] = "Recent mount history size"
L["HISTORY_SIZE_DESC"] = "Sets how many recently summoned mounts (from 1 to 5) are remembered and avoided during consecutive random summons. Automatically scales down if fewer mounts are available."
L["OPEN_JOURNAL_BTN"] = "Open Mount Journal"
L["OPEN_JOURNAL_DESC"] = "Opens the Mount Journal where you can manage global, zone-specific, and passenger mount checkboxes."
