if WargamesDominionLite.reposo then return end --[[ Wargames Dominion 2 - Core/Anuncios.lua
     Mensajes que se repiten: buscar gente (con lo que falta de verdad) y recordar una regla. El anuncio de gente se
     para solo cuando la banda está completa. También: sonidos de chat, errores rojos y anunciar un aura con un clic.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local D = ns.D
local S = {}
D.Spam = S

function S.Channels()
  local out = { { "GUILD", "Hermandad" }, { "SAY", "Decir" }, { "YELL", "Gritar" }, { "RAID", "Banda" } }
  local t = { GetChannelList() }
  for i = 1, #t, 2 do
    -- los canales ocultos de la comunidad no son para hablar
    local name = tostring(t[i + 1])
    if name:lower() ~= "wargames" and name:lower() ~= "pathwatch" then out[#out + 1] = { tostring(t[i]), t[i] .. ". " .. name } end
  end
  return out
end

--- Cuántos faltan de cada rol: tabla { T, H, D } y total.
function S:Need()
  local need, c, miss, sum = D.db.spam.need, D:Count(), {}, 0
  for _, k in ipairs({ "T", "H", "D" }) do miss[k] = math.max(0, (need[k] or 0) - c[k]); sum = sum + miss[k] end
  return miss, sum, (need.T or 0) + (need.H or 0) + (need.D or 0), c
end
function S:RecruitText()
  local b = D.db.bands[D.db.spam.band]
  local miss, _, total, c = self:Need()
  local parts, names = {}, { T = { "tanque", "tanques" }, H = { "sanador", "sanadores" }, D = { "de daño", "de daño" } }
  for _, k in ipairs({ "T", "H", "D" }) do if miss[k] > 0 then parts[#parts + 1] = miss[k] .. " " .. names[k][miss[k] == 1 and 1 or 2] end end
  local bits = { ("[%s] busca %s"):format(b and b.name or D.db.plan, #parts > 0 and table.concat(parts, ", ") or "gente") }
  if b and (b.minGS or 0) > 0 then bits[#bits + 1] = "GS " .. b.minGS .. "+" end
  if b and (b.schedule or "") ~= "" then bits[#bits + 1] = b.schedule end
  if (D.db.spam.text or "") ~= "" then bits[#bits + 1] = D.db.spam.text end
  return table.concat(bits, " · ") .. (" (%d/%d) Susúrrame"):format(c.all, total)
end
local function toAll(list, msg) for _, ch in ipairs(list) do D:SayChannel(msg, ch) end end
function S:SendRecruit() toAll(D.db.spam.channels, self:RecruitText()) end
function S:SendRule()
  local r = D.db.rules[D.db.rulesSpam.rule]
  if r then toAll(D.db.rulesSpam.channels, r.title:upper() .. ": " .. r.text) end
end

--- which = "recruit" | "rule"
function S:Toggle(which)
  if self[which] then D:Cancel(self[which]); self[which] = nil; D:Refresh() return end
  local cfg = which == "recruit" and D.db.spam or D.db.rulesSpam
  if #cfg.channels == 0 then D:Toast("Marca al menos un canal.") return end
  local function go()
    if which == "recruit" then
      local _, sum = S:Need()
      if sum == 0 then S:Toggle("recruit"); D:Toast("La banda está completa: anuncio parado.") return end
      S:SendRecruit()
    else S:SendRule() end
  end
  self[which] = D:Every(math.max(30, cfg.every), go)
  go()
  D:Refresh()
end

-------------------------------------------------------------------------------
-- Extras
-------------------------------------------------------------------------------
D.SOUNDS = { { "TellMessage", "Campanilla" }, { "RaidWarning", "Aviso de banda" }, { "ReadyCheck", "Tambor" }, { "QUESTADDED", "Misión" }, { "igPlayerInvite", "Invitación" }, { "LEVELUPSOUND", "Subida de nivel" } }
local EV = { soundWhisper = { "CHAT_MSG_WHISPER", "CHAT_MSG_BN_WHISPER" }, soundGuild = { "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER" },
  soundRaid = { "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING" }, soundParty = { "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER" } }
local last = 0
for key, list in pairs(EV) do
  for _, e in ipairs(list) do
    D:On(e, function(_, sender)
      local x = D.db.extras
      if not x.sounds or not x[key] or sender == UnitName("player") or GetTime() - last < 1 then return end
      last = GetTime(); PlaySound(x[key .. "Snd"] or "TellMessage")
    end)
  end
end
function D:ApplyErrors()
  if self.db.extras.errors then UIErrorsFrame:UnregisterEvent("UI_ERROR_MESSAGE"); self.errorsOff = true
  elseif self.errorsOff then UIErrorsFrame:RegisterEvent("UI_ERROR_MESSAGE"); self.errorsOff = nil end
end
D:On("PLAYER_LOGIN", function() D:ApplyErrors() end)

local hooked = {}
local AURAS = { { "BuffButton", "player", "HELPFUL" }, { "DebuffButton", "player", "HARMFUL" }, { "TargetFrameBuff", "target", "HELPFUL" }, { "TargetFrameDebuff", "target", "HARMFUL" } }
local function say(btn, unit, filter)
  if not D.db.extras.auraClick then return end
  local name, _, _, count, _, _, expires = UnitAura(unit, btn:GetID(), filter)
  if not name then return end
  local left = expires and expires > 0 and expires - GetTime()
  D:Announce(("%s %s%s%s"):format(unit == "player" and "Tengo" or UnitName(unit) .. " tiene", name, (count or 0) > 1 and (" x" .. count) or "", left and (" (quedan " .. D.Clock(left) .. ")") or ""))
end
local function hook()
  for _, p in ipairs(AURAS) do
    local i = 1
    while _G[p[1] .. i] do
      local b = _G[p[1] .. i]
      if not hooked[b] then
        hooked[b] = true
        b:HookScript("OnMouseUp", function(s, m) if m == "LeftButton" and not IsModifierKeyDown() then say(s, p[2], p[3]) end end)
      end
      i = i + 1
    end
  end
end
local soon
local function later() if not soon then soon = true; D:After(0.2, function() soon = nil; hook() end) end end
D:On("UNIT_AURA", function(u) if u == "player" or u == "target" then later() end end)
D:On("PLAYER_TARGET_CHANGED", later)

-------------------------------------------------------------------------------
-- Minijuego «Los dos baúles». El líder lo dirige; quien tenga el addon elige con botones.
-------------------------------------------------------------------------------
local G = {}
D.Game = G
function G:Reset()
  self.state, self.parity = "SETUP", "PARES"
  self.p1, self.p2, self.first, self.second, self.pick, self.prizeIn = nil, nil, nil, nil, nil, nil
  D:Refresh()
end
local function tell(m) D:Announce("[Baúles] " .. m, true) end
function G:Sync(turn) D:Send("MJ", D.Pack({ { self.state, self.p1 or "", self.p2 or "", turn or "" } })) end
function G:Roll()
  if not (self.p1 and self.p2) or self.p1 == self.p2 then D:Toast("Elige a dos jugadores distintos.") return end
  self.state, self.prizeIn = "ROLL", math.random(2)
  tell(("%s (%s) contra %s (%s). ¡Tiro el dado!"):format(self.p1, self.parity, self.p2, self.parity == "PARES" and "NONES" or "PARES"))
  RandomRoll(1, 100); D:Refresh()
end
D:On("CHAT_MSG_SYSTEM", function(msg)
  if G.state ~= "ROLL" then return end
  local name, roll = D.ParseRoll(msg)
  if name ~= UnitName("player") then return end
  local even = roll % 2 == 0
  local one = (G.parity == "PARES") == even
  G.first, G.second, G.state = one and G.p1 or G.p2, one and G.p2 or G.p1, "CHOOSE"
  tell(("Sale %d (%s). %s elige baúl: 1 o 2."):format(roll, even and "par" or "impar", G.first))
  G:Sync(G.first); D:Refresh()
end)
function G:Choose(n)
  if self.state ~= "CHOOSE" then return end
  self.pick, self.state = n, "STEAL"
  tell(("%s se queda el baúl %d. %s: ¿se lo robas o te quedas el %d?"):format(self.first, n, self.second, 3 - n))
  self:Sync(self.second); D:Refresh()
end
function G:Steal(steal)
  if self.state ~= "STEAL" then return end
  local mine = steal and 3 - self.pick or self.pick          -- el que le queda al primero
  tell(steal and (self.second .. " ¡ROBA el baúl " .. self.pick .. "!") or (self.second .. " se queda el baúl " .. (3 - self.pick) .. "."))
  self.state = "END"
  local prize, win = self.prizeIn, mine == self.prizeIn and self.first or self.second
  D:After(2, function() tell(("El premio estaba en el %d. ¡GANA %s%s!"):format(prize, win, (G.prize or "") ~= "" and (": " .. G.prize) or "")); G:Sync("") end)
  D:Refresh()
end
D:OnLoad(function() G:Reset() end)
D.comm.MJ = function(data, sender)
  local r = D.Unpack(data)[1]
  if r and sender ~= UnitName("player") then D:Fire("WGD_GAME", r[1], r[4] == UnitName("player"), sender) end
end
D.comm.MJR = function(data, sender)
  if (data == "C1" or data == "C2") and sender == G.first then G:Choose(tonumber(data:sub(2)))
  elseif (data == "S1" or data == "S0") and sender == G.second then G:Steal(data == "S1") end
end
