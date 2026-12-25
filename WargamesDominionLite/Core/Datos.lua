if WargamesDominionLite.reposo then return end --[[ Wargames Dominion 2 - Core/Datos.lua
     Datos de fábrica: categorías de tareas, tareas por defecto (con la clase que las puede hacer y una
     explicación sencilla), reglas y mecánicas de ejemplo y los jefes de las bandas de WotLK para los planes.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local D = ns.D

local I = "Interface\\Icons\\"

-- Categorías de la Mesa de mando (orden de las pestañas del paso 2)
D.CATS = {
  { key = "roles", name = "Roles", icon = I .. "Ability_Warrior_DefensiveStance", desc = "Quién tanquea, quién cura y quién hace las tareas especiales del combate." },
  { key = "habilidades", name = "Habilidades", icon = I .. "Ability_Shaman_Heroism", desc = "Hechizos importantes que alguien tiene que usar en el momento justo." },
  { key = "bufos", name = "Bufos", icon = I .. "Spell_Magic_GreaterBlessingofKings", desc = "Mejoras que se ponen a toda la banda antes del combate." },
  { key = "auras", name = "Auras y tótems", icon = I .. "Spell_Holy_DevotionAura", desc = "Auras de paladín y tótems de chamán que la banda necesita." },
  { key = "mecanicas", name = "Mecánicas", icon = I .. "Spell_Shadow_Teleport", desc = "Trabajos de un jefe concreto: pararse en un sitio, interrumpir, llevarse un añadido..." },
}

-- class: clases que pueden hacerla (para «Sugerir»); role: rol que se prefiere; spell: id para el enlace.
local DEF = {
  roles = {
    { name = "Tanque principal", icon = I .. "Ability_Warrior_DefensiveStance", role = "T", class = "WARRIOR PALADIN DEATHKNIGHT DRUID", desc = "Aguanta al jefe de cara." },
    { name = "Segundo tanque", icon = I .. "Ability_Warrior_OffensiveStance", role = "T", class = "WARRIOR PALADIN DEATHKNIGHT DRUID", desc = "Recoge añadidos y cambia con el principal." },
    { name = "Sanador del tanque", icon = I .. "Spell_Holy_HolyBolt", role = "H", class = "PALADIN PRIEST DRUID SHAMAN", desc = "Cura sobre todo al tanque principal." },
    { name = "Sanador del segundo tanque", icon = I .. "Spell_Holy_FlashHeal", role = "H", class = "PALADIN PRIEST DRUID SHAMAN", desc = "Cura al segundo tanque." },
    { name = "Sanador de banda 1", icon = I .. "Spell_Holy_PrayerOfHealing02", role = "H", class = "PRIEST DRUID SHAMAN PALADIN", desc = "Cura a toda la banda." },
    { name = "Sanador de banda 2", icon = I .. "Spell_Nature_HealingWaveGreater", role = "H", class = "PRIEST DRUID SHAMAN PALADIN", desc = "Cura a toda la banda." },
    { name = "Sanador de banda 3", icon = I .. "Spell_Nature_Rejuvenation", role = "H", class = "PRIEST DRUID SHAMAN PALADIN", desc = "Cura a toda la banda." },
    { name = "Interruptor", icon = I .. "Ability_Kick", role = "D", class = "ROGUE WARRIOR SHAMAN DEATHKNIGHT MAGE", desc = "Corta los hechizos peligrosos del enemigo." },
  },
  habilidades = {
    { name = "Heroísmo / Ansia de sangre", icon = I .. "Ability_Shaman_Heroism", spell = 32182, class = "SHAMAN", desc = "Más velocidad para toda la banda. Se usa una vez por combate." },
    { name = "Redirección", icon = I .. "Ability_Hunter_Misdirection", spell = 34477, class = "HUNTER", desc = "Pasa la amenaza del cazador al tanque al empezar." },
    { name = "Secretos del oficio", icon = I .. "Ability_Rogue_TricksOftheTrade", spell = 57934, class = "ROGUE", desc = "Pasa la amenaza del pícaro al tanque." },
    { name = "Mano de protección", icon = I .. "Spell_Holy_SealOfProtection", spell = 10278, class = "PALADIN", desc = "Salva a un compañero de los golpes físicos." },
    { name = "Mano de sacrificio", icon = I .. "Spell_Holy_SealOfSacrifice", spell = 6940, class = "PALADIN", desc = "El paladín recibe parte del daño de otro." },
    { name = "Maestría en auras", icon = I .. "Spell_Holy_AuraMastery", spell = 31821, class = "PALADIN", desc = "Protege a la banda contra un golpe mágico fuerte." },
    { name = "Supresión de dolor", icon = I .. "Spell_Holy_PainSupression", spell = 33206, class = "PRIEST", desc = "Reduce mucho el daño que recibe el tanque." },
    { name = "Espíritu guardián", icon = I .. "Spell_Holy_GuardianSpirit", spell = 47788, class = "PRIEST", desc = "Evita que el tanque muera." },
    { name = "Himno de esperanza", icon = I .. "Spell_Holy_SymbolOfHope", spell = 64901, class = "PRIEST", desc = "Devuelve maná a los sanadores." },
    { name = "Tótem de marea de maná", icon = I .. "Spell_Frost_SummonWaterElemental", spell = 16190, class = "SHAMAN", desc = "Devuelve maná al grupo del chamán." },
    { name = "Estimular", icon = I .. "Spell_Nature_Lightning", spell = 29166, class = "DRUID", desc = "Da maná a un sanador." },
    { name = "Renacer", icon = I .. "Spell_Nature_Reincarnation", spell = 48477, class = "DRUID", desc = "Levanta a un compañero en pleno combate." },
    { name = "Piedra de alma", icon = I .. "Spell_Shadow_SoulGem", spell = 47884, class = "WARLOCK", desc = "Permite a un sanador levantarse si muere." },
    { name = "Ritual de invocación", icon = I .. "Spell_Shadow_Twilight", spell = 698, class = "WARLOCK", desc = "Trae a los que faltan." },
    { name = "Ritual de almas", icon = I .. "Spell_Shadow_Shadesofdarkness", spell = 58887, class = "WARLOCK", desc = "Pone piedras de salud para todos." },
    { name = "Mesa de refrigerio", icon = I .. "Spell_Arcane_MassDispel", spell = 58659, class = "MAGE", desc = "Comida y agua para la banda." },
    { name = "Disipación en masa", icon = I .. "Spell_Arcane_MassDispel", spell = 32375, class = "PRIEST", desc = "Quita efectos mágicos en un área." },
  },
  bufos = {
    { name = "Bendición de reyes", icon = I .. "Spell_Magic_GreaterBlessingofKings", spell = 25898, class = "PALADIN", desc = "Más estadísticas para todos." },
    { name = "Bendición de poderío", icon = I .. "Spell_Holy_GreaterBlessingofKings", spell = 48934, class = "PALADIN", desc = "Más poder de ataque." },
    { name = "Bendición de sabiduría", icon = I .. "Spell_Holy_GreaterBlessingofWisdom", spell = 48938, class = "PALADIN", desc = "Más maná para lanzadores." },
    { name = "Bendición de salvaguardia", icon = I .. "Spell_Holy_GreaterBlessingofSanctuary", spell = 25899, class = "PALADIN", desc = "Menos daño recibido para tanques." },
    { name = "Don de lo salvaje", icon = I .. "Spell_Nature_Regeneration", spell = 48470, class = "DRUID", desc = "Más estadísticas y armadura." },
    { name = "Entereza", icon = I .. "Spell_Holy_PrayerOfFortitude", spell = 48162, class = "PRIEST", desc = "Más aguante (vida)." },
    { name = "Espíritu divino", icon = I .. "Spell_Holy_PrayerofSpirit", spell = 48074, class = "PRIEST", desc = "Más espíritu." },
    { name = "Protección contra las sombras", icon = I .. "Spell_Holy_PrayerofShadowProtection", spell = 48170, class = "PRIEST", desc = "Resistencia a las sombras." },
    { name = "Intelecto arcano", icon = I .. "Spell_Holy_ArcaneIntellect", spell = 43002, class = "MAGE", desc = "Más intelecto." },
    { name = "Grito de batalla", icon = I .. "Ability_Warrior_BattleShout", spell = 47436, class = "WARRIOR", desc = "Más poder de ataque." },
    { name = "Grito de mando", icon = I .. "Ability_Warrior_RallyingCry", spell = 47440, class = "WARRIOR", desc = "Más vida para la banda." },
    { name = "Cuerno de invierno", icon = I .. "INV_Misc_Horn_02", spell = 57623, class = "DEATHKNIGHT", desc = "Más fuerza y agilidad." },
  },
  auras = {
    { name = "Aura de devoción", icon = I .. "Spell_Holy_DevotionAura", spell = 48942, class = "PALADIN", desc = "Más armadura." },
    { name = "Aura de reprensión", icon = I .. "Spell_Holy_AuraOfLight", spell = 54043, class = "PALADIN", desc = "Daño a quien golpea." },
    { name = "Aura de concentración", icon = I .. "Spell_Holy_MindSooth", spell = 19746, class = "PALADIN", desc = "Lanzar hechizos sin ser interrumpido." },
    { name = "Aura de resistencia a la escarcha", icon = I .. "Spell_Frost_WizardMark", spell = 48945, class = "PALADIN", desc = "Resistencia a la escarcha." },
    { name = "Aura de resistencia a las sombras", icon = I .. "Spell_Shadow_SealOfKings", spell = 48943, class = "PALADIN", desc = "Resistencia a las sombras." },
    { name = "Aura de resistencia al fuego", icon = I .. "Spell_Fire_SealOfFire", spell = 48947, class = "PALADIN", desc = "Resistencia al fuego." },
    { name = "Tótem de cólera", icon = I .. "Spell_Fire_TotemOfWrath", spell = 57722, class = "SHAMAN", desc = "Más poder con hechizos." },
    { name = "Tótem viento furioso", icon = I .. "Spell_Nature_Windfury", spell = 8512, class = "SHAMAN", desc = "Más velocidad de ataque." },
    { name = "Tótem de fuerza de la tierra", icon = I .. "Spell_Nature_EarthBindTotem", spell = 58643, class = "SHAMAN", desc = "Más fuerza y agilidad." },
    { name = "Tótem de resistencia a la naturaleza", icon = I .. "Spell_Nature_NatureResistanceTotem", spell = 58749, class = "SHAMAN", desc = "Resistencia a la naturaleza." },
  },
  mecanicas = {
    { name = "Llevar los añadidos", icon = I .. "Ability_Warrior_Challange", role = "T", desc = "Recoge a los esbirros y los aleja de la banda." },
    { name = "Interrumpir al jefe", icon = I .. "Ability_Kick", role = "D", class = "ROGUE WARRIOR SHAMAN DEATHKNIGHT MAGE", desc = "Corta el hechizo peligroso cada vez que lo lance." },
    { name = "Quitar maldiciones", icon = I .. "Spell_Nature_RemoveCurse", class = "MAGE DRUID", desc = "Limpia las maldiciones de los compañeros." },
    { name = "Disipar magia", icon = I .. "Spell_Holy_DispelMagic", class = "PRIEST PALADIN", desc = "Quita los efectos mágicos dañinos." },
    { name = "Ocupar un sitio", icon = I .. "Spell_Shadow_Teleport", role = "D", desc = "Ejemplo: cámbialo por la mecánica de tu jefe." },
  },
}
D.DEFAULT_LISTS = DEF

D.DEFAULT_RULES = {
  { title = "Puntualidad", icon = I .. "INV_Misc_PocketWatch_01", text = "Llega a la hora con frascos, comida y reparado." },
  { title = "Botín", icon = I .. "INV_Misc_Coin_02", text = "Tira MAIN solo por tu especialización principal. DUAL por la segunda. Un objeto principal por banda." },
  { title = "Comportamiento", icon = I .. "Ability_Warrior_RallyingCry", text = "Respeto a todos. Nada de tirar el jefe ni salir sin avisar." },
}

-- Jefes de WotLK para los planes por jefe (nombres en español del cliente)
D.BOSSES = {
  { "Ciudadela de la Corona de Hielo", { "Lord Tuétano", "Lady Susurramuerte", "Batalla de los cañoneros", "Libramorte Colmillosauro", "Panzachancro", "Carapútrea", "Profesor Putricidio", "Consejo de Príncipes de Sangre", "Reina de sangre Lana'thel", "Valithria Caminasueños", "Sindragosa", "El Rey Exánime" } },
  { "El Sagrario Rubí", { "Baltharus el Cantaguerra", "Saviana Furia Ardiente", "General Zarithrian", "Halion" } },
  { "Prueba del Cruzado", { "Bestias de Rasganorte", "Lord Jaraxxus", "Campeones de facción", "Gemelas Val'kyr", "Anub'arak" } },
  { "Ulduar", { "Leviatán de llamas", "Ignis, Maestro de la Caldera", "Razorscale", "Desarmador XA-002", "La Asamblea de Hierro", "Kologarn", "Auriaya", "Hodir", "Thorim", "Freya", "Mimiron", "General Vezax", "Yogg-Saron", "Algalon el Observador" } },
  { "Naxxramas", { "Anub'Rekhan", "Gran Viuda Faerlina", "Maexxna", "Noth el Pesteador", "Heigan el Impuro", "Loatheb", "Instructor Razuvious", "Gothik el Cosechador", "Los Cuatro Jinetes", "Remendejo", "Grobbulus", "Gluth", "Thaddius", "Sapphiron", "Kel'Thuzad" } },
  { "Otras", { "Sartharion", "Malygos", "Onyxia", "Archavon el Vigía de Piedra", "Emalon el Vigía de la Tormenta", "Koralon el Vigía de las Llamas", "Toravon el Vigía de Hielo" } },
}

-- Copias para sembrar la lista del usuario
local function copy(t)
  if type(t) ~= "table" then return t end
  local o = {}
  for k, v in pairs(t) do o[k] = copy(v) end
  return o
end
D.Copy = copy

local nextId = 0
function D:NewId()
  nextId = nextId + 1
  return ("%x%04x"):format(time() % 0xfffff, nextId)
end

D:OnLoad(function()
  local db = D.db
  if not db.lists then
    db.lists = {}
    for _, c in ipairs(D.CATS) do
      db.lists[c.key] = {}
      for _, it in ipairs(DEF[c.key] or {}) do
        local x = copy(it); x.id = D:NewId()
        table.insert(db.lists[c.key], x)
      end
    end
  end
  for _, c in ipairs(D.CATS) do db.lists[c.key] = db.lists[c.key] or {} end
  if not db.rules then db.rules = copy(D.DEFAULT_RULES) end
  db.plans.General = db.plans.General or {}
end)

--- Tarea por id en cualquier categoría.
function D:FindItem(id)
  for _, c in ipairs(self.CATS) do
    for _, it in ipairs(self.db.lists[c.key]) do if it.id == id then return it, c.key end end
  end
end
function D:FindItemByName(name)
  name = (name or ""):lower()
  for _, c in ipairs(self.CATS) do
    for _, it in ipairs(self.db.lists[c.key]) do if it.name:lower() == name then return it, c.key end end
  end
end
function D:ItemLink(it) return it.spell and GetSpellLink(it.spell) or it.name end
function D:ClassNames(list)
  if not list or list == "" then return nil end
  local out = {}
  for cl in list:gmatch("%S+") do out[#out + 1] = self:ClassColor(cl) .. ((LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[cl]) or cl) .. "|r" end
  return table.concat(out, ", ")
end

-- Criaturas de cada encuentro (id del juego), para reconocerlo en cualquier idioma.
--   { ids }, any = basta con que muera una · last = la que cierra el combate · alive = el jefe no muere (se rinde o se cura)
D.NPC = {
  ["Lord Tuétano"] = { 36612 }, ["Lady Susurramuerte"] = { 36855 }, ["Batalla de los cañoneros"] = { 36948, 36939, alive = true },
  ["Libramorte Colmillosauro"] = { 37813 }, ["Panzachancro"] = { 36626 }, ["Carapútrea"] = { 36627 }, ["Profesor Putricidio"] = { 36678 },
  ["Consejo de Príncipes de Sangre"] = { 37970, 37972, 37973, any = true }, ["Reina de sangre Lana'thel"] = { 37955 },
  ["Valithria Caminasueños"] = { 36789, alive = true }, ["Sindragosa"] = { 36853 }, ["El Rey Exánime"] = { 36597 },
  ["Baltharus el Cantaguerra"] = { 39751 }, ["Saviana Furia Ardiente"] = { 39747 }, ["General Zarithrian"] = { 39746 }, ["Halion"] = { 39863, 40142, any = true },
  ["Bestias de Rasganorte"] = { 34796, 35144, 34799, 34797, last = 34797 }, ["Lord Jaraxxus"] = { 34780 },
  ["Gemelas Val'kyr"] = { 34497, 34496, any = true }, ["Anub'arak"] = { 34564 },
  ["Leviatán de llamas"] = { 33113 }, ["Ignis, Maestro de la Caldera"] = { 33118 }, ["Razorscale"] = { 33186 }, ["Desarmador XA-002"] = { 33293 },
  ["La Asamblea de Hierro"] = { 32867, 32927, 32857 }, ["Kologarn"] = { 32930 }, ["Auriaya"] = { 33515 }, ["Hodir"] = { 32845, alive = true },
  ["Thorim"] = { 32865, alive = true }, ["Freya"] = { 32906, alive = true }, ["Mimiron"] = { 33432, 33651, 33670, alive = true },
  ["General Vezax"] = { 33271 }, ["Yogg-Saron"] = { 33288, 33134, last = 33288 }, ["Algalon el Observador"] = { 32871, alive = true },
  ["Anub'Rekhan"] = { 15956 }, ["Gran Viuda Faerlina"] = { 15953 }, ["Maexxna"] = { 15952 }, ["Noth el Pesteador"] = { 15954 }, ["Heigan el Impuro"] = { 15936 },
  ["Loatheb"] = { 16011 }, ["Instructor Razuvious"] = { 16061 }, ["Gothik el Cosechador"] = { 16060 }, ["Los Cuatro Jinetes"] = { 16064, 16065, 16063, 30549 },
  ["Remendejo"] = { 16028 }, ["Grobbulus"] = { 15931 }, ["Gluth"] = { 15932 }, ["Thaddius"] = { 15928 }, ["Sapphiron"] = { 15989 }, ["Kel'Thuzad"] = { 15990 },
  ["Sartharion"] = { 28860 }, ["Malygos"] = { 28859 }, ["Onyxia"] = { 10184 }, ["Archavon el Vigía de Piedra"] = { 31125 },
  ["Emalon el Vigía de la Tormenta"] = { 33993 }, ["Koralon el Vigía de las Llamas"] = { 35013 }, ["Toravon el Vigía de Hielo"] = { 38433 },
}
D.NPC_BOSS = {}
for boss, ids in pairs(D.NPC) do for _, id in ipairs(ids) do D.NPC_BOSS[id] = boss end end

--- Id de criatura desde su GUID de 3.3.5 ("0xF130" + 6 cifras + 6 cifras).
function D.NpcId(guid) return guid and tonumber(guid:sub(9, 12), 16) end
--- Encuentro al que pertenece una unidad.
function D:BossOf(unit)
  if not UnitExists(unit) or UnitIsPlayer(unit) then return end
  return self.NPC_BOSS[self.NpcId(UnitGUID(unit))]
end
--- Jefe que viene después en la misma banda.
function D:NextBoss(name)
  for _, r in ipairs(self.BOSSES) do for i, b in ipairs(r[2]) do if b == name then return r[2][i + 1], r[1] end end end
end
function D:RaidOf(name) for _, r in ipairs(self.BOSSES) do for _, b in ipairs(r[2]) do if b == name then return r[1] end end end end
function D:BossList(raid) for _, r in ipairs(self.BOSSES) do if r[1] == raid then return r[2] end end end

-- Turnos de fábrica: qué hechizos hacen avanzar la lista. spells vacío = cualquier corte.
D.CUTS = { 1766, 6552, 72, 57994, 47528, 2139, 15487, 19647 }
D.TURN_KINDS = {
  { name = "Cortes", icon = I .. "Ability_Kick", spells = D.CUTS, class = "ROGUE WARRIOR SHAMAN DEATHKNIGHT MAGE PRIEST WARLOCK", desc = "Interrumpir por orden, sin pisarse." },
  { name = "Redirección y Secretos", icon = I .. "Ability_Hunter_Misdirection", spells = { 34477, 57934 }, class = "HUNTER ROGUE", desc = "Amenaza para el tanque, de uno en uno." },
  { name = "Maestría en auras", icon = I .. "Spell_Holy_AuraMastery", spells = { 31821 }, class = "PALADIN", desc = "Un paladín por cada golpe mágico fuerte." },
  { name = "Sacrificio divino", icon = I .. "Spell_Holy_PowerWordBarrier", spells = { 64205 }, class = "PALADIN", desc = "Reducir el daño de toda la banda." },
  { name = "Mano de sacrificio", icon = I .. "Spell_Holy_SealOfSacrifice", spells = { 6940 }, class = "PALADIN", desc = "Cubrir al tanque en los golpes gordos." },
  { name = "Salvar al tanque", icon = I .. "Spell_Holy_PainSupression", spells = { 33206, 47788 }, class = "PRIEST", desc = "Supresión de dolor y Espíritu guardián." },
  { name = "Renacer", icon = I .. "Spell_Nature_Reincarnation", spells = { 48477 }, class = "DRUID", desc = "Quién levanta a quien caiga." },
  { name = "Estimular", icon = I .. "Spell_Nature_Lightning", spells = { 29166 }, class = "DRUID", desc = "Maná para los sanadores." },
  { name = "Provocar (cambio de tanque)", icon = I .. "Spell_Nature_Reincarnation", spells = { 355, 62124, 56222, 6795 }, class = "WARRIOR PALADIN DEATHKNIGHT DRUID", desc = "Los tanques se turnan al jefe." },
}
