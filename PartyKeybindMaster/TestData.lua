-- Fake raid for TEST mode:
-- { name, CLASS, health %, {hot icons}, dispel kind(s), threat % }  (last three optional)
-- hot icon: a path, or { path, true } for a priority buff (gold frame, shown first)
-- dispel kind: "Curse", "Magic", "Disease", "Poison", or a list like {"Curse","Magic"}. {} = empty group.
local function I(n) return "Interface\\Icons\\" .. n end
local REJUV, REGROW = I("Spell_Nature_Rejuvenation"), I("Spell_Nature_ResistNature")
local LIFE, RENEW, SHIELD = I("INV_Misc_Herb_Felblossom"), I("Spell_Holy_Renew"), I("Spell_Holy_PowerWordShield")
local BOP, WALL = { I("Spell_Holy_SealOfProtection"), true }, { I("Ability_Warrior_ShieldWall"), true }
PKM_TestGroups = {
  { {"Me","DRUID",100,{REJUV}}, {"Tankbear","WARRIOR",45,{REJUV,REGROW,WALL,LIFE},{"Curse","Magic","Disease"},115}, {"Stabby","ROGUE",80,{BOP},"Curse",60}, {"Frosty","MAGE",65,{RENEW},"Magic"}, {"Holymoly","PRIEST",90,{REJUV,RENEW},"Disease"} },
  { {"Moo","SHAMAN",70}, {"Zappy","WARLOCK",30,{REJUV,REGROW,LIFE,RENEW,SHIELD},"Disease",85}, {"Pewpew","HUNTER",100,{},"Poison"}, {"Shiny","PALADIN",55,{},{"Magic","Disease"}}, {"Bonk","WARRIOR",85} },
  {},
  { {"Leafy","DRUID",60}, {"Sneaky","ROGUE",20,{},{"Poison","Disease"},30}, {"Smite","PRIEST",75} },
}
