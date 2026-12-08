--	///////////////////////////////////////////////////////////////////////////////////////////
--
--	GoGoMount Manager Re:IncarnateD [GGMM]
--	Author: The Notorious T.H.U.G. [R:ID] (Original: SLOKnightfall)
--
--	Companion plugin for GoGoMount: integrates Preferred/Excluded checkboxes, zone rules,
--	profiles, and extra filters directly into the Mount Journal.
--	///////////////////////////////////////////////////////////////////////////////////////////

local LoadAddOn = C_AddOns and C_AddOns.LoadAddOn or LoadAddOn
local GetAddOnMetadata = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata

GoGoMount_Manager = LibStub("AceAddon-3.0"):NewAddon("GoGoMount_Manager", "AceEvent-3.0", "AceHook-3.0")
GoGoMount_Manager.JournalFilter = {}
local private = {}

local L = LibStub("AceLocale-3.0"):GetLocale("GoGoMount_Manager", true)

local STUDIO_LOGO = "Interface\\AddOns\\GoGoMount_Manager\\Media\\logo"

local function GoGoMountManager_ThugPrint(msg)
	print("|cffffd700[T.H.U.G.]|r |cff00ccff[GGMM]:|r " .. tostring(msg))
end

local function GoGoMountManager_ShowCopyPopup(titleText, url)
	if not StaticPopupDialogs["GGMM_COPY_URL"] then
		StaticPopupDialogs["GGMM_COPY_URL"] = {
			text = "%s",
			button1 = CLOSE,
			hasEditBox = true,
			editBoxWidth = 320,
			OnShow = function(self, data)
				local editBox = self.EditBox or self.editBox
				if editBox then
					editBox:SetText(data or "")
					editBox:SetFocus()
					editBox:HighlightText()
				end
			end,
			EditBoxOnEscapePressed = function(self)
				self:GetParent():Hide()
			end,
			timeout = 0,
			whileDead = true,
			hideOnEscape = true,
		}
	end
	StaticPopup_Show("GGMM_COPY_URL", titleText, nil, url)
end

-- Mirror of the GoGoMount pref settings
local GlobalPrefs = {}
local GlobalExclude = {}
local ZoneMountList = {}
local recentMounts = {}
local ExtraPassengerMounts = {}

-- Zone Based Settings globals
local EnableZoneEdit = false
local EnablePassengerEdit = false
local selectedCont = nil
local selectedZone = nil
local selectedProfile = nil

local continentZoneList = {}
for _, mapID in ipairs({12, 13, 101, 113, 424, 572, 619, 875, 876, 1550, 1978, 2274, 2537}) do
	local info = C_Map.GetMapInfo(mapID)
	if info then
		continentZoneList[mapID] = info.name
	end
end

local ZoneList = {}

-- Default Settings
local defaults = {
	profile = {
		GlobalPrefs = {},
		GlobalExclude = {},
		ZoneMountList = {},
		ExtraPassengerMounts = {},
		init = true,
		ForceRandom = true,
		HistorySize = 5,
	}
}

-- Ace3 Menu Settings
local options = {
	name = "|cffffd700[T.H.U.G.]|r |cff00ccff[GGMM] GoGoMount Manager|r |cffff9900Re:IncarnateD|r",
	handler = GoGoMount_Manager,
	type = "group",
	args = {
		settings = {
			name = L["SETTINGS_TAB_NAME"],
			handler = GoGoMount_Manager,
			type = "group",
			order = 0,
			args = {
				forceRandom = {
					name = L["FORCE_RANDOM_NAME"],
					desc = L["FORCE_RANDOM_DESC"],
					type = "toggle",
					set = function(_, val)
						GoGoMount_Manager.db.profile.ForceRandom = val
						GoGoMount_Manager:ToggleRandomizer(val)
					end,
					get = function()
						return GoGoMount_Manager.db.profile.ForceRandom
					end,
					order = 1,
					width = "full",
				},
				forceRandomHistory = {
					name = L["HISTORY_SIZE_NAME"],
					desc = L["HISTORY_SIZE_DESC"],
					type = "range",
					set = function(_, val)
						GoGoMount_Manager.db.profile.HistorySize = val
					end,
					get = function()
						return GoGoMount_Manager.db.profile.HistorySize
					end,
					disabled = function()
						return not GoGoMount_Manager.db.profile.ForceRandom
					end,
					order = 2,
					width = "full",
					min = 1,
					max = 5,
					step = 1,
				},
				spacer = {
					name = "\n",
					type = "description",
					order = 3,
				},
				openJournal = {
					name = L["OPEN_JOURNAL_BTN"],
					desc = L["OPEN_JOURNAL_DESC"],
					type = "execute",
					func = function()
						if SettingsPanel and SettingsPanel:IsShown() then
							HideUIPanel(SettingsPanel)
						end
						C_Timer.After(0.05, function()
							if C_AddOns and C_AddOns.LoadAddOn then
								C_AddOns.LoadAddOn("Blizzard_Collections")
							elseif LoadAddOn then
								LoadAddOn("Blizzard_Collections")
							end
							if ToggleCollectionsJournal then
								ToggleCollectionsJournal(1)
							end
						end)
					end,
					order = 4,
					width = 1.4,
				},
			},
		},
	},
}

