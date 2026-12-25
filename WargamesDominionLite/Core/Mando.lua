if WargamesDominionLite.reposo then return end --[[ Wargames Dominion 2 - Core/Mando.lua
     Órdenes de banda: pull, «¿Listos?» con informe, marcas, ausentes, botín, dificultad, Discord y objetivo.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local D = ns.D
local A = {}
D.Actions = A

-------------------------------------------------------------------------------
-- Pull
-------------------------------------------------------------------------------
local pull
function A:Pulling() return pull ~= nil end
function A:PullLeft() return pull and math.max(0, pull.ends - GetTime()) end
function A:Pull(sec)
  sec = math.max(0, math.min(60, math.floor(tonumber(sec) or 10)))
  if D:Owner("pull") and D:RunSlash("/pull " .. sec) then return end
  if not D:Can(true) then return end
  local was = pull
  if pull then D:Cancel(pull.timer); pull = nil end
  if sec == 0 then
    if was then D:Announce("PULL CANCELADO", true); D:DBMBar(0, "Pull") end
    D:Fire("WGD_PULL") return
  end
  D:DBMBar(sec, "Pull")
  D:Announce(("PULL EN %d SEGUNDOS · %s"):format(sec, D.db.plan), true)
  pull = { ends = GetTime() + sec, left = sec }
  pull.timer = D:Every(1, function()
    pull.left = pull.left - 1
    local n = pull.left
    if n <= 0 then D:Cancel(pull.timer); pull = nil; D:Announce(">> ¡A POR ÉL! <<", true); D:Fire("WGD_PULL")
    elseif n <= 5 or n == 10 then D:Announce(tostring(n)) end
  end)
  D:Fire("WGD_PULL")
end
-- si el combate empieza antes de tiempo, la cuenta se calla
D:On("PLAYER_REGEN_DISABLED", function() if pull then D:Cancel(pull.timer); pull = nil; D:Fire("WGD_PULL") end end)

-------------------------------------------------------------------------------
-- ¿Listos?
-------------------------------------------------------------------------------
local rc
A.ready = nil           -- último resultado: { no, wait, off, time }
function A:ReadyCheck(sec)
  if not D:Can(true) then return end
  sec = math.max(5, math.min(60, tonumber(sec) or 15))
  if rc then D:Cancel(rc.timer) end
  rc = { status = { [UnitName("player")] = "ok" } }
  DoReadyCheck()
  D:Announce(("¿LISTOS? %d segundos para responder"):format(sec), true)
  D:DBMBar(sec, "¿Listos?")
  rc.timer = D:After(sec, function() A:ReadyReport() end)
end
D:On("READY_CHECK_CONFIRM", function(unit, ready)
  local name = rc and UnitName(unit)
  if name then rc.status[name] = (ready == 1 or ready == true) and "ok" or "no" end
end)
D:On("READY_CHECK_FINISHED", function() if rc then A:ReadyReport() end end)
function A:ReadyReport()
  if not rc then return end
  D:Cancel(rc.timer)
  local no, wait, off = {}, {}, {}
  for _, m in ipairs(D:Members()) do
    if not m.online then off[#off + 1] = m.name
    elseif rc.status[m.name] == "no" then no[#no + 1] = m.name
    elseif not rc.status[m.name] then wait[#wait + 1] = m.name end
  end
  rc = nil
  self.ready = { no = no, wait = wait, off = off, time = GetTime(), ok = #no + #wait + #off == 0 }
  if self.ready.ok then D:Announce("¡TODOS LISTOS!", true) end
  if #no > 0 then D:Announce("NO LISTOS: " .. table.concat(no, ", ")) end
  if #wait > 0 then D:Announce("SIN RESPONDER: " .. table.concat(wait, ", ")) end
  if #off > 0 then D:Announce("DESCONECTADOS: " .. table.concat(off, ", ")) end
  D:Refresh()
end

-------------------------------------------------------------------------------
-- Marcas
-------------------------------------------------------------------------------
local MARKS = { T = { 1, 2 }, H = { 3, 4, 5, 6, 7 } }
function A:MarkMains()
  if not D:Can(true) then return end
  local used, parts = { T = 0, H = 0 }, {}
  for _, m in ipairs(D:Members()) do
    local list = MARKS[m.role]
    if list then
      used[m.role] = used[m.role] + 1
      local mark = list[used[m.role]]
      if mark then SetRaidTarget(m.unit, mark); parts[#parts + 1] = ("{rt%d} %s"):format(mark, m.name) end
    end
  end
  if #parts == 0 then D:Toast("No sé quién es tanque o sanador: pon los roles en «Plan» o «Grupos».") return end
  D:Announce("MARCAS: " .. table.concat(parts, "  "))
end
function A:ClearMarks()
  if not D:Can(true) then return end
  for _, m in ipairs(D:Members()) do if GetRaidTargetIndex(m.unit) then SetRaidTarget(m.unit, 0) end end
  if UnitExists("target") and GetRaidTargetIndex("target") then SetRaidTarget("target", 0) end
end

-------------------------------------------------------------------------------
-- Ausentes, botín, dificultad, Discord y objetivo
-------------------------------------------------------------------------------
function A:ReportAbsent()
  if not D:Can() then return end
  local off, far, zone0 = {}, {}, GetRealZoneText()
  for i = 1, GetNumRaidMembers() do
    local name, _, _, _, _, _, zone, online = GetRaidRosterInfo(i)
    if name and not online then off[#off + 1] = name
    elseif name and zone and zone0 and zone ~= zone0 then far[#far + 1] = name .. " (" .. zone .. ")" end
  end
  if #off + #far == 0 then D:Announce("Estamos todos.") return end
  if #off > 0 then D:Announce("DESCONECTADOS: " .. table.concat(off, ", ")) end
  if #far > 0 then D:Announce("FUERA DE LA ZONA: " .. table.concat(far, ", ")) end
end
local LOOT = { freeforall = "Libre", roundrobin = "Por turnos", master = "Maestro despojador", group = "Botín de grupo", needbeforegreed = "Necesidad antes que codicia" }
function A:LootName() return LOOT[GetLootMethod() or ""] or "?" end
function A:ToggleLoot()
  if not D:Can(true) then return end
  if GetLootMethod() == "master" then SetLootMethod("group"); D:Announce("BOTÍN: de grupo") else self:SetMaster(UnitName("player")) end
end
function A:SetMaster(name)
  if not D:Can(true) then return end
  name = name or (UnitIsPlayer("target") and UnitName("target")) or UnitName("player")
  SetLootMethod("master", name)
  D:Announce("MAESTRO DESPOJADOR: " .. name)
end
A.DIFFS = { { 1, "10 normal" }, { 2, "25 normal" }, { 3, "10 heroico" }, { 4, "25 heroico" } }
function A:DifficultyName() local d = self.DIFFS[GetRaidDifficulty() or 1]; return d and d[2] or "?" end
function A:Difficulty(id)
  if not D:Can(true) then return end
  SetRaidDifficulty(id)
  D:Announce("DIFICULTAD: " .. self.DIFFS[id][2])
end
function A:Discord()
  local link = D.db.chat.discord
  if not link or link == "" then
    D.UI.Ask("Enlace de Discord de la banda", "", function(t) D.db.chat.discord = D.Trim(t); if D.db.chat.discord ~= "" then A:Discord() end end)
    return
  end
  D:Announce("DISCORD: " .. link, true)
end
function A:TargetInfo()
  if not UnitExists("target") then D:Toast("Selecciona un objetivo primero.") return end
  local lvl = UnitLevel("target")
  local hp = UnitHealthMax("target") > 0 and math.floor(UnitHealth("target") / UnitHealthMax("target") * 100) or 0
  local extra = ""
  if UnitIsPlayer("target") then
    local g = GetGuildInfo("target")
    extra = " " .. (UnitRace("target") or "") .. " " .. (UnitClass("target") or "") .. (g and (" · <" .. g .. ">") or "")
  end
  local mark = GetRaidTargetIndex("target")
  D:Announce(("%sOBJETIVO: %s · nivel %s%s · vida %d%%"):format(mark and ("{rt" .. mark .. "} ") or "", UnitName("target"), lvl == -1 and "??" or lvl, extra, hp))
end
function A:ConvertRaid()
  if D:InRaid() then return end
  if GetNumPartyMembers() == 0 then D:Toast("Primero invita a alguien.") return end
  if D:Can(true) then ConvertToRaid() end
end

D.QUICK = {
  { "Pull", function() A:Pull(D.db.pull) end }, { "Cancelar pull", function() A:Pull(0) end },
  { "¿Listos?", function() A:ReadyCheck(D.db.ready) end }, { "Marcar tanques y sanadores", function() A:MarkMains() end },
  { "Quitar marcas", function() A:ClearMarks() end }, { "¿Quién falta?", function() A:ReportAbsent() end },
  { "Anunciar el plan", function() D:AnnouncePlan() end }, { "Enviar tarjetas", function() D:Deliver() end },
  { "Discord", function() A:Discord() end },
}
D:Command("pull", function(n) A:Pull(tonumber(n) or D.db.pull) end)
D:Command("listos", function() A:ReadyCheck(D.db.ready) end)
D:Command("marcas", function() A:MarkMains() end)
D:Command("falta faltan", function() A:ReportAbsent() end)
D:Command("anunciar", function() D:AnnouncePlan() end)
D:Command("enviar", function() D:Deliver() end)
