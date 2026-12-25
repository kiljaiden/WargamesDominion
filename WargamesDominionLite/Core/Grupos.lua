if WargamesDominionLite.reposo then return end --[[ Wargames Dominion 2 - Core/Grupos.lua
     Los ocho grupos de la banda: ordenarlos solos (tanques con sanador, cuerpo a cuerpo juntos, un sanador por
     grupo), guardar la colocación y aplicarla paso a paso. Y la revisión rápida de comida, frascos y bufos.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local D = ns.D

--- Reparte los miembros en grupos de 5. Devuelve { [nombre] = grupo }.
function D.Layout(members)
  local by = { T = {}, H = {}, M = {}, R = {} }
  for _, m in ipairs(members) do table.insert(by[m.kind] or by.R, m) end
  -- misma clase junta dentro de cada tipo, y siempre el mismo resultado
  for _, l in pairs(by) do table.sort(l, function(a, b) if a.class ~= b.class then return (a.class or "") < (b.class or "") end return a.name < b.name end) end
  local groups = math.max(1, math.ceil(#members / 5))
  local where, size = {}, {}
  for g = 1, 8 do size[g] = 0 end
  local function put(m, g)
    for k = 0, groups - 1 do
      local x = (g - 1 + k) % groups + 1
      if size[x] < 5 then where[m.name] = x; size[x] = size[x] + 1 return end
    end
  end
  for _, m in ipairs(by.T) do put(m, 1) end
  for i, m in ipairs(by.H) do put(m, (i - 1) % groups + 1) end
  for _, m in ipairs(by.M) do put(m, 1) end
  for _, m in ipairs(by.R) do put(m, 1) end
  return where
end

--- Siguiente movimiento para llegar a la colocación: "set", índice, grupo · "swap", índice, índice · nil = hecho.
function D.LayoutStep(members, where)
  local size = {}
  for _, m in ipairs(members) do size[m.group] = (size[m.group] or 0) + 1 end
  for _, m in ipairs(members) do
    local g = where[m.name]
    if g and g ~= m.group then
      if (size[g] or 0) < 5 then return "set", m.index, g end
      local other
      for _, o in ipairs(members) do
        if o.group == g and where[o.name] ~= g then
          other = other or o
          if where[o.name] == m.group then other = o break end      -- cambio perfecto
        end
      end
      if other then return "swap", m.index, other.index end
    end
  end
end

local job
function D:ApplyLayout(where)
  if not self:InRaid() then self:Toast("Los grupos solo existen en una banda.") return end
  if not self:Can(true) then return end
  if job then self:Cancel(job) end
  local left = 80
  local function step()
    if InCombatLockdown() then return end              -- espera a que acabe el combate
    local what, a, b = D.LayoutStep(D:Members(), where)
    left = left - 1
    if not what or left <= 0 then D:Cancel(job); job = nil; D:Toast(what and "No he podido terminar de mover los grupos." or "Grupos colocados."); D:Refresh() return end
    if what == "set" then SetRaidSubgroup(a, b) else SwapRaidSubgroup(a, b) end
  end
  job = self:Every(0.6, step)
end
function D:AutoGroups() self:ApplyLayout(D.Layout(self:Members())) end
function D:MoveTo(name, group, swapWith)
  if not self:Can(true) or not self:InRaid() then return end
  if InCombatLockdown() then self:Toast("En combate no se pueden mover los grupos.") return end
  local a, b = self:Member(name), swapWith and self:Member(swapWith)
  if not a or a.group == group and not b then return end
  if b and b.group ~= a.group then SwapRaidSubgroup(a.index, b.index)
  elseif not b then
    local n = 0
    for _, m in ipairs(self:Members()) do if m.group == group then n = n + 1 end end
    if n < 5 then SetRaidSubgroup(a.index, group) else self:Toast("Ese grupo está lleno: suelta sobre un jugador para cambiarlos.") end
  end
end
function D:SaveLayout(name)
  local t = {}
  for _, m in ipairs(self:Members()) do t[m.name] = m.group end
  self.db.layouts[name] = t
end

-------------------------------------------------------------------------------
-- Revisión rápida
-------------------------------------------------------------------------------
local FLASK = {}
for _, id in ipairs({ 53755, 53758, 53760, 54212, 62380, 67016, 67017, 67018, 67019 }) do FLASK[id] = 2 end
for _, id in ipairs({ 33721, 53746, 53748, 53749, 60340, 60341, 60344, 60345, 60346, 53747, 53751, 53763, 53764, 60343, 60347 }) do FLASK[id] = 1 end
local BUFFS = {      -- nombre, clase que lo da, hechizos que valen
  { "Entereza", "PRIEST", { 48161, 48162, 69377 } }, { "Marca de lo salvaje", "DRUID", { 48469, 48470, 69381 } },
  { "Intelecto", "MAGE", { 42995, 43002, 61024, 61316 }, mana = true }, { "Reyes", "PALADIN", { 20217, 25898, 69378 } },
}
D.CHECK_BUFFS = BUFFS
local MANA = { MAGE = true, PRIEST = true, WARLOCK = true, DRUID = true, PALADIN = true, SHAMAN = true, HUNTER = true }
local foodName
--- Qué le falta a cada uno. { list = { { m, miss = { textos } } }, by = { [texto] = { nombres } }, n }
function D:Review()
  foodName = foodName or GetSpellInfo(57294)
  local cfg, classes, ms = self.db.check, {}, self:Members()
  for _, m in ipairs(ms) do if m.online then classes[m.class] = true end end
  local res = { list = {}, by = {}, n = 0, far = 0 }
  for _, m in ipairs(ms) do
    if m.online and not UnitIsVisible(m.unit) then res.far = res.far + 1
    elseif m.online and not m.dead then
      local names, elix, food = {}, 0, false
      for i = 1, 40 do
        local n, _, _, _, _, _, _, _, _, _, id = UnitBuff(m.unit, i)
        if not n then break end
        names[n] = true
        elix = elix + (FLASK[id] or 0)
        if n == foodName then food = true end
      end
      local miss = {}
      if cfg.flask and elix < 2 then miss[1] = elix == 1 and "Segundo elixir" or "Frasco" end
      if cfg.food and not food then miss[#miss + 1] = "Comida" end
      if cfg.buffs then
        for _, b in ipairs(BUFFS) do
          if classes[b[2]] and (not b.mana or MANA[m.class]) then
            local ok = false
            for _, id in ipairs(b[3]) do local n = GetSpellInfo(id); if n and names[n] then ok = true end end
            if not ok then miss[#miss + 1] = b[1] end
          end
        end
      end
      if #miss > 0 then
        res.n = res.n + 1
        res.list[#res.list + 1] = { m = m, miss = miss }
        for _, x in ipairs(miss) do res.by[x] = res.by[x] or {}; table.insert(res.by[x], m.name) end
      end
    end
  end
  return res
end
function D:AnnounceReview()
  local r = self:Review()
  if r.n == 0 then self:Announce("Revisión: todos con frasco, comida y bufos. ¡Perfecto!") return end
  for what, who in pairs(r.by) do self:Announce(("SIN %s (%d): %s"):format(what:upper(), #who, #who > 15 and "casi todos" or table.concat(who, ", "))) end
end
function D:WhisperReview()
  local r = self:Review()
  for _, x in ipairs(r.list) do
    local own = {}
    for _, t in ipairs(x.miss) do if t == "Frasco" or t == "Comida" or t == "Segundo elixir" then own[#own + 1] = t:lower() end end
    if #own > 0 and x.m.name ~= UnitName("player") then self:Whisper(x.m.name, "Te falta: " .. table.concat(own, " y ") .. ". ¡Vamos a empezar!") end
  end
end