-- Builds out list of zones in a given continent
local function fillContinentZoneList(continent)
	if not continent then return {} end

	wipe(ZoneList)
	local children = C_Map.GetMapChildrenInfo(continent)

	if children then
		for _, child in ipairs(children) do
			if child.mapType == Enum.UIMapType.Zone then
				local mapInfo = C_Map.GetMapInfo(child.mapID)
				if mapInfo then
					ZoneList[child.mapID] = mapInfo.name
				end
			end
		end
	end
end

-- Copies the global mounts of a profile to a selected zone
local function CopyProfileToZone(profileName)
	if not selectedZone or not profileName or not GoGoMount_Manager.db.profiles[profileName] then return end
	ZoneMountList[selectedZone] = {["Preferred"] = {}, ["Excluded"] = {}}

	if GoGoMount_Manager.db.profiles[profileName]["GlobalPrefs"] then
		for spellID, setting in pairs(GoGoMount_Manager.db.profiles[profileName]["GlobalPrefs"]) do
			ZoneMountList[selectedZone]["Preferred"][spellID] = setting
		end
	end

	if GoGoMount_Manager.db.profiles[profileName]["GlobalExclude"] then
		for spellID, setting in pairs(GoGoMount_Manager.db.profiles[profileName]["GlobalExclude"]) do
			ZoneMountList[selectedZone]["Excluded"][spellID] = setting
		end
	end

	GoGoMount_Manager:UpdateCB()
	GoGoMount_Manager:UpdateGoGoMountPrefs()
end

-- Ace3 Menu Settings for the Zone Settings window
local zone_options = {
	name = "GoGoMount_Manager_Zone",
	handler = GoGoMount_Manager,
	type = "group",
	args = {
		zoneoptions = {
			name = "Options",
			type = "group",
			args = {
				Topheader = {
					order = 0,
					type = "header",
					name = "GoGoMount Manager [GGMM]",
				},
				filler1 = {
					order = 0.1,
					type = "description",
					name = "\n",
				},
				globalheader = {
					order = 0.5,
					type = "header",
					name = L.GLOBAL_HELPERS_HEADER,
				},
				clearglobalfav = {
					order = 1,
					type = "execute",
					name = L.CLEAR_GLOBAL_FAVORITES,
					func = function() GoGoMount_Manager:ClearGlobalFav() end,
					width = 1.6,
				},
				clearglobalexclude = {
					order = 2,
					type = "execute",
					name = L.CLEAR_GLOBAL_EXCLUDES,
					func = function() GoGoMount_Manager:ClearGlobalExclude() end,
					width = "full",
				},
				p_filler2 = {
					order = 2.1,
					type = "description",
					name = "\n",
				},
				passengerheader = {
					order = 2.2,
					type = "header",
					name = L.PASSENGER_HEADER,
					width = "full",
				},
				passengerMounts = {
					order = 2.3,
					type = "toggle",
					name = L.ENABLE_PASSENGER_SETTINGS,
					get = function() return EnablePassengerEdit end,
					set = function(_, value) private.TogglePassengerSelection(value) end,
					width = "full",
				},
				filler2 = {
					order = 2.4,
					type = "description",
					name = "\n",
				},
				zoneheader = {
					order = 2.5,
					type = "header",
					name = L.ZONE_SETTINGS_HEADER,
					width = "full",
				},
				item = {
					order = 3,
					type = "toggle",
					name = L.ENABLE_ZONE_SETTINGS,
					get = function() return EnableZoneEdit end,
					set = function(_, value)
						EnableZoneEdit = value
						GoGoMount_Manager:UpdateCB()
						private.TogglePassengerSelection(false)
					end,
					width = "full",
				},
				cont = {
					order = 4,
					type = "select",
					name = "Continent",
					get = function() return selectedCont end,
					set = function(_, value)
						selectedCont = value
						fillContinentZoneList(value)
						selectedZone = nil
					end,
					values = continentZoneList,
					disabled = function() return not EnableZoneEdit end,
				},
				zone = {
					order = 5,
					type = "select",
					name = "Zone",
					get = function() return selectedZone end,
					set = function(_, value)
						selectedZone = value
						ZoneMountList[value] = ZoneMountList[value] or {["Preferred"] = {}, ["Excluded"] = {}}
						GoGoMount_Manager:UpdateCB()
					end,
					values = function() return ZoneList end,
					disabled = function() return not EnableZoneEdit end,
				},
				profile = {
					order = 6,
					type = "select",
					name = L.COPY_PROFILE,
					get = function() return selectedProfile end,
					set = function(_, value)
						selectedProfile = GoGoMount_Manager.db:GetProfiles()[value]
						CopyProfileToZone(selectedProfile)
					end,
					values = function() return GoGoMount_Manager.db:GetProfiles() end,
					disabled = function() return not EnableZoneEdit and not selectedZone end,
					width = "full",
				},
				filler3 = {
					order = 6.4,
					type = "description",
					name = "\n",
				},
				zoneheader_2 = {
					order = 6.5,
					type = "header",
					name = L.ZONE_HELPERS_HEADER,
					width = "full",
				},
				clearselectedzone = {
					order = 7,
					type = "execute",
					name = L.CLEAR_SELECTED_ZONE,
					func = function() GoGoMount_Manager:ClearZoneFavorites() end,
					width = "full",
				},
				clearallzone = {
					order = 8,
					type = "execute",
					name = L.CLEAR_ALL_ZONES,
					func = function() GoGoMount_Manager:ClearAllZoneFavorites() end,
					width = "full",
				},
			},
		},
	},
}

