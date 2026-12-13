-- Fake raid for TEST mode:
-- { name, CLASS, health %, {hot icons}, dispel kind(s), threat %, crowd control icon }  (last four optional)
-- hot icon: a path, or { path, true } for a priority buff (gold frame, shown first)
-- dispel kind: "Curse", "Magic", "Disease", "Poison", or a list like {"Curse","Magic"}. {} = empty group.
-- Two-word names ("Firstname Lastname", the WoW Forever scheme) test the name cut.
local function I(n) return "Interface\\Icons\\" .. n end
local REJUV, REGROW = I("Spell_Nature_Rejuvenation"), I("Spell_Nature_ResistNature")
local LIFE, RENEW, SHIELD = I("INV_Misc_Herb_Felblossom"), I("Spell_Holy_Renew"), I("Spell_Holy_PowerWordShield")
local HOJ, SHEEP, FEAR = I("Spell_Holy_SealOfMight"), I("Spell_Nature_Polymorph"), I("Spell_Shadow_Possession")
local BOP, WALL = { I("Spell_Holy_SealOfProtection"), true }, { I("Ability_Warrior_ShieldWall"), true }
PKM_TestGroups = {
  { {"Me","DRUID",100,{REJUV}}, {"Tankbear","WARRIOR",45,{REJUV,REGROW,WALL,LIFE},{"Curse","Magic","Disease"},115}, {"Stabby","ROGUE",80,{BOP},"Curse",60,HOJ}, {"Frosty","MAGE",65,{RENEW},"Magic"}, {"Holymoly","PRIEST",90,{REJUV,RENEW},"Disease"} },
  { {"Moo","SHAMAN",70,{},nil,nil,SHEEP}, {"Zappy","WARLOCK",30,{REJUV,REGROW,LIFE,RENEW,SHIELD},"Disease",85}, {"Pewpew","HUNTER",55,{REJUV},"Poison"}, {"Shiny","PALADIN",55,{},{"Magic","Disease"}}, {"Bonk","WARRIOR",85} },
  { {"Aldric Stormvale","PALADIN",40,{RENEW,SHIELD},"Magic",100}, {"Brannoc","WARRIOR",95,{},nil,55}, {"Celestine Moonwhisper","PRIEST",50,{REJUV},{"Curse"}}, {"Dreg","HUNTER",15,{REGROW},"Poison",nil,FEAR}, {"Elowen","MAGE",88} },
  { {"Leafy","DRUID",60}, {"Sneaky","ROGUE",20,{},{"Poison","Disease"},30}, {"Smite","PRIEST",75}, {"Thornwick Ashby","WARLOCK",35,{REJUV,LIFE},"Curse",78}, {"Grubb","SHAMAN",100,{},nil,40} },
}
