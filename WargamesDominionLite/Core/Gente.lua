if WargamesDominionLite.reposo then return end --[[ Wargames Dominion 2 - Core/Gente.lua
     Bandas fijas y su gente, notas, ficha de tus personajes y objetivos (objetos que buscas y monedas a reunir).
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local D = ns.D

D.ROLES = { { "T", "Tanque", "|cff70a8ff" }, { "H", "Sanador", "|cff5fe07a" }, { "M", "Cuerpo a cuerpo", "|cffff8a66" }, { "R", "Distancia", "|cffffbb55" } }
function D:RoleText(r)
  for _, x in ipairs(self.ROLES) do if x[1] == r then return x[3] .. x[2] .. "|r" end end
  return r == "D" and "|cffff9a5cDaño|r" or "|cff777777sin rol|r"
end

function D:Band() return self.db.bands[self.db.bandSel] end
function D:BandPlayer(name, band)
  local key = self:Key(name)
  for _, b in ipairs(band and { band } or self.db.bands) do
    for _, p in ipairs(b.players) do if self:Key(p.name) == key then return p, b end end
  end
end
function D:GearScore(name, unit)
  local gs
  local G = WGS and WGS.GearScore                    -- Wargames Suite: lo propio al momento, lo demás de su base
  if G and G.Get then
    local ok, v = pcall(function()
      if unit and UnitIsUnit(unit, "player") then return (G.Unidad("player")) end
      local x = G.Get(D:Short(name)); return x and x.gs
    end)
    gs = ok and tonumber(v)
  end
  if (not gs or gs <= 0) and GearScore_GetScore then local ok, v = pcall(GearScore_GetScore, name, unit); gs = ok and tonumber(v) end
  return gs and gs > 0 and math.floor(gs) or nil
end
function D:NewBand(name)
  table.insert(self.db.bands, { name = name, icon = "Interface\\Icons\\INV_Banner_02", schedule = "", minGS = 0, players = {} })
  self.db.bandSel = #self.db.bands
  self:Refresh()
end
function D:AddToBand(b, name, class, role)
  if self:BandPlayer(name, b) then return false end
  table.insert(b.players, { name = self:Short(name), class = class, role = role, points = 0 })
  return true
end
function D:AddGroupToBand(b)
  local n = 0
  for _, m in ipairs(self:Members()) do
    if self:AddToBand(b, m.name, m.class, m.role ~= "D" and m.role or nil) then n = n + 1 end
    local p = self:BandPlayer(m.name, b)
    p.class = m.class or p.class
    p.gs = self:GearScore(m.name, m.unit) or p.gs
  end
  return n
end
function D:HereSet() local t = {}; for _, m in ipairs(self:Members()) do t[self:Key(m.name)] = m end return t end
function D:Missing(b)
  local here, out = self:HereSet(), {}
  for _, p in ipairs(b.players) do if not here[self:Key(p.name)] and not p.sanction then out[#out + 1] = p end end
  return out
end
--- Invita a los que faltan. Con 5 en el grupo, pasa a banda sola y sigue.
function D:InviteBand(b)
  local list = self:Missing(b)
  if #list == 0 then self:Toast("No falta nadie de " .. b.name .. ".") return end
  local i, job = 0, nil
  job = self:Every(0.4, function()
    if GetNumRaidMembers() == 0 and GetNumPartyMembers() > 0 and IsPartyLeader() and #list > 4 then ConvertToRaid() end
    -- sin banda todavía, el juego no deja invitar a más de cuatro
    if GetNumRaidMembers() == 0 and i >= 4 then
      if not job.wait then job.wait = GetTime(); D:Print("Espero a que entre alguien para pasar a banda y seguir invitando.") end
      if GetTime() - job.wait > 60 then D:Cancel(job) end
      return
    end
    i = i + 1
    if list[i] then InviteUnit(list[i].name) else D:Cancel(job) end
  end)
  self:Toast(("Invitando a %d de %s..."):format(#list, b.name))
end
function D:InviteText(b)
  local t = b.invite and b.invite ~= "" and b.invite or "Hola, montamos %s%s. Acepta la invitación o escríbeme para entrar."
  local when = (b.schedule or "") ~= "" and (" (" .. b.schedule .. ")") or ""
  local i, v = 0, { b.name, when }
  return (t:gsub("%%s", function() i = i + 1; return v[i] or "" end))
end
function D:Attended(b)
  local here, n = self:HereSet(), 0
  for _, p in ipairs(b.players) do if here[self:Key(p.name)] then p.points = (p.points or 0) + 1; n = n + 1 end end
  b.lastAttendance = date("%d/%m %H:%M")
  self:Refresh()
  return n
end

--- Todos los nombres que conozco, con de dónde salen.
function D:KnownPeople(q)
  local seen, out = {}, {}
  q = q and q:lower() or ""
  local function add(name, class, src)
    if not name or name == "" then return end
    local k = D:Key(name)
    if seen[k] then seen[k].src = seen[k].src .. ", " .. src; seen[k].class = seen[k].class or class return end
    if q ~= "" and not k:find(q, 1, true) then return end
    local e = { name = D:Short(name), class = class, src = src }
    seen[k] = e; out[#out + 1] = e
  end
  for _, c in pairs(self.db.chars) do add(c.name, c.class, "tu personaje") end
  for _, m in ipairs(self:Members()) do add(m.name, m.class, "en el grupo") end
  for _, b in ipairs(self.db.bands) do for _, p in ipairs(b.players) do add(p.name, p.class, b.name) end end
  for k in pairs(self.db.notes) do add((k:gsub("^%l", string.upper)), nil, "nota") end
  table.sort(out, function(a, b) return a.name < b.name end)
  return out
end

-------------------------------------------------------------------------------
-- Ficha de mis personajes: se apunta al entrar, al salir y con el dinero
-------------------------------------------------------------------------------
D.SLOTS = { "Cabeza", "Cuello", "Hombros", "Camisa", "Pecho", "Cintura", "Piernas", "Pies", "Muñecas", "Manos",
  "Dedo 1", "Dedo 2", "Abalorio 1", "Abalorio 2", "Espalda", "Mano derecha", "Mano izquierda", "A distancia", "Tabardo" }
function D:Snapshot()
  local key = self:Me()
  local c = self.db.chars[key] or {}
  self.db.chars[key] = c
  c.name, c.class, c.level, c.money, c.time = UnitName("player"), select(2, UnitClass("player")), UnitLevel("player"), GetMoney(), time()
  c.guild, c.gs = GetGuildInfo("player"), self:GearScore(UnitName("player"), "player") or c.gs
  c.equip, c.currency, c.saved = {}, {}, {}
  for i = 1, 19 do c.equip[i] = GetInventoryItemLink("player", i) end
  for i = 1, GetCurrencyListSize() do
    local name, header, _, _, _, count, _, icon = GetCurrencyListInfo(i)
    if name and not header then c.currency[#c.currency + 1] = { name = name, count = count or 0, icon = icon } end
  end
  for i = 1, GetNumSavedInstances() do
    local name, _, reset, _, locked, _, _, isRaid, maxP, diff = GetSavedInstanceInfo(i)
    if locked then c.saved[#c.saved + 1] = { name = name, reset = time() + (reset or 0), raid = isRaid, size = maxP, diff = diff } end
  end
end
D:On("PLAYER_ENTERING_WORLD", function() RequestRaidInfo(); D:After(4, function() D:Snapshot() end) end)
D:On("PLAYER_LOGOUT", function() D:Snapshot() end)
D:On("UPDATE_INSTANCE_INFO", function() D:Snapshot() end)
D:On("PLAYER_MONEY", function() local c = D.db.chars[D:Me()]; if c then c.money = GetMoney() end end)
function D:MyChar(name)
  for _, c in pairs(self.db.chars) do if self:Key(c.name) == self:Key(name) then return c end end
end

-------------------------------------------------------------------------------
-- Objetivos
-------------------------------------------------------------------------------
local function itemId(link) return tonumber((link or ""):match("item:(%d+)")) end
function D:Goals()
  local k = self:Me()
  local g = self.db.goals[k] or { items = {}, money = {} }
  self.db.goals[k] = g
  g.items, g.money, g.done = g.items or {}, g.money or {}, g.done or {}
  return g
end
function D:AddGoal(link)
  local id = itemId(link)
  if not id then return end
  for _, l in ipairs(self:Goals().items) do if itemId(l) == id then return end end
  table.insert(self:Goals().items, link)
  self:Refresh()
end
local function goalIndex(link)
  local id = itemId(link)
  for i, l in ipairs(D:Goals().items) do if itemId(l) == id then return i end end
end
D:On("LOOT_OPENED", function()
  for i = 1, GetNumLootItems() do
    local link = GetLootSlotLink(i)
    if link and goalIndex(link) then D:Big("¡Ha caído lo que buscas! " .. link); D:Print("objetivo en el cadáver: " .. link) end
  end
end)
D:On("CHAT_MSG_LOOT", function(msg)
  local who, link, me = D.ParseLoot(msg)
  local i = link and goalIndex(link)
  if not i then return end
  if me then
    local g = D:Goals()
    table.insert(g.done, table.remove(g.items, i))
    D:Big("¡Objetivo conseguido! " .. link); D:Refresh()
  else D:Print(link .. " (tu objetivo) se lo ha llevado " .. who .. ".") end
end)
function D:Currency(name)
  for i = 1, GetCurrencyListSize() do
    local n, header, _, _, _, count, _, icon = GetCurrencyListInfo(i)
    if n == name and not header then return count or 0, icon end
  end
  return 0
end
D:On("CURRENCY_DISPLAY_UPDATE", function()
  local g = D:Goals()
  g.notified = g.notified or {}
  for name, target in pairs(g.money) do
    local have = D:Currency(name)
    if have >= target and not g.notified[name] then g.notified[name] = true; D:Big(("¡Objetivo cumplido! %d %s"):format(have, name))
    elseif have < target then g.notified[name] = nil end
  end
  if D.Window:IsOpen("objetivos") then D:Refresh() end
end)