function private.TogglePassengerSelection(value)
	EnablePassengerEdit = value

	if value then
		GoGoMount_Manager.JournalFilter:SetAllSubFilters(GoGoMount_Manager.JournalFilter.settings.filter["mountType"], false)
		GoGoMount_Manager.JournalFilter.settings.filter["mountType"]["passenger"] = true
		EnableZoneEdit = false
	else
		GoGoMount_Manager.JournalFilter:SetAllSubFilters(GoGoMount_Manager.JournalFilter.settings.filter["mountType"], true)
	end

	GoGoMount_Manager.JournalFilter:UpdateIndexMap()
	if MountJournal_UpdateMountList then
		MountJournal_UpdateMountList()
	end
	GoGoMount_Manager:UpdateCB()
end

local function GoGo_GlobalPrefMount_update(spellID)
	if GlobalPrefs[spellID] or GoGo_SearchTable(GoGo_Prefs.UnknownMounts, spellID) then
		GlobalPrefs[spellID] = nil
	else
		GlobalPrefs[spellID] = true
	end
end
local function GoGo_GlobalExcludeMount_update(spellID)
if GlobalExclude[spellID] or GoGo_SearchTable(GoGo_Prefs.UnknownMounts, spellID) then
GlobalExclude[spellID] = nil
else
GlobalExclude[spellID] = true
end
end
local function GoGo_PassengerMount_update(spellID)
if ExtraPassengerMounts[spellID] or GoGo_SearchTable(GoGo_Prefs.UnknownMounts, spellID) then
ExtraPassengerMounts[spellID] = nil
else
ExtraPassengerMounts[spellID] = true
end
end
local function GoGo_ZoneExcludeMount_update(spellID, ZoneID)
local zone = ZoneID or GoGo_Variables.Player.MapID
if not zone then return end
ZoneMountList[zone] = ZoneMountList[zone] or {["Preferred"] = {}, ["Excluded"] = {}}
if ZoneMountList[zone]["Excluded"][spellID] or GoGo_SearchTable(GoGo_Prefs.UnknownMounts, spellID) then
ZoneMountList[zone]["Excluded"][spellID] = nil
else
ZoneMountList[zone]["Excluded"][spellID] = true
end
end
local function GoGo_ZonePrefMount_update(spellID, ZoneID)
local zone = ZoneID or GoGo_Variables.Player.MapID
if not zone then return end
ZoneMountList[zone] = ZoneMountList[zone] or {["Preferred"] = {}, ["Excluded"] = {}}
if ZoneMountList[zone]["Preferred"][spellID] or GoGo_SearchTable(GoGo_Prefs.UnknownMounts, spellID) then
ZoneMountList[zone]["Preferred"][spellID] = nil
else
ZoneMountList[zone]["Preferred"][spellID] = true
end
end
local function ZonePrefMount(spellID, ZoneID)
if spellID == nil or ZoneID == nil then
return
else
spellID = tonumber(spellID)
end
GoGo_Prefs.MapIDs[ZoneID] = GoGo_Prefs.MapIDs[ZoneID] or {["Preferred"] = {}, ["Excluded"] = {}}
for i = 1, #GoGo_Prefs.MapIDs[ZoneID]["Preferred"] do
if GoGo_Prefs.MapIDs[ZoneID]["Preferred"][i] == spellID then
table.remove(GoGo_Prefs.MapIDs[ZoneID]["Preferred"], i)
GoGo_ZonePrefMount_update(spellID, ZoneID)
return
end
end
if not GoGo_SearchTable(GoGo_Prefs.UnknownMounts, spellID) then
table.insert(GoGo_Prefs.MapIDs[ZoneID]["Preferred"], spellID)
end
GoGo_ZonePrefMount_update(spellID, ZoneID)
end
local function ZoneExcludeMount(spellID, ZoneID)
if spellID == nil or ZoneID == nil then
return
else
spellID = tonumber(spellID)
end
GoGo_Prefs.MapIDs[ZoneID] = GoGo_Prefs.MapIDs[ZoneID] or {["Preferred"] = {}, ["Excluded"] = {}}
for i = 1, #GoGo_Prefs.MapIDs[ZoneID]["Excluded"] do
if GoGo_Prefs.MapIDs[ZoneID]["Excluded"][i] == spellID then
table.remove(GoGo_Prefs.MapIDs[ZoneID]["Excluded"], i)
GoGo_ZoneExcludeMount_update(spellID, ZoneID)
return
end
end
table.insert(GoGo_Prefs.MapIDs[ZoneID]["Excluded"], spellID)
GoGo_ZoneExcludeMount_update(spellID, ZoneID)
end
local function init_button(frame, index)
local checkbox = CreateFrame("CheckButton", "GGMM" .. index, frame, "ChatConfigCheckButtonTemplate")
checkbox:SetPoint("BOTTOMRIGHT")
checkbox.spellID = 0
checkbox:RegisterForClicks("AnyUp")
checkbox:SetScript("OnClick", function(_, button)
if (checkbox:GetChecked()) and button == "LeftButton" and EnableZoneEdit then
PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
ZonePrefMount(checkbox.spellID, selectedZone)
checkbox:SetCheckedTexture("Interface/Buttons/UI-CheckBox-Check")
checkbox.tooltip = L.ZONE_ENABLE
elseif (checkbox:GetChecked()) and button == "LeftButton" and not EnableZoneEdit and not EnablePassengerEdit then
PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
GoGo_GlobalPrefMount(checkbox.spellID)
checkbox:SetCheckedTexture("Interface/Buttons/UI-CheckBox-Check")
checkbox.tooltip = L.GLOBAL_ENABLE
elseif (checkbox:GetChecked()) and button == "RightButton" and EnableZoneEdit then
PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
ZoneExcludeMount(checkbox.spellID, selectedZone)
checkbox:SetCheckedTexture("Interface/Buttons/UI-GROUPLOOT-PASS-DOWN")
checkbox.tooltip = L.ZONE_EXCLUDE
elseif (checkbox:GetChecked()) and button == "RightButton" and not EnableZoneEdit and not EnablePassengerEdit then
PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
GoGo_GlobalExcludeMount(checkbox.spellID)
checkbox:SetCheckedTexture("Interface/Buttons/UI-GROUPLOOT-PASS-DOWN")
checkbox.tooltip = L.GLOBAL_EXCLUDE
elseif not (checkbox:GetChecked()) and EnableZoneEdit then
PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
if ZoneMountList[selectedZone] and ZoneMountList[selectedZone]["Preferred"][checkbox.spellID] then
ZonePrefMount(checkbox.spellID, selectedZone)
end
if ZoneMountList[selectedZone] and ZoneMountList[selectedZone]["Excluded"][checkbox.spellID] then
ZoneExcludeMount(checkbox.spellID, selectedZone)
end
checkbox.tooltip = L.GLOBAL_CLEAR
elseif (checkbox:GetChecked()) and button == "LeftButton" and EnablePassengerEdit then
PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
GoGo_ExtraPassengerMounts(checkbox.spellID)
checkbox:SetCheckedTexture("Interface/Buttons/UI-CheckBox-Check")
checkbox.tooltip = L["Passenger"]
elseif not (checkbox:GetChecked()) and EnablePassengerEdit then
PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
GoGo_ExtraPassengerMounts(checkbox.spellID)
checkbox.tooltip = L.GLOBAL_CLEAR
elseif not (checkbox:GetChecked()) and not EnableZoneEdit then
PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
if GlobalPrefs[checkbox.spellID] then
GoGo_GlobalPrefMount(checkbox.spellID)
end
if GlobalExclude[checkbox.spellID] then
GoGo_GlobalExcludeMount(checkbox.spellID)
end
checkbox.tooltip = L.GLOBAL_CLEAR
end
end)
	local text = checkbox:CreateFontString(checkbox:GetName() .. "_Text", "OVERLAY", "GameFontNormal")
	checkbox.text = text
