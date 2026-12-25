--[[ Wargames Dominion 2 - Paginas/Hoy.lua
     La ruta de la noche: seis pasos, cada uno sabe si está hecho, y siempre hay UNO marcado como el siguiente.
     Pensada para quien nunca ha dirigido una banda: basta con ir pulsando el botón del paso encendido.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local D, UI = ns.D, ns.UI
local C = UI.C
local A = D.Actions

local STEPS = {
  { name = "Reúne a tu gente", icon = "Interface\\Icons\\INV_Misc_GroupNeedMore",
    state = function()
      local _, sum, total, c = D.Spam:Need()
      if not D:InGroup() then return false, "Estás solo. Invita a tu banda fija o busca gente." end
      if sum == 0 then return true, ("Banda completa: %d de %d."):format(c.all, total) end
      return false, ("Sois %d de %d · tanques %d, sanadores %d, daño %d"):format(c.all, total, c.T, c.H, c.D)
    end,
    btn = "Invitar o buscar", fn = function(b)
      local items = { { text = "¿Con quién vas hoy?", title = true } }
      for i, x in ipairs(D.db.bands) do items[#items + 1] = { text = "Invitar a «" .. x.name .. "»", func = function() D.db.bandSel = i; D:InviteBand(x) end } end
      items[#items + 1] = { text = D.Spam.recruit and "Parar el anuncio de gente" or "Buscar gente en el chat", func = function() D:Open("anuncios") end }
      items[#items + 1] = { text = "Convertir el grupo en banda", func = function() A:ConvertRaid() end }
      items[#items + 1] = { text = "Crear una banda fija", color = C.dim, func = function() D:Open("bandas") end }
      UI.Menu(b, items)
    end },
  { name = "Reparte las tareas", icon = "Interface\\Icons\\INV_Scroll_03",
    state = function()
      local n, bad = D:PlanCount(D.db.plan), #D:PlanProblems()
      if n == 0 then return false, "El plan de " .. D.db.plan .. " está vacío. Puedo repartirlo yo según las clases." end
      if bad > 0 then return false, ("%d tareas repartidas, pero %d están mal puestas."):format(n, bad) end
      return true, ("%d tareas repartidas para %s."):format(n, D.db.plan)
    end,
    label = function() return D:PlanCount(D.db.plan) == 0 and "Repartir solo" or #D:PlanProblems() > 0 and "Arreglar" or "Ver el plan" end,
    fn = function()
      if D:PlanCount(D.db.plan) == 0 then D:Toast(("He repartido %d tareas. Míralas y cambia lo que quieras."):format(D:Suggest())); D:Open("plan")
      elseif #D:PlanProblems() > 0 then D:Toast(D:FixPlan() .. " tareas arregladas.")
      else D:Open("plan") end
    end },
  { name = "Que cada uno sepa lo suyo", icon = "Interface\\Icons\\INV_Letter_15",
    state = function()
      if not D.sentAt then return false, "Manda a cada uno su tarjeta, o un susurro si no tiene el addon." end
      local ok = 0
      for _, v in pairs(D.seenBy) do if v == "ok" then ok = ok + 1 end end
      return true, ("Enviado a las %s · %d han pulsado «Entendido»."):format(date("%H:%M", D.sentAt), ok)
    end,
    btn = "Enviar a todos", fn = function() D:Deliver() end },
  { name = "Revisa que vengan preparados", icon = "Interface\\Icons\\INV_Alchemy_EndlessFlask_06",
    state = function()
      if not D:InGroup() then return false, "Frascos, comida y bufos de toda la banda." end
      local r = D:Review()
      if r.n == 0 then return true, "Todos con frasco, comida y bufos." .. (r.far > 0 and (" (" .. r.far .. " están lejos)") or "") end
      local p = {}
      for what, who in pairs(r.by) do p[#p + 1] = #who .. " sin " .. what:lower() end
      table.sort(p)
      return false, table.concat(p, " · ")
    end,
    btn = "Avisar", fn = function(b)
      local items = { { text = "Lo que falta", title = true }, { text = "Decirlo en la banda", func = function() if D:Can() then D:AnnounceReview() end end },
        { text = "Susurrar a cada uno lo suyo", func = function() if D:Can() then D:WhisperReview() end end } }
      local o = D:Owner("revision")
      if o then items[#items + 1] = { text = "Verlo a fondo en " .. o.label, func = function() D:OpenOwner("revision") end } end
      UI.Menu(b, items)
    end },
  { name = "¡A por el jefe!", icon = "Interface\\Icons\\Ability_Warrior_Charge",
    state = function()
      if D.fight then return true, ("En combate: %s al %d%%."):format(D.fight.boss, D.fight.pct or 100) end
      local n = D:Night()
      local k = n and D.NightSum(n) or 0
      if A:Pulling() then return false, "Cuenta en marcha..." end
      local rc = A.ready
      if rc and GetTime() - rc.time < 120 then return false, rc.ok and "Todos han dicho que sí. ¡Pull!" or ("Sin contestar o no listos: %d."):format(#rc.no + #rc.wait + #rc.off) end
      return false, k > 0 and (k .. " jefes caídos esta noche. Pregunta si están listos y lanza el pull.") or "Pregunta si están listos y lanza el pull."
    end,
    label = function() return A:Pulling() and "Cancelar pull" or "Pull (" .. D.db.pull .. " s)" end,
    fn = function() A:Pull(A:Pulling() and 0 or D.db.pull); D:Refresh() end, second = { "¿Listos?", function() A:ReadyCheck(D.db.ready) end } },
  { name = "Cierra la noche", icon = "Interface\\Icons\\INV_Misc_Book_09",
    state = function()
      local n = D.db.diary.sessions[1]
      if not n or date("%d/%m/%Y", n.start) ~= date("%d/%m/%Y") and n.closed then return false, "Al acabar: asistencia, resumen y diario para Discord." end
      local k, w, p = D.NightSum(n)
      return n.closed or false, ("%d jefes, %d derrotas, %d personas, %d objetos."):format(k, w, p, #n.loot)
    end,
    btn = "Cerrar y resumir", fn = function()
      local n = D:Night()
      if not n then D:Open("diario") return end
      if D:InGroup() then D:AnnounceNight(n) end
      local b = D:Band()
      if b then D:Toast(("+1 de asistencia a %d de %s."):format(D:Attended(b), b.name)) end
      D:CloseNight(); D:Open("diario")
    end },
}

local function build(pg)
  pg.steps = {}
  for i, st in ipairs(STEPS) do
    local c = UI.Card(pg); pg.steps[i] = c
    c:SetHeight(88); c:SetWidth(590); c:SetPoint("TOPLEFT", 16, -14 - (i - 1) * 97)
    c.side = UI.Tex(c, "ARTWORK", C.accent); c.side:SetWidth(4); c.side:SetPoint("TOPLEFT"); c.side:SetPoint("BOTTOMLEFT")
    c.num = UI.Line(c, 28, C.faint); c.num:SetPoint("LEFT", 20, 0); c.num:SetText(i)
    c.ic = UI.Icon(c, 42, st.icon); c.ic:SetPoint("LEFT", 54, 0)
    c.t = UI.Line(c, 15); c.t:SetPoint("TOPLEFT", 110, -18); c.t:SetText(st.name)
    c.now = UI.Line(c, 10, C.accent); c.now:SetPoint("LEFT", c.t, "RIGHT", 10, 0)
    c.d = UI.Text(c, 11, C.dim); c.d:SetPoint("TOPLEFT", 110, -40); c.d:SetWidth(300); c.d:SetHeight(28); c.d:SetJustifyV("TOP")
    c.b = UI.Button(c, st.btn or "", 146, 32, "soft", function(s) st.fn(s); D:Refresh() end); c.b:SetPoint("RIGHT", -14, st.second and 16 or 0)
    if st.second then c.b2 = UI.Button(c, st.second[1], 146, 26, "soft", st.second[2]); c.b2:SetPoint("TOP", c.b, "BOTTOM", 0, -5) end
  end
  -- derecha
  local now = UI.Card(pg, "El jefe de ahora", "Interface\\Icons\\Achievement_Boss_LichKing")
  now:SetPoint("TOPLEFT", 620, -14); now:SetPoint("RIGHT", -16, 0); now:SetHeight(136)
  pg.boss = UI.Line(now, 17); pg.boss:SetPoint("TOPLEFT", 12, -38); pg.boss:SetPoint("RIGHT", -10, 0)
  pg.raid = UI.Line(now, 11, C.dim); pg.raid:SetPoint("TOPLEFT", 12, -60); pg.raid:SetPoint("RIGHT", -10, 0)
  local ch = UI.Button(now, "Cambiar de jefe", 134, 26, "main", function(b) UI.Menu(b, D.BossMenu()) end); ch:SetPoint("BOTTOMLEFT", 12, 12)
  pg.next = UI.Button(now, "Siguiente  >", 110, 26, "soft", function() local n = D:NextBoss(D.db.plan); if n then D:SetPlan(n) end end); pg.next:SetPoint("LEFT", ch, "RIGHT", 8, 0)
  local comp = UI.Card(pg, "Tu banda", "Interface\\Icons\\INV_Misc_GroupLooking")
  comp:SetPoint("TOPLEFT", now, "BOTTOMLEFT", 0, -10); comp:SetPoint("RIGHT", -16, 0); comp:SetHeight(150)
  pg.comp = {}
  for i, r in ipairs({ { "T", "Tanques", C.info }, { "H", "Sanadores", C.good }, { "D", "Daño", C.warn } }) do
    local l = CreateFrame("Button", nil, comp); l:SetHeight(28); l:SetPoint("TOPLEFT", 12, -34 - (i - 1) * 30); l:SetPoint("RIGHT", -12, 0)
    l.n = UI.Line(l, 12); l.n:SetPoint("LEFT"); l.n:SetText(r[2])
    l.v = UI.Line(l, 12, C.gold); l.v:SetPoint("RIGHT")
    l.bg = UI.Tex(l, "BACKGROUND", C.rail); l.bg:SetPoint("LEFT", 78, 0); l.bg:SetWidth(130); l.bg:SetHeight(10)
    l.f = UI.Tex(l, "ARTWORK", r[3]); if ns.Letra and ns.Letra.Barra then ns.Letra:Barra(l.f) end; l.f:SetPoint("LEFT", l.bg, "LEFT"); l.f:SetHeight(10)
    pg.comp[r[1]] = l
  end
  local sz = UI.Choice(comp, 170, { { "10", "Banda de 10" }, { "25", "Banda de 25" }, { "x", "A mi medida" } }, function()
    local n = D.db.spam.need; return (n.T == 2 and n.H == 3 and n.D == 5 and "10") or (n.T == 2 and n.H == 5 and n.D == 18 and "25") or "x"
  end, function(v)
    if v == "x" then D:Open("anuncios") return end
    D.db.spam.need = v == "10" and { T = 2, H = 3, D = 5 } or { T = 2, H = 5, D = 18 }; D:Refresh()
  end); sz:SetPoint("BOTTOMLEFT", 12, 6)
  local bad = UI.Card(pg, "Ojo con esto", "Interface\\Icons\\INV_Misc_Bell_01")
  bad:SetPoint("TOPLEFT", comp, "BOTTOMLEFT", 0, -10); bad:SetPoint("BOTTOMRIGHT", -16, 14)
  pg.bad = UI.Text(bad, 12, C.text); pg.bad:SetPoint("TOPLEFT", 14, -36); pg.bad:SetPoint("BOTTOMRIGHT", -12, 44); pg.bad:SetJustifyV("TOP"); pg.bad:SetSpacing(4)
  pg.bar = UI.SwitchRow(bad, "Barra de mando en pantalla", nil, function() return D.Bar.f and D.Bar.f:IsShown() and true or false end, function() D.Bar:Toggle() end)
  pg.bar:SetPoint("BOTTOMLEFT", 6, 8); pg.bar:SetPoint("RIGHT", -6, 0)
end

local function show(pg)
  local first
  for i, st in ipairs(STEPS) do
    local c = pg.steps[i]
    local ok, text = st.state()
    local nowDo = not ok and not first
    if nowDo then first = i end
    c.d:SetText(text)
    c.num:SetText(ok and "ok" or i)
    if ok then c.num:SetTextColor(C.good[1], C.good[2], C.good[3]) else local k = nowDo and C.gold or C.faint; c.num:SetTextColor(k[1], k[2], k[3]) end
    c.num:SetFont(UI.FONT, ok and 16 or 28)
    c.now:SetText(nowDo and "SIGUIENTE PASO" or "")
    local s = ok and C.good or nowDo and C.accent or C.line
    c.side:SetVertexColor(s[1], s[2], s[3], 1); c.edge:Color(nowDo and C.accent or C.line, 1)
    if st.label then c.b:SetText(st.label()) end
    c.b:SetStyle(nowDo and "main" or "soft")
  end
  pg.boss:SetText(D.db.plan == "General" and "Plan general" or D.db.plan)
  local raid = D:RaidOf(D.db.plan)
  pg.raid:SetText((raid or "Vale para cualquier jefe") .. (D:InRaid() and (" · " .. A:DifficultyName()) or ""))
  pg.next:SetOn(D:NextBoss(D.db.plan) ~= nil)
  local c, need = D:Count(), D.db.spam.need
  for k, l in pairs(pg.comp) do
    l.v:SetText(c[k] .. " / " .. (need[k] or 0))
    l.f:SetWidth(math.max(1, 130 * math.min(1, (need[k] or 0) > 0 and c[k] / need[k] or 0)))
  end
  local L = {}
  for i, p in ipairs(D:PlanProblems()) do if i <= 5 then L[#L + 1] = "- " .. p[1] end end
  if D:InRaid() and GetLootMethod() ~= "master" then L[#L + 1] = "- El botín está en «" .. A:LootName() .. "»." end
  if D:InGroup() and c.T == 0 then L[#L + 1] = "- No hay tanque marcado: clic derecho en su nombre, en «Plan»." end
  pg.bad:SetText(#L > 0 and table.concat(L, "\n") or "|cff61d675Todo en orden.|r")
  pg.bar:Update()
end

--- Menú de jefes por banda, para elegir plan.
function D.BossMenu(pick)
  pick = pick or function(b) D:SetPlan(b) end
  local items = { { text = "Plan general", checked = D.db.plan == "General", func = function() pick("General") end } }
  for _, r in ipairs(D.BOSSES) do
    local sub = { { text = r[1], title = true } }
    for _, b in ipairs(r[2]) do local n = D:PlanCount(b); sub[#sub + 1] = { text = b .. (n > 0 and ("  |cffffca60" .. n .. "|r") or ""), checked = D.db.plan == b, func = function() pick(b) end } end
    items[#items + 1] = { text = r[1], sub = sub }
  end
  for _, b in ipairs(D:CustomPlans()) do items[#items + 1] = { text = b, checked = D.db.plan == b, func = function() pick(b) end } end
  return items
end

D:AddSection({ key = "hoy", order = 1, group = "Antes", name = "Hoy", icon = "Interface\\Icons\\INV_Misc_PocketWatch_02",
  desc = "La noche de banda paso a paso. Pulsa el botón del paso encendido y sigue.", build = build, show = show })
-- la revisión y la cuenta cambian solas: se repasa cada 2 segundos si está a la vista
D:OnLoad(function() D:Every(2, function() if D.Window:IsOpen("hoy") then D:Refresh() end end) end)
