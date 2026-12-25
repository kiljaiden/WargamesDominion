--[[ Wargames Dominion 2 - Paginas/Ajustes.lua
     Anuncios, editor de tareas y reglas, minijuego, ajustes y ayuda.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local D, UI = ns.D, ns.UI
local C = UI.C
local S, G = D.Spam, D.Game

-------------------------------------------------------------------------------
-- Anuncios
-------------------------------------------------------------------------------
local function channels(parent, get)
  local h = CreateFrame("Frame", nil, parent); h.b = {}
  function h:Update()
    local list, on = S.Channels(), {}
    for _, c in ipairs(get()) do on[c] = true end
    for i, c in ipairs(list) do
      local b = self.b[i]
      if not b then
        b = UI.Button(self, "", 130, 22, "soft", function(s) local t = get(); for k = #t, 1, -1 do if t[k] == s.key then table.remove(t, k); D:Refresh() return end end t[#t + 1] = s.key; D:Refresh() end)
        b:SetPoint("TOPLEFT", ((i - 1) % 3) * 136, -math.floor((i - 1) / 3) * 26); self.b[i] = b
      end
      b.key = c[1]; b:SetText(c[2]); b:SetActive(on[c[1]]); b:Show()
    end
    for i = #list + 1, #self.b do self.b[i]:Hide() end
  end
  return h
end
local function lbl(p, x, y, t, c) local l = UI.Line(p, 12, c); l:SetPoint("TOPLEFT", x, y); l:SetText(t); return l end
local function sec(v) return v .. " s" end
local function buildA(pg)
  pg.own = D.Banner(pg, "reclutar", "Para buscar gente también tienes %s, pensado solo para eso."); pg.own:SetPoint("TOPLEFT", 12, -12); pg.own:SetPoint("RIGHT", -12, 0)
  local z = CreateFrame("Frame", nil, pg); pg.zone = z; z:SetPoint("BOTTOMRIGHT", -12, 12)
  local a = UI.Card(z, "Buscar gente", "Interface\\Icons\\INV_Misc_GroupNeedMore"); a:SetPoint("TOPLEFT"); a:SetPoint("BOTTOMLEFT"); a:SetWidth(452)
  lbl(a, 14, -44, "Banda")
  UI.Choice(a, 240, function() local t = {}; for i, b in ipairs(D.db.bands) do t[i] = { i, b.name } end if #t == 0 then t[1] = { 1, "Sin banda fija" } end return t end, function() return D.db.spam.band end, function(v) D.db.spam.band = v; D:Refresh() end):SetPoint("TOPLEFT", 130, -40)
  pg.sl = {}
  for i, k in ipairs({ { "T", "Tanques", 5 }, { "H", "Sanadores", 10 }, { "D", "Daño", 30 } }) do
    lbl(a, 14, -78 - (i - 1) * 28, k[2]); local s = UI.Slider(a, 280, 0, k[3], 1, function() return D.db.spam.need[k[1]] end, function(v) D.db.spam.need[k[1]] = v; D:Refresh() end); s:SetPoint("TOPLEFT", 130, -76 - (i - 1) * 28); pg.sl[i] = s
  end
  lbl(a, 14, -166, "Añadir"); pg.ex = UI.Edit(a, 300, 24, "por ejemplo: botín por dados", function(t) D.db.spam.text = t; pg.pv:SetText(S:RecruitText()) end); pg.ex:SetPoint("TOPLEFT", 130, -162)
  lbl(a, 14, -200, "Repetir cada"); UI.Slider(a, 280, 30, 300, 10, function() return D.db.spam.every end, function(v) D.db.spam.every = v end, sec):SetPoint("TOPLEFT", 130, -198)
  lbl(a, 14, -232, "¿Dónde?", C.gold); pg.c1 = channels(a, function() return D.db.spam.channels end); pg.c1:SetPoint("TOPLEFT", 14, -252); pg.c1:SetWidth(420); pg.c1:SetHeight(100)
  local pv = CreateFrame("Frame", nil, a); pv:SetPoint("BOTTOMLEFT", 14, 58); pv:SetPoint("RIGHT", -14, 0); pv:SetHeight(76); pv.bg = UI.Tex(pv, "BACKGROUND", C.rail); pv.bg:SetAllPoints()
  pg.pv = UI.Text(pv, 12); pg.pv:SetPoint("TOPLEFT", 10, -8); pg.pv:SetPoint("BOTTOMRIGHT", -10, 6); pg.pv:SetJustifyV("TOP")
  pg.g1 = UI.Button(a, "", 150, 32, "main", function() S:Toggle("recruit") end); pg.g1:SetPoint("BOTTOMLEFT", 14, 14)
  UI.Button(a, "Decirlo una vez", 130, 32, "soft", function() S:SendRecruit() end):SetPoint("LEFT", pg.g1, "RIGHT", 8, 0)
  local b = UI.Card(z, "Recordar una regla", "Interface\\Icons\\INV_Misc_Book_11"); b:SetPoint("TOPLEFT", a, "TOPRIGHT", 8, 0); b:SetPoint("BOTTOMRIGHT")
  lbl(b, 14, -44, "Regla")
  UI.Choice(b, 220, function() local t = {}; for i, r in ipairs(D.db.rules) do t[i] = { i, r.title } end return t end, function() return D.db.rulesSpam.rule end, function(v) D.db.rulesSpam.rule = v; D:Refresh() end):SetPoint("TOPLEFT", 110, -40)
  UI.Button(b, "Editar", 70, 24, "ghost", function() D:Open("listas", "reglas") end):SetPoint("TOPLEFT", 336, -40)
  pg.rt = UI.Text(b, 12, C.dim); pg.rt:SetPoint("TOPLEFT", 14, -76); pg.rt:SetPoint("RIGHT", -14, 0); pg.rt:SetHeight(70); pg.rt:SetJustifyV("TOP")
  lbl(b, 14, -160, "Repetir cada"); UI.Slider(b, 280, 30, 600, 10, function() return D.db.rulesSpam.every end, function(v) D.db.rulesSpam.every = v end, sec):SetPoint("TOPLEFT", 110, -158)
  lbl(b, 14, -196, "¿Dónde?", C.gold); pg.c2 = channels(b, function() return D.db.rulesSpam.channels end); pg.c2:SetPoint("TOPLEFT", 14, -216); pg.c2:SetWidth(420); pg.c2:SetHeight(100)
  pg.g2 = UI.Button(b, "", 150, 32, "main", function() S:Toggle("rule") end); pg.g2:SetPoint("BOTTOMLEFT", 14, 14)
  UI.Button(b, "Decirla una vez", 130, 32, "soft", function() S:SendRule() end):SetPoint("LEFT", pg.g2, "RIGHT", 8, 0)
end
local function showA(pg)
  pg.zone:SetPoint("TOPLEFT", 12, -12 - pg.own:Update())
  for _, s in ipairs(pg.sl) do s:Update() end
  if not pg.ex.focused then pg.ex:Put(D.db.spam.text) end pg.c1:Update(); pg.c2:Update(); pg.pv:SetText(S:RecruitText())
  pg.g1:SetText(S.recruit and "Parar" or "Empezar"); pg.g1:SetStyle(S.recruit and "danger" or "main"); pg.g2:SetText(S.rule and "Parar" or "Empezar"); pg.g2:SetStyle(S.rule and "danger" or "main")
  local r = D.db.rules[D.db.rulesSpam.rule]; pg.rt:SetText(r and r.text or "")
end
D:AddSection({ key = "anuncios", order = 5, group = "Antes", name = "Buscar gente", icon = "Interface\\Icons\\Ability_Warrior_RallyingCry",
  desc = "Un mensaje que se repite solo y se para cuando la banda está completa.", build = buildA, show = showA, badge = function() return (S.recruit or S.rule) and "•" or "" end })

-------------------------------------------------------------------------------
-- Tareas y reglas
-------------------------------------------------------------------------------
local tab, cur = "roles", nil
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local ICONS = { "Ability_Kick", "Ability_Warrior_Challange", "Spell_Shadow_Teleport", "Spell_Holy_DispelMagic", "Spell_Nature_RemoveCurse", "Ability_Hunter_Misdirection", "Spell_Holy_HolyBolt", "Ability_Warrior_DefensiveStance",
  "Spell_Fire_Fire", "Spell_Frost_FrostNova", "Spell_Nature_Lightning", "INV_Misc_Bomb_05", "INV_Misc_Bone_Skull_01", "Ability_Rogue_Sprint", "INV_Shield_06", "INV_Sword_27", "INV_Misc_Note_01", "INV_Misc_Bell_01" }
local function list() return tab == "reglas" and D.db.rules or D.db.lists[tab] end
local function buildL(pg)
  pg.own = D.Banner(pg, "reglas", "Las reglas de la banda las lleva %s. Aquí puedes tener las tuyas para recordarlas."); pg.own:SetPoint("TOPLEFT", 12, -12); pg.own:SetPoint("RIGHT", -12, 0)
  local z = CreateFrame("Frame", nil, pg); pg.zone = z; z:SetPoint("BOTTOMRIGHT", -12, 12)
  pg.tabs = {}
  local x, tabs = 0, {}
  for _, c in ipairs(D.CATS) do tabs[#tabs + 1] = { c.key, c.name } end
  tabs[#tabs + 1] = { "reglas", "Reglas" }
  for _, t in ipairs(tabs) do local b = UI.Button(z, t[2], 60, 26, "ghost", function() tab, cur = t[1], nil; D:Refresh() end); b:Fit(20); b:SetPoint("TOPLEFT", x, 0); x = x + b:GetWidth() + 4; pg.tabs[t[1]] = b end
  local a = UI.Card(z); a:SetPoint("TOPLEFT", 0, -34); a:SetPoint("BOTTOMLEFT", 0, 40); a:SetWidth(400)
  pg.list = UI.List(a, 30, function(r)
    r.ic = UI.Icon(r, 22); r.ic:SetPoint("LEFT", 6, 0); r.n = UI.Line(r, 12); r.n:SetPoint("LEFT", 36, 0); r.n:SetPoint("RIGHT", -60, 0)
    local function mv(d) return function() local l, i = list(), r.index; if l[i + d] then l[i], l[i + d] = l[i + d], l[i]; D:Refresh() end end end
    local dn = UI.Button(r, "v", 20, 20, "ghost", mv(1)); dn:SetPoint("RIGHT", -4, 0); local up = UI.Button(r, "^", 20, 20, "ghost", mv(-1)); up:SetPoint("RIGHT", dn, "LEFT", -2, 0)
    r:SetScript("OnClick", function(s) cur = s.item; D:Refresh() end)
  end, function(r, it) r.ic:SetTexture(it.icon or "Interface\\Icons\\INV_Misc_QuestionMark"); r.n:SetText(it.name or it.title); r:Select(it == cur) end)
  pg.list:SetPoint("TOPLEFT", 6, -6); pg.list:SetPoint("BOTTOMRIGHT", -14, 6)
  local nw = UI.Button(z, "+ Nueva", 120, 32, "main", function()
    cur = tab == "reglas" and { title = "Regla nueva", text = "", icon = "Interface\\Icons\\INV_Misc_Note_01" } or { id = D:NewId(), name = "Tarea nueva", icon = "Interface\\Icons\\INV_Misc_Note_01", desc = "" }
    table.insert(list(), cur); D:Refresh()
  end); nw:SetPoint("BOTTOMLEFT")
  UI.Button(z, "Volver a las de fábrica", 180, 32, "ghost", function() UI.Confirm("¿Cambiar esta lista por la de fábrica? Las tareas que añadiste aquí se pierden, y también quién las llevaba.", function()
    if tab == "reglas" then D.db.rules = D.Copy(D.DEFAULT_RULES) else
      local old = {}
      for _, it in ipairs(D.db.lists[tab]) do old[it.name] = it.id end
      local n = D.Copy(D.DEFAULT_LISTS[tab]); for _, it in ipairs(n) do it.id = old[it.name] or D:NewId() end D.db.lists[tab] = n
    end
    cur = nil; D:Refresh() end) end):SetPoint("LEFT", nw, "RIGHT", 8, 0)
  local e = UI.Card(z); pg.ed = e; e:SetPoint("TOPLEFT", a, "TOPRIGHT", 8, 0); e:SetPoint("BOTTOMRIGHT")
  lbl(e, 14, -16, "Nombre", C.gold); pg.name = UI.Edit(e, 460, 26, nil, function(t) if cur then if tab == "reglas" then cur.title = t else cur.name = t end pg.list:Paint() end end); pg.name:SetPoint("TOPLEFT", 14, -34)
  lbl(e, 14, -72, "Explicación sencilla", C.gold); pg.desc = UI.MultiEdit(e, function(t) if cur then if tab == "reglas" then cur.text = t else cur.desc = t end end end); pg.desc:SetPoint("TOPLEFT", 14, -90); pg.desc:SetWidth(460); pg.desc:SetHeight(84)
  lbl(e, 14, -188, "Icono", C.gold); pg.icons = {}
  for i, n in ipairs(ICONS) do local b = UI.IconButton(e, "Interface\\Icons\\" .. n, 30, function(s) cur.icon = s.path; D:Refresh() end); b.path = "Interface\\Icons\\" .. n; b:SetPoint("TOPLEFT", 14 + ((i - 1) % 13) * 35, -206 - math.floor((i - 1) / 13) * 35); pg.icons[i] = b end
  local o = CreateFrame("Frame", nil, e); pg.only = o; o:SetPoint("TOPLEFT", 0, -284); o:SetPoint("BOTTOMRIGHT")
  lbl(o, 14, 0, "¿Qué clases pueden? (ninguna marcada = todas)", C.gold); pg.cls = {}
  for i, cl in ipairs(CLASSES) do
    local b = UI.IconButton(o, "", 32, function(s)
      local t, had = {}, false
      for c in (cur.class or ""):gmatch("%S+") do if c == s.cl then had = true else t[#t + 1] = c end end
      if not had then t[#t + 1] = s.cl end
      cur.class = #t > 0 and table.concat(t, " ") or nil; D:Refresh()
    end, (LOCALIZED_CLASS_NAMES_MALE or {})[cl] or cl)
    b.cl = cl; UI.ClassIcon(b.icon, cl); b:SetPoint("TOPLEFT", 14 + (i - 1) * 38, -20); pg.cls[i] = b
  end
  lbl(o, 14, -66, "Rol", C.gold); pg.role = UI.Choice(o, 150, { { "", "Cualquiera" }, { "T", "Tanque" }, { "H", "Sanador" }, { "D", "Daño" } }, function() return cur and cur.role or "" end, function(v) cur.role = v ~= "" and v or nil end); pg.role:SetPoint("TOPLEFT", 14, -84)
  lbl(o, 180, -66, "Personas como máximo", C.gold); pg.max = UI.Slider(o, 180, 1, 5, 1, function() return cur and D:MaxFor(cur, tab) or 1 end, function(v) if cur then cur.max = v end end); pg.max:SetPoint("TOPLEFT", 180, -86)
  lbl(o, 14, -120, "Hechizo (número, para poner su enlace al anunciar)", C.gold); pg.spell = UI.Edit(o, 100, 24, "id", function(t) if cur then cur.spell = tonumber(t); pg.sp:SetText(cur.spell and GetSpellInfo(cur.spell) or "") end end); pg.spell:SetPoint("TOPLEFT", 14, -138); pg.sp = lbl(o, 126, -143, "", C.dim)
  UI.Button(e, "Borrar", 90, 28, "danger", function() UI.Confirm("¿Borrar «" .. (cur.name or cur.title) .. "»?", function() local l = list(); for i, it in ipairs(l) do if it == cur then table.remove(l, i) break end end cur = nil; D:Refresh() end) end):SetPoint("BOTTOMRIGHT", -12, 12)
end
local loaded
local function showL(pg, arg)
  if arg == "reglas" then tab, cur = "reglas", nil end
  local off = tab == "reglas" and pg.own:Update() or 0
  if off == 0 then pg.own:Hide() end
  pg.zone:SetPoint("TOPLEFT", 12, -12 - off)
  for k, b in pairs(pg.tabs) do b:SetActive(k == tab) end
  cur = cur or list()[1]
  pg.list:SetData(list()); UI.Shown(pg.ed, cur)
  if not cur then return end
  if loaded ~= cur then loaded = cur; pg.name:Put(cur.name or cur.title); pg.desc:Put(cur.desc or cur.text or ""); pg.spell:Put(cur.spell); pg.sp:SetText(cur.spell and GetSpellInfo(cur.spell) or "") end
  for _, b in ipairs(pg.icons) do b:SetActive(b.path == cur.icon) end
  UI.Shown(pg.only, tab ~= "reglas")
  if tab ~= "reglas" then
    for _, b in ipairs(pg.cls) do local on = (" " .. (cur.class or "") .. " "):find(" " .. b.cl .. " ", 1, true); b:SetActive(on and true); b:SetAlpha(on and 1 or 0.4) end
    pg.role:Update(); pg.max:Update()
  end
end
D:AddSection({ key = "listas", order = 11, group = "Más", name = "Tareas y reglas", icon = "Interface\\Icons\\INV_Misc_Note_01",
  desc = "Cambia, ordena o inventa las tareas que se reparten, y las reglas de tu banda.", build = buildL, show = showL })

-------------------------------------------------------------------------------
-- Minijuego
-------------------------------------------------------------------------------
local function buildJ(pg)
  local a = UI.Card(pg, "Los dos baúles", "Interface\\Icons\\INV_Box_02"); a:SetPoint("TOPLEFT", 12, -12); a:SetWidth(560); a:SetHeight(420)
  local t = UI.Text(a, 12, C.dim); t:SetPoint("TOPLEFT", 14, -38); t:SetWidth(530)
  t:SetText("Un baúl tiene el premio. Un dado decide quién elige primero; el otro puede robárselo o quedarse el que queda. Los jugadores con Dominion eligen con botones; los demás lo dicen en el chat y tú pulsas por ellos.")
  lbl(a, 14, -92, "Premio"); local pz = UI.Edit(a, 300, 24, "por ejemplo: 500 de oro", function(x) G.prize = x end); pz:SetPoint("TOPLEFT", 80, -88)
  local function who(k) return function() if UnitIsPlayer("target") then G[k] = UnitName("target"); D:Refresh() else D:Toast("Selecciona antes a un jugador.") end end end
  pg.p1 = UI.Button(a, "", 258, 34, "soft", who("p1")); pg.p1:SetPoint("TOPLEFT", 14, -126); pg.p2 = UI.Button(a, "", 258, 34, "soft", who("p2")); pg.p2:SetPoint("LEFT", pg.p1, "RIGHT", 12, 0)
  pg.par = UI.Button(a, "", 258, 34, "soft", function() if G.state == "SETUP" then G.parity = G.parity == "PARES" and "NONES" or "PARES"; D:Refresh() end end); pg.par:SetPoint("TOPLEFT", 14, -168)
  pg.roll = UI.Button(a, "Tirar el dado", 258, 34, "main", function() G:Roll() end); pg.roll:SetPoint("LEFT", pg.par, "RIGHT", 12, 0)
  pg.c1 = UI.Button(a, "Baúl 1", 258, 60, "main", function() G:Choose(1) end, "Interface\\Icons\\INV_Box_01"); pg.c1:SetPoint("TOPLEFT", 14, -216); pg.c2 = UI.Button(a, "Baúl 2", 258, 60, "main", function() G:Choose(2) end, "Interface\\Icons\\INV_Box_02"); pg.c2:SetPoint("LEFT", pg.c1, "RIGHT", 12, 0)
  pg.st = UI.Button(a, "¡Roba!", 258, 34, "danger", function() G:Steal(true) end); pg.st:SetPoint("TOPLEFT", 14, -286); pg.kp = UI.Button(a, "Se queda el otro", 258, 34, "soft", function() G:Steal(false) end); pg.kp:SetPoint("LEFT", pg.st, "RIGHT", 12, 0)
  pg.msg = UI.Line(a, 14, C.gold); pg.msg:SetPoint("BOTTOMLEFT", 14, 50); UI.Button(a, "Otra partida", 120, 26, "soft", function() G:Reset() end):SetPoint("BOTTOMRIGHT", -14, 12)
end
local function showJ(pg)
  pg.p1:SetText("Jugador 1: " .. (G.p1 or "mi objetivo")); pg.p2:SetText("Jugador 2: " .. (G.p2 or "mi objetivo")); pg.par:SetText("El jugador 1 va a " .. G.parity)
  local s = G.state
  pg.roll:SetOn(s == "SETUP" and G.p1 and G.p2); pg.c1:SetOn(s == "CHOOSE"); pg.c2:SetOn(s == "CHOOSE"); pg.st:SetOn(s == "STEAL"); pg.kp:SetOn(s == "STEAL")
  pg.msg:SetText(s == "SETUP" and "Selecciona a cada jugador y pulsa su botón." or s == "ROLL" and "Rodando..." or s == "CHOOSE" and (G.first .. " elige baúl.") or s == "STEAL" and (G.second .. " decide si roba.") or "Partida terminada.")
end
D:AddSection({ key = "juego", order = 10, group = "Lo tuyo", name = "Minijuego", icon = "Interface\\Icons\\INV_Misc_Toy_10", desc = "Para los descansos: ¿en qué baúl está el premio?", build = buildJ, show = showJ })

-------------------------------------------------------------------------------
-- Ajustes
-------------------------------------------------------------------------------
local function buildS(pg)
  local x = D.db.extras
  local function col(title, icon, xx, w) local c = UI.Card(pg, title, icon); c:SetPoint("TOPLEFT", xx, -12); c:SetPoint("BOTTOM", 0, 12); c:SetWidth(w); c.y = -36; return c end
  local function sw(c, t, d, tb, k, fn) local r = UI.SwitchRow(c, t, d, function() return tb()[k] end, function(v) tb()[k] = v; if fn then fn(v) end D:Refresh() end); r:SetPoint("TOPLEFT", 6, c.y); r:SetPoint("RIGHT", -6, 0); c.y = c.y - (d and 42 or 28) end
  local function db() return D.db end
  local a = col("Dirigir", "Interface\\Icons\\INV_Banner_02", 12, 300)
  sw(a, "Plan del jefe al seleccionarlo", "Cambia solo al plan del jefe que tienes delante.", db, "autoPlan")
  sw(a, "Pasar al siguiente jefe", "Cuando cae uno, se pone el plan del que viene.", db, "autoNext")
  sw(a, "Proponer relevos", "Si cae alguien con tarea, sale en la barra de mando.", function() return D.db.relief end, "enabled")
  sw(a, "Decir los relevos en la banda", nil, function() return D.db.relief end, "tell")
  sw(a, "Escribir el diario", "Jefes, derrotas, gente y botín de cada noche.", function() return D.db.diary end, "on")
  sw(a, "Barra de mando al dirigir", "Sale sola dentro de la banda si eres líder o ayudante.", function() return D.db.bar end, "auto", function() D.Bar:Apply() end)
  local function row(c, t, w) lbl(c, 14, c.y - 5, t); w:SetPoint("TOPRIGHT", c, "TOPRIGHT", -12, c.y); c.y = c.y - 30 end
  row(a, "Avisar turnos", UI.Choice(a, 170, { { "WHISPER", "Susurro si no tiene addon" }, { "RAID", "En la banda" }, { "NONE", "Solo a quien tiene addon" } }, function() return D.db.turnsCfg.tell end, function(v) D.db.turnsCfg.tell = v end))
  row(a, "Segundos de pull", UI.Slider(a, 160, 3, 30, 1, function() return D.db.pull end, function(v) D.db.pull = v end))
  row(a, "Espera de ¿listos?", UI.Slider(a, 160, 5, 60, 5, function() return D.db.ready end, function(v) D.db.ready = v end))
  local b = col("Chat y ayudas", "Interface\\Icons\\Ability_Warrior_RallyingCry", 320, 300)
  row(b, "Hablar por", UI.Choice(b, 180, { { "AUTO", "Banda o grupo" }, { "RAID_WARNING", "Aviso de banda" }, { "SAY", "Decir" }, { "GUILD", "Hermandad" }, { "SELF", "Solo para mí (probar)" } }, function() return D.db.chat.channel end, function(v) D.db.chat.channel = v end))
  local dc = UI.Edit(b, 180, 24, "enlace de Discord", function(t) D.db.chat.discord = D.Trim(t) end); dc:Put(D.db.chat.discord); row(b, "Discord", dc)
  sw(b, "Avisos de banda en los títulos", nil, function() return D.db.chat end, "warn")
  sw(b, "Barras de DBM", "Pull, ¿listos? y dados, también como barra.", function() return x end, "dbm")
  sw(b, "Decir un aura con un clic", "Clic en un bufo o perjuicio y lo escribe con su tiempo.", function() return x end, "auraClick")
  sw(b, "Quitar los errores rojos", "Los de «No puedes hacer eso todavía».", function() return x end, "errors", function() D:ApplyErrors() end)
  sw(b, "Sonidos al recibir mensajes", nil, function() return x end, "sounds")
  for _, s in ipairs({ { "soundWhisper", "Susurros" }, { "soundGuild", "Hermandad" }, { "soundRaid", "Banda" }, { "soundParty", "Grupo" } }) do
    local ch = UI.Choice(b, 130, D.SOUNDS, function() return x[s[1] .. "Snd"] or "TellMessage" end, function(v) x[s[1] .. "Snd"] = v; PlaySound(v) end); ch:SetPoint("TOPRIGHT", -56, b.y)
    local w = UI.Switch(b, function() return x[s[1]] end, function(v) x[s[1]] = v end); w:SetPoint("TOPRIGHT", -14, b.y - 4); lbl(b, 26, b.y - 5, s[2], C.dim); b.y = b.y - 27
  end
  local c = col("Aspecto", "Interface\\Icons\\INV_Misc_EngGizmos_17", 628, 296)
  sw(c, "Mi tarjeta cuando llegue un plan", nil, function() return D.db.card end, "enabled")
  local mm = UI.SwitchRow(c, "Botón en el minimapa", nil, function() return not D.db.minimap.hide end, function(v) D.db.minimap.hide = not v; D.MinimapButton:Apply() end); mm:SetPoint("TOPLEFT", 6, c.y); mm:SetPoint("RIGHT", -6, 0); c.y = c.y - 34
  row(c, "Tamaño: tarjeta", UI.Slider(c, 150, 0.7, 1.5, 0.05, function() return D.db.card.scale end, function(v) D.db.card.scale = v; if D.Card.f then D.Card.f:SetScale(v) end end))
  row(c, "Tamaño: barra", UI.Slider(c, 150, 0.7, 1.5, 0.05, function() return D.db.bar.scale end, function(v) D.db.bar.scale = v; if D.Bar.f then D.Bar.f:SetScale(v) end end))
  row(c, "Tamaño: ventana", UI.Slider(c, 150, 0.7, 1.2, 0.05, function() return D.db.window.scale end, function(v) D.db.window.scale = v; D:After(0.3, function() if not IsMouseButtonDown("LeftButton") then D.Window:Fit() end end) end))
  local LT = ns.Letra
  row(c, "Letra", UI.Choice(c, 160, function() return LT.FontList() end, function() return D.db.letra.font or "" end, function(v) LT:Set("font", v) end))
  row(c, "Tamaño de letra", UI.Slider(c, 150, 0.8, 1.3, 0.05, function() return D.db.letra.letra or 1 end, function(v) LT:Set("letra", v) end))
  if LT.BarList then row(c, "Barras", UI.Choice(c, 160, function() return LT.BarList() end, function() return D.db.letra.barra or "" end, function(v) LT:Set("barra", v) end)) end
  local ps = UI.Button(c, "Recolocar ventana, tarjeta y barra", 268, 26, "soft", function()
    D.db.window.point, D.db.card.point, D.db.bar.point = nil, nil, nil; D.Window:Fit()
    if D.Card.f then D.Card.f:Hide() end if D.Bar.f then D.Bar.f:Hide(); D.Bar:Apply() end end); ps:SetPoint("TOPLEFT", 14, c.y - 4)
  local im = UI.Button(c, "Traer datos de RaidDominion", 268, 26, "soft", function() if not D:ImportRaidDominion(true) then D:Toast("Activa RaidDominion y haz /reload para leer sus datos.") end end); im:SetPoint("TOPLEFT", 14, c.y - 36)
end
D:AddSection({ key = "ajustes", order = 12, group = "Más", name = "Ajustes", icon = "Interface\\Icons\\INV_Misc_Gear_01", desc = "Todo se guarda al momento.", build = buildS })

-------------------------------------------------------------------------------
-- Ayuda
-------------------------------------------------------------------------------
local HELP = {
  { "Es mi primera vez dirigiendo", "Quédate en «Hoy». Son seis pasos y siempre hay uno encendido: pulsa su botón. Dominion reparte las tareas, avisa a cada uno y revisa que vengan preparados." },
  { "El plan de cada jefe", "En «Plan» arrastra a tu gente a las tareas, o pulsa «Repartir solo». Cada jefe tiene su plan, y al seleccionarlo en el juego sale el suyo. Lo guardado vale para la próxima semana: «Arreglar» cambia a los que no han venido." },
  { "Turnos que avanzan solos", "En «Plan > Turnos» pon en orden a quienes cortan, redirigen o usan Maestría en auras. Cuando uno lanza el hechizo, el siguiente recibe un aviso grande (o un susurro). Los muertos se saltan." },
  { "Relevos", "Si en pleno jefe cae alguien con tarea, la barra de mando propone quién la hereda. Un clic y se entera." },
  { "La barra de mando", "Pull, ¿listos?, marcas, enviar el plan, revisar y botín, sin abrir la ventana. Actívala en «Hoy» o con /wgd barra." },
  { "El diario", "Se escribe solo durante la banda. Al acabar, «Copiar para Discord» y listo. Si se equivoca con un jefe, clic derecho para corregirlo." },
  { "¿Y si los demás no tienen el addon?", "Funciona igual: reciben susurros. Quien lo tenga verá su tarjeta y podrá pulsar «Entendido»." },
  { "Órdenes", "/wgd abre la ventana · /wgd pull 10 · /wgd listos · /wgd marcas · /wgd enviar · /wgd anunciar · /wgd falta · /wgd barra · /wgd tarjeta · /wgd plan, grupos, bandas, botin, diario, personas, objetivos..." },
}
D:AddSection({ key = "ayuda", order = 13, group = "Más", name = "Ayuda", icon = "Interface\\Icons\\INV_Misc_QuestionMark", desc = "Lo que hace falta saber, en dos minutos.",
  build = function(pg)
    local sf = UI.Scroll(pg); sf:SetPoint("TOPLEFT", 14, -12); sf:SetPoint("BOTTOMRIGHT", -22, 12)
    local y = 0
    for _, h in ipairs(HELP) do
      local c = UI.Card(sf.child, h[1]); c:SetPoint("TOPLEFT", 0, y); c:SetPoint("RIGHT")
      local t = UI.Text(c, 12); t:SetWidth(850); t:SetPoint("TOPLEFT", 14, -34); t:SetSpacing(3); t:SetText(h[2])
      local ht = t:GetHeight() + 48; c:SetHeight(ht); y = y - ht - 8
    end
    sf:Fit(-y)
  end })