checkbox.text:ClearAllPoints()
checkbox.text:SetPoint("RIGHT", checkbox, "LEFT")
checkbox.text:SetText("Z:")
return checkbox
end
local function RefreshFromGoGoPrefs()
wipe(GlobalPrefs)
wipe(GlobalExclude)
wipe(ZoneMountList)
wipe(ExtraPassengerMounts)
if GoGo_Prefs.GlobalPrefMounts then
for i = 1, #GoGo_Prefs.GlobalPrefMounts do
GlobalPrefs[GoGo_Prefs.GlobalPrefMounts[i]] = true
end
end
if GoGo_Prefs.GlobalExclude then
for i = 1, #GoGo_Prefs.GlobalExclude do
GlobalExclude[GoGo_Prefs.GlobalExclude[i]] = true
end
end
if GoGo_Prefs.ExtraPassengerMounts then
for i = 1, #GoGo_Prefs.ExtraPassengerMounts do
ExtraPassengerMounts[GoGo_Prefs.ExtraPassengerMounts[i]] = true
end
end
if GoGo_Prefs.MapIDs then
for zone, data in pairs(GoGo_Prefs.MapIDs) do
ZoneMountList[zone] = {["Preferred"] = {}, ["Excluded"] = {}}
if data["Preferred"] then
for i = 1, #data["Preferred"] do
ZoneMountList[zone]["Preferred"][data["Preferred"][i]] = true
end
end
if data["Excluded"] then
for i = 1, #data["Excluded"] do
ZoneMountList[zone]["Excluded"][data["Excluded"][i]] = true
end
end
end
end
end
local function UpdateMountList_Checkboxes()
if not MountJournal or not MountJournal.ScrollBox then return end
local numMounts = C_MountJournal.GetNumMounts()
if numMounts < 1 then return end
MountJournal.ScrollBox:ForEachFrame(function(button, elementData)
local index = elementData and elementData.index
if not index then
if button.GGMM then button.GGMM:Hide() end
return
end
local _, spellID, _, _, _, _, _, _, _, _, isCollected = C_MountJournal.GetDisplayedMountInfo(index)
if not button.GGMM then
button.GGMM = init_button(button, tostring(button))
end
if isCollected and spellID then
button.GGMM.spellID = spellID
button.GGMM:SetChecked(false)
button.GGMM.tooltip = L.GLOBAL_CLEAR
if EnableZoneEdit then
button.GGMM.tooltip = L.ZONE_CLEAR
button.GGMM.text:SetText("Z:")
button.GGMM.text:Show()
ZoneMountList[selectedZone] = ZoneMountList[selectedZone] or {["Preferred"] = {}, ["Excluded"] = {}}
if ZoneMountList[selectedZone]["Preferred"][spellID] then
button.GGMM:SetCheckedTexture("Interface/Buttons/UI-CheckBox-Check")
button.GGMM:SetChecked(true)
button.GGMM.tooltip = L.ZONE_ENABLE
end
if ZoneMountList[selectedZone]["Excluded"][spellID] then
button.GGMM:SetCheckedTexture("Interface/Buttons/UI-GROUPLOOT-PASS-DOWN")
button.GGMM:SetChecked(true)
button.GGMM.tooltip = L.ZONE_EXCLUDE
end
elseif EnablePassengerEdit then
button.GGMM.text:SetText("P:")
button.GGMM.text:Show()
if ExtraPassengerMounts[spellID] then
button.GGMM:SetCheckedTexture("Interface/Buttons/UI-CheckBox-Check")
button.GGMM:SetChecked(true)
button.GGMM.tooltip = L["Passenger"]
end
else
button.GGMM.text:Hide()
if GlobalPrefs[spellID] then
button.GGMM:SetCheckedTexture("Interface/Buttons/UI-CheckBox-Check")
button.GGMM:SetChecked(true)
button.GGMM.tooltip = L.GLOBAL_ENABLE
end
if GlobalExclude[spellID] then
button.GGMM:SetCheckedTexture("Interface/Buttons/UI-GROUPLOOT-PASS-DOWN")
button.GGMM:SetChecked(true)
button.GGMM.tooltip = L.GLOBAL_EXCLUDE
end
end
button.GGMM:Show()
else
button.GGMM:Hide()
end
end)
local currentMapID = C_Map.GetBestMapForUnit("player")
if GGMM_ZONE_ALERT then
if EnableZoneEdit then
GGMM_ZONE_ALERT:SetText(GetLocale() == "ruRU" and "Режим выбора для зоны" or "Zone Based Settings")
elseif currentMapID and GoGo_Prefs.MapIDs[currentMapID] and (#GoGo_Prefs.MapIDs[currentMapID]["Preferred"] > 0 or #GoGo_Prefs.MapIDs[currentMapID]["Excluded"] > 0) then
GGMM_ZONE_ALERT:SetText(GetLocale() == "ruRU" and "В зоне заданы избранные" or "Zone has Favorite Overrides")
else
GGMM_ZONE_ALERT:SetText("")
end
end
end
function GoGoMount_Manager:UpdateCB()
UpdateMountList_Checkboxes()
end
function GoGoMount_Manager:SelectedZone()
return selectedZone
end
local function UpdateGoGoMountPrefs()
GoGo_Prefs.GlobalPrefMounts = {}
for id in pairs(GlobalPrefs) do
tinsert(GoGo_Prefs.GlobalPrefMounts, id)
end
GoGo_Prefs.GlobalExclude = {}
for id in pairs(GlobalExclude) do
tinsert(GoGo_Prefs.GlobalExclude, id)
end
GoGo_Prefs.ExtraPassengerMounts = {}
for id in pairs(ExtraPassengerMounts) do
tinsert(GoGo_Prefs.ExtraPassengerMounts, id)
end
GoGo_Prefs.MapIDs = {}
for zone, data in pairs(ZoneMountList) do
GoGo_Prefs.MapIDs[zone] = {["Preferred"] = {}, ["Excluded"] = {}}
for id in pairs(data["Preferred"]) do
tinsert(GoGo_Prefs.MapIDs[zone]["Preferred"], id)
end
for id in pairs(data["Excluded"]) do
tinsert(GoGo_Prefs.MapIDs[zone]["Excluded"], id)
end
end
end
function GoGoMount_Manager:UpdateGoGoMountPrefs()
UpdateGoGoMountPrefs()
end
-- Footer in Options Panel
local function GoGoMountManager_EnhanceOptionsPanel(panel)
	if not panel or panel.thugEnhanced then return end
	panel.thugEnhanced = true
	local isRu = (GetLocale() == "ruRU")

	-- Поджимаем внутренний контейнер вкладок AceConfigDialog над подвалом
	panel:HookScript("OnShow", function(self)
		C_Timer.After(0, function()
			if self.obj and self.obj.content then
				self.obj.content:ClearAllPoints()
				self.obj.content:SetPoint("TOPLEFT", self, "TOPLEFT", 10, -40)
				self.obj.content:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -10, 92)
			end
			for _, child in ipairs({ self:GetChildren() }) do
				if child ~= self and child.obj then
					child:ClearAllPoints()
					child:SetPoint("TOPLEFT", self, "TOPLEFT", 10, -40)
					child:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -10, 92)
				end
			end
		end)
	end)

	local footerText = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	footerText:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 16, 46)
	footerText:SetWidth(520)
	footerText:SetJustifyH("LEFT")
	footerText:SetText(isRu
		and "Нашли баг, есть идея или хотите оставить отзыв? Заходите на нашу страницу CurseForge — мы читаем каждый комментарий и регулярно обновляем аддоны!"
		or "Found a bug, have a feature request, or want to leave feedback? Visit our CurseForge page — we read every comment and keep our addons updated!")

	local cfProjectBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	cfProjectBtn:SetSize(150, 22)
	cfProjectBtn:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 16, 16)
	cfProjectBtn:SetText(isRu and "Страница аддона" or "Addon Page")
	cfProjectBtn:SetScript("OnClick", function()
		GoGoMountManager_ShowCopyPopup(
			isRu and "Нажмите Ctrl+C, чтобы скопировать ссылку:" or "Press Ctrl+C to copy the link:",
			"https://www.curseforge.com/wow/addons/gogomount-manager-reincarnated"
		)
	end)

	local cfStudioBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	cfStudioBtn:SetSize(165, 22)
	cfStudioBtn:SetPoint("LEFT", cfProjectBtn, "RIGHT", 8, 0)
	cfStudioBtn:SetText(isRu and "Все проекты студии" or "All Studio Projects")
	cfStudioBtn:SetScript("OnClick", function()
		GoGoMountManager_ShowCopyPopup(
			isRu and "Нажмите Ctrl+C, чтобы скопировать ссылку:" or "Press Ctrl+C to copy the link:",
			"https://www.curseforge.com/members/the_notorious_thug/projects"
		)
	end)

	local logo = CreateFrame("Frame", nil, panel)
	logo:SetSize(64, 64)
	logo:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -16, 14)

	local logoTex = logo:CreateTexture(nil, "ARTWORK")
	logoTex:SetAllPoints()
	logoTex:SetTexture(STUDIO_LOGO)

	logo:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
		GameTooltip:AddLine("|cffffd700The Notorious T.H.U.G. [R:ID]|r")
		GameTooltip:AddLine("|cff00ccffThe Notorious Tech Hustler of UI & Gear [R:ID]|r")
		GameTooltip:Show()
	end)
	logo:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
