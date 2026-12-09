-- Fake raid for TEST mode:
-- { name, CLASS, health %, {hot icons}, dispel kind(s), threat 0-3 }  (last three optional)
-- dispel kind: "Curse", "Magic", "Disease", "Poison", or a list like {"Curse","Magic"}. {} = empty group.
local function I(n) return "Interface\\Icons\\" .. n end
local REJUV, REGROW = I("Spell_Nature_Rejuvenation"), I("Spell_Nature_ResistNature")
local LIFE, RENEW, SHIELD = I("INV_Misc_Herb_Felblossom"), I("Spell_Holy_Renew"), I("Spell_Holy_PowerWordShield")
PKM_TestGroups = {
  { {"Me","DRUID",100,{REJUV}}, {"Tankbear","WARRIOR",45,{REJUV,REGROW,LIFE,SHIELD},{"Curse","Magic","Disease"},3}, {"Stabby","ROGUE",80,{},"Curse",1}, {"Frosty","MAGE",65,{RENEW},"Magic"}, {"Holymoly","PRIEST",90,{REJUV,RENEW},"Disease"} },
  { {"Moo","SHAMAN",70}, {"Zappy","WARLOCK",30,{REJUV,REGROW,LIFE,RENEW,SHIELD},"Disease",2}, {"Pewpew","HUNTER",100,{},"Poison"}, {"Shiny","PALADIN",55,{},{"Magic","Disease"}}, {"Bonk","WARRIOR",85} },
  {},
  { {"Leafy","DRUID",60}, {"Sneaky","ROGUE",20,{},{"Poison","Disease"},1}, {"Smite","PRIEST",75} },
}
