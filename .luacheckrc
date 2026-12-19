std = "lua51"
max_line_length = false
ignore = { "542" } -- empty if branch: used on purpose for readable "do nothing in this case"

-- Our own globals
globals = { "PTM_DB", "PTM_CharDB", "PTM_TestGroups", "SLASH_PTM1", "SlashCmdList", "UISpecialFrames", "ClickCastFrames" } -- the only real globals; everything else lives in the addon table (ns)

-- WoW API we read. Add names here as the addon uses them; a typo'd API name then shows up as a warning.
read_globals = {
  "C_Timer", "UNKNOWNOBJECT", "UnitGroupRolesAssigned", "UnitPower", "UnitPowerMax", "GetMacroInfo", "AbbreviateNumbers", "GetCursorPosition", "UnitIsVisible",
  "UnregisterUnitWatch", "PartyFrame", "CompactPartyFrame", "CompactRaidFrameManager", "CompactRaidFrameContainer",
  "CompactRaidFrameManager_UpdateShown", "hooksecurefunc", "RegisterUnitWatch", "SecureHandlerWrapScript",
  "SecureHandlerExecute", "C_CVar", "ReloadUI",
  "C_Seasons", "UnitIsDeadOrGhost", "UnitGUID", "CombatLogGetCurrentEventInfo", "GetSpellBonusHealing", "IsPlayerSpell",
  "IsSpellKnown", "GetSpellDescription", "UnitGetIncomingHeals", "UnitGetTotalAbsorbs",
  "CreateUnitHealPredictionCalculator", "UnitGetDetailedHealPrediction", "C_StringUtil", "UnitDetailedThreatSituation", "GetBuildInfo", "WOW_PROJECT_ID", "WOW_PROJECT_MAINLINE", "WOW_PROJECT_CLASSIC",
  "WOW_PROJECT_BURNING_CRUSADE_CLASSIC", "WOW_PROJECT_WRATH_CLASSIC", "WOW_PROJECT_CATACLYSM_CLASSIC",
  "WOW_PROJECT_MISTS_CLASSIC", "C_UnitAuras", "ClearOverrideBindings", "CreateFrame", "GameTooltip", "GetNumGroupMembers",
  "GetNumSubgroupMembers", "GetRaidRosterInfo", "Grid2Frame", "InCombatLockdown", "IsAltKeyDown",
  "IsControlKeyDown", "IsInRaid", "IsShiftKeyDown", "Minimap", "RAID_CLASS_COLORS",
  "SecureHandlerSetFrameRef", "SetOverrideBindingClick", "UIParent", "UnitBuff", "UnitClass",
  "UnitDebuff", "UnitExists", "UnitHealth", "UnitHealthMax", "UnitIsUnit", "UnitName",
  "UnitThreatSituation", "GetMacroIndexByName", "GetNumMacros", "CreateMacro", "DeleteMacro", "PickupMacro", "EditMacro",
  "MAX_ACCOUNT_MACROS", "MAX_CHARACTER_MACROS", "UnitHealthPercent", "UnitHealthMissing", "CurveConstants", "C_CurveUtil", "C_AddOns", "GetAddOnMetadata", "IsMouseButtonDown", "GetTime", "STANDARD_TEXT_FONT", "ChatFontNormal", "UnitCanAttack", "wipe", "C_Secrets", "Enum", "CreateColor", "AnchorUtil", "C_Spell", "GetSpellInfo", "GameTooltip_SetDefaultAnchor", "issecretvalue", "tinsert", "UnitInRange", "IsInGroup", "UnitIsConnected", "GetBindingAction", "GetBindingName", "IsSpellInRange", "debugprofilestop",
  "RegisterAttributeDriver", "SecureCmdOptionParse", "EventRegistry", "EditModeManagerFrame", "EnumerateFrames", "GetMouseFoci", "GetActionInfo", "GetBindingKey", "TotemFrame", "PlayerFrame", "PetFrame", "PetFrameHappiness",
}