end



-- Ace based addon initialization
function GoGoMount_Manager:OnInitialize()
self.db = LibStub("AceDB-3.0"):New("GoGoMount_ManagerDB", defaults)
options.args.profiles = LibStub("AceDBOptions-3.0"):GetOptionsTable(self.db)
LibStub("AceConfig-3.0"):RegisterOptionsTable("GoGoMount_Manager", options)
LibStub("AceConfig-3.0"):RegisterOptionsTable("GoGoMount_Manager_Zone", zone_options)
self.optionsFrame, self.optionsCategoryID = LibStub("AceConfigDialog-3.0"):AddToBlizOptions("GoGoMount_Manager", "GoGoMount Manager")
GoGoMountManager_EnhanceOptionsPanel(self.optionsFrame)
self.db.RegisterCallback(self, "OnProfileChanged", "ChangeProfile")
self.db.RegisterCallback(self, "OnProfileCopied", "ChangeProfile")
self.db.RegisterCallback(self, "OnProfileReset", "ResetProfile")
self.db.RegisterCallback(self, "OnNewProfile", "ResetProfile")
local LibDualSpec = LibStub("LibDualSpec-1.0")
LibDualSpec:EnhanceDatabase(self.db, "GoGoMount_Manager")
LibDualSpec:EnhanceOptions(options.args.profiles, self.db)
-- Hooking GoGoMount functions
self:SecureHook("GoGo_GlobalExcludeMount", GoGo_GlobalExcludeMount_update)
self:SecureHook("GoGo_ExtraPassengerMounts", GoGo_PassengerMount_update)
self:SecureHook("GoGo_GlobalPrefMount", GoGo_GlobalPrefMount_update)
self:SecureHook("GoGo_ZoneExcludeMount", GoGo_ZoneExcludeMount_update)
self:SecureHook("GoGo_ZonePrefMount", GoGo_ZonePrefMount_update)
-- Slash command /ggmm
SLASH_GOGOMOUNTMANAGER1 = "/ggmm"
SlashCmdList["GOGOMOUNTMANAGER"] = function()
if Settings and Settings.OpenToCategory and self.optionsCategoryID then
Settings.OpenToCategory(self.optionsCategoryID)
elseif InterfaceOptionsFrame_OpenToCategory and self.optionsFrame then
InterfaceOptionsFrame_OpenToCategory(self.optionsFrame)
end
end
end
function GoGoMount_Manager:OnEnable()
GlobalPrefs = self.db.profile.GlobalPrefs or {}
GlobalExclude = self.db.profile.GlobalExclude or {}
ZoneMountList = self.db.profile.ZoneMountList or {}
ExtraPassengerMounts = self.db.profile.ExtraPassengerMounts or {}
GoGoMount_Manager:ToggleRandomizer(self.db.profile.ForceRandom)
GoGoMount_Manager:SyncPrefs()
-- Hooking MountJournal functions
LoadAddOn("Blizzard_Collections")
self:SecureHook("MountJournal_UpdateMountList", UpdateMountList_Checkboxes)
if MountJournal and MountJournal.ScrollBox then
MountJournal.ScrollBox:RegisterCallback("OnDataRangeChanged", UpdateMountList_Checkboxes, self)
end
GoGoMount_Manager:Build()
GoGoMount_Manager.JournalFilter:OnLogin()
GoGoMount_Manager.JournalFilter:LoadUI()
GoGoMount_Manager.JournalFilter:InitDropdown()
local ver = GetAddOnMetadata("GoGoMount_Manager", "Version") or ""
local isRu = (GetLocale() == "ruRU")
if isRu then
GoGoMountManager_ThugPrint("загружен, версия |cffffd700" .. ver .. "|r. Настройки: |cff00ccff/ggmm|r")
else
GoGoMountManager_ThugPrint("loaded, version |cffffd700" .. ver .. "|r. Settings: |cff00ccff/ggmm|r")
end
end
function GoGoMount_Manager:ResetProfile()
wipe(GoGoMount_Manager.db.profile)
GlobalPrefs = {}
GlobalExclude = {}
ZoneMountList = {}
ExtraPassengerMounts = {}
GoGoMount_Manager:SyncPrefs()
GoGoMount_Manager:UpdateCB()
end
function GoGoMount_Manager:ChangeProfile()
GlobalPrefs = self.db.profile.GlobalPrefs or {}
GlobalExclude = self.db.profile.GlobalExclude or {}
ZoneMountList = self.db.profile.ZoneMountList or {}
ExtraPassengerMounts = self.db.profile.ExtraPassengerMounts or {}
GoGoMount_Manager:SyncPrefs()
GoGoMount_Manager:UpdateCB()
end
function GoGoMount_Manager:SyncPrefs()
if GoGoMount_Manager.db.profile.init then
RefreshFromGoGoPrefs()
GoGoMount_Manager.db.profile.init = false
else
UpdateGoGoMountPrefs()
end
end
function GoGoMount_Manager:ClearGlobalFav()
GoGo_Prefs.GlobalPrefMounts = {}
RefreshFromGoGoPrefs()
UpdateMountList_Checkboxes()
end
function GoGoMount_Manager:ClearGlobalExclude()
GoGo_Prefs.GlobalExclude = {}
RefreshFromGoGoPrefs()
UpdateMountList_Checkboxes()
end
function GoGoMount_Manager:ClearZoneFavorites()
if selectedZone then
GoGo_Prefs.MapIDs[selectedZone] = {["Preferred"] = {}, ["Excluded"] = {}}
end
RefreshFromGoGoPrefs()
UpdateMountList_Checkboxes()
end
function GoGoMount_Manager:ClearAllZoneFavorites()
wipe(GoGo_Prefs.MapIDs)
RefreshFromGoGoPrefs()
UpdateMountList_Checkboxes()
end
-- Builds the menu frame for the Mount Journal
function GoGoMount_Manager:Build()
if not MountJournal then return end
local f = CreateFrame("Frame", "GoGoMountManager_ZoneMenu", MountJournal)
f:SetClampedToScreen(true)
f:SetSize(250, 160)
f:SetPoint("TOPLEFT", MountJournal, "TOPRIGHT")
f:SetPoint("BOTTOMLEFT", MountJournal, "BOTTOMRIGHT")
f:Hide()
f:EnableMouse(true)
f:SetFrameStrata("HIGH")
f:SetMovable(false)
f:SetToplevel(true)
f.border = f:CreateTexture()
f.border:SetAllPoints()
f.border:SetColorTexture(0, 0, 0, 1)
f.border:SetTexture([[Interface\Tooltips\UI-Tooltip-Background]])
f.border:SetDrawLayer("BORDER")
f.background = f:CreateTexture()
f.background:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
f.background:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 65, 1)
f.background:SetTexture("Interface\\PetBattles\\MountJournal-BG")
f.background:SetDrawLayer("ARTWORK")
local close_ = CreateFrame("Button", nil, f)
	close_:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
	close_:SetPushedTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
	close_:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD")
