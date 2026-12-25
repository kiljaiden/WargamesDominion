--[[ Wargames Dominion 2 - Paginas/Plan.lua
     El plan del jefe: a la izquierda los jefes, en medio las tareas y los turnos, a la derecha tu gente.
     Arrastra un jugador a una tarea (o clic en él y clic en la tarea). Clic en una tarea: quién puede hacerla.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local D, UI = ns.D, ns.UI
local C = UI.C

local page, pick, cat = nil, nil, "all"
local closed = {}          -- bandas plegadas
local ROLE = { T = { "T", C.info }, H = { "S", C.good }, D = { "D", C.warn } }

local function put(item, name)
  if item.turn then
    local l = item.turn.players
    for _, n in ipairs(l) do if n == name then return end end
    if #l >= 6 then D:Toast("Seis por turno es el máximo.") return end
    l[#l + 1] = name
    D.sentAt = nil; D:Fire("WGD_TURNS"); D:Refresh()
  elseif item.task then
    local m = D:Member(name)
    if m and not D:Fits(item.task, m) then D:Toast(name .. " no puede con esto por su clase, pero lo he puesto.") end
    D:Assign(item.task.id, name)
  end
end
local function take(item, name)
  if item.turn then
    for i, n in ipairs(item.turn.players) do if n == name then table.remove(item.turn.players, i) break end end
    D.sentAt = nil; D:Fire("WGD_TURNS"); D:Refresh()
  else D:Unassign(item.task.id, name) end
end
local function hovered()
  for _, r in ipairs(page.tasks.rows) do if r:IsShown() and r.item and not r.item.head and MouseIsOver(r) then return r.item end end
end

local function candidates(item, anchor)
  local t = item.task or item.turn
  local loads, list = D:Loads(), {}
  for _, m in ipairs(D:Members()) do
    local f = D:Fits(t, m)
    if f then list[#list + 1] = { m = m, f = f, n = loads[D:Key(m.name)] or 0 } end
  end
  table.sort(list, function(a, b) if a.f ~= b.f then return a.f > b.f elseif a.n ~= b.n then return a.n < b.n end return a.m.name < b.m.name end)
  local items = { { text = t.name, title = true } }
  for _, x in ipairs(list) do
    items[#items + 1] = { text = D:Colored(x.m.name, x.m.class) .. (x.n > 0 and ("  |cff888888" .. x.n .. " tareas|r") or ""), func = function() put(item, x.m.name) end }
    if #items > 26 then break end
  end
  if #list == 0 then items[2] = { text = "Nadie del grupo puede (" .. (D:ClassNames(t.class) or "?") .. ")", color = C.dim } end
  items[#items + 1] = { text = "Escribir un nombre...", color = C.dim, func = function() UI.Ask("¿Quién hace «" .. t.name .. "»?", "", function(v) v = D.Trim(v); if v ~= "" then put(item, v) end end) end }
  if item.turn then items[#items + 1] = { text = "Quitar este turno", color = C.bad, func = function() D:RemoveTurn(item.index) end } end
  UI.Menu(anchor, items)
end

local function buildTasks(box)
  local AREA = 296
  page.tasks = UI.List(box, 32, function(r)
    r.ic = UI.Icon(r, 24); r.ic:SetPoint("LEFT", 6, 0)
    r.n = UI.Line(r, 12); r.n:SetPoint("LEFT", 36, 0); r.n:SetWidth(166)
    r.head = UI.Line(r, 12, C.gold); r.head:SetPoint("LEFT", 8, 0); r.head:SetPoint("RIGHT", -8, 0)
    r.empty = UI.Line(r, 11, C.faint); r.empty:SetPoint("RIGHT", -10, 0)
    r.chips = {}
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnClick", function(s)
      local it = s.item
      if it.add then
        local items = { { text = "¿Qué turno?", title = true } }
        for _, k in ipairs(D.TURN_KINDS) do items[#items + 1] = { text = k.name, icon = k.icon, func = function() D:AddTurn(k) end } end
        UI.Menu(s, items) return
      end
      if it.head then return end
      if pick then put(it, pick); pick = nil; D:Refresh() else candidates(it, s) end
    end)
    r.enter = function(s)
      local t = s.item.task or s.item.turn
      if not t then return end
      GameTooltip:SetOwner(s, "ANCHOR_BOTTOMRIGHT")
      GameTooltip:AddLine(t.name, C.gold[1], C.gold[2], C.gold[3])
      local desc = t.desc
      if s.item.turn then desc = "Se turnan en este orden. El addon mira quién lanza el hechizo y avisa al siguiente." end
      if desc and desc ~= "" then GameTooltip:AddLine(desc, 1, 1, 1, true) end
      local cl = D:ClassNames(t.class)
      if cl then GameTooltip:AddLine("Pueden: " .. cl, 0.7, 0.7, 0.7, true) end
      GameTooltip:AddLine("Suelta aquí a un jugador, o haz clic para elegir.", 0.5, 0.5, 0.5, true)
      GameTooltip:Show()
    end
  end, function(r, it)
    local head = it.head or it.add
    UI.Shown(r.ic, not head); UI.Shown(r.n, not head); UI.Shown(r.head, head)
    r:Select(false); r:SetAlpha(1)
    for _, c in ipairs(r.chips) do c:Hide() end
    if head then
      r.empty:SetText("")
      r.head:SetText(it.head and it.head:upper() or "+ Añadir un turno (cortes, redirecciones, Renacer...)")
      local k = it.head and C.gold or C.dim; r.head:SetTextColor(k[1], k[2], k[3])
      return
    end
    local t = it.task or it.turn
    r.ic:SetTexture(t.icon or "Interface\\Icons\\INV_Misc_QuestionMark"); r.n:SetText(t.name)
    local who = it.turn and it.turn.players or D:Assigned(t.id)
    r.empty:SetText(#who == 0 and (D.Dragging() and "suéltalo aquí" or "nadie") or "")
    local w = math.min(94, math.floor(AREA / math.max(1, #who)) - 4)
    for i, name in ipairs(who) do
      local c = r.chips[i]
      if not c then
        c = UI.Button(r, "", 80, 22, "soft"); r.chips[i] = c
        UI.Tip(c, "Clic: quitarlo")
        c:SetScript("OnClick", function(s) take(r.item, s.who) end)
        D.Draggable(c, function(s) return { name = s.who, class = s.class } end, function(p)
          local to = hovered()
          if to == r.item then return end
          take(r.item, p.name); if to then put(to, p.name) end
        end)
      end
      local m = page.here[D:Key(name)]
      c.who, c.class = name, m and m.class
      c.tipTitle = name .. (m and "" or " (no está)")
      c:SetWidth(w); c:ClearAllPoints(); c:SetPoint("RIGHT", -6 - (#who - i) * (w + 4), 0)
      c:SetText((it.turn and (i .. ". ") or "") .. (m and D:Colored(name, m.class) or ("|cffff6a60" .. name .. "|r")))
      local seen = D.seenBy[D:Key(name)]
      c.edge:Color(seen == "ok" and C.good or (m and (it.turn or D:Fits(t, m))) and C.line or C.bad, 1)
      c:Show()
    end
  end)
end

local function build(pg)
  page = pg
  -- jefes
  local left = UI.Card(pg); left:SetPoint("TOPLEFT", 12, -12); left:SetPoint("BOTTOMLEFT", 12, 54); left:SetWidth(196)
  pg.bosses = UI.List(left, 23, function(r)
    r.t = UI.Line(r, 11); r.t:SetPoint("LEFT", 8, 0); r.t:SetPoint("RIGHT", -24, 0)
    r.n = UI.Line(r, 11, C.gold); r.n:SetPoint("RIGHT", -7, 0)
    r:SetScript("OnClick", function(s)
      if s.item.raid then closed[s.item.raid] = not closed[s.item.raid]; D:Refresh() else D:SetPlan(s.item.boss) end
    end)
  end, function(r, it)
    if it.raid then
      r.t:SetText((closed[it.raid] and "+ " or "- ") .. it.raid); r.t:SetTextColor(C.dim[1], C.dim[2], C.dim[3]); r.n:SetText(""); r:Select(false)
    else
      local n = D:PlanCount(it.boss)
      r.t:SetText(it.boss == "General" and "Plan general" or it.boss); r.t:SetTextColor(C.text[1], C.text[2], C.text[3]); r.n:SetText(n > 0 and n or "")
      r:Select(it.boss == D.db.plan)
    end
  end)
  pg.bosses:SetPoint("TOPLEFT", 5, -5); pg.bosses:SetPoint("BOTTOMRIGHT", -13, 5)

  -- tareas
  local mid = UI.Card(pg); mid:SetPoint("TOPLEFT", left, "TOPRIGHT", 8, 0); mid:SetPoint("BOTTOMRIGHT", -204, 54)
  pg.tabs = {}
  local tabs = { { "all", "Todo" }, { "used", "Repartidas" } }
  for _, c in ipairs(D.CATS) do tabs[#tabs + 1] = { c.key, c.key == "auras" and "Auras" or c.name } end
  tabs[#tabs + 1] = { "turns", "Turnos" }
  local x = 6
  for _, t in ipairs(tabs) do
    local b = UI.Button(mid, t[2], 60, 22, "ghost", function() cat = t[1]; pg.tasks.off = 0; D:Refresh() end)
    b:Fit(12); b:SetPoint("TOPLEFT", x, -6); x = x + b:GetWidth() + 2; pg.tabs[t[1]] = b
  end
  buildTasks(mid)
  pg.tasks:SetPoint("TOPLEFT", 6, -34); pg.tasks:SetPoint("BOTTOMRIGHT", -14, 6)

  -- gente
  local right = UI.Card(pg); right:SetPoint("TOPRIGHT", -12, -12); right:SetPoint("BOTTOMRIGHT", -12, 54); right:SetWidth(184)
  pg.hint = UI.Line(right, 10, C.dim); pg.hint:SetPoint("TOPLEFT", 8, -7); pg.hint:SetPoint("RIGHT", -6, 0)
  pg.people = UI.List(right, 25, function(r)
    r.ic = UI.Icon(r, 18); r.ic:SetPoint("LEFT", 5, 0)
    r.role = UI.Line(r, 11); r.role:SetPoint("LEFT", 27, 0)
    r.n = UI.Line(r, 12); r.n:SetPoint("LEFT", 40, 0); r.n:SetPoint("RIGHT", -24, 0)
    r.k = UI.Line(r, 11, C.gold); r.k:SetPoint("RIGHT", -7, 0)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnClick", function(s, m)
      if m == "RightButton" then UI.Menu(s, D.PlayerItems(s.item)) return end
      pick = pick ~= s.item.name and s.item.name or nil; D:Refresh()
    end)
    r.enter = function(s)
      GameTooltip:SetOwner(s, "ANCHOR_LEFT"); GameTooltip:AddLine(D:Colored(s.item.name, s.item.class))
      for _, t in ipairs(D:TasksOf(s.item.name)) do GameTooltip:AddLine("- " .. t.item.name, 1, 1, 1) end
      GameTooltip:AddLine("Arrástralo a una tarea. Clic derecho: cambiar rol.", 0.6, 0.6, 0.6, true); GameTooltip:Show()
    end
    D.Draggable(r, function(s) return s.item end, function(p) local to = hovered(); if to then put(to, p.name) end end)
  end, function(r, m)
    UI.ClassIcon(r.ic, m.class); r.n:SetText(D:Colored(m.name, m.class))
    local ro = ROLE[m.role]; r.role:SetText(ro[1]); r.role:SetTextColor(ro[2][1], ro[2][2], ro[2][3])
    local n = pg.loads[D:Key(m.name)]; r.k:SetText(n or ""); r:SetAlpha(m.online and 1 or 0.45); r:Select(pick == m.name)
  end)
  pg.people:SetPoint("TOPLEFT", 5, -24); pg.people:SetPoint("BOTTOMRIGHT", -13, 5)

  -- acciones
  local auto = UI.Button(pg, "Repartir solo", 130, 32, "soft", function() local n = D:Suggest(); D:Toast(n > 0 and (n .. " tareas repartidas entre quienes pueden hacerlas.") or "No queda nada que pueda repartir.") end, "Interface\\Icons\\INV_Misc_Gear_01")
  auto:SetPoint("BOTTOMLEFT", 12, 12); UI.Tip(auto, "Repartir solo", "Rellena lo que está vacío según clase, rol y quién tiene menos trabajo. No toca lo que ya pusiste.")
  pg.fix = UI.Button(pg, "", 130, 32, "danger", function() D:Toast(D:FixPlan() .. " tareas arregladas.") end); pg.fix:SetPoint("LEFT", auto, "RIGHT", 8, 0)
  UI.Tip(pg.fix, "Arreglar", "Cambia a los que no están, están desconectados o no pueden con su tarea.")
  local more = UI.Button(pg, "Más...", 80, 32, "ghost", function(b)
    local copy = { { text = "Copiar a este jefe desde...", title = true } }
    for name in pairs(D.db.plans) do if name ~= D.db.plan and D:PlanCount(name) > 0 then copy[#copy + 1] = { text = name, func = function() D:CopyPlan(name) end } end end
    table.sort(copy, function(a, c) if a.title ~= c.title then return a.title == true end return a.text < c.text end)
    UI.Menu(b, {
      { text = "Copiar de otro jefe", sub = copy },
      { text = "Compartir como texto", func = function() UI.Long("Copia este texto (Ctrl+C) y pásalo por Discord.", D:ExportPlan()) end },
      { text = "Cargar un texto", func = function() UI.Long("Pega aquí el plan que te han pasado (Ctrl+V).", "", function(t) D:ImportPlan(t) end, "Cargar") end },
      { text = "Plan nuevo con otro nombre", func = function() UI.Ask("Nombre del plan (si es el de un jefe, saldrá al seleccionarlo)", UnitExists("target") and UnitName("target") or "", function(t) D:SetPlan(D.Trim(t)) end) end },
      { text = "Pedir el plan al líder", func = function() D:RequestPlan() end },
      { text = "Editar la lista de tareas", func = function() D:Open("listas") end },
      { text = "Vaciar este plan", color = C.bad, func = function() UI.Confirm("¿Quitar a todos de las tareas de «" .. D.db.plan .. "»?", function() D:ClearPlan() end) end },
    })
  end); more:SetPoint("LEFT", pg.fix, "RIGHT", 8, 0)
  local send = UI.Button(pg, "Enviar a cada uno", 160, 32, "main", function() D:Deliver() end); send:SetPoint("BOTTOMRIGHT", -12, 12)
  UI.Tip(send, "Enviar a cada uno", "Quien tiene el addon recibe su tarjeta; a los demás les susurro lo suyo. El borde verde dice quién ha pulsado «Entendido».")
  local ann = UI.Button(pg, "Anunciar", 100, 32, "soft", function() D:AnnouncePlan() end); ann:SetPoint("RIGHT", send, "LEFT", -8, 0)
  pg.sent = UI.Line(pg, 11, C.dim); pg.sent:SetPoint("RIGHT", ann, "LEFT", -12, 0)
end

local function show(pg)
  pg.here, pg.loads = D:HereSet(), D:Loads()
  local b = { { boss = "General" } }
  for _, n in ipairs(D:CustomPlans()) do b[#b + 1] = { boss = n } end
  for _, r in ipairs(D.BOSSES) do
    b[#b + 1] = { raid = r[1] }
    if not closed[r[1]] then for _, n in ipairs(r[2]) do b[#b + 1] = { boss = n } end end
  end
  pg.bosses:SetData(b)
  for k, t in pairs(pg.tabs) do t:SetActive(k == cat) end
  local rows, p = {}, D:Plan()
  if cat ~= "turns" then
    for _, c in ipairs(D.CATS) do
      if cat == "all" or cat == "used" or cat == c.key then
        local first = true
        for _, it in ipairs(D.db.lists[c.key]) do
          if cat ~= "used" or (p[it.id] and #p[it.id] > 0) then
            if first then rows[#rows + 1] = { head = c.name }; first = false end
            rows[#rows + 1] = { task = it }
          end
        end
      end
    end
  end
  if cat == "all" or cat == "used" or cat == "turns" then
    rows[#rows + 1] = { head = "Turnos" }
    for i, t in ipairs(D:Turns()) do rows[#rows + 1] = { turn = t, index = i } end
    rows[#rows + 1] = { add = true }
  end
  pg.tasks:SetData(rows)
  local ms, ord = D:Members(), { T = 1, H = 2, D = 3 }
  table.sort(ms, function(a, c) if a.role ~= c.role then return ord[a.role] < ord[c.role] elseif a.class ~= c.class then return (a.class or "") < (c.class or "") end return a.name < c.name end)
  pg.people:SetData(ms)
  pg.hint:SetText(pick and ("Ahora pulsa la tarea de " .. pick) or (#ms .. " personas · arrástralas"))
  local bad = #D:PlanProblems()
  UI.Shown(pg.fix, bad > 0); pg.fix:SetText("Arreglar (" .. bad .. ")")
  local ok = 0
  for _, v in pairs(D.seenBy) do if v == "ok" then ok = ok + 1 end end
  pg.sent:SetText(D.sentAt and ("Enviado · " .. ok .. " entendidos") or D:PlanCount(D.db.plan) > 0 and "Sin enviar" or "")
end
-- al empezar por primera vez, solo se despliega la banda en la que estás
D:OnLoad(function() local r = D:RaidOf(D.db.plan) or D.BOSSES[1][1]; for _, x in ipairs(D.BOSSES) do closed[x[1]] = x[1] ~= r end end)
D:On("WGD_PLAN", function(n) local r = D:RaidOf(n); if r then closed[r] = false end end)

D:AddSection({ key = "plan", order = 2, group = "Antes", name = "Plan", icon = "Interface\\Icons\\INV_Scroll_03",
  desc = "Qué hace cada uno en cada jefe. Arrastra a tu gente a las tareas y a los turnos.", build = build, show = show,
  badge = function() local n = D:PlanCount(D.db.plan); return n > 0 and n or "" end })
