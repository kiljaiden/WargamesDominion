if WargamesDominionLite.reposo then return end --[[ Wargames Dominion 2 - Core/Diario.lua
     El diario de la banda se escribe solo: quién vino, qué jefes cayeron, cuántas derrotas, a qué vida se quedó el
     jefe, quién cayó primero y qué objetos se repartieron. Se lee en la ventana y se copia para Discord.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local D = ns.D
local MAX, GAP = 40, 3 * 3600      -- noches guardadas; a las 3 horas sin nada, empieza otra

function D:Night(create)
  local s = self.db.diary.sessions
  local n = s[1]
  if n and not n.closed and time() - (n.last or n.start) < GAP then return n end
  if not create then return end
  n = { start = time(), last = time(), zone = GetRealZoneText() or "?", diff = self:InRaid() and self.Actions:DifficultyName() or nil, people = {}, fights = {}, loot = {} }
  table.insert(s, 1, n)
  while #s > MAX do table.remove(s) end
  return n
end
local function attend(n)
  for _, m in ipairs(D:Members()) do if m.online then n.people[m.name] = m.class or "?" end end
end
function D:StartNight()
  local n = self:Night()
  if n then n.closed = true end
  attend(self:Night(true)); self:Refresh()
end
function D:CloseNight() local n = self:Night(); if n then n.closed = true; n.last = time() end self:Refresh() end

D:On("WGD_FIGHT_START", function() if D.db.diary.on and D:InRaid() then attend(D:Night(true)) end end)
D:On("WGD_FIGHT_END", function(f)
  if not D.db.diary.on or not D:InRaid() or f.time < 10 then return end
  local n = D:Night(true)
  attend(n)
  n.last = time()
  table.insert(n.fights, { boss = f.boss, at = time(), time = math.floor(f.time), kill = f.kill, pct = not f.kill and f.pct or nil, dead = #f.dead, first = f.dead[1] })
end)
D:On("CHAT_MSG_LOOT", function(msg)
  if not D.db.diary.on or not D:InRaid() then return end
  local n = D:Night()
  if not n then return end
  local who, link = D.ParseLoot(msg)
  local q = link and select(3, GetItemInfo(link))
  if not q or q < 4 then return end
  -- emblemas y demás monedas no son botín
  if link:find("|cffa335ee") and select(9, GetItemInfo(link)) == "" and select(8, GetItemInfo(link)) ~= 1 then return end
  table.insert(n.loot, { who = who, link = link, at = time() }); n.last = time()
  D:Refresh()
end)

--- Resumen: jefes caídos, derrotas y gente.
function D.NightSum(n)
  local k, w, p = 0, 0, 0
  for _, f in ipairs(n.fights) do if f.kill then k = k + 1 else w = w + 1 end end
  for _ in pairs(n.people) do p = p + 1 end
  return k, w, p
end
--- Asistencia de las últimas noches: { { nombre, clase, veces, total } }
function D:Attendance()
  local by, total = {}, 0
  for _, n in ipairs(self.db.diary.sessions) do
    if #n.fights > 0 then
      total = total + 1
      for name, class in pairs(n.people) do by[name] = by[name] or { name = name, class = class, n = 0 }; by[name].n = by[name].n + 1 end
    end
  end
  local out = {}
  for _, x in pairs(by) do x.total = total; out[#out + 1] = x end
  table.sort(out, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.name < b.name end)
  return out, total
end

function D:NightText(n)
  local k, w, p = D.NightSum(n)
  local L = { ("**%s%s** · %s"):format(n.zone, n.diff and (" " .. n.diff) or "", date("%d/%m/%Y %H:%M", n.start)), ("%d jefes · %d derrotas · %d personas"):format(k, w, p), "" }
  for _, f in ipairs(n.fights) do
    if f.kill then L[#L + 1] = ("[OK] %s en %s%s"):format(f.boss, D.Clock(f.time), f.dead > 0 and (" (" .. f.dead .. " bajas)") or "")
    else L[#L + 1] = ("[X] %s, se quedó al %d%% en %s%s"):format(f.boss, f.pct or 100, D.Clock(f.time), f.first and (" · cayó primero " .. f.first) or "") end
  end
  if #n.loot > 0 then
    L[#L + 1] = ""; L[#L + 1] = "Botín:"
    for _, x in ipairs(n.loot) do L[#L + 1] = ("- %s: %s"):format(x.link:match("|h%[(.-)%]|h") or x.link, x.who) end
  end
  local names = {}
  for name in pairs(n.people) do names[#names + 1] = name end
  table.sort(names)
  L[#L + 1] = ""; L[#L + 1] = "Vinieron: " .. table.concat(names, ", ")
  return table.concat(L, "\n")
end
function D:AnnounceNight(n)
  n = n or self:Night() or self.db.diary.sessions[1]
  if not n then self:Toast("Todavía no hay nada en el diario.") return end
  local k, w, p = D.NightSum(n)
  local best = {}
  for _, f in ipairs(n.fights) do if f.kill then best[#best + 1] = f.boss .. " " .. D.Clock(f.time) end end
  self:Announce(("RESUMEN: %d jefes, %d derrotas, %d personas, %d objetos."):format(k, w, p, #n.loot), true)
  if #best > 0 then self:Announce("Cayeron: " .. table.concat(best, " · ")) end
end