close_:SetSize(32, 32)
close_:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
close_:SetScript("OnClick", function(self)
self:GetParent():Hide()
self:GetParent().free = true
end)
f.close = close_
local content = CreateFrame("Frame", nil, f)
content:SetPoint("TOPLEFT", 15, -15)
content:SetPoint("BOTTOMRIGHT", -15, 15)
local widget = {
frame = f,
content = content,
type = "GGMMContainer"
}
widget["OnRelease"] = function(self)
self.status = nil
wipe(self.localstatus)
end
f:SetScript("OnShow", function()
local curMap = C_Map.GetBestMapForUnit("player")
selectedZone = curMap
if curMap then
local mapInfo = C_Map.GetMapInfo(curMap)
ZoneList = {[curMap] = mapInfo and mapInfo.name or tostring(curMap)}
else
ZoneList = {}
end
selectedCont = nil
EnableZoneEdit = false
LibStub("AceConfigDialog-3.0"):Open("GoGoMount_Manager_Zone", widget, "zoneoptions")
f:Show()
end)
f:SetScript("OnHide", function()
local curMap = C_Map.GetBestMapForUnit("player")
selectedZone = curMap
if curMap then
local mapInfo = C_Map.GetMapInfo(curMap)
ZoneList = {[curMap] = mapInfo and mapInfo.name or tostring(curMap)}
else
ZoneList = {}
end
selectedCont = nil
EnableZoneEdit = false
GoGoMount_Manager:UpdateCB()
f:Hide()
end)
LibStub("AceGUI-3.0"):RegisterAsContainer(widget)
	local mountButton = CreateFrame("Button", "GoGoMountManager_JournalButton", MountJournal)
	mountButton:SetSize(28, 28)
	mountButton:SetPoint("BOTTOMRIGHT", MountJournal, "BOTTOMRIGHT", -6, 4)

	local btnIcon = mountButton:CreateTexture(nil, "ARTWORK")
	btnIcon:SetAllPoints()
	btnIcon:SetTexture("Interface\\AddOns\\GoGoMount_Manager\\Media\\icon")

	local border = mountButton:CreateTexture(nil, "OVERLAY")
	border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
	border:SetBlendMode("ADD")
	border:SetVertexColor(1, 0.82, 0, 0.9)
	border:SetSize(48, 48)
	border:SetPoint("CENTER", mountButton, "CENTER", 0, 0)

	mountButton:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")

