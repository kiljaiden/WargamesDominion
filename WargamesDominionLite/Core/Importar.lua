if WargamesDominionLite.reposo then return end --[[ Wargames Dominion 2 - Core/Importar.lua
     Trae una vez los datos del usuario guardados por RaidDominion (listas, reglas, mecánicas, bandas, Discord)
     y desactiva RaidDominion para la próxima sesión. Solo se leen datos: nada de su código.
     También: quién es el dueño de cada función entre los addons de la comunidad.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local D = ns.D

local OLD = { "RaidDominion-main", "RaidDominion" }

local function cleanName(s)
  s = tostring(s or "")
  local inner = s:match("|h%[(.-)%]|h")
  if inner then s = inner end
  s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("^%[", ""):gsub("%]$", "")
  -- MAYÚSCULAS -> Tipo título
  if s == s:upper() then s = s:lower():gsub("^%l", string.upper) end
  return s
end

local CATMAP = { roles = "roles", abilities = "habilidades", buffs = "bufos", auras = "auras", mechanics = "mecanicas" }

function D:ImportRaidDominion(force)
  local src = _G.RaidDominionDB
  if type(src) ~= "table" then return false end
  if self.db.imported and not force then return false end
  local n = 0
  for old, new in pairs(CATMAP) do
    local list = src[old]
    if type(list) == "table" then
      local have = {}
      for _, it in ipairs(self.db.lists[new]) do have[it.name:lower()] = true end
      for _, it in ipairs(list) do
        if type(it) == "table" then
          local nm = cleanName(it.name or it.title)
          if nm ~= "" and not have[nm:lower()] then
            local spell = tonumber(tostring(it.name or ""):match("Hspell:(%d+)"))
            table.insert(self.db.lists[new], { id = self:NewId(), name = nm, icon = it.icon, spell = spell, desc = it.content or it.text })
            have[nm:lower()] = true
            n = n + 1
          end
        end
      end
    end
  end
  if type(src.rules) == "table" then
    local have = {}
    for _, r in ipairs(self.db.rules) do have[r.title:lower()] = true end
    for _, r in ipairs(src.rules) do
      if type(r) == "table" and r.title and not have[r.title:lower()] then
        table.insert(self.db.rules, { title = cleanName(r.title), icon = r.icon, text = r.content or "" })
        n = n + 1
      end
    end
  end
  if type(src.bands) == "table" then
    for _, b in ipairs(src.bands) do
      if type(b) == "table" and b.name then
        local nb = { name = b.name, icon = b.icon, schedule = b.schedule or "", minGS = tonumber(b.minGS) or 0, players = {} }
        for _, p in ipairs(b.players or {}) do
          if p.name then
            table.insert(nb.players, { name = p.name, class = p.class, role = (p.role ~= "" and p.role) or nil, dual = (p.dual ~= "" and p.dual) or nil,
              leader = p.leader == true or p.leader == "1" or p.leader == 1, sanction = p.sanction ~= "" and p.sanction or nil, points = tonumber(p.points) or 0, gs = tonumber(p.gs) })
            if p.notes and p.notes ~= "" then self.db.notes[self:Key(p.name)] = p.notes end
          end
        end
        table.insert(self.db.bands, nb)
        n = n + 1
      end
    end
  end
  if type(src.chat) == "table" and src.chat.discordLink and src.chat.discordLink ~= "" and self.db.chat.discord == "" then
    self.db.chat.discord = src.chat.discordLink
  end
  if type(src.playerNotes) == "table" then
    for k, v in pairs(src.playerNotes) do
      local txt = type(v) == "table" and (v.text or v.note) or v
      if type(txt) == "string" and txt ~= "" then self.db.notes[self:Key(k)] = txt end
    end
  end
  self.db.imported = true
  self:Print(("He traído %d elementos de RaidDominion (listas, reglas, bandas). Desde ahora usa |cffffd100/wgd|r."):format(n))
  return true
end

D:On("PLAYER_LOGIN", function()
  local any = false
  for _, a in ipairs(OLD) do if IsAddOnLoaded(a) then any = true end end
  if any then
    D:ImportRaidDominion()
    for _, a in ipairs(OLD) do DisableAddOn(a) end
    if not D.db.oldOff then
      D.db.oldOff = true
      D:Print("RaidDominion queda desactivado desde el próximo /reload: Wargames Dominion lo sustituye.")
    end
  end
end)

-------------------------------------------------------------------------------
-- Dueños de cada función: el especialista manda y aquí se puede usar igualmente
-------------------------------------------------------------------------------
local function prt(page) return function() if PathwatchRaidTools and PathwatchRaidTools.Hub then PathwatchRaidTools.Hub:Open(page) end end end
D.OWNERS = {
  pull = { { addon = "Centinela", label = "Centinela", slash = "/pull" } },
  botin = { { addon = "RaidRollRemix", label = "Raid Roll Remix", slash = "/raidroll" }, { addon = "EternalReapers", label = "Eternal Reapers", slash = "/er" } },
  reglas = { { addon = "WargamesReglas", label = "Wargames Reglas", slash = "/reglas" }, { addon = "PathwatchRaidTools", label = "Pathwatch Raid Tools", open = prt("reglas") } },
  reclutar = { { addon = "WargamesBuscadorBandas", label = "Buscador de Bandas", slash = "/bb mia" }, { addon = "WargamesSuite", label = "Wargames Suite", slash = "/wgs" } },
  revision = { { addon = "PathwatchRaidTools", label = "Pathwatch Raid Tools", open = prt("estado") } },
}
function D:Owner(func)
  for _, c in ipairs(self.OWNERS[func] or {}) do if IsAddOnLoaded(c.addon) then return c end end
end
function D:OpenOwner(func)
  local o = self:Owner(func)
  if not o then return end
  if o.open then o.open() else self:RunSlash(o.slash) end
end
--- Lo que lleva Dominion en la comunidad: asignaciones, planes por jefe y bandas.
function WargamesDominion_Dueno(func) return func == "asignaciones" or func == "planes" or func == "bandas" end
