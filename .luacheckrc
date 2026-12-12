std = "lua51"
max_line_length = false
ignore = { "542" } -- empty if branch: used on purpose for readable "do nothing in this case"

-- Our own globals
globals = { "PKM_DB", "PKM_TestGroups", "PKM_Show", "PKM_Changed", "PKM_BoxMove", "PKM_Timers", "PKM_Rebuild", "PKM_BindRow", "PKM_StampText", "SLASH_PKM1", "SlashCmdList", "UISpecialFrames", "ClickCastFrames" }

-- WoW API we read. Add names here as the addon uses them; a typo'd API name then shows up as a warning.
read_globals = {
  "C_UnitAuras", "ClearOverrideBindings", "CreateFrame", "GameTooltip", "GetNumGroupMembers",
  "GetNumSubgroupMembers", "GetRaidRosterInfo", "Grid2Frame", "InCombatLockdown", "IsAltKeyDown",
  "IsControlKeyDown", "IsInRaid", "IsShiftKeyDown", "Minimap", "RAID_CLASS_COLORS",
  "SecureHandlerSetFrameRef", "SetOverrideBindingClick", "UIParent", "UnitBuff", "UnitClass",
  "UnitDebuff", "UnitExists", "UnitHealth", "UnitHealthMax", "UnitIsUnit", "UnitName",
  "UnitThreatSituation", "GetMacroIndexByName", "GetNumMacros", "CreateMacro", "PickupMacro",
  "MAX_ACCOUNT_MACROS", "MAX_CHARACTER_MACROS", "UnitHealthPercent", "UnitHealthMissing", "C_CurveUtil", "C_AddOns", "GetAddOnMetadata", "IsMouseButtonDown", "GetTime", "STANDARD_TEXT_FONT", "ChatFontNormal", "UnitCanAttack", "wipe", "C_Secrets", "Enum", "CreateColor", "AnchorUtil", "C_Spell", "GetSpellInfo", "GameTooltip_SetDefaultAnchor", "issecretvalue", "tinsert",
}
