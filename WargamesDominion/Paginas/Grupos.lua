--[[ Wargames Dominion 2 - Paginas/Grupos.lua
     Los ocho grupos de la banda: arrastra a un hueco o sobre otro jugador para cambiarlos, ordénalos solos o guarda
     una colocación para otro día.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local D, UI = ns.D, ns.UI
local C = UI.C
local page
local ROLE = { T = C.info, H = C.good, M = C.bad, R = C.warn }

local function target()
  for g, c in ipairs(page.g) do
    for _, s in ipairs(c.slots) do if MouseIsOver(s) then return g, s.m and s.m.name end end
    if MouseIsOver(c) then return g end
  end
end

local function build(pg)
  page = pg; pg.g = {}
  for g = 1, 8 do
    local c = UI.Card(pg, "Grupo " .. g); pg.g[g] = c
    c:SetWidth(178); c:SetHeight(186); c:SetPoint("TOPLEFT", 12 + ((g - 1) % 4) * 186, -12 - math.floor((g - 1) / 4) * 194)
    c.slots = {}
    for i = 1, 5 do
      local s = CreateFrame("Button", nil, c); c.slots[i] = s
      s:SetHeight(27); s:SetPoint("TOPLEFT", 6, -34 - (i - 1) * 29); s:SetPoint("RIGHT", -6, 0)
      s.bg = UI.Tex(s, "BACKGROUND", C.rail); s.bg:SetAllPoints()
      s.rl = UI.Tex(s, "ARTWORK", C.line); s.rl:SetWidth(3); s.rl:SetPoint("TOPLEFT"); s.rl:SetPoint("BOTTOMLEFT")
      s.ic = UI.Icon(s, 19); s.ic:SetPoint("LEFT", 8, 0)
      s.n = UI.Line(s, 12); s.n:SetPoint("LEFT", 32, 0); s.n:SetPoint("RIGHT", -4, 0)
      s:RegisterForClicks("RightButtonUp")
      s:SetScript("OnClick", function(x) if x.m then UI.Menu(x, D.PlayerItems(x.m)) end end)
      s:SetScript("OnEnter", function(x) x.bg:SetVertexColor(C.cardHi[1], C.cardHi[2], C.cardHi[3], 1) end)
      s:SetScript("OnLeave", function(x) x.bg:SetVertexColor(C.rail[1], C.rail[2], C.rail[3], 1) end)
      D.Draggable(s, function(x) return x.m end, function(p) local to, over = target(); if to then D:MoveTo(p.name, to, over ~= p.name and over or nil) end end)
    end
  end
  local r = UI.Card(pg, "Colocar", "Interface\\Icons\\INV_Misc_GroupLooking")
  r:SetPoint("TOPLEFT", 764, -12); r:SetPoint("RIGHT", -12, 0); r:SetHeight(380)
  local function btn(y, text, style, fn, tip) local b = UI.Button(r, text, 136, 30, style, fn); b:SetPoint("TOPLEFT", 10, y); if tip then UI.Tip(b, text, tip) end return b end
  btn(-38, "Ordenar solo", "main", function() D:AutoGroups() end, "Tanques en el primer grupo, un sanador en cada uno, cuerpo a cuerpo juntos y luego los de distancia. Mueve a uno cada medio segundo.")
  btn(-74, "Guardar así", "soft", function() if D:InRaid() then UI.Ask("Nombre de esta colocación", D.db.plan, function(t) t = D.Trim(t); if t ~= "" then D:SaveLayout(t); D:Toast("Guardada: " .. t) end end) else D:Toast("Los grupos solo existen en una banda.") end end)
  btn(-110, "Cargar...", "soft", function(b)
    local items = { { text = "Colocaciones guardadas", title = true } }
    for name, t in pairs(D.db.layouts) do items[#items + 1] = { text = name, sub = { { text = "Colocar así", func = function() D:ApplyLayout(t) end }, { text = "Borrar", color = C.bad, func = function() D.db.layouts[name] = nil end } } } end
    if #items == 1 then items[2] = { text = "Todavía no has guardado ninguna.", color = C.dim } end
    UI.Menu(b, items)
  end)
  btn(-154, "Convertir en banda", "soft", function() D.Actions:ConvertRaid() end)
  btn(-190, "Dificultad", "soft", function(b)
    local items = {}
    for _, d in ipairs(D.Actions.DIFFS) do items[#items + 1] = { text = d[2], checked = D.Actions:DifficultyName() == d[2], func = function() D.Actions:Difficulty(d[1]) end } end
    UI.Menu(b, items)
  end)
  btn(-226, "Botín", "soft", function(b)
    UI.Menu(b, { { text = "Ahora: " .. D.Actions:LootName(), title = true }, { text = "Cambiar entre maestro y grupo", func = function() D.Actions:ToggleLoot() end },
      { text = "Maestro: mi objetivo", func = function() D.Actions:SetMaster() end } })
  end)
  pg.info = UI.Text(r, 11, C.dim); pg.info:SetPoint("TOPLEFT", 10, -270); pg.info:SetPoint("RIGHT", -8, 0)
  -- marcas y acciones sueltas
  local a = UI.Card(pg, "Órdenes rápidas", "Interface\\Icons\\Ability_Warrior_BattleShout")
  a:SetPoint("TOPLEFT", 12, -402); a:SetPoint("BOTTOMRIGHT", -12, 12)
  local x, y = 12, -38
  local list = {}
  for _, q in ipairs(D.QUICK) do list[#list + 1] = q end
  list[#list + 1] = { "Decir mi objetivo", function() D.Actions:TargetInfo() end }
  list[#list + 1] = { "¿Quién va sin frasco?", function() if D:Can() then D:AnnounceReview() end end }
  for _, q in ipairs(list) do
    local b = UI.Button(a, q[1], 168, 30, "soft", q[2]); b:SetPoint("TOPLEFT", x, y)
    x = x + 178; if x > 760 then x, y = 12, y - 38 end
  end
end

local function show(pg)
  local n = {}
  for g = 1, 8 do n[g] = 0; for _, s in ipairs(pg.g[g].slots) do s.m = nil end end
  for _, m in ipairs(D:Members()) do
    local g = m.group or 1
    n[g] = n[g] + 1
    if pg.g[g].slots[n[g]] then pg.g[g].slots[n[g]].m = m end
  end
  for g = 1, 8 do
    local c = pg.g[g]
    c.title:SetText(("Grupo %d  |cff8a8286%d/5|r"):format(g, n[g])); c:SetAlpha(n[g] == 0 and 0.55 or 1)
    for _, s in ipairs(c.slots) do
      local m = s.m
      UI.Shown(s.ic, m); s.n:SetText(m and D:Colored(m.name, m.class) or ""); s:SetAlpha(m and not m.online and 0.45 or 1)
      local k = m and ROLE[m.kind] or C.line; s.rl:SetVertexColor(k[1], k[2], k[3], 1)
      if m then UI.ClassIcon(s.ic, m.class) end
    end
  end
  pg.info:SetText(D:InRaid() and "Barra azul: tanque. Verde: sanador. Roja: cuerpo a cuerpo. Amarilla: distancia.\n\nClic derecho en alguien para cambiar su rol." or "Estás en un grupo pequeño. Conviértelo en banda para usar los ocho grupos.")
end
D:AddSection({ key = "grupos", order = 3, group = "Antes", name = "Grupos", icon = "Interface\\Icons\\INV_Misc_GroupLooking",
  desc = "Quién va con quién. Arrastra para mover; suelta sobre otro jugador para cambiarlos.", build = build, show = show })
