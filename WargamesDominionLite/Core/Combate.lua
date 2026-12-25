if WargamesDominionLite.reposo then return end --[[ Wargames Dominion 2 - Core/Combate.lua
     Qué pasa en el combate: reconoce al jefe por su id, sabe si cayó o hubo derrota, lleva los TURNOS (cortes,
     redirecciones, Renacer...) mirando quién lanza cada hechizo y propone RELEVO cuando cae alguien con tarea.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local D = ns.D

D.fight = nil        -- { boss, start, dead = { nombre }, down = { [id] = true }, pct }

-------------------------------------------------------------------------------
-- Turnos del plan
-------------------------------------------------------------------------------
function D:Turns(plan) return self.db.turns[plan or self.db.plan] or {} end
function D:AddTurn(kind)
  local l = self.db.turns[self.db.plan] or {}
  self.db.turns[self.db.plan] = l
  local t = { name = kind.name, icon = kind.icon, spells = self.Copy(kind.spells), class = kind.class, players = {} }
  l[#l + 1] = t
  self:Refresh()
  return t
end
function D:RemoveTurn(i)
  local l = self.db.turns[self.db.plan]
  if l then table.remove(l, i); if #l == 0 then self.db.turns[self.db.plan] = nil end end
  self:Refresh()
end

D.turnAt = {}        -- [turno] = posición del que le toca
--- El siguiente que puede: conectado y vivo, empezando en la posición i.
function D:TurnNext(t, i, state)
  local n = #t.players
  for k = 0, n - 1 do
    local pos = (i - 1 + k) % n + 1
    local s = state[self:Key(t.players[pos])]
    if s and s.online and not s.dead then return pos end
  end
end
local function roster() local s = {}; for _, m in ipairs(D:Members()) do s[D:Key(m.name)] = m end return s end
function D:Current(t) return t.players[self.turnAt[t] or 1] end

-- quien dirige: el que mandó el plan. Los demás solo reciben el aviso.
local function directing() return D:InGroup() and D:IsLeader() end
function D:Advance(t, from)
  local st = roster()
  local pos = self:TurnNext(t, (from or self.turnAt[t] or 1) + 1, st)
  if not pos then return end
  self.turnAt[t] = pos
  local who = t.players[pos]
  local nxt = self:TurnNext(t, pos + 1, st)
  if directing() then
    self:Send("TU", self.Pack({ { t.name, who, nxt and t.players[nxt] or "", t.icon or "" } }))
    if who == UnitName("player") then self:TurnAlert(t.name, t.icon)
    elseif self.db.turnsCfg.tell == "RAID" then self:Announce(t.name .. " > ahora " .. who)
    elseif self.db.turnsCfg.tell == "WHISPER" and not self.hasAddon[self:Key(who)] then self:Whisper(who, "¡Eres el siguiente! " .. t.name) end
  end
  self:Fire("WGD_TURN", t)
  self:Refresh()
end
function D:TurnAlert(name, icon)
  self:Big(("|T%s:20|t ¡ERES EL SIGUIENTE! %s"):format(icon or "Interface\\Icons\\INV_Misc_PocketWatch_01", name))
  self:Fire("WGD_MYTURN", name, icon)
end
D.comm.TU = function(data, sender)
  if sender == UnitName("player") then return end
  local m = D:Member(sender)
  if not m or (m.rank or 0) == 0 then return end        -- solo hacen caso al líder y ayudantes
  local r = D.Unpack(data)[1]
  if r and r[2] == UnitName("player") then D:TurnAlert(r[1], r[4] ~= "" and r[4] or nil) end
end

local spellNames = {}
local function isSpell(t, id, name)
  for _, s in ipairs(t.spells or {}) do
    if s == id then return true end
    if spellNames[s] == nil then spellNames[s] = GetSpellInfo(s) or false end
    if spellNames[s] and spellNames[s] == name then return true end
  end
end
local lastCast = {}
local function onCast(who, id, name)
  for _, t in ipairs(D:Turns()) do
    if #t.players > 1 and isSpell(t, id, name) then
      for i, p in ipairs(t.players) do
        if p == who then
          -- un mismo hechizo da varios eventos seguidos: solo cuenta uno
          if GetTime() - (lastCast[t] or 0) > 0.8 then lastCast[t] = GetTime(); D:Advance(t, i) end
          break
        end
      end
    end
  end
end

-------------------------------------------------------------------------------
-- Relevos: cae alguien con tarea -> quién la hace ahora
-------------------------------------------------------------------------------
D.relief = {}        -- { id, item, from, to }   (solo dura este combate)
local function dropRelief(name)
  for i = #D.relief, 1, -1 do if D.relief[i].from == name then table.remove(D.relief, i) end end
end
function D:MakeRelief(name)
  if not self.db.relief.enabled then return end
  local tasks = self:TasksOf(name)
  if #tasks == 0 then return end
  local ms, loads = self:Members(), self:Loads()
  dropRelief(name)
  for _, t in ipairs(tasks) do
    -- los bufos ya están puestos y no se relevan
    if t.cat ~= "bufos" then
      local alive = {}
      for _, m in ipairs(ms) do if m.online and not m.dead and self:Key(m.name) ~= self:Key(name) then alive[#alive + 1] = m end end
      local skip = {}
      for _, n in ipairs(self:Assigned(t.item.id)) do skip[self:Key(n)] = true end
      local m = self:Best(t.item, alive, loads, skip)
      if m then loads[self:Key(m.name)] = (loads[self:Key(m.name)] or 0) + 1 end
      self.relief[#self.relief + 1] = { id = t.item.id, item = t.item, from = name, to = m and m.name }
    end
  end
  self:Fire("WGD_RELIEF")
end
function D:GiveRelief(r, to)
  to = to or r.to
  for i, x in ipairs(self.relief) do if x == r then table.remove(self.relief, i) break end end
  if to then
    self:Whisper(to, ("¡RELEVO! %s ha caído: ahora te toca %s"):format(r.from, self:ItemLink(r.item)))
    if self.db.relief.tell then self:Announce(("RELEVO: %s pasa de %s a %s"):format(r.item.name, r.from, to)) end
  end
  self:Fire("WGD_RELIEF")
end

-------------------------------------------------------------------------------
-- El combate
-------------------------------------------------------------------------------
local function anyFighting()
  for _, m in ipairs(D:Members()) do if UnitAffectingCombat(m.unit) and not UnitIsDeadOrGhost(m.unit) then return true end end
  return false
end
local function findBoss()
  for i = 1, 4 do local b = D:BossOf("boss" .. i); if b then return b, "boss" .. i end end
  local units = { "target", "focus" }
  for _, m in ipairs(D:Members()) do units[#units + 1] = m.unit .. "target" end
  for _, u in ipairs(units) do
    local b = D:BossOf(u)
    if b and UnitAffectingCombat(u) then return b, u end
  end
end

--- ¿Ha caído ya el encuentro con las criaturas muertas que llevamos?
function D.IsDown(info, down)
  if info.alive then return false end
  if info.last then return down[info.last] or false end
  local n = 0
  for _, id in ipairs(info) do if down[id] then n = n + 1 end end
  return n >= (info.any and 1 or #info)
end

local watch
local function finish(kill)
  local f = D.fight
  if not f then return end
  D.fight = nil
  D:Cancel(watch); watch = nil
  f.time, f.kill = GetTime() - f.start, kill
  wipe(D.relief); wipe(D.turnAt)
  D:Fire("WGD_RELIEF"); D:Fire("WGD_FIGHT_END", f)
  if kill and D.db.autoNext and D.db.plan == f.boss then
    local nxt = D:NextBoss(f.boss)
    if nxt and D:PlanCount(nxt) > 0 then D:After(4, function() D:SetPlan(nxt) end) end
  end
  D:Refresh()
end
local function step()
  local f = D.fight
  if not f then return end
  local _, u = findBoss()
  if u and UnitHealthMax(u) > 0 then f.pct = math.ceil(UnitHealth(u) / UnitHealthMax(u) * 100) end
  if anyFighting() then f.quiet = nil return end
  f.quiet = (f.quiet or 0) + 1
  if f.quiet >= 4 then
    -- jefes que no mueren: si queda en pie más de la mitad, se da por ganado (se puede corregir en el Diario)
    local ms, up = D:Members(), 0
    for _, m in ipairs(ms) do if not m.dead then up = up + 1 end end
    finish(D.NPC[f.boss].alive and up * 2 > #ms or false)
  end
end
local function start(boss)
  D.fight = { boss = boss, start = GetTime(), dead = {}, down = {}, pct = 100 }
  wipe(D.turnAt); wipe(D.relief)
  watch = D:Every(1, step)
  if D.db.autoPlan and D:PlanCount(boss) > 0 then D:SetPlan(boss) end
  D:Fire("WGD_FIGHT_START", D.fight)
  D:Refresh()
end
local look
D:On("PLAYER_REGEN_DISABLED", function()
  if D.fight or not D:InGroup() then return end
  D:Cancel(look)
  local tries = 0
  look = D:Every(1, function()
    tries = tries + 1
    if D.fight or not UnitAffectingCombat("player") or tries > 600 then D:Cancel(look) return end
    local b = findBoss()
    if b then D:Cancel(look); start(b) end
  end)
end)

local CAST = { SPELL_CAST_SUCCESS = true, SPELL_INTERRUPT = true, SPELL_RESURRECT = true }
D:On("COMBAT_LOG_EVENT_UNFILTERED", function(_, event, _, srcName, _, dstGUID, dstName, _, id, name)
  if CAST[event] then
    if srcName and #D:Turns() > 0 then onCast(srcName, id, name) end
  elseif event == "UNIT_DIED" and D.fight then
    local npc = D.NpcId(dstGUID)
    if npc and D.NPC_BOSS[npc] == D.fight.boss and not UnitIsPlayer(dstName or "") then
      D.fight.down[npc] = true
      if D.IsDown(D.NPC[D.fight.boss], D.fight.down) then finish(true) end
      return
    end
    local m = dstName and D:Member(dstName)
    if m then
      -- fingir muerte también da este evento: se mira medio segundo después
      D:After(0.5, function()
        if D.fight and UnitIsDeadOrGhost(m.unit) and UnitName(m.unit) == dstName then
          table.insert(D.fight.dead, dstName)
          D:MakeRelief(dstName)
          for _, t in ipairs(D:Turns()) do if D:Current(t) == dstName then D:Advance(t) end end
        end
      end)
    end
  end
end)
