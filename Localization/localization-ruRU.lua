if GetLocale() ~= "ruRU" then return end

local L = LibStub("AceLocale-3.0"):NewLocale("GoGoMount_Manager", "ruRU")
if not L then return end

L["CLEAR_ALL_ZONES"] = "Очистить настройки всех зон"
L["CLEAR_GLOBAL_EXCLUDES"] = "Очистить все глобальные исключения"
L["CLEAR_GLOBAL_FAVORITES"] = "Очистить все глобальные избранные"
L["CLEAR_SELECTED_ZONE"] = "Очистить настройки выбранной зоны"
L["COPY_PROFILE"] = "Скопировать глобальные из профиля в зону"
L["ENABLE_PASSENGER_SETTINGS"] = "Включить выбор пассажирского транспорта"
L["ENABLE_ZONE_SETTINGS"] = "Включить настройку для конкретной зоны"
L["Flying"] = "Летающие"
L["GLOBAL_CLEAR"] = [=[ЛКМ: Добавить в избранные (Глобально)
ПКМ: Исключить транспорт (Глобально)]=]
L["GLOBAL_ENABLE"] = "Избранный транспорт (Глобально)"
L["GLOBAL_EXCLUDE"] = "Исключённый транспорт (Глобально)"
L["GLOBAL_HELPERS_HEADER"] = "Глобальные действия"
L["GOGOMOUNT_BUTTON_TOOLTIP"] = [=[Меню управления GoGoMount Manager [GGMM]
Shift+ЛКМ: Режим избранного для текущей зоны]=]
L["Ground"] = "Наземные"
L["Hidden"] = "Скрытые"
L["Only usable"] = "Только доступные"
L["Preferred Mounts"] = "Избранные в GoGoMount"
L["Passenger"] = "Пассажирские"
L["PASSENGER_HEADER"] = "Пассажирский транспорт"
L["Reset filters"] = "Сбросить фильтры"
L["Transform"] = "Превращения"
L["Underwater"] = "Подводные"
L["Water Walking"] = "Хождение по воде"
L["ZONE_CLEAR"] = [=[ЛКМ: Избранный транспорт для зоны
ПКМ: Исключить транспорт в этой зоне]=]
L["ZONE_ENABLE"] = "Избранный транспорт для зоны"
L["ZONE_EXCLUDE"] = "Исключённый транспорт для зоны"
L["ZONE_HELPERS_HEADER"] = "Действия для зон"
L["ZONE_SETTINGS_HEADER"] = "Настройки по зонам"

-- Settings Panel & Tooltips
L["SETTINGS_TAB_NAME"] = "Настройки"
L["FORCE_RANDOM_NAME"] = "Не повторять недавно призванный транспорт"
L["FORCE_RANDOM_DESC"] = "Если включено, GoGoMount Manager запоминает недавно призванный транспорт и старается каждый раз выбирать другой маунт из вашего списка."
L["HISTORY_SIZE_NAME"] = "Размер истории повторов"
L["HISTORY_SIZE_DESC"] = "Задаёт количество последних призванных маунтов (от 1 до 5), которые запоминаются и не повторяются подряд при случайном выборе. Если доступных маунтов меньше, лимит подстраивается автоматически."
L["OPEN_JOURNAL_BTN"] = "Открыть Журнал транспорта"
L["OPEN_JOURNAL_DESC"] = "Открывает Журнал транспорта, где можно отмечать глобальных, зональных и пассажирских маунтов."
