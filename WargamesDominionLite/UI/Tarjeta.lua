if WargamesDominionLite.reposo then return end --[[ Wargames Dominion 2 - UI/Tarjeta.lua
     Dos ventanitas para jugar:
       · Mi tarjeta: qué me toca en este jefe, con «Entendido» para que el líder lo sepa.
       · Barra de mando (para quien dirige): jefe, vida y tiempo, botones de mando, turnos en vivo y relevos.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local D, UI = ns.D, ns.UI
local C = UI.C

local function movable(f, handle, saved)
  f:SetMovable(true); f:SetClampedToScreen(true)
  handle:EnableMouse(true); handle:RegisterForDrag("LeftButton")
  handle:SetScript("OnDragStart", function() if not saved().locked then f:StartMoving() end end)
  handle:SetScript("OnDragStop", function()
    f:StopMovingOrSizing()
    local p, _, rp, x, y = f:GetPoint()
    saved().point = { p, rp, math.floor(x + 0.5), math.floor(y + 0.5) }
  end)
end
local function place(f, saved, ...)
  local p = saved().point
  f:SetScale(saved().scale or 1); f:ClearAllPoints()
  if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else f:SetPoint(...) end
end

-------------------------------------------------------------------------------
-- Mi tarjeta
-------------------------------------------------------------------------------
local Card = { rows = {} }
D.Card = Card
function Card:Create()
  local f = CreateFrame("Frame", "WargamesDominionCard", UIParent)
  self.f = f
  f:SetWidth(270); f:SetFrameStrata("MEDIUM"); f:Hide()
  f.bg = UI.Tex(f, "BACKGROUND", C.bg, 0.92); f.bg:SetAllPoints(); f.edge = UI.Border(f, C.line)
  f.side = UI.Tex(f, "ARTWORK", C.accent); f.side:SetWidth(3); f.side:SetPoint("TOPLEFT"); f.side:SetPoint("BOTTOMLEFT")
  f.t = UI.Line(f, 13, C.gold); f.t:SetPoint("TOPLEFT", 12, -8); f.t:SetPoint("RIGHT", -28, 0)
  f.from = UI.Line(f, 10, C.dim); f.from:SetPoint("TOPLEFT", 12, -24); f.from:SetPoint("RIGHT", -12, 0)
  local x = UI.Button(f, "×", 20, 20, "ghost", function() f:Hide() end); x:SetPoint("TOPRIGHT", -3, -3)
  f.ok = UI.Button(f, "Entendido", 110, 22, "main", function() D:Understood(); Card:Update() end); f.ok:SetPoint("BOTTOMRIGHT", -8, 8)
  f.say = UI.Line(f, 10, C.good); f.say:SetPoint("BOTTOMLEFT", 12, 13)
  movable(f, f, function() return D.db.card end)
end
function Card:Update()
  local name = D.db.lastReceived
  local r = name and D.db.received[name]
  if not self.f then self:Create() end
  local f = self.f
  f.t:SetText(r and name or "Mi tarjeta")
  local n = 0
  if not r then f.from:SetText("El líder todavía no ha mandado el plan.")
  else f.from:SetText(("De %s · %s"):format(r.from or "?", date("%d/%m %H:%M", r.time))) end
  for i, t in ipairs(r and r.tasks or {}) do
    local row = self.rows[i]
    if not row then
      row = CreateFrame("Frame", nil, f); self.rows[i] = row
      row:SetHeight(36); row:SetPoint("TOPLEFT", 10, -42 - (i - 1) * 38); row:SetPoint("RIGHT", -8, 0)
      row.glow = UI.Tex(row, "BACKGROUND", C.accent, 0.35); row.glow:SetAllPoints(); row.glow:Hide()
      row.ic = UI.Icon(row, 30); row.ic:SetPoint("LEFT", 2, 0)
      row.n = UI.Line(row, 13); row.n:SetPoint("TOPLEFT", row.ic, "TOPRIGHT", 8, -1); row.n:SetPoint("RIGHT", -2, 0)
      row.d = UI.Line(row, 10, C.dim); row.d:SetPoint("TOPLEFT", row.n, "BOTTOMLEFT", 0, -1); row.d:SetPoint("RIGHT", -2, 0)
      row:EnableMouse(true)
      row:SetScript("OnEnter", function(s)
        GameTooltip:SetOwner(s, "ANCHOR_LEFT")
        if s.task.spell and GetSpellInfo(s.task.spell) then GameTooltip:SetHyperlink("spell:" .. s.task.spell) else GameTooltip:AddLine(s.task.name, 1, 0.82, 0.4) end
        if (s.task.desc or "") ~= "" then GameTooltip:AddLine(s.task.desc, 1, 1, 1, true) end
        GameTooltip:Show()
      end)
      row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    row.task = t
    row.ic:SetTexture(t.icon or "Interface\\Icons\\INV_Misc_Note_01"); row.n:SetText(t.name); row.d:SetText(t.desc or "")
    row:Show(); n = i
  end
  for i = n + 1, #self.rows do self.rows[i]:Hide() end
  if r and n == 0 then f.from:SetText("No tienes tarea: haz lo tuyo y sigue al líder.") end
  UI.Shown(f.ok, r and n > 0 and not r.ok); f.say:SetText(r and r.ok and n > 0 and "Se lo has confirmado al líder" or "")
  f:SetHeight(46 + n * 38 + (r and n > 0 and 30 or 4))
end
function Card:Show() self:Update(); place(self.f, function() return D.db.card end, "RIGHT", UIParent, "RIGHT", -40, 120); self.f:Show() end
function Card:Toggle() if self.f and self.f:IsShown() then self.f:Hide() else self:Show() end end
D:On("WGD_RECEIVED", function(plan, from)
  if not D.db.card.enabled then return end
  local r = D.db.received[plan]
  if #r.tasks > 0 or (Card.f and Card.f:IsShown()) then
    Card:Show()
    if from ~= UnitName("player") then PlaySound("QUESTADDED") end
  end
end)
D:On("WGD_PLAN", function(name) if D.db.received[name] then D.db.lastReceived = name; if Card.f and Card.f:IsShown() then Card:Update() end end end)
D:On("WGD_MYTURN", function(name)
  if not Card.f or not Card.f:IsShown() then return end
  for _, r in ipairs(Card.rows) do
    if r:IsShown() and r.task.name:sub(1, #name) == name then
      r.glow:Show(); D:After(6, function() r.glow:Hide() end)
    end
  end
end)
D:On("PLAYER_REGEN_DISABLED", function() if Card.f then Card.f:SetAlpha(0.55) end end)
D:On("PLAYER_REGEN_ENABLED", function() if Card.f then Card.f:SetAlpha(1) end end)
D:Command("tarjeta carta", function() Card:Toggle() end)

-------------------------------------------------------------------------------
-- Barra de mando
-------------------------------------------------------------------------------
local Bar = { lines = {} }
D.Bar = Bar
local W = 292
function Bar:Create()
  local f = CreateFrame("Frame", "WargamesDominionBar", UIParent)
  self.f = f
  f:SetWidth(W); f:SetFrameStrata("MEDIUM"); f:Hide()
  f.bg = UI.Tex(f, "BACKGROUND", C.bg, 0.9); f.bg:SetAllPoints(); f.edge = UI.Border(f, C.line)
  local h = CreateFrame("Button", nil, f)
  h:SetHeight(24); h:SetPoint("TOPLEFT"); h:SetPoint("TOPRIGHT")
  h.hp = UI.Tex(h, "BACKGROUND", C.accent, 0.45); if ns.Letra and ns.Letra.Barra then ns.Letra:Barra(h.hp) end; h.hp:SetPoint("TOPLEFT", 1, -1); h.hp:SetPoint("BOTTOMLEFT", 1, 0); h.hp:SetWidth(1)
  h.logo = h:CreateTexture(nil, "ARTWORK"); h.logo:SetWidth(20); h.logo:SetHeight(20); h.logo:SetPoint("LEFT", 3, 0); h.logo:SetTexture(D.MEDIA .. "LogoOrbe")
  h.r = UI.Line(h, 11, C.gold); h.r:SetPoint("RIGHT", -24, 0)
  h.t = UI.Line(h, 12); h.t:SetPoint("LEFT", 28, 0); h.t:SetPoint("RIGHT", -96, 0)
  h:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  h:SetScript("OnClick", function(s, m) if m == "RightButton" then D.QuickMenu(s) else D:Open("plan") end end)
  UI.Tip(h, "Barra de mando", "Clic: abrir el plan de este jefe", "Clic derecho: menú rápido", "Arrastra para moverla")
  movable(f, h, function() return D.db.bar end)
  f.h = h
  local x = UI.Button(f, "×", 18, 18, "ghost", function() D.db.bar.shown, D.db.bar.auto = false, false; Bar:Apply(); D:Print("barra de mando cerrada. Vuelve con /wgd barra.") end)
  x:SetPoint("TOPRIGHT", -3, -3); x:SetFrameLevel(h:GetFrameLevel() + 2)
  local A = D.Actions
  local btns = {
    { "Interface\\Icons\\Ability_Warrior_Charge", function(_, m) A:Pull((m == "RightButton" or A:Pulling()) and 0 or D.db.pull) end, "Pull", "Clic: empieza la cuenta. Otro clic: la cancela." },
    { "Interface\\Icons\\INV_Misc_PocketWatch_01", function() A:ReadyCheck(D.db.ready) end, "¿Listos?", "Pregunta y dice en la banda quién no ha contestado." },
    { "Interface\\Icons\\Ability_Hunter_MarkedForDeath", function(_, m) if m == "RightButton" then A:ClearMarks() else A:MarkMains() end end, "Marcas", "Clic: marca tanques y sanadores. Clic derecho: las quita." },
    { "Interface\\Icons\\INV_Letter_15", function(_, m) if m == "RightButton" then D:AnnouncePlan() else D:Deliver() end end, "Enviar el plan", "Clic: tarjeta o susurro a cada uno. Clic derecho: anunciarlo." },
    { "Interface\\Icons\\INV_Misc_Spyglass_03", function(_, m) if m == "RightButton" then A:ReportAbsent() else D:AnnounceReview() end end, "Revisar", "Clic: dice a quién le falta frasco, comida o bufos. Clic derecho: ausentes." },
    { "Interface\\Icons\\INV_Misc_Bag_10", function() D:Open("botin") end, "Botín" },
    { "Interface\\Icons\\INV_Misc_Note_01", function() Card:Toggle() end, "Mi tarjeta" },
  }
  for i, b in ipairs(btns) do
    local ib = UI.IconButton(f, b[1], 34, b[2], b[3], b[4]); ib:SetPoint("TOPLEFT", 7 + (i - 1) * 40, -28)
  end
  f:SetScript("OnUpdate", function(s, el) s.e = (s.e or 0) + el; if s.e > 0.5 then s.e = 0; Bar:Head() end end)
end
function Bar:Head()
  local h, fg = self.f.h, D.fight
  h.t:SetText(fg and fg.boss or D.db.plan)
  local left = D.Actions:PullLeft()
  if left then h.r:SetText("Pull " .. math.ceil(left))
  elseif fg then h.r:SetText(("%d%% · %s"):format(fg.pct or 100, D.Clock(GetTime() - fg.start)))
  else h.r:SetText("") end
  h.hp:SetWidth(math.max(1, (W - 2) * (fg and (fg.pct or 100) / 100 or 0)))
end
function Bar:Lines()
  local f, n = self.f, 0
  if not f then return end
  local function line(icon, text, btn, fn, tip)
    n = n + 1
    local l = self.lines[n]
    if not l then
      l = CreateFrame("Frame", nil, f); self.lines[n] = l
      l:SetHeight(22); l:SetPoint("TOPLEFT", 6, -66 - (n - 1) * 23); l:SetPoint("RIGHT", -6, 0)
      l.bg = UI.Tex(l, "BACKGROUND", C.card); l.bg:SetAllPoints()
      l.ic = UI.Icon(l, 18); l.ic:SetPoint("LEFT", 2, 0)
      l.b = UI.Button(l, "", 66, 18, "main"); l.b:SetPoint("RIGHT", -2, 0)
      l.t = UI.Line(l, 11); l.t:SetPoint("LEFT", 25, 0); l.t:SetPoint("RIGHT", l.b, "LEFT", -4, 0)
    end
    l.ic:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark"); l.t:SetText(text); l.b:SetText(btn)
    l.b:SetScript("OnClick", function(s) D.Safe(fn, s) end)
    UI.Tip(l.b, btn, tip); l:Show()
  end
  for _, r in ipairs(D.relief) do
    line(r.item.icon, ("|cffff6a60%s|r > %s"):format(r.from, r.to or "|cff999999nadie libre|r"), "Relevar", function(s)
      local items = { { text = r.item.name .. ": ¿quién sigue?", title = true } }
      if r.to then items[2] = { text = r.to .. " (propuesto)", color = C.good, func = function() D:GiveRelief(r) end } end
      for _, m in ipairs(D:Members()) do if m.online and not m.dead and m.name ~= r.to and D:Fits(r.item, m) then items[#items + 1] = { text = D:Colored(m.name, m.class), func = function() D:GiveRelief(r, m.name) end } end end
      items[#items + 1] = { text = "Dejarlo así", color = C.dim, func = function() for i, y in ipairs(D.relief) do if y == r then table.remove(D.relief, i) break end end D:Fire("WGD_RELIEF") end }
      UI.Menu(s, items)
    end, r.from .. " ha caído y llevaba " .. r.item.name .. ".")
    if n >= 4 then break end
  end
  for _, t in ipairs(D:Turns()) do
    if #t.players > 0 and n < 8 then
      line(t.icon, ("%s: |cffffca60%s|r"):format(t.name, D:Current(t) or "?"), "Pasar", function() D:Advance(t) end, "Avanza al siguiente a mano. Se avanza solo cuando lanza el hechizo.")
    end
  end
  for i = n + 1, #self.lines do self.lines[i]:Hide() end
  f:SetHeight(66 + n * 23 + (n > 0 and 3 or 0))
end
function Bar:Apply()
  local b = D.db.bar
  local _, kind = IsInInstance()
  local want = b.shown or (b.auto and kind == "raid" and D:InRaid() and D:IsLeader())
  if not want then if self.f then self.f:Hide() end return end
  if not self.f then self:Create() end
  if not self.f:IsShown() then place(self.f, function() return D.db.bar end, "TOP", UIParent, "TOP", 0, -120); self.f:Show() end
  self:Head(); self:Lines()
end
function Bar:Toggle()
  local on = self.f and self.f:IsShown()
  D.db.bar.shown = not on
  if on then D.db.bar.auto = false end
  self:Apply(); D:Refresh()
end
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "RAID_ROSTER_UPDATE", "WGD_PLAN", "WGD_ASSIGN", "WGD_TURN", "WGD_RELIEF", "WGD_FIGHT_START", "WGD_FIGHT_END", "WGD_PULL", "WGD_TURNS" }) do
  D:On(e, function() Bar:Apply() end)
end
D:Command("barra boton botón", function() Bar:Toggle() end)

-------------------------------------------------------------------------------
-- Minijuego: ventanita para el jugador al que le toca elegir
-------------------------------------------------------------------------------
local pop
D:On("WGD_GAME", function(state, mine, leader)
  if not mine then if pop then pop:Hide() end return end
  if not pop then
    pop = CreateFrame("Frame", nil, UIParent); pop:SetWidth(320); pop:SetHeight(112); pop:SetPoint("CENTER", 0, 160); pop:SetFrameStrata("DIALOG")
    pop.bg = UI.Tex(pop, "BACKGROUND", C.bg, 0.97); pop.bg:SetAllPoints(); UI.Border(pop, C.gold)
    pop.t = UI.Line(pop, 14, C.gold); pop.t:SetPoint("TOP", 0, -14)
    pop.a = UI.Button(pop, "", 136, 40, "main"); pop.a:SetPoint("BOTTOMLEFT", 16, 16)
    pop.b = UI.Button(pop, "", 136, 40, "main"); pop.b:SetPoint("BOTTOMRIGHT", -16, 16)
  end
  local function set(b, text, code) b:SetText(text); b:SetScript("OnClick", function() D:Send("MJR", code, "WHISPER", leader); pop:Hide() end) end
  if state == "CHOOSE" then pop.t:SetText("Elige tu baúl"); set(pop.a, "Baúl 1", "C1"); set(pop.b, "Baúl 2", "C2")
  elseif state == "STEAL" then pop.t:SetText("¿Robas el baúl del otro?"); set(pop.a, "¡Robar!", "S1"); set(pop.b, "Me quedo", "S0")
  else return end
  pop:Show(); PlaySound("ReadyCheck")
end)

-- Sitios de las ventanas flotantes: JaidenUI+ los lee y los reparte para que nada se pise.
-- Cada uno: { id, nombre, ctx = "siempre"|"banda"|"jcj"|"mundo", w, h, marco(), esc(), leer(), poner(pos) }; pos = { punto, relativo, x, y } o nil (de serie)
do
	local E = _G.WargamesEstilo or {}; _G.WargamesEstilo = E; E.sitios = E.sitios or {}
	E.sitios.WargamesDominion = function()
		if not D.db then return {} end
		local function sitio(id, nombre, clave, h, w, o, serie)
			local d = D.db[clave]
			return { id = id, nombre = nombre, ctx = "banda", w = w, h = h, marco = function() return o.f end, esc = function() return d.scale or 1 end,
				leer = function() return d.point end, poner = function(p) d.point = p; if o.f then place(o.f, function() return D.db[clave] end, unpack(serie)) end end }
		end
		return { sitio("tarjeta", "Mi tarjeta", "card", 190, 270, Card, { "RIGHT", UIParent, "RIGHT", -40, 120 }), sitio("barra", "Barra de mando", "bar", 90, W, Bar, { "TOP", UIParent, "TOP", 0, -120 }) }
	end
end