mountButton:SetScript("OnClick", function()
if IsShiftKeyDown() then
selectedZone = C_Map.GetBestMapForUnit("player")
EnableZoneEdit = not EnableZoneEdit
GoGoMount_Manager:UpdateCB()
else
if f:IsShown() then
f:Hide()
else
f:Show()
end
end
end)
mountButton:SetScript("OnEnter", function(self)
GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
GameTooltip:SetText(L.GOGOMOUNT_BUTTON_TOOLTIP, 1, 1, 1)
GameTooltip:Show()
end)
mountButton:SetScript("OnLeave", function()
GameTooltip:Hide()
end)
	local text = mountButton:CreateFontString("GGMM_ZONE_ALERT", "OVERLAY", "GameFontNormal")
	mountButton.text = text
mountButton.text:SetTextColor(1, 0, 0, 1)
mountButton.text:ClearAllPoints()
if MountJournalMountButton then
mountButton.text:SetPoint("LEFT", MountJournalMountButton, "RIGHT", 10, -3)
else
mountButton.text:SetPoint("RIGHT", mountButton, "LEFT", -8, 0)
end
mountButton.text:SetText("")
end
-- Randomizer: prevents repeating recently summoned mounts
function GoGoMount_Manager:ToggleRandomizer(toggle)
if toggle then
self:RawHook("GoGo_ChooseMount", "RandomizeMount", true)
else
self:Unhook("GoGo_ChooseMount")
end
end
local lastmount = ""
function GoGoMount_Manager:RandomizeMount()
local selectedMount = self.hooks.GoGo_ChooseMount()
if not selectedMount then return nil end
local poolSize = (GoGo_Variables and GoGo_Variables.FilteredMounts and #GoGo_Variables.FilteredMounts) or 1
local keepSize = math.min(GoGoMount_Manager.db.profile.HistorySize or 5, math.max(1, poolSize - 1))
if poolSize > 1 then
local counter = 0
while tContains(recentMounts, selectedMount) or selectedMount == lastmount do
selectedMount = self.hooks.GoGo_ChooseMount()
counter = counter + 1
if counter > keepSize + 2 then
break
end
end
end
table.insert(recentMounts, selectedMount)
while #recentMounts > keepSize do
table.remove(recentMounts, 1)
end
lastmount = selectedMount
return selectedMount
end