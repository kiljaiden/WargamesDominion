if WargamesDominionLite.reposo then return end --[[ Wargames Dominion Lite - la ventana pequeña: esta noche, tareas y ajustes.
     Mismo motor que el completo: recibe y envía planes, tarjetas, turnos y relevos con quien lleve cualquiera de los dos.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local D, UI = ns.D, ns.UI
local C, A = UI.C, D.Actions
D.UI = UI
D.Window = UI.Window({ name = "WargamesDominionFrame", title = "Dominion", sub = "Lite", logo = D.MEDIA .. "Logo", w = 720, h = 500, rail = 150,
  saved = function() return D.db.window end, credit = "Lite " .. D.version .. "\n" .. D.CREDITO, print = function(t) D:Print(t) end })

local function bosses(b)
  local items = { { text = "Plan general", checked = D.db.plan == "General", func = function() D:SetPlan("General") end } }
  for _, r in ipairs(D.BOSSES) do
    local sub = { { text = r[1], title = true } }
    for _, n in ipairs(r[2]) do sub[#sub + 1] = { text = n, checked = D.db.plan == n, func = function() D:SetPlan(n) end } end
    items[#items + 1] = { text = r[1], sub = sub }
  end
  for _, n in ipairs(D:CustomPlans()) do items[#items + 1] = { text = n, checked = D.db.plan == n, func = function() D:SetPlan(n) end } end
  UI.Menu(b, items)
end
function D.QuickMenu(anchor)
  local items = { { text = "Dominion · " .. D.db.plan, title = true } }
  for _, q in ipairs(D.QUICK) do items[#items + 1] = { text = q[1], func = q[2] } end
  items[#items + 1] = { text = "Mi tarjeta", func = function() D.Card:Toggle() end }
  items[#items + 1] = { text = "Barra de mando", checked = D.db.bar.shown, func = function() D.Bar:Toggle() end }
  UI.Menu(anchor, items)
end

-- Esta noche: tres pasos y los botones de siempre
D.Window:Add({ key = "hoy", order = 1, name = "Esta noche", icon = "Interface\\Icons\\INV_Misc_PocketWatch_02", desc = "Reparte, envía y pull.",
  build = function(pg)
    local a = UI.Card(pg); a:SetPoint("TOPLEFT", 12, -12); a:SetPoint("RIGHT", -12, 0); a:SetHeight(74)
    pg.boss = UI.Line(a, 18, C.gold); pg.boss:SetPoint("TOPLEFT", 14, -14); pg.boss:SetPoint("RIGHT", -250, 0)
    pg.info = UI.Line(a, 11, C.dim); pg.info:SetPoint("TOPLEFT", 14, -42); pg.info:SetPoint("RIGHT", -250, 0)
    pg.next = UI.Button(a, "Siguiente", 96, 28, "soft", function() local n = D:NextBoss(D.db.plan); if n then D:SetPlan(n) end end); pg.next:SetPoint("RIGHT", -12, 0)
    local ch = UI.Button(a, "Cambiar de jefe", 124, 28, "main", bosses); ch:SetPoint("RIGHT", pg.next, "LEFT", -6, 0)
    local x, y = 12, -98
    local function btn(t, style, fn, tip) local b = UI.Button(pg, t, 174, 38, style, function(s) fn(s); D:Refresh() end); b:SetPoint("TOPLEFT", x, y); if tip then UI.Tip(b, t, tip) end x = x + 182; if x > 500 then x, y = 12, y - 46 end return b end
    btn("1. Repartir solo", "main", function() local n = D:Suggest(); D:Toast(n > 0 and (n .. " tareas repartidas.") or "No queda nada que repartir.") end, "Rellena lo que está vacío según clase y rol. No toca lo que ya pusiste.")
    btn("2. Enviar a cada uno", "main", function() D:Deliver() end, "Tarjeta a quien tiene el addon y susurro a los demás.")
    pg.pull = btn("3. Pull", "main", function() A:Pull(A:Pulling() and 0 or D.db.pull) end)
    btn("¿Listos?", "soft", function() A:ReadyCheck(D.db.ready) end)
    btn("¿Quién falta?", "soft", function() A:ReportAbsent() end)
    btn("Marcar tanques", "soft", function() A:MarkMains() end)
    btn("Anunciar el plan", "soft", function() D:AnnouncePlan() end)
    btn("Frascos y bufos", "soft", function() if D:Can() then D:AnnounceReview() end end, "Dice en la banda a quién le falta frasco, comida o bufos.")
    btn("Invitar a mi banda", "soft", function(b)
      local items = { { text = "¿A cuál?", title = true } }
      for _, x2 in ipairs(D.db.bands) do items[#items + 1] = { text = x2.name, func = function() D:InviteBand(x2) end } end
      items[#items + 1] = { text = "Guardar el grupo de ahora como banda", color = C.dim, func = function() UI.Ask("Nombre de la banda", "", function(t) t = D.Trim(t); if t ~= "" then D:NewBand(t); D:AddGroupToBand(D.db.bands[#D.db.bands]) end end) end }
      UI.Menu(b, items)
    end)
    local c = UI.Card(pg, "Ojo con esto", "Interface\\Icons\\INV_Misc_Bell_01"); c:SetPoint("TOPLEFT", 12, -242); c:SetPoint("BOTTOMRIGHT", -12, 12)
    pg.bad = UI.Text(c, 12); pg.bad:SetPoint("TOPLEFT", 14, -36); pg.bad:SetPoint("BOTTOMRIGHT", -12, 44); pg.bad:SetJustifyV("TOP"); pg.bad:SetSpacing(4)
    pg.fix = UI.Button(c, "Arreglar", 100, 26, "danger", function() D:Toast(D:FixPlan() .. " tareas arregladas.") end); pg.fix:SetPoint("BOTTOMRIGHT", -10, 10)
  end,
  show = function(pg)
    pg.boss:SetText(D.db.plan == "General" and "Plan general" or D.db.plan)
    local c = D:Count()
    pg.info:SetText(("%d tareas repartidas · %d tanques, %d sanadores, %d de daño"):format(D:PlanCount(D.db.plan), c.T, c.H, c.D))
    pg.next:SetOn(D:NextBoss(D.db.plan) ~= nil); pg.pull:SetText(A:Pulling() and "Cancelar pull" or "3. Pull (" .. D.db.pull .. " s)")
    local bad, L = D:PlanProblems(), {}
    for i, p in ipairs(bad) do if i <= 6 then L[#L + 1] = "- " .. p[1] end end
    if D:InGroup() and D:PlanCount(D.db.plan) == 0 then L[#L + 1] = "- Este plan está vacío: pulsa «Repartir solo»." end
    pg.bad:SetText(#L > 0 and table.concat(L, "\n") or "|cff61d675Todo en orden.|r"); UI.Shown(pg.fix, #bad > 0)
  end })

-- Tareas: clic en una y eliges quién
local onlyUsed = false
local function who(row, t)
  local items, list, loads = { { text = t.name, title = true } }, {}, D:Loads()
  for _, m in ipairs(D:Members()) do local f = D:Fits(t, m); if f then list[#list + 1] = { m = m, f = f, n = loads[D:Key(m.name)] or 0 } end end
  table.sort(list, function(a, b) if a.f ~= b.f then return a.f > b.f elseif a.n ~= b.n then return a.n < b.n end return a.m.name < b.m.name end)
  local on = {}
  for _, n in ipairs(D:Assigned(t.id)) do on[D:Key(n)] = true; items[#items + 1] = { text = "Quitar a " .. n, color = C.bad, func = function() D:Unassign(t.id, n) end } end
  for _, x in ipairs(list) do if #items < 26 and not on[D:Key(x.m.name)] then items[#items + 1] = { text = D:Colored(x.m.name, x.m.class) .. (x.n > 0 and ("  |cff888888" .. x.n .. " tareas|r") or ""), func = function() D:Assign(t.id, x.m.name) end } end end
  items[#items + 1] = { text = "Escribir un nombre...", color = C.dim, func = function() UI.Ask("¿Quién hace «" .. t.name .. "»?", "", function(v) v = D.Trim(v); if v ~= "" then D:Assign(t.id, v) end end) end }
  UI.Menu(row, items)
end
D.Window:Add({ key = "plan", order = 2, name = "Tareas", icon = "Interface\\Icons\\INV_Scroll_03", desc = "Clic en una tarea para elegir quién la hace.",
  build = function(pg)
    pg.list = UI.List(pg, 30, function(r)
      r.h = UI.Line(r, 12, C.gold); r.h:SetPoint("LEFT", 8, 0); r.ic = UI.Icon(r, 22); r.ic:SetPoint("LEFT", 6, 0)
      r.n = UI.Line(r, 12); r.n:SetPoint("LEFT", 36, 0); r.n:SetWidth(210); r.w = UI.Line(r, 12); r.w:SetPoint("LEFT", 254, 0); r.w:SetPoint("RIGHT", -8, 0)
      r:SetScript("OnClick", function(s) if s.item.t then who(s, s.item.t) end end)
    end, function(r, x)
      UI.Shown(r.h, x.head); UI.Shown(r.ic, x.t); UI.Shown(r.n, x.t); UI.Shown(r.w, x.t)
      if x.head then r.h:SetText(x.head:upper()) return end
      r.ic:SetTexture(x.t.icon or "Interface\\Icons\\INV_Misc_QuestionMark"); r.n:SetText(x.t.name)
      local L = {}
      for _, n in ipairs(D:Assigned(x.t.id)) do local m = pg.here[D:Key(n)]; L[#L + 1] = m and D:Colored(n, m.class) or ("|cffff6a60" .. n .. " (no está)|r") end
      r.w:SetText(#L > 0 and table.concat(L, ", ") or "|cff666a75nadie|r")
    end)
    pg.list:SetPoint("TOPLEFT", 12, -12); pg.list:SetPoint("BOTTOMRIGHT", -20, 52)
    local s = UI.SwitchRow(pg, "Solo las repartidas", nil, function() return onlyUsed end, function(v) onlyUsed = v; D:Refresh() end); s:SetWidth(190); s:SetPoint("BOTTOMLEFT", 12, 14)
    local v = UI.Button(pg, "Vaciar", 80, 28, "ghost", function() UI.Confirm("¿Quitar a todos de este plan?", function() D:ClearPlan() end) end); v:SetPoint("BOTTOMRIGHT", -12, 12)
    local t = UI.Button(pg, "Pasar como texto", 130, 28, "soft", function(b)
      UI.Menu(b, { { text = "Copiar este plan", func = function() UI.Long("Copia este texto (Ctrl+C) y pásalo por Discord.", D:ExportPlan()) end },
        { text = "Pegar un plan", func = function() UI.Long("Pega aquí el plan (Ctrl+V).", "", function(x) D:ImportPlan(x) end, "Cargar") end } })
    end); t:SetPoint("RIGHT", v, "LEFT", -6, 0)
  end,
  show = function(pg)
    pg.here = D:HereSet()
    local rows, p = {}, D:Plan()
    for _, c in ipairs(D.CATS) do
      local first = true
      for _, it in ipairs(D.db.lists[c.key]) do if not onlyUsed or (p[it.id] and #p[it.id] > 0) then if first then rows[#rows + 1] = { head = c.name }; first = false end rows[#rows + 1] = { t = it } end end
    end
    pg.list:SetData(rows)
  end })

-- Botín: la cola del cadáver, dados y entregar
local L = D.Loot
D.Window:Add({ key = "botin", order = 3, name = "Botín", icon = "Interface\\Icons\\INV_Misc_Bag_10", desc = "Con maestro despojador: elige el objeto, pide dados y entrega.",
  badge = function() return #L.queue > 0 and #L.queue or nil end,
  build = function(pg)
    local a = UI.Card(pg); a:SetPoint("TOPLEFT", 12, -12); a:SetPoint("RIGHT", -12, 0); a:SetHeight(92)
    pg.it = UI.Line(a, 14); pg.it:SetPoint("TOPLEFT", 14, -12); pg.it:SetPoint("RIGHT", -12, 0); pg.st = UI.Line(a, 11, C.dim); pg.st:SetPoint("TOPLEFT", 14, -34); pg.st:SetPoint("RIGHT", -12, 0)
    local x = 12
    local function btn(t, w, style, fn) local b = UI.Button(a, t, w, 26, style, function() fn(); D:Refresh() end); b:SetPoint("BOTTOMLEFT", x, 10); x = x + w + 6 return b end
    btn("Dados MAIN", 100, "main", function() L:Start("MAIN") end); btn("Dados DUAL", 100, "soft", function() L:Start("DUAL") end)
    pg.stop = btn("Cerrar", 74, "soft", function() if L.ends then L:Stop() elseif L.tied then L:Start(L.kind, L.tied) end end)
    pg.give = btn("Entregar", 90, "main", function() L:Give() end)
    local function col(x1, x2, fill, click)
      local l = UI.List(pg, 26, function(r) r.n = UI.Line(r, 12); r.n:SetPoint("LEFT", 8, 0); r.n:SetPoint("RIGHT", -44, 0); r.v = UI.Line(r, 12, C.gold); r.v:SetPoint("RIGHT", -8, 0); r:SetScript("OnClick", function(s) click(s.item) end) end, fill)
      l:SetPoint("TOPLEFT", x1, -114); l:SetPoint("BOTTOMRIGHT", pg, "BOTTOMLEFT", x2, 52); return l
    end
    pg.q = col(12, 270, function(r, e) r.n:SetText(e.link); r.v:SetText(""); r:Select(e == L.item) end, function(e) L:SetItem(e) end)
    pg.r = col(292, 546, function(r, e) local m = pg.here and pg.here[D:Key(e.name)]; r.n:SetText(D:Colored(e.name, m and m.class)); r.v:SetText(e.roll); r:Select(e.name == L.winner) end,
      function(e) UI.Confirm("¿Entregar a " .. e.name .. "?", function() L:Give(e.name) end) end)
    pg.auto = UI.SwitchRow(pg, "Repartir el equipo al azar, solo", nil, function() return D.db.loot.auto end, function(v) D.db.loot.auto = v end); pg.auto:SetWidth(280); pg.auto:SetPoint("BOTTOMLEFT", 12, 14)
  end,
  show = function(pg)
    pg.here = D:HereSet()
    pg.it:SetText(L.item and L.item.link or "Abre el cadáver del jefe siendo maestro despojador.")
    local o = L:Ceded() and D:Owner("botin")
    pg.st:SetText(L.ends and ("Tirando: quedan %d s"):format(math.max(0, L.ends - GetTime())) or L.winner and ("Gana " .. L.winner) or L.tied and ("Empate: " .. table.concat(L.tied, ", ")) or o and ("El botín lo lleva " .. tostring(o) .. ".") or "Clic en un dado para entregárselo a esa persona.")
    pg.stop:SetText(L.tied and "Desempate" or "Cerrar"); pg.stop:SetOn((L.ends or L.tied) and true or false); pg.give:SetOn(L.winner and true or false)
    pg.q:SetData(L.queue); pg.r:SetData(L.rolls)
  end })

D.Window:Add({ key = "ajustes", order = 4, name = "Ajustes", icon = "Interface\\Icons\\INV_Misc_Gear_01", desc = "Lo justo.", build = function(pg)
  local y, LT = -14, ns.Letra
  local function sw(t, d, get, set) local r = UI.SwitchRow(pg, t, d, get, set); r:SetPoint("TOPLEFT", 12, y); r:SetWidth(400); y = y - (d and 44 or 32) end
  local function row(t, w) local l = UI.Line(pg, 12); l:SetPoint("TOPLEFT", 20, y - 6); l:SetText(t); w:SetPoint("TOPLEFT", 240, y); y = y - 34 end
  sw("Botón en el minimapa", nil, function() return not D.db.minimap.hide end, function(v) D.db.minimap.hide = not v; D.MinimapButton:Apply() end)
  sw("Barra de mando", "Tu tarea, el turno y los botones del líder, en pantalla.", function() return D.db.bar.shown end, function() D.Bar:Toggle() end)
  sw("Pasar solo al siguiente jefe", "Al matar uno, el plan salta al que viene.", function() return D.db.autoNext end, function(v) D.db.autoNext = v end)
  sw("Escribir el diario", "Lo verás si algún día activas el completo.", function() return D.db.diary.on end, function(v) D.db.diary.on = v end)
  row("Cuenta atrás del pull", UI.Slider(pg, 170, 3, 30, 1, function() return D.db.pull end, function(v) D.db.pull = v end, function(v) return v .. " s" end))
  row("Letra", UI.Choice(pg, 170, function() return LT.FontList() end, function() return D.db.letra.font or "" end, function(v) LT:Set("font", v) end))
  row("Tamaño de letra", UI.Slider(pg, 170, 0.8, 1.3, 0.05, function() return D.db.letra.letra or 1 end, function(v) LT:Set("letra", v) end))
  local t = UI.Text(pg, 11, C.dim); t:SetPoint("TOPLEFT", 20, y - 10); t:SetWidth(500)
  t:SetText("El completo añade grupos, bandas fijas, historial de botín, turnos editables, diario, objetivos y anuncios. Si lo activas, la Lite se aparta sola y compartes los datos.")
end })
D:OnLoad(function()
  D.MinimapButton = UI.MinimapButton({ name = "WargamesDominionMinimap", texture = D.MEDIA .. "LogoOrbe", saved = function() return D.db.minimap end,
    onClick = function(s, m) if m == "RightButton" then D.QuickMenu(s) else D.Window:Toggle() end end, tip = { "Dominion Lite", "Clic: abrir", "Clic derecho: menú rápido", "Arrastra para moverlo" } })
  ns.Letra:Init(function() return D.db.letra end)
  ns.Letra:Add("WargamesDominionFrame"); ns.Letra:Add("WargamesDominionCard"); ns.Letra:Add("WargamesDominionBar")
  D:Every(2, function() if D.Window:IsOpen("hoy") then D:Refresh() end end)
end)
D:On("RAID_ROSTER_UPDATE", function() D:Refresh() end)
D:On("PARTY_MEMBERS_CHANGED", function() D:Refresh() end)
D:Command("hoy inicio", function() D:Open("hoy") end)
D:Command("plan tareas", function() D:Open("plan") end)
D:Command("ajustes", function() D:Open("ajustes") end)
