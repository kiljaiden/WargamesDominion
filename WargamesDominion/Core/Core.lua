--[[ Wargames Dominion 2 - Core/Core.lua
     Núcleo: eventos, relojes, ajustes guardados, chat en cola, mensajes entre addons, grupo y órdenes.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local ADDON, ns = ...
local D = {}
ns.D = D
_G.WargamesDominion = D

D.name = ADDON
D.version = GetAddOnMetadata(ADDON, "Version") or "2.0.0"
D.MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
D.PREFIX = "WGD"
D.CREDITO = "Creado por Don Arequipa\nLíder de la Comunidad Wargames"

-- Paleta del estandarte: noche cálida, carmesí y oro
ns.PALETA = {
  bg = { 0.050, 0.038, 0.042 }, rail = { 0.034, 0.025, 0.029 }, card = { 0.092, 0.070, 0.076 }, cardHi = { 0.150, 0.105, 0.112 },
  line = { 0.205, 0.145, 0.150 }, lineHi = { 0.400, 0.270, 0.260 }, accent = { 0.80, 0.17, 0.17 }, gold = { 1.00, 0.79, 0.38 },
}

function D:Print(...)
  local t = {}
  for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end
  DEFAULT_CHAT_FRAME:AddMessage("|cffffca60Wargames Dominion|r: " .. table.concat(t, " "))
end

local function safe(fn, ...)
  local ok, err = pcall(fn, ...)
  if not ok then geterrorhandler()(err) end
  return ok
end
D.Safe = safe

-------------------------------------------------------------------------------
-- Eventos del juego y avisos internos (los que empiezan por WGD_)
-------------------------------------------------------------------------------
local ev, handlers = CreateFrame("Frame"), {}
function D:On(event, fn)
  if not handlers[event] then
    handlers[event] = {}
    if not event:find("^WGD_") then ev:RegisterEvent(event) end
  end
  table.insert(handlers[event], fn)
end
function D:Fire(event, ...)
  for _, fn in ipairs(handlers[event] or {}) do safe(fn, ...) end
end
ev:SetScript("OnEvent", function(_, event, ...)
  if D.db or event == "ADDON_LOADED" then D:Fire(event, ...) end
end)

-------------------------------------------------------------------------------
-- Relojes
-------------------------------------------------------------------------------
local timers, tf = {}, CreateFrame("Frame")
tf:Hide()
tf:SetScript("OnUpdate", function(self)
  local now = GetTime()
  for i = #timers, 1, -1 do
    local x = timers[i]
    if x.dead then table.remove(timers, i)
    elseif now >= x.t then
      if x.every then x.t = now + x.every else x.dead = true end
      safe(x.fn)
    end
  end
  if #timers == 0 then self:Hide() end
end)
local function timer(sec, every, fn)
  local x = { t = GetTime() + (sec or 0), every = every, fn = fn }
  timers[#timers + 1] = x
  tf:Show()
  return x
end
function D:After(sec, fn) return timer(sec, nil, fn) end
function D:Every(sec, fn) return timer(sec, sec, fn) end
function D:Cancel(x) if x then x.dead = true end end

-------------------------------------------------------------------------------
-- Ajustes guardados. Mismos nombres que la 1.x: no se pierde nada al actualizar.
-------------------------------------------------------------------------------
local DEFAULTS = {
  window = { scale = 1, section = "hoy" },
  minimap = { hide = false, angle = 200 },
  card = { enabled = true, scale = 1 },
  bar = { shown = false, scale = 1, auto = true },   -- barra de mando
  chat = { channel = "AUTO", discord = "", warn = true },
  plans = {}, plan = "General", autoPlan = true, autoNext = true,
  turns = {},                                        -- [jefe] = { { name, spell, icon, players } }
  turnsCfg = { tell = "WHISPER" },
  relief = { enabled = true, tell = true },
  bands = {}, bandSel = 1, notes = {}, chars = {}, goals = {}, roles = {},
  loot = { history = {}, rollTime = 20, threshold = 3, auto = false, autoForce = false },
  spam = { band = 1, every = 60, channels = { "4" }, text = "", need = { T = 2, H = 5, D = 18 } },
  rulesSpam = { rule = 1, every = 90, channels = { "RAID" } },
  extras = { sounds = false, soundWhisper = true, soundGuild = false, soundRaid = false, soundParty = false,
             errors = false, auraClick = true, dbm = true },
  check = { food = true, flask = true, buffs = true },
  diary = { on = true, sessions = {} },
  layouts = {},                                      -- grupos guardados: [nombre] = { [jugador] = grupo }
  pull = 10, ready = 15, received = {}, letra = {},
}
local function merge(dst, src)
  for k, v in pairs(src) do
    if dst[k] == nil then
      if type(v) == "table" then dst[k] = {}; merge(dst[k], v) else dst[k] = v end
    elseif type(v) == "table" and type(dst[k]) == "table" and next(v) and #v == 0 then merge(dst[k], v) end
  end
end

D.onLoad = {}
function D:OnLoad(fn) table.insert(self.onLoad, fn) end
D:On("ADDON_LOADED", function(name)
  if name ~= ADDON then return end
  if WargamesPuente then WargamesPuente("WargamesDominionDB", "WargamesDominionLiteDB", "WargamesDominionLite") end
  WargamesDominionDB = WargamesDominionDB or {}
  merge(WargamesDominionDB, DEFAULTS)
  D.db = WargamesDominionDB
  for _, fn in ipairs(D.onLoad) do safe(fn) end
end)

-------------------------------------------------------------------------------
-- Grupo
-------------------------------------------------------------------------------
function D.Trim(s) return ((s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
function D:InRaid() return GetNumRaidMembers() > 0 end
function D:InGroup() return GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0 end
function D:Short(name) return name and (name:gsub("%-.*", "")) or "" end
function D:Key(name) return self:Short(name):lower() end
function D:Me() return UnitName("player") .. "-" .. (GetRealmName() or ""):gsub("%s", "") end

--- Miembros: { name, unit, class, group, online, dead, rank, role = T/H/D, kind = T/H/M/R, index }
function D:Members()
  local out, n = {}, GetNumRaidMembers()
  if n > 0 then
    for i = 1, n do
      local name, rank, sub, _, _, class, _, online, dead = GetRaidRosterInfo(i)
      if name then out[#out + 1] = { name = name, unit = "raid" .. i, class = class, group = sub, online = online and true or false, dead = dead and true or false, rank = rank, index = i } end
    end
  else
    for i = 0, GetNumPartyMembers() do
      local u = i == 0 and "player" or "party" .. i
      local name = UnitName(u)
      if name then
        out[#out + 1] = { name = name, unit = u, class = select(2, UnitClass(u)), group = 1, online = UnitIsConnected(u) and true or false,
          dead = UnitIsDeadOrGhost(u) and true or false, rank = UnitIsPartyLeader(u) and 2 or 0 }
      end
    end
  end
  for _, m in ipairs(out) do m.role = self:RoleOf(m); m.kind = self:KindOf(m) end
  return out
end

function D:Member(name)
  local k = self:Key(name)
  for _, m in ipairs(self:Members()) do if self:Key(m.name) == k then return m end end
end

--- Rol: el que pongas a mano, el de su ficha de banda o el del buscador de mazmorras. Por defecto, daño.
function D:RoleOf(m)
  local manual = self.db.roles[self:Key(m.name)]
  if manual then return manual end
  local b = self:BandPlayer(m.name)
  if b and b.role then return (b.role == "M" or b.role == "R") and "D" or b.role end
  if UnitGroupRolesAssigned and m.unit then
    local t, h = UnitGroupRolesAssigned(m.unit)
    if t == true then return "T" elseif h == true then return "H" end
  end
  return "D"
end
local MELEE = { WARRIOR = true, ROGUE = true, DEATHKNIGHT = true, PALADIN = true }
function D:KindOf(m)
  if m.role ~= "D" then return m.role end
  local b = self:BandPlayer(m.name)
  if b and (b.role == "M" or b.role == "R") then return b.role end
  return MELEE[m.class] and "M" or "R"
end
function D:Count()
  local c = { T = 0, H = 0, D = 0, all = 0, online = 0 }
  for _, m in ipairs(self:Members()) do c[m.role] = c[m.role] + 1; c.all = c.all + 1; if m.online then c.online = c.online + 1 end end
  return c
end

function D:IsLeader()
  if self:InRaid() then return (IsRaidLeader() or IsRaidOfficer()) and true or false end
  return GetNumPartyMembers() == 0 or (IsPartyLeader() and true or false)
end
--- Comprueba grupo (y mando) antes de una acción; si no se puede, lo dice.
function D:Can(lead)
  if not self:InGroup() then self:Toast("Primero tienes que estar en un grupo o banda.") return false end
  if lead and not self:IsLeader() then self:Toast("Solo el líder o un ayudante puede hacerlo.") return false end
  return true
end

function D:Channel()
  if select(2, IsInInstance()) == "pvp" then return "BATTLEGROUND" end
  if GetNumRaidMembers() > 0 then return "RAID" end
  if GetNumPartyMembers() > 0 then return "PARTY" end
end

function D:ClassColor(class)
  local c = class and RAID_CLASS_COLORS[class]
  return c and ("|cff%02x%02x%02x"):format(c.r * 255, c.g * 255, c.b * 255) or "|cffffffff"
end
function D:Colored(name, class) return self:ClassColor(class) .. (name or "?") .. "|r" end

-------------------------------------------------------------------------------
-- Chat: se trocea a 250 letras sin romper enlaces y se manda en cola, sin saturar
-------------------------------------------------------------------------------
function D.Split(msg, size)
  local out, cur, pos, _ = {}, "", 1, nil
  local function push(tok)
    if #cur + #tok > size and cur:find("%S") then out[#out + 1] = D.Trim(cur); cur = "" end
    while #tok > size do out[#out + 1] = tok:sub(1, size); tok = tok:sub(size + 1) end
    cur = cur .. tok
  end
  while pos <= #msg do
    local sp = msg:match("^%s+", pos)
    if sp then push(sp); pos = pos + #sp end
    local s, e = msg:find("|c%x%x%x%x%x%x%x%x|H.-|h.-|h|r", pos)
    if s ~= pos then _, e = msg:find("^[^%s|]+", pos); e = e or pos end
    if pos <= #msg then push(msg:sub(pos, e)); pos = e + 1 end
  end
  if cur:find("%S") then out[#out + 1] = D.Trim(cur) end
  return out
end

local chat, chatBusy = {}, false
local function pumpChat()
  local m = table.remove(chat, 1)
  if not m then chatBusy = false return end
  SendChatMessage(m[1], m[2], nil, m[3])
  D:After(0.35, pumpChat)
end
local function queueChat(msg, channel, target)
  -- los colores sueltos no se pueden mandar; los de un enlace sí
  msg = msg:gsub("|c%x%x%x%x%x%x%x%x([^|]-)|r", "%1")
  for _, part in ipairs(D.Split(msg, 250)) do chat[#chat + 1] = { part, channel, target } end
  if not chatBusy then chatBusy = true; pumpChat() end
end

--- Canal según el ajuste. AUTO: banda o grupo, y aviso de banda si se pide y se puede.
function D:OutChannel(warning)
  local c = self.db.chat.channel
  if c == "SELF" then return nil end
  if c == "AUTO" then
    local g = self:Channel()
    return (warning and g == "RAID" and self:IsLeader()) and "RAID_WARNING" or g
  end
  if (c == "RAID" or c == "RAID_WARNING") and not self:InRaid() then return self:Channel() end
  return c
end
function D:Announce(msg, warning)
  if not msg or msg == "" then return end
  local c = self:OutChannel(warning)
  if c then queueChat(msg, c) else self:Print(msg) end
end
function D:Whisper(name, msg) queueChat(msg, "WHISPER", name) end
--- A un canal por su clave: número, nombre de canal o RAID / PARTY / GUILD / SAY / YELL.
local PLAIN = { RAID = true, PARTY = true, GUILD = true, SAY = true, YELL = true, RAID_WARNING = true, OFFICER = true }
function D:SayChannel(msg, chan)
  if PLAIN[chan] then queueChat(msg, chan) return end
  local num = tonumber(chan) or GetChannelName(chan)
  if num and num > 0 then queueChat(msg, "CHANNEL", num) end
end

-------------------------------------------------------------------------------
-- Mensajes entre addons: "tipo\tid\tparte\ttotal\tdatos" (el mismo formato que la 1.x)
-------------------------------------------------------------------------------
D.comm, D.hasAddon = {}, {}          -- hasAddon[clave] = true si sabemos que lleva Dominion
local queue, sending, msgId = {}, false, 0
local function pump()
  local m = table.remove(queue, 1)
  if not m then sending = false return end
  SendAddonMessage(D.PREFIX, m[1], m[2], m[3])
  D:After(0.08, pump)
end
function D:Send(kind, payload, chan, target)
  chan = chan or self:Channel()
  if not chan then return false end
  msgId, payload = (msgId % 999) + 1, payload or ""
  local size = 220
  local total = math.max(1, math.ceil(#payload / size))
  for i = 1, total do
    queue[#queue + 1] = { table.concat({ kind, msgId, i, total, payload:sub((i - 1) * size + 1, i * size) }, "\t"), chan, target }
  end
  if not sending then sending = true; pump() end
  return true
end
local partial = {}
D:On("CHAT_MSG_ADDON", function(prefix, msg, chan, sender)
  if prefix ~= D.PREFIX then return end
  D.hasAddon[D:Key(sender)] = true
  local kind, id, i, total, data = msg:match("^([^\t]+)\t(%d+)\t(%d+)\t(%d+)\t(.*)$")
  if not kind then return end
  i, total = tonumber(i), tonumber(total)
  local key = sender .. ":" .. id .. ":" .. kind
  local p = partial[key]
  if not p or p.total ~= total then p = { n = 0, total = total }; partial[key] = p end
  if not p[i] then p[i] = data; p.n = p.n + 1 end
  if p.n < total then return end
  partial[key] = nil
  if D.comm[kind] then safe(D.comm[kind], table.concat(p, "", 1, total), sender, chan) end
end)

--- Tablas <-> texto: campos separados por \31 y filas por \30.
function D.Pack(rows, fs, rs)
  fs, rs = fs or "\31", rs or "\30"
  local bad = "[" .. (fs == "^" and "%^" or fs) .. rs .. "]"
  local out = {}
  for i, r in ipairs(rows) do
    local f = {}
    for k = 1, (r.n or #r) do f[k] = tostring(r[k] == nil and "" or r[k]):gsub(bad, "") end
    out[i] = table.concat(f, fs)
  end
  return table.concat(out, rs)
end
function D.Unpack(s, fs, rs)
  fs, rs = fs or "\31", rs or "\30"
  local rows = {}
  local function cut(text, sep)
    local t, p = {}, 1
    while true do
      local a = text:find(sep, p, true)
      if not a then t[#t + 1] = text:sub(p) return t end
      t[#t + 1] = text:sub(p, a - 1); p = a + 1
    end
  end
  for _, rec in ipairs(cut(s, rs)) do if rec ~= "" then rows[#rows + 1] = cut(rec, fs) end end
  return rows
end

-------------------------------------------------------------------------------
-- Utilidades
-------------------------------------------------------------------------------
local refreshing
function D:Refresh()
  if refreshing or not self.Window or not self.Window:IsOpen() then return end
  refreshing = true
  self:After(0.05, function() refreshing = nil; D.Window:Refresh() end)
end
function D:Open(key, arg) if self.Window then self.Window:Open(key, arg) end end
function D:Toast(text) if self.Window then self.Window:Toast(text) else self:Print(text) end end

--- Ejecuta una orden de otro addon ("/pull 10") si existe.
function D:RunSlash(cmd)
  local word, rest = cmd:match("^(%S+)%s*(.*)$")
  word = word:lower()
  for k, fn in pairs(SlashCmdList) do
    local i = 1
    while _G["SLASH_" .. k .. i] do
      if _G["SLASH_" .. k .. i]:lower() == word then safe(fn, rest or "") return true end
      i = i + 1
    end
  end
  return false
end

function D.Clock(s)
  s = math.max(0, math.floor((s or 0) + 0.5))
  if s >= 60 then return ("%d:%02d"):format(math.floor(s / 60), s % 60) end
  return s .. "s"
end
function D.Money(c)
  c = c or 0
  return ("|cffffd100%d|ro |cffc0c0c0%d|rp"):format(math.floor(c / 10000), math.floor(c / 100) % 100)
end

--- Patrón de una cadena del cliente: «%s recibe el botín: %s.» -> captura cada hueco (vale con %1$s).
function D.Pattern(s)
  s = s:gsub("%%%d%$", "%%")
  s = s:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
  return "^" .. s:gsub("%%s", "(.-)"):gsub("%%d", "(%%d+)") .. "$"
end
local P_ROLL = D.Pattern(RANDOM_ROLL_RESULT or "%s rolls %d (%d-%d)")
--- Dado del chat: nombre, número, mínimo, máximo.
function D.ParseRoll(msg)
  local name, r, lo, hi = msg:match(P_ROLL)
  if name then return name, tonumber(r), tonumber(lo), tonumber(hi) end
end
local P_LOOT = {}
for _, k in ipairs({ "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_SELF", "LOOT_ITEM_PUSHED_SELF" }) do if _G[k] then P_LOOT[#P_LOOT + 1] = { D.Pattern(_G[k]), true } end end
for _, k in ipairs({ "LOOT_ITEM_MULTIPLE", "LOOT_ITEM" }) do if _G[k] then P_LOOT[#P_LOOT + 1] = { D.Pattern(_G[k]) } end end
--- Botín del chat: quién y enlace.
function D.ParseLoot(msg)
  for _, p in ipairs(P_LOOT) do
    local a, b = msg:match(p[1])
    if a then
      if p[2] then if a:find("|Hitem:") then return UnitName("player"), a, true end
      elseif b and b:find("|Hitem:") then return a, b, false end
    end
  end
end

--- Barra de DBM, si está puesto y el ajuste lo permite.
function D:DBMBar(sec, text)
  if not self.db.extras.dbm or not DBM or not DBM.CreatePizzaTimer then return end
  safe(DBM.CreatePizzaTimer, DBM, sec, text, self:IsLeader())
end

--- Aviso grande en el centro de la pantalla.
function D:Big(text, sound)
  RaidNotice_AddMessage(RaidWarningFrame, text, ChatTypeInfo.RAID_WARNING)
  if sound ~= false then PlaySound("RaidWarning") end
end

-------------------------------------------------------------------------------
-- Órdenes
-------------------------------------------------------------------------------
D.commands = {}
function D:Command(words, fn) for w in words:gmatch("%S+") do self.commands[w] = fn end end
local function slash(msg)
  msg = D.Trim(msg)
  local word, rest = msg:match("^(%S+)%s*(.*)$")
  if not word then D.Window:Toggle() return end
  local fn = D.commands[word:lower()]
  if fn then fn(rest) else D:Print("no conozco «" .. word .. "». Prueba /wgd ayuda.") end
end
SLASH_WARGAMESDOMINION1 = "/wgd"
SLASH_WARGAMESDOMINION2 = "/dominion"
SlashCmdList.WARGAMESDOMINION = slash
D:OnLoad(function()
  if not IsAddOnLoaded("RaidDominion-main") and not IsAddOnLoaded("RaidDominion") then SLASH_WARGAMESDOMINION3 = "/rd" end
end)
