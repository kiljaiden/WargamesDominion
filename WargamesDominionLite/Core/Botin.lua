if WargamesDominionLite.reposo then return end --[[ Wargames Dominion 2 - Core/Botin.lua
     Botín: cola del cadáver, dados MAIN / DUAL / ENCANTAR, desempate, entrega, historial y reparto automático.
     Además cuenta cuántas piezas MAIN lleva cada uno, para que el reparto sea justo.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local D = ns.D
local L = { queue = {}, rolls = {} }     -- item, kind, ends, winner, tied, among
D.Loot = L
L.KINDS = { { "MAIN", "Especialización principal" }, { "DUAL", "Segunda especialización" }, { "ENCANTAR", "Para desencantar" } }

local function cfg() return D.db.loot end
function L:Ceded() return D:Owner("botin") and not cfg().autoForce and true or false end
local function isML()
  local method, partyID, raidID = GetLootMethod()
  if method ~= "master" then return false end
  if raidID then return UnitIsUnit("raid" .. raidID, "player") and true or false end
  return partyID == 0
end

--- Piezas ganadas con MAIN: hoy y en los últimos 30 días.
function L:Won(name)
  local k, today, month, day = D:Key(name), 0, 0, date("%d/%m/%Y")
  for _, e in ipairs(cfg().history) do
    if time() - (e.time or 0) > 30 * 86400 then break end
    if e.kind == "MAIN" and D:Key(e.winner) == k then month = month + 1; if date("%d/%m/%Y", e.time) == day then today = today + 1 end end
  end
  return today, month
end

function L:SetItem(e)
  if self.tick then D:Cancel(self.tick); self.tick = nil end
  self.item = e
  wipe(self.rolls); self.kind, self.ends, self.winner, self.tied, self.among = nil, nil, nil, nil, nil
  D:Refresh()
end
function L:Rebuild()
  wipe(self.queue)
  local thr = cfg().threshold or 3
  for i = 1, GetNumLootItems() do
    local link = GetLootSlotLink(i)
    if link then
      local q = select(3, GetItemInfo(link)) or select(4, GetLootSlotInfo(i))
      if q and q >= thr then self.queue[#self.queue + 1] = { link = link, slot = i } end
    end
  end
  if self.item then
    self.item.slot = nil
    for _, e in ipairs(self.queue) do if e.link == self.item.link then self.item.slot = e.slot break end end
  elseif self.queue[1] then self:SetItem(self.queue[1]) end
end

function L:Start(kind, among)
  if not self.item then D:Toast("Primero elige un objeto: de la cola o arrastrado desde tu bolsa.") return end
  wipe(self.rolls)
  self.kind, self.winner, self.tied, self.among = kind, nil, nil, among
  local secs = cfg().rollTime or 20
  self.ends = GetTime() + secs
  D:Announce(("TIRAD %s por %s · %d s%s"):format(kind, self.item.link, secs, among and (" · DESEMPATE: " .. table.concat(among, ", ")) or ""), true)
  D:DBMBar(secs, kind .. ": " .. (GetItemInfo(self.item.link) or "objeto"))
  D:Cancel(self.tick)
  local warned = false
  self.tick = D:Every(0.5, function()
    local left = (L.ends or 0) - GetTime()
    if left <= 5 and not warned then warned = true; D:Announce("5 segundos para tirar...") end
    if left <= 0 then L:Stop() elseif D.Window:IsOpen("botin") then D:Refresh() end
  end)
  D:Refresh()
end
--- Ganador y empatados de una lista de dados ya ordenada.
function L.Result(rolls)
  local top, tied = rolls[1], {}
  if not top then return end
  for _, r in ipairs(rolls) do if r.roll == top.roll then tied[#tied + 1] = r.name end end
  if #tied > 1 then return nil, tied end
  return top.name
end
function L:Stop()
  D:Cancel(self.tick); self.tick = nil
  if not self.ends then return end
  self.ends = nil
  self.winner, self.tied = L.Result(self.rolls)
  if self.winner then D:Announce(("GANA %s %s con %d (%s)"):format(self.winner, self.item.link, self.rolls[1].roll, self.kind))
  elseif self.tied then D:Announce(("EMPATE a %d: %s"):format(self.rolls[1].roll, table.concat(self.tied, ", ")))
  else D:Announce("Nadie ha tirado por " .. self.item.link .. ".") end
  D:Refresh()
end
D:On("CHAT_MSG_SYSTEM", function(msg)
  if not L.ends then return end
  local name, roll, lo, hi = D.ParseRoll(msg)
  if not name or lo ~= 1 or hi ~= 100 then return end
  for _, r in ipairs(L.rolls) do if r.name == name then return end end      -- solo cuenta el primer dado
  if L.among then
    local ok
    for _, n in ipairs(L.among) do if n == name then ok = true end end
    if not ok then return end
  end
  table.insert(L.rolls, { name = name, roll = roll })
  table.sort(L.rolls, function(a, b) return a.roll > b.roll end)
  D:Refresh()
end)

local function candidate(name)
  for i = 1, 40 do local c = GetMasterLootCandidate(i); if c and D:Key(c) == D:Key(name) then return i end end
end
local function note(link, who, kind, roll)
  table.insert(cfg().history, 1, { link = link, winner = who, kind = kind, roll = roll or 0, time = time(), plan = D.db.plan })
  while #cfg().history > 500 do table.remove(cfg().history) end
end
function L:Give(name)
  name = name or self.winner
  if not name or not self.item then return end
  local it, given = self.item, false
  if it.slot and isML() and GetNumLootItems() > 0 then
    local ci = candidate(name)
    if ci then GiveMasterLoot(it.slot, ci); given = true
    else D:Toast(name .. " no puede recibir este objeto: no sale en la lista del maestro despojador.") return end
  end
  local roll = 0
  for _, r in ipairs(self.rolls) do if r.name == name then roll = r.roll end end
  note(it.link, name, self.kind or "-", roll)
  if not given then D:Announce(("%s para %s"):format(it.link, name)) end
  for i, e in ipairs(self.queue) do if e == it or e.link == it.link then table.remove(self.queue, i) break end end
  self:SetItem(self.queue[1])
end

--- Reparto automático: equipo al azar entre la banda; recetas, materiales y dinero para el maestro; lo de misión se queda.
function L:Auto()
  if not cfg().auto or self:Ceded() or not isML() then return false end
  self.classes = self.classes or { GetAuctionItemClasses() }
  local WEAPON, ARMOR, QUEST = self.classes[1], self.classes[2], self.classes[12]
  local me, pool = UnitName("player"), {}
  for i = 1, 40 do local c = GetMasterLootCandidate(i); if c and c ~= me then pool[#pool + 1] = i end end
  local mine = candidate(me)
  for slot = GetNumLootItems(), 1, -1 do
    local link = not LootSlotIsCoin(slot) and GetLootSlotLink(slot)
    if LootSlotIsCoin(slot) then LootSlot(slot)
    elseif link then
      local _, _, q, _, _, class = GetItemInfo(link)
      if (class == WEAPON or class == ARMOR) and (q or 0) >= 2 and #pool > 0 then
        local idx = pool[math.random(#pool)]
        local who = GetMasterLootCandidate(idx) or "?"
        GiveMasterLoot(slot, idx); note(link, who, "AUTO")
      elseif class and class ~= QUEST and mine then GiveMasterLoot(slot, mine) end
    end
  end
  return true
end
D:On("LOOT_OPENED", function()
  if L:Auto() then return end
  if isML() and not L:Ceded() then
    L:Rebuild()
    if #L.queue > 0 and not D.Window:IsOpen("botin") then D:Print(("%d objetos para repartir: |cffffd100/wgd botin|r"):format(#L.queue)) end
    D:Refresh()
  end
end)
D:On("LOOT_SLOT_CLEARED", function(slot)
  for i, e in ipairs(L.queue) do if e.slot == slot then table.remove(L.queue, i); D:Refresh() break end end
end)
D:On("LOOT_CLOSED", function()
  for _, e in ipairs(L.queue) do e.slot = nil end
  if L.item then L.item.slot = nil end
  if #L.queue > 0 then D:Refresh() end
end)
