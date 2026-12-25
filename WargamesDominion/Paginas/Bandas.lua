--[[ Wargames Dominion 2 - Paginas/Bandas.lua
     Tus bandas fijas (invitar, asistencia, sanciones, notas) y las fichas de la gente que conoces.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local D, UI = ns.D, ns.UI
local C = UI.C
local filter = "all"
local FILTERS = { { "all", "Todos" }, { "T", "Tanques" }, { "H", "Sanadores" }, { "D", "Daño" }, { "here", "Han venido" }, { "miss", "Faltan" }, { "ban", "Sancionados" } }

local function playerMenu(p, b, anchor)
  local function roles(field)
    local t = { { text = field == "role" and "Rol principal" or "Segundo rol", title = true } }
    for _, r in ipairs(D.ROLES) do t[#t + 1] = { text = r[3] .. r[2] .. "|r", checked = p[field] == r[1], func = function() p[field] = r[1]; D:Refresh() end } end
    t[#t + 1] = { text = "Ninguno", func = function() p[field] = nil; D:Refresh() end }
    return t
  end
  local function points(n) return function() p.points = math.max(0, (p.points or 0) + n); D:Refresh() end end
  local k = D:Key(p.name)
  UI.Menu(anchor, {
    { text = D:Colored(p.name, p.class), title = true },
    { text = "Rol principal", sub = roles("role") }, { text = "Segundo rol", sub = roles("dual") },
    { text = "Asistencia +1", func = points(1) }, { text = "Asistencia -1", func = points(-1) },
    { text = p.leader and "Quitar de los líderes" or "Es uno de los líderes", func = function() p.leader = not p.leader; D:Refresh() end },
    { text = "Nivel de equipo (GS)...", func = function() UI.Ask("GS de " .. p.name, p.gs or "", function(t) p.gs = tonumber(t); D:Refresh() end) end },
    { text = "Nota...", func = function() UI.Ask("Nota sobre " .. p.name .. " (se ve en todas tus bandas)", D.db.notes[k], function(t) t = D.Trim(t); D.db.notes[k] = t ~= "" and t or nil; D:Refresh() end) end },
    { text = p.sanction and "Quitar la sanción" or "Sancionar...", func = function()
      if p.sanction then p.sanction = nil; D:Refresh() else UI.Ask("Motivo de la sanción de " .. p.name, "", function(t) t = D.Trim(t); p.sanction = t ~= "" and t or "Sin motivo"; D:Refresh() end) end end },
    { text = "Invitar", func = function() InviteUnit(p.name) end },
    { text = "Susurrarle la invitación", func = function() D:Whisper(p.name, D:InviteText(b)) end },
    { text = "Ver su ficha", func = function() D:Open("personas", p.name) end },
    { text = "Quitar de la banda", color = C.bad, func = function() UI.Confirm("¿Quitar a " .. p.name .. " de " .. b.name .. "?", function()
      for i, x in ipairs(b.players) do if x == p then table.remove(b.players, i) break end end
      D:Refresh() end) end },
  })
end
local function bandMenu(b, anchor)
  UI.Menu(anchor, {
    { text = b.name, title = true },
    { text = "Cambiar el nombre...", func = function() UI.Ask("Nombre de la banda", b.name, function(t) t = D.Trim(t); if t ~= "" then b.name = t; D:Refresh() end end) end },
    { text = "Horario...", func = function() UI.Ask("Horario (por ejemplo: miércoles y domingo, 21:00)", b.schedule, function(t) b.schedule = D.Trim(t); D:Refresh() end) end },
    { text = "GS mínimo...", func = function() UI.Ask("GS mínimo para entrar (0 = da igual)", b.minGS or 0, function(t) b.minGS = tonumber(t) or 0; D:Refresh() end) end },
    { text = "Texto de invitación...", func = function() UI.Ask("El primer %s es la banda y el segundo, el horario", b.invite or "Hola, montamos %s%s. Acepta la invitación o escríbeme para entrar.", function(t) b.invite = t end) end },
    { text = "Asistencia a cero", func = function() UI.Confirm("¿Poner a cero la asistencia de " .. b.name .. "?", function() for _, p in ipairs(b.players) do p.points = 0 end D:Refresh() end) end },
    { text = "Borrar la banda", color = C.bad, func = function() UI.Confirm(("¿Borrar «%s» con sus %d jugadores?"):format(b.name, #b.players), function() table.remove(D.db.bands, D.db.bandSel); D.db.bandSel = 1; D:Refresh() end) end },
  })
end

local function build(pg)
  local left = UI.Card(pg, "Tus bandas", "Interface\\Icons\\INV_Banner_03"); left:SetPoint("TOPLEFT", 12, -12); left:SetPoint("BOTTOMLEFT", 12, 54); left:SetWidth(214)
  pg.bands = UI.List(left, 44, function(r)
    r.ic = UI.Icon(r, 30); r.ic:SetPoint("LEFT", 7, 0)
    r.n = UI.Line(r, 13); r.n:SetPoint("TOPLEFT", 44, -6); r.n:SetPoint("RIGHT", -4, 0)
    r.s = UI.Line(r, 10, C.dim); r.s:SetPoint("TOPLEFT", 44, -24); r.s:SetPoint("RIGHT", -4, 0)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnClick", function(s, m) D.db.bandSel = s.index; D:Refresh(); if m == "RightButton" then bandMenu(s.item, s) end end)
  end, function(r, b, i)
    r.ic:SetTexture(b.icon or "Interface\\Icons\\INV_Banner_02"); r.n:SetText(b.name)
    r.s:SetText(#b.players .. " personas" .. ((b.schedule or "") ~= "" and (" · " .. b.schedule) or "")); r:Select(i == D.db.bandSel)
  end)
  pg.bands:SetPoint("TOPLEFT", 6, -34); pg.bands:SetPoint("BOTTOMRIGHT", -14, 6)
  UI.Button(pg, "+ Banda nueva", 214, 32, "main", function() UI.Ask("Nombre de la banda", "", function(t) t = D.Trim(t); if t ~= "" then D:NewBand(t) end end) end):SetPoint("BOTTOMLEFT", 12, 12)

  local box = UI.Card(pg, "Gente", "Interface\\Icons\\INV_Misc_GroupLooking"); box:SetPoint("TOPLEFT", left, "TOPRIGHT", 8, 0); box:SetPoint("BOTTOMRIGHT", -12, 54)
  pg.box = box
  pg.opt = UI.Button(box, "Opciones", 90, 22, "soft", function(s) bandMenu(D:Band(), s) end); pg.opt:SetPoint("TOPRIGHT", -8, -6)
  pg.fl = {}
  local x = 8
  for _, f in ipairs(FILTERS) do
    local b = UI.Button(box, f[2], 60, 22, "ghost", function() filter = f[1]; D:Refresh() end); b:Fit(14); b:SetPoint("TOPLEFT", x, -34); x = x + b:GetWidth() + 2; pg.fl[f[1]] = b
  end
  for _, h in ipairs({ { 40, "Nombre" }, { 210, "Rol" }, { 318, "Segundo" }, { 426, "GS" }, { 480, "Asist." }, { 534, "Notas" } }) do local t = UI.Line(box, 10, C.faint); t:SetPoint("TOPLEFT", h[1], -62); t:SetText(h[2]) end
  pg.list = UI.List(box, 28, function(r)
    r.ic = UI.Icon(r, 20); r.ic:SetPoint("LEFT", 6, 0)
    local function col(xx, w, size) local t = UI.Line(r, size or 12); t:SetPoint("LEFT", xx, 0); t:SetWidth(w); return t end
    r.n, r.role, r.dual, r.gs, r.pts = col(32, 166), col(202, 104), col(310, 104), col(418, 50), col(480, 40)
    r.note = UI.Line(r, 11, C.dim); r.note:SetPoint("LEFT", 526, 0); r.note:SetPoint("RIGHT", -6, 0)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnClick", function(s) playerMenu(s.item, D:Band(), s) end)
    r.enter = function(s)
      local note = D.db.notes[D:Key(s.item.name)]
      if not note and not s.item.sanction then return end
      GameTooltip:SetOwner(s, "ANCHOR_LEFT"); GameTooltip:AddLine(D:Colored(s.item.name, s.item.class))
      if s.item.sanction then GameTooltip:AddLine("Sancionado: " .. s.item.sanction, 1, 0.35, 0.35, true) end
      if note then GameTooltip:AddLine(note, 1, 1, 1, true) end
      GameTooltip:Show()
    end
  end, function(r, p)
    local b, here = D:Band(), pg.here[D:Key(p.name)]
    UI.ClassIcon(r.ic, p.class)
    r.n:SetText((p.leader and "|cffffca60*|r " or "") .. D:Colored(p.name, p.class) .. (here and "  |cff61d675aquí|r" or ""))
    r.role:SetText(D:RoleText(p.role)); r.dual:SetText(p.dual and D:RoleText(p.dual) or "")
    local low = p.gs and (b.minGS or 0) > p.gs
    r.gs:SetText(p.gs and ((low and "|cffff6a60" or "|cffffffff") .. p.gs .. "|r") or ""); r.pts:SetText(p.points or 0)
    r.note:SetText(p.sanction and ("|cffff6a60Sancionado: " .. p.sanction .. "|r") or D.db.notes[D:Key(p.name)] or "")
  end)
  pg.list:SetPoint("TOPLEFT", 8, -78); pg.list:SetPoint("BOTTOMRIGHT", -14, 8)
  pg.empty = UI.Text(box, 13, C.dim); pg.empty:SetPoint("CENTER"); pg.empty:SetWidth(430); pg.empty:SetJustifyH("CENTER")
  local prev
  local function need(fn) return function(s) local b = D:Band(); if b then fn(b, s) else D:Toast("Crea primero una banda.") end end end
  for _, t in ipairs({
    { "Invitar a los que faltan", "main", need(function(b) D:InviteBand(b) end), "Invita a los de la lista que no están (menos los sancionados). Pasa a banda sola cuando hace falta." },
    { "Susurrarles", "soft", need(function(b) local l = D:Missing(b); for _, p in ipairs(l) do D:Whisper(p.name, D:InviteText(b)) end D:Toast(#l .. " susurros.") end), "Manda el texto de invitación a los que faltan." },
    { "Pasar asistencia", "soft", need(function(b) D:Toast(("+1 de asistencia a %d."):format(D:Attended(b))) end), "Suma uno a los de la lista que están en el grupo." },
    { "Añadir a los del grupo", "soft", need(function(b) D:Toast(D:AddGroupToBand(b) .. " personas nuevas."); D:Refresh() end), "Mete en la banda a todos los que están ahora contigo y apunta su GS." },
    { "Añadir a mano", "ghost", need(function(b) UI.Ask("Nombre del jugador", UnitIsPlayer("target") and UnitName("target") or "", function(t) t = D.Trim(t); if t ~= "" then D:AddToBand(b, t, select(2, UnitClass(t))); D:Refresh() end end) end) },
  }) do
    local b = UI.Button(pg, t[1], 100, 32, t[2], t[3]); b:Fit(20)
    if prev then b:SetPoint("LEFT", prev, "RIGHT", 6, 0) else b:SetPoint("BOTTOMLEFT", 234, 12) end
    if t[4] then UI.Tip(b, t[1], t[4]) end
    prev = b
  end
end
local function show(pg)
  pg.here = D:HereSet()
  pg.bands:SetData(D.db.bands)
  for k, b in pairs(pg.fl) do b:SetActive(k == filter) end
  local b, data, n = D:Band(), {}, 0
  UI.Shown(pg.opt, b)
  for _, p in ipairs(b and b.players or {}) do
    local h = pg.here[D:Key(p.name)]
    if h then n = n + 1 end
    if filter == "all" or p.role == filter or (filter == "D" and p.role ~= "T" and p.role ~= "H") or (filter == "here" and h) or (filter == "miss" and not h) or (filter == "ban" and p.sanction) then data[#data + 1] = p end
  end
  local ord = { T = 1, H = 2, M = 3, R = 4 }
  table.sort(data, function(a, c) local x, y = ord[a.role] or 5, ord[c.role] or 5; if x ~= y then return x < y end return a.name < c.name end)
  pg.list:SetData(data)
  pg.box.title:SetText(b and ("%s · %d personas · %d aquí%s"):format(b.name, #b.players, n, b.lastAttendance and (" · última asistencia " .. b.lastAttendance) or "") or "Gente")
  UI.Shown(pg.empty, #data == 0)
  pg.empty:SetText(not b and "Crea tu primera banda con «+ Banda nueva».\nDespués, con tu gente en el grupo, pulsa «Añadir a los del grupo»." or #b.players == 0 and "Está vacía. Con tu gente en el grupo, pulsa «Añadir a los del grupo»." or "Nadie cumple este filtro.")
end
D:AddSection({ key = "bandas", order = 4, group = "Antes", name = "Bandas fijas", icon = "Interface\\Icons\\INV_Banner_02",
  desc = "Tu gente de siempre: quién falta, a quién invitar y cuántas veces ha venido cada uno.", build = build, show = show })

-------------------------------------------------------------------------------
-- Personas
-------------------------------------------------------------------------------
local sel
local function sheet(e)
  local L, c = {}, D:MyChar(e.name)
  local function add(s) L[#L + 1] = s end
  if c then add(("Tu personaje · nivel %d%s · %s%s"):format(c.level or 0, c.guild and (" · <" .. c.guild .. ">") or "", D.Money(c.money), c.gs and (" · GS " .. math.floor(c.gs)) or "")) end
  local today, month = D.Loot:Won(e.name)
  if month > 0 then add(("Piezas MAIN: %d hoy, %d en 30 días"):format(today, month)) end
  for _, x in ipairs((D:Attendance())) do if D:Key(x.name) == D:Key(e.name) then add(("Ha venido a %d de las últimas %d noches"):format(x.n, x.total)) end end
  add("\n|cffffca60Bandas|r")
  local any
  for _, b in ipairs(D.db.bands) do
    local p = D:BandPlayer(e.name, b)
    if p then any = true; add(("  %s: %s%s, asistencia %d%s"):format(b.name, D:RoleText(p.role), p.dual and (" / " .. D:RoleText(p.dual)) or "", p.points or 0, p.sanction and (" |cffff6a60sancionado: " .. p.sanction .. "|r") or "")) end
  end
  if not any then add("  No está en ninguna de tus bandas.") end
  local t = D:TasksOf(e.name)
  if #t > 0 then add("\n|cffffca60Tareas en " .. D.db.plan .. "|r"); for _, x in ipairs(t) do add("  " .. x.item.name) end end
  if c then
    local s = {}
    for _, x in ipairs(c.saved or {}) do if x.reset > time() then s[#s + 1] = ("  %s (%s) · se reinicia en %s"):format(x.name, x.diff or x.size or "?", SecondsToTime(x.reset - time())) end end
    if #s > 0 then add("\n|cffffca60Bandas y mazmorras hechas|r"); for _, x in ipairs(s) do add(x) end end
    s = {}
    for _, x in ipairs(c.currency or {}) do if (x.count or 0) > 0 then s[#s + 1] = ("%s: %d"):format(x.name, x.count) end end
    if #s > 0 then add("\n|cffffca60Monedas|r"); add("  " .. table.concat(s, " · ")) end
    add("\n|cffffca60Equipo|r")
    for i = 1, 19 do if c.equip and c.equip[i] then add(("  |cff999999%s|r %s"):format(D.SLOTS[i], c.equip[i])) end end
  end
  return table.concat(L, "\n")
end
local function buildP(pg)
  local left = UI.Card(pg); left:SetPoint("TOPLEFT", 12, -12); left:SetPoint("BOTTOMLEFT", 12, 12); left:SetWidth(270)
  pg.q = UI.Edit(left, 254, 26, "Busca un nombre...", function() D:Refresh() end); pg.q:SetPoint("TOPLEFT", 8, -8)
  pg.list = UI.List(left, 36, function(r)
    r.ic = UI.Icon(r, 24); r.ic:SetPoint("LEFT", 6, 0)
    r.n = UI.Line(r, 13); r.n:SetPoint("TOPLEFT", 38, -4); r.n:SetPoint("RIGHT", -4, 0)
    r.s = UI.Line(r, 10, C.dim); r.s:SetPoint("TOPLEFT", 38, -20); r.s:SetPoint("RIGHT", -4, 0)
    r:SetScript("OnClick", function(s) sel = s.item; pg.sf:SetVerticalScroll(0); D:Refresh() end)
  end, function(r, e)
    UI.ClassIcon(r.ic, e.class); r.n:SetText(D:Colored(e.name, e.class)); r.s:SetText(e.src); r:Select(sel and D:Key(sel.name) == D:Key(e.name))
  end)
  pg.list:SetPoint("TOPLEFT", 8, -42); pg.list:SetPoint("BOTTOMRIGHT", -14, 8)
  local box = UI.Card(pg); box:SetPoint("TOPLEFT", left, "TOPRIGHT", 8, 0); box:SetPoint("BOTTOMRIGHT", -12, 12)
  pg.ic = UI.Icon(box, 40); pg.ic:SetPoint("TOPLEFT", 14, -12)
  pg.t = UI.Line(box, 20); pg.t:SetPoint("LEFT", pg.ic, "RIGHT", 12, 0); pg.t:SetPoint("RIGHT", -12, 0)
  pg.sf = UI.Scroll(box); pg.sf:SetPoint("TOPLEFT", 16, -64); pg.sf:SetPoint("BOTTOMRIGHT", -18, 104)
  pg.body = UI.Text(pg.sf.child, 12); pg.body:SetPoint("TOPLEFT"); pg.body:SetPoint("RIGHT", -4, 0); pg.body:SetJustifyV("TOP"); pg.body:SetSpacing(3)
  local nt = UI.Line(box, 11, C.gold); nt:SetPoint("BOTTOMLEFT", 16, 84); nt:SetText("Tu nota (se guarda sola y se ve en todas tus bandas)")
  pg.note = UI.MultiEdit(box, function(t) if sel then t = D.Trim(t); D.db.notes[D:Key(sel.name)] = t ~= "" and t or nil end end)
  pg.note:SetPoint("BOTTOMLEFT", 14, 12); pg.note:SetPoint("RIGHT", -14, 0); pg.note:SetHeight(66)
end
local shownFor
local function showP(pg, arg)
  if arg then pg.q:Put("") end
  local list = D:KnownPeople(pg.q:GetText())
  if arg then sel = nil; for _, e in ipairs(list) do if D:Key(e.name) == D:Key(arg) then sel = e end end end
  sel = sel or list[1]
  pg.list:SetData(list)
  UI.Shown(pg.ic, sel); UI.Shown(pg.note, sel)
  if not sel then pg.t:SetText("Todavía no conozco a nadie"); pg.body:SetText("") return end
  UI.ClassIcon(pg.ic, sel.class); pg.t:SetText(D:Colored(sel.name, sel.class)); pg.body:SetText(sheet(sel)); pg.sf:Fit(pg.body:GetHeight() + 10)
  if shownFor ~= sel.name then shownFor = sel.name; pg.note:Put(D.db.notes[D:Key(sel.name)] or "") end
end
D:AddSection({ key = "personas", order = 8, group = "Lo tuyo", name = "Personas", icon = "Interface\\Icons\\INV_Misc_Book_12",
  desc = "Fichas de tus personajes y de cualquiera que conozcas, con tu nota sobre cada uno.", build = buildP, show = showP })
