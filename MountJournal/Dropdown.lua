local ADDON_NAME = ...
local L = LibStub("AceLocale-3.0"):GetLocale("GoGoMount_Manager", true)
GoGoMount_Manager = LibStub("AceAddon-3.0"):GetAddon("GoGoMount_Manager")
local JournalFilter = GoGoMount_Manager.JournalFilter

local function RefreshMountJournalList()
    if MountJournal_UpdateMountList then
        MountJournal_UpdateMountList()
    elseif MountJournal and MountJournal.ScrollBox then
        MountJournal.ScrollBox:FullUpdate(ScrollBoxConstants.UpdateImmediately)
    end
end

local function CreateFilterInfo(text, filterKey, filterSettings, callback)
    local info = MSA_DropDownMenu_CreateInfo()
    info.keepShownOnClick = true
    info.isNotRadio = true
    info.hasArrow = false
    info.text = text

    if filterKey then
        if not filterSettings then
            filterSettings = JournalFilter.settings.filter
        end
        info.arg1 = filterSettings
        info.notCheckable = false
        info.checked = function()
            return filterSettings[filterKey]
        end
        info.func = function(_, arg1)
            local newValue = not arg1[filterKey]
            arg1[filterKey] = newValue
            JournalFilter:UpdateIndexMap()
            RefreshMountJournalList()

            for i = 1, (MSA_DROPDOWNMENU_MENU_LEVEL or 1) do
                MSA_DropDownMenu_Refresh(_G[ADDON_NAME .. "FilterMenu"], nil, i)
            end

            if callback then
                callback(newValue)
            end
        end
    else
        info.notCheckable = true
    end

    return info
end

local function CreateFilterCategory(text, value)
    local info = CreateFilterInfo(text)
    info.hasArrow = true
    info.value = value
    return info
end

local function SetAllSubFilters(settings, switch)
    for key, value in pairs(settings) do
        if type(value) == "table" then
            for subKey, _ in pairs(value) do
                settings[key][subKey] = switch
            end
        else
            settings[key] = switch
        end
    end

    if (MSA_DROPDOWNMENU_MENU_LEVEL ~= 2) then
        MSA_DropDownMenu_Refresh(_G[ADDON_NAME .. "FilterMenu"], nil, 2)
    end
    MSA_DropDownMenu_Refresh(_G[ADDON_NAME .. "FilterMenu"])
    JournalFilter:UpdateIndexMap()
    RefreshMountJournalList()
end

function JournalFilter:SetAllSubFilters(settings, switch)
    return SetAllSubFilters(settings, switch)
end

local function AddCheckAllAndNoneInfo(settings, level)
    local info = CreateFilterInfo(CHECK_ALL)
    info.func = function()
        SetAllSubFilters(settings, true)
    end
    MSA_DropDownMenu_AddButton(info, level)

    info = CreateFilterInfo(UNCHECK_ALL)
    info.func = function()
        SetAllSubFilters(settings, false)
    end
    MSA_DropDownMenu_AddButton(info, level)
end

local function InitializeFilterDropDown(filterMenu, level)
    local info

    if (level == 1) then
        info = CreateFilterInfo(COLLECTED, "collected", nil, function(value)
            if (value) then
                MSA_DropDownMenu_EnableButton(1, 2)
            else
                MSA_DropDownMenu_DisableButton(1, 2)
            end
        end)
        MSA_DropDownMenu_AddButton(info, level)

        info = CreateFilterInfo(FAVORITES_FILTER, "onlyFavorites")
        info.leftPadding = 16
        info.disabled = not JournalFilter.settings.filter.collected
        MSA_DropDownMenu_AddButton(info, level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(NOT_COLLECTED, "notCollected"), level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(L["Only usable"], "onlyUsable"), level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(L["Preferred Mounts"], "onlyPerfered"), level)
        MSA_DropDownMenu_AddButton(CreateFilterCategory(SOURCES, "source"), level)
        MSA_DropDownMenu_AddButton(CreateFilterCategory(TYPE, "mountType"), level)
        MSA_DropDownMenu_AddButton(CreateFilterCategory(FACTION, "faction"), level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(L["Hidden"], "hidden"), level)
        info = CreateFilterInfo(L["Reset filters"])
        info.keepShownOnClick = false
        info.func = function()
            JournalFilter:ResetFilterSettings()
            JournalFilter:UpdateIndexMap()
            RefreshMountJournalList()
        end
        MSA_DropDownMenu_AddButton(info, level)
    elseif (MSA_DROPDOWNMENU_MENU_VALUE == "source") then
        local settings = JournalFilter.settings.filter["source"]
        AddCheckAllAndNoneInfo(settings, level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(BATTLE_PET_SOURCE_1, "Drop", settings), level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(BATTLE_PET_SOURCE_2, "Quest", settings), level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(BATTLE_PET_SOURCE_3, "Vendor", settings), level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(BATTLE_PET_SOURCE_4, "Profession", settings), level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(REPUTATION, "Reputation", settings), level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(BATTLE_PET_SOURCE_6, "Achievement", settings), level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(BATTLE_PET_SOURCE_7, "World Event", settings), level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(BATTLE_PET_SOURCE_10, "Shop", settings), level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(BATTLE_PET_SOURCE_8, "Promotion", settings), level)
    elseif (MSA_DROPDOWNMENU_MENU_VALUE == "mountType") then
        local settings = JournalFilter.settings.filter["mountType"]
        AddCheckAllAndNoneInfo(settings, level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(L["Ground"], "ground", settings), level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(L["Flying"], "flying", settings), level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(L["Water Walking"], "waterWalking", settings), level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(L["Underwater"], "underwater", settings), level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(L["Transform"], "transform", settings), level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(MINIMAP_TRACKING_REPAIR, "repair", settings), level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(L["Passenger"], "passenger", settings), level)
    elseif (MSA_DROPDOWNMENU_MENU_VALUE == "faction") then
        local settings = JournalFilter.settings.filter["faction"]
        MSA_DropDownMenu_AddButton(CreateFilterInfo(FACTION_ALLIANCE, "alliance", settings), level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(FACTION_HORDE, "horde", settings), level)
        MSA_DropDownMenu_AddButton(CreateFilterInfo(NPC_NAMES_DROPDOWN_NONE, "noFaction", settings), level)
    end
end

function JournalFilter:InitDropdown()
    local filterBtn = MountJournalFilterButton or (MountJournal and (MountJournal.FilterDropdown or MountJournalFilterDropdown))
    if not filterBtn then return end
    local menu = MSA_DropDownMenu_Create(ADDON_NAME .. "FilterMenu", filterBtn)
    MSA_DropDownMenu_Initialize(menu, InitializeFilterDropDown, "MENU")

    filterBtn:HookScript("OnMouseDown", function(sender)
        if Menu and Menu.GetManager then
            Menu.GetManager():CloseMenus()
        end
        if DropDownList1 and DropDownList1:IsShown() then
            CloseDropDownMenus()
        end
        PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
        MSA_ToggleDropDownMenu(1, nil, menu, sender, 74, 15)
    end)
end
