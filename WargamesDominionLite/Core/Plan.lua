if WargamesDominionLite.reposo then return end --[[ Wargames Dominion 2 - Core/Plan.lua
     El plan de cada jefe: qué tarea lleva cada uno, sugerencias por clase y rol, tareas mal puestas, copiar entre
     jefes, compartir como texto, anunciar, susurrar y mandar la tarjeta personal (con acuse de recibo).
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local D = ns.D

D.seenBy = {}      -- [clave] = true: ha pulsado «Entendido» en el último plan enviado
D.sentAt = nil     -- cuándo mandé el plan por última vez

function D:Plan(name)
  name = name or self.db.plan or "General"
  self.db.plans[name] = self.db.plans[name] or {}
  return self.db.plans[name], name
end
function D:SetPlan(name)
  if not name or name == "" or name == self.db.plan then return end
  self:Plan(name)
  self.db.plan = name
  wipe(self.seenBy); self.sentAt = nil
  self:Fire("WGD_PLAN", name)
  self:Refresh()
end
function D:PlanCount(name)
  local n = 0
  for _, l in pairs(self.db.plans[name] or {}) do if #l > 0 then n = n + 1 end end
  return n
end
--- Planes con algo dentro que no son de la lista de jefes (los propios del usuario).
function D:CustomPlans()
  local t = {}
  for k in pairs(self.db.plans) do if k ~= "General" and not self:RaidOf(k) then t[#t + 1] = k end end
  table.sort(t)
  return t
end

function D:MaxFor(it, cat) return it.max or (cat == "mecanicas" and 5) or (cat == "bufos" and 2) or (it.name == "Interruptor" and 3) or 1 end
function D:Assigned(id, plan) return self:Plan(plan)[id] or {} end

local function touched(id) D.sentAt = nil; D:Fire("WGD_ASSIGN", id); D:Refresh() end
function D:Assign(id, name, plan)
  local it, cat = self:FindItem(id)
  if not it or not name then return end
  local p = self:Plan(plan)
  local list = p[id] or {}
  for _, n in ipairs(list) do if n == name then return end end
  if #list >= self:MaxFor(it, cat) then table.remove(list, 1) end
  list[#list + 1] = name
  p[id] = list
  touched(id)
end
function D:Unassign(id, name)
  local p = self:Plan()
  local list = p[id]
  if not list then return end
  for i = #list, 1, -1 do if not name or list[i] == name then table.remove(list, i) end end
  if #list == 0 then p[id] = nil end
  touched(id)
end
function D:ClearPlan() wipe((self:Plan())); touched() end
function D:CopyPlan(from)
  local src = self.db.plans[from]
  if not src then return end
  self.db.plans[self.db.plan] = self.Copy(src)
  if self.db.turns[from] then self.db.turns[self.db.plan] = self.Copy(self.db.turns[from]) end
  touched()
end

--- Recorre las tareas repartidas del plan: fn(tarea, categoría, nombres).
function D:EachAssigned(fn, plan)
  local p = self:Plan(plan)
  for _, c in ipairs(self.CATS) do
    for _, it in ipairs(self.db.lists[c.key]) do
      local who = p[it.id]
      if who and #who > 0 then fn(it, c.key, who) end
    end
  end
end
function D:TasksOf(name, plan)
  local out, key = {}, self:Key(name)
  self:EachAssigned(function(it, cat, who)
    for _, n in ipairs(who) do if self:Key(n) == key then out[#out + 1] = { item = it, cat = cat } end end
  end, plan)
  return out
end
function D:Loads()
  local t = {}
  self:EachAssigned(function(_, _, who) for _, n in ipairs(who) do local k = self:Key(n); t[k] = (t[k] or 0) + 1 end end)
  return t
end

-------------------------------------------------------------------------------
-- ¿Quién puede con una tarea?  2 = ideal · 1 = puede, pero no es su rol · nil = no puede
-------------------------------------------------------------------------------
function D:Fits(it, m)
  if it.class and it.class ~= "" and not (" " .. it.class .. " "):find(" " .. (m.class or "?") .. " ", 1, true) then return end
  if it.role and it.role ~= m.role then return 1 end
  return 2
end

--- Mejor candidato libre: encaja, está conectado, vivo y con menos tareas.
function D:Best(it, members, loads, skip)
  local best, bs
  for _, m in ipairs(members) do
    local k = self:Key(m.name)
    local fit = not (skip and skip[k]) and self:Fits(it, m)
    if fit and (fit == 2 or it.role == nil or it.role == "D") then
      local s = (loads[k] or 0) * 10 + (fit == 2 and 0 or 15) + (m.online and 0 or 200) + (m.dead and 100 or 0)
      -- quien cura o tanquea no debería cargar con trabajos de daño
      if it.role == nil and m.role ~= "D" and (it.class or "") == "" then s = s + 8 end
      if not bs or s < bs then best, bs = m, s end
    end
  end
  return best
end

function D:Suggest(onlyCat)
  local ms = self:Members()
  local loads, p, n = self:Loads(), self:Plan(), 0
  for _, c in ipairs(self.CATS) do
    if not onlyCat or onlyCat == c.key then
      for _, it in ipairs(self.db.lists[c.key]) do
        if not p[it.id] or #p[it.id] == 0 then
          local m = self:Best(it, ms, loads)
          if m then
            p[it.id] = { m.name }; n = n + 1
            loads[self:Key(m.name)] = (loads[self:Key(m.name)] or 0) + 1
          end
        end
      end
    end
  end
  if n > 0 then touched() end
  return n
end

--- Problemas del plan: ausentes y gente cuya clase no puede con su tarea. { texto, id, nombre }
function D:PlanProblems()
  local out = {}
  if not self:InGroup() then return out end
  local here = {}
  for _, m in ipairs(self:Members()) do here[self:Key(m.name)] = m end
  self:EachAssigned(function(it, _, who)
    for _, n in ipairs(who) do
      local m = here[self:Key(n)]
      if not m then out[#out + 1] = { n .. " no está (" .. it.name .. ")", it.id, n }
      elseif not m.online then out[#out + 1] = { n .. " está desconectado (" .. it.name .. ")", it.id, n }
      elseif not self:Fits(it, m) then out[#out + 1] = { n .. " no puede: " .. it.name, it.id, n } end
    end
  end)
  return out
end
--- Cambia a los que dan problemas por el mejor que haya.
function D:FixPlan()
  local bad, ms, loads, n = self:PlanProblems(), self:Members(), self:Loads(), 0
  for _, b in ipairs(bad) do
    local it = self:FindItem(b[2])
    local list = self:Plan()[b[2]]
    local skip = {}
    for _, x in ipairs(list or {}) do skip[self:Key(x)] = true end
    local m = it and self:Best(it, ms, loads, skip)
    for i = #(list or {}), 1, -1 do if list[i] == b[3] then if m then list[i] = m.name; loads[self:Key(m.name)] = (loads[self:Key(m.name)] or 0) + 1 else table.remove(list, i) end end end
    if list and #list == 0 then self:Plan()[b[2]] = nil end
    n = n + 1
  end
  if n > 0 then touched() end
  return n
end

-------------------------------------------------------------------------------
-- Compartir como texto (Discord, notas...)
-------------------------------------------------------------------------------
function D:ExportPlan()
  local rows = { { "WGD2", self.db.plan } }
  self:EachAssigned(function(it, cat, who) rows[#rows + 1] = { cat, it.name, it.icon or "", it.spell or "", it.class or "", it.role or "", it.desc or "", table.concat(who, ",") } end)
  for _, t in ipairs(self:Turns()) do rows[#rows + 1] = { "turno", t.name, t.icon or "", table.concat(t.spells or {}, " "), table.concat(t.players, ",") } end
  return (self.Pack(rows, "^", "~\n"):gsub("|", ""))
end
function D:ImportPlan(text)
  local rows = self.Unpack((text or ""):gsub("[\r\n]", ""), "^", "~")
  if not rows[1] or rows[1][1] ~= "WGD2" or not rows[1][2] then self:Toast("Ese texto no es un plan de Wargames Dominion.") return end
  local name, p, turns, valid, n = rows[1][2], {}, {}, {}, 0
  for _, c in ipairs(self.CATS) do valid[c.key] = true end
  local function names(s) local t = {}; for x in (s or ""):gmatch("[^,]+") do t[#t + 1] = x end return t end
  for i = 2, #rows do
    local r = rows[i]
    if r[1] == "turno" and r[2] then
      local sp = {}
      for id in (r[4] or ""):gmatch("%d+") do sp[#sp + 1] = tonumber(id) end
      turns[#turns + 1] = { name = r[2], icon = r[3] ~= "" and r[3] or nil, spells = sp, players = names(r[5]) }
    elseif valid[r[1]] and (r[2] or "") ~= "" then
      local it = self:FindItemByName(r[2])
      if not it then
        local function v(k) return r[k] and r[k] ~= "" and r[k] or nil end
        it = { id = self:NewId(), name = r[2], icon = v(3), spell = tonumber(r[4]), class = v(5), role = v(6), desc = v(7) }
        table.insert(self.db.lists[r[1]], it)
      end
      p[it.id] = names(r[8]); n = n + 1
    end
  end
  self.db.plans[name] = p
  if #turns > 0 then self.db.turns[name] = turns end
  if self.db.plan == name then touched() else self:SetPlan(name) end
  self:Toast(("Plan «%s» cargado: %d tareas y %d turnos."):format(name, n, #turns))
  return true
end

-------------------------------------------------------------------------------
-- Anunciar y susurrar
-------------------------------------------------------------------------------
function D:PlanLines()
  local lines, by = { ("== %s =="):format(self.db.plan:upper()) }, {}
  self:EachAssigned(function(it, cat, who)
    by[cat] = by[cat] or {}
    table.insert(by[cat], self:ItemLink(it) .. ": " .. table.concat(who, ", "))
  end)
  for _, c in ipairs(self.CATS) do if by[c.key] then lines[#lines + 1] = c.name:upper() .. " > " .. table.concat(by[c.key], " · ") end end
  for _, t in ipairs(self:Turns()) do if #t.players > 0 then lines[#lines + 1] = "TURNO " .. t.name:upper() .. " > " .. table.concat(t.players, " > ") end end
  return lines
end
function D:AnnouncePlan()
  local lines = self:PlanLines()
  if #lines < 2 then self:Toast("Este plan todavía no tiene tareas repartidas.") return end
  for i, l in ipairs(lines) do self:Announce(l, i == 1 and self.db.chat.warn) end
  self.sentAt = self.sentAt or time()
  self:Refresh()
end
function D:WhisperText(name)
  local parts = {}
  for _, t in ipairs(self:TasksOf(name)) do parts[#parts + 1] = self:ItemLink(t.item) end
  for _, t in ipairs(self:Turns()) do
    for i, n in ipairs(t.players) do if self:Key(n) == self:Key(name) then parts[#parts + 1] = ("%s (turno %d de %d)"):format(t.name, i, #t.players) end end
  end
  if #parts > 0 then return ("[%s] Te toca: %s"):format(self.db.plan, table.concat(parts, ", ")) end
end
function D:WhisperPlan(onlyWithout)
  local n = 0
  for _, m in ipairs(self:Members()) do
    local txt = m.online and m.name ~= UnitName("player") and not (onlyWithout and self.hasAddon[self:Key(m.name)]) and self:WhisperText(m.name)
    if txt then self:Whisper(m.name, txt); n = n + 1 end
  end
  return n
end

-------------------------------------------------------------------------------
-- Mandar el plan a los que tienen el addon. Fila 1 = P, plan, líder · resto = tarea, icono, ayuda, nombres, hechizo
-------------------------------------------------------------------------------
function D:PlanRows()
  local rows = { { "P", self.db.plan, UnitName("player") } }
  self:EachAssigned(function(it, _, who) rows[#rows + 1] = { it.name, it.icon or "", it.desc or "", table.concat(who, ","), it.spell or "" } end)
  for _, t in ipairs(self:Turns()) do
    for i, n in ipairs(t.players) do rows[#rows + 1] = { ("%s: turno %d de %d"):format(t.name, i, #t.players), t.icon or "", "Te avisaré cuando te toque.", n, "" } end
  end
  return rows
end
function D:SendPlan(target)
  local rows = self:PlanRows()
  local ok = self:Send("PL", self.Pack(rows), target and "WHISPER" or nil, target)
  if not target then
    wipe(self.seenBy); self.sentAt = time()
    self:ReceivePlan(rows, UnitName("player"))
  end
  return ok
end
--- Todo de una vez: tarjeta a quien tiene el addon y susurro al resto (tras dar tiempo a que contesten).
function D:Deliver()
  if #self:PlanLines() < 2 then self:Toast("Primero reparte alguna tarea.") return end
  if not self:Can() then self:ReceivePlan(self:PlanRows(), UnitName("player")) return end
  self:SendPlan()
  self:Toast("Plan enviado. En unos segundos susurro a quien no tenga el addon.")
  self:After(5, function()
    local n = D:WhisperPlan(true)
    D:Toast(("Hecho: tarjetas enviadas y %d susurros."):format(n))
  end)
end

function D:ReceivePlan(rows, sender)
  local head = rows[1]
  if not head or head[1] ~= "P" or not head[2] then return end
  local mine, me = {}, self:Key(UnitName("player"))
  for i = 2, #rows do
    local r = rows[i]
    for n in (r[4] or ""):gmatch("[^,]+") do
      if self:Key(n) == me then mine[#mine + 1] = { name = r[1], icon = r[2] ~= "" and r[2] or nil, desc = r[3], spell = tonumber(r[5]) } end
    end
  end
  self.db.received[head[2]] = { from = sender, tasks = mine, time = time() }
  self.db.lastReceived = head[2]
  self:Fire("WGD_RECEIVED", head[2], sender)
end
D.comm.PL = function(data, sender)
  if sender == UnitName("player") then return end
  D:Send("VISTO", "0", "WHISPER", sender)               -- 0 = me ha llegado
  D:ReceivePlan(D.Unpack(data), sender)
end
-- acuse: "0" le ha llegado, "1" ha pulsado «Entendido»
D.comm.VISTO = function(data, sender)
  D.seenBy[D:Key(sender)] = data == "1" and "ok" or D.seenBy[D:Key(sender)] or "llega"
  D:Refresh()
end
function D:Understood()
  local r = self.db.received[self.db.lastReceived or ""]
  if not r then return end
  r.ok = true
  if r.from == UnitName("player") then self.seenBy[self:Key(r.from)] = "ok" else self:Send("VISTO", "1", "WHISPER", r.from) end
  self:Refresh()
end
D.comm.PIDE = function(_, sender)
  if sender ~= UnitName("player") and D:InGroup() and D:IsLeader() and D:PlanCount(D.db.plan) > 0 then D:SendPlan(sender) end
end
function D:RequestPlan()
  if not self:Send("PIDE", "1") then self:Toast("Necesitas estar en grupo o banda.") return end
  self:Toast("Plan pedido. Si el líder tiene Wargames Dominion, te llegará tu tarjeta.")
end

-- El plan del jefe se pone solo al seleccionarlo
D:On("PLAYER_TARGET_CHANGED", function()
  if not D.db.autoPlan or D.fight or not UnitExists("target") or UnitIsPlayer("target") then return end
  local name = D:BossOf("target") or UnitName("target")
  if name == D.db.plan or not name then return end
  if D:PlanCount(name) > 0 then D:SetPlan(name) end
  if D.db.received[name] and D.db.lastReceived ~= name then D.db.lastReceived = name; D:Fire("WGD_PLAN", name) end
end)
