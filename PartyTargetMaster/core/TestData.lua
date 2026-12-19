-- Party Target Master: core app / TestData: the sample raid for TEST RAID (groups, pets, who casts each HoT)
-- Fake raid for TEST mode:
-- { name, CLASS, health %, {hot icons}, dispel kind(s), threat %, crowd control icon, role, mana %, out of range }
-- (everything after health optional; role "TANK" shows the shield, "HEALER" the cross and the mana strip)
-- hot icon: a path, or { path, true } for a priority buff (gold frame, shown first)
-- dispel kind: "Curse", "Magic", "Disease", "Poison", or a list like {"Curse","Magic"}. {} = empty group.
-- Two-word names ("Firstname Lastname", the WoW Forever scheme) test the name cut.
local function I(n) return "Interface\\Icons\\" .. n end
local REJUV, REGROW = I("Spell_Nature_Rejuvenation"), I("Spell_Nature_ResistNature")
local LIFE, RENEW, SHIELD = I("INV_Misc_Herb_Felblossom"), I("Spell_Holy_Renew"), I("Spell_Holy_PowerWordShield")
local HOJ, SHEEP, FEAR = I("Spell_Holy_SealOfMight"), I("Spell_Nature_Polymorph"), I("Spell_Shadow_Possession")
local BOP, WALL = { I("Spell_Holy_SealOfProtection"), true }, { I("Ability_Warrior_ShieldWall"), true }
-- who casts each test HoT: with HoTs on MINE, TEST shows only the ones your own class casts
local HOT_CLASS = { [REJUV] = "DRUID", [REGROW] = "DRUID", [LIFE] = "DRUID", [RENEW] = "PRIEST", [SHIELD] = "PRIEST",
  [BOP[1]] = "PALADIN", [WALL[1]] = "WARRIOR" }
PTM_TestGroups = {
  { {"Me","DRUID",100,{REJUV},nil,nil,nil,"HEALER",85}, {"Tankbear","WARRIOR",45,{REJUV,REGROW,WALL,LIFE},{"Curse","Magic","Disease"},115,nil,"TANK"}, {"Stabby","ROGUE",80,{BOP},"Curse",60,HOJ}, {"Bowie","HUNTER",65,{RENEW},"Magic",nil,nil,nil,nil,true}, {"Holymoly","PRIEST",90,{REJUV,RENEW},"Disease",nil,nil,"HEALER",35} },
  { {"Moo","SHAMAN",70,{},nil,nil,SHEEP,"HEALER",60}, {"Zappy","WARLOCK",30,{REJUV,REGROW,LIFE,RENEW,SHIELD},"Disease",85}, {"Pewpew","HUNTER",55,{REJUV},"Poison"}, {"Shiny","PALADIN",55,{},{"Magic","Disease"}}, {"Bonk","WARRIOR",85} },
  { {"Aldric Stormvale","PALADIN",40,{{I("Spell_Holy_Restoration"),true},RENEW,SHIELD},"Magic",100,nil,"TANK"}, {"Brannoc","WARRIOR",95,{},nil,55}, {"Celestine Moonwhisper","PRIEST",50,{REJUV},{"Curse"},nil,nil,"HEALER",80}, {"Dreg","HUNTER",15,{REGROW},"Poison",nil,FEAR}, {"Elowen","MAGE",88,nil,nil,nil,nil,nil,nil,true} },
  { {"Leafy","DRUID",60,nil,nil,nil,nil,"HEALER",15}, {"Sneaky","ROGUE",20,{},{"Poison","Disease"},30}, {"Smite","PRIEST",75}, {"Thornwick Ashby","WARLOCK",35,{REJUV,LIFE},"Curse",78}, {"Grubb","SHAMAN",100,{},nil,40} },
}
PTM_TestGroups.hotClass = HOT_CLASS
-- pets: [group][member spot] = { name, health %, out of range } (shown under the group, packed, when Pets is on)
PTM_TestGroups.pets = {
  [1] = { [4] = { "Fang", 70 } }, -- the group TEST starts on has a pet too
  [2] = { [2] = { "Imp", 80 }, [3] = { "Wolf", 55 } },
  [3] = { [4] = { "Cat", 35, true } },
  [4] = { [4] = { "Voidwalker", 60 } },
}
