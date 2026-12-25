--[[ Wargames Dominion 2 - Paginas/Botin.lua
     Reparto de botín, diario de la banda y objetivos del personaje.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local D, UI = ns.D, ns.UI
local C = UI.C
local L = D.Loot
local function itemTip(s, link) GameTooltip:SetOwner(s, "ANCHOR_LEFT"); GameTooltip:SetHyperlink(link); GameTooltip:Show() end
local function classOf(name) local m = D:Member(name); if m then return m.class end local p = D:BandPlayer(name); return p and p.class end

local function build(pg)
  pg.own = D.Banner(pg, "botin", "El botín lo lleva %s. Los dados de aquí siguen funcionando a mano."); pg.own:SetPoint("TOPLEFT", 12, -12); pg.own:SetPoint("RIGHT", -12, 0)
  local z = CreateFrame("Frame", nil, pg); pg.zone = z; z:SetPoint("BOTTOMRIGHT", -12, 12)
  local a = UI.Card(z); a:SetPoint("TOPLEFT"); a:SetPoint("BOTTOMLEFT"); a:SetWidth(500)
  local function drop() local t, _, link = GetCursorInfo(); if t == "item" and link then ClearCursor(); L:SetItem({ link = link }) end end
  local slot = CreateFrame("Button", nil, a); slot:SetWidth(56); slot:SetHeight(56); slot:SetPoint("TOPLEFT", 14, -14)
  slot.bg = UI.Tex(slot, "BACKGROUND", C.rail); slot.bg:SetAllPoints(); slot.ic = UI.Icon(slot, 52); slot.ic:SetPoint("CENTER"); UI.Border(slot, C.gold)
  slot:SetScript("OnReceiveDrag", drop)
  slot:SetScript("OnClick", function() if GetCursorInfo() then drop() elseif L.item then HandleModifiedItemClick(L.item.link) end end)
  slot:SetScript("OnEnter", function(s) if L.item then itemTip(s, L.item.link) end end); slot:SetScript("OnLeave", function() GameTooltip:Hide() end)
  pg.slot = slot
  pg.link = UI.Line(a, 16); pg.link:SetPoint("TOPLEFT", 84, -20); pg.link:SetPoint("RIGHT", -10, 0)
  pg.st = UI.Line(a, 12, C.dim); pg.st:SetPoint("TOPLEFT", 84, -44); pg.st:SetPoint("RIGHT", -10, 0)
  pg.time = UI.Tex(a, "ARTWORK", C.accent); pg.time:SetHeight(3); pg.time:SetPoint("TOPLEFT", 14, -76)
  pg.kinds = {}
  for i, k in ipairs(L.KINDS) do
    local b = UI.Button(a, k[1], 150, 36, "main", function() L:Start(k[1]) end); b:SetPoint("TOPLEFT", 14 + (i - 1) * 158, -86); UI.Tip(b, "Tirad " .. k[1], k[2]); pg.kinds[i] = b
  end
  pg.stop = UI.Button(a, "Terminar ya", 150, 28, "soft", function() L:Stop() end); pg.stop:SetPoint("TOPLEFT", 14, -128)
  pg.tie = UI.Button(a, "Desempate", 150, 28, "soft", function() if L.tied then L:Start(L.kind or "MAIN", L.tied) end end); pg.tie:SetPoint("LEFT", pg.stop, "RIGHT", 8, 0)
  pg.give = UI.Button(a, "Dárselo", 150, 28, "main", function() L:Give() end); pg.give:SetPoint("LEFT", pg.tie, "RIGHT", 8, 0)
  local h = UI.Line(a, 10, C.faint); h:SetPoint("TOPLEFT", 16, -166); h:SetText("Dados. Clic en alguien para dárselo a él. A la derecha, las piezas MAIN que ya lleva.")
  pg.rolls = UI.List(a, 27, function(r)
    r.ic = UI.Icon(r, 20); r.ic:SetPoint("LEFT", 6, 0)
    r.n = UI.Line(r, 13); r.n:SetPoint("LEFT", 34, 0); r.n:SetWidth(200)
    r.w = UI.Line(r, 11, C.dim); r.w:SetPoint("RIGHT", -60, 0)
    r.v = UI.Line(r, 16, C.gold); r.v:SetPoint("RIGHT", -10, 0)
    r:SetScript("OnClick", function(s) if not L.ends then L.winner, L.tied = s.item.name, nil; D:Refresh() end end)
  end, function(r, e)
    local cl = classOf(e.name)
    UI.ClassIcon(r.ic, cl); r.n:SetText(D:Colored(e.name, cl)); r.v:SetText(e.roll); r:Select(L.winner == e.name)
    local t, m = L:Won(e.name); r.w:SetText(m > 0 and ("hoy " .. t .. " · mes " .. m) or "")
  end)
  pg.rolls:SetPoint("TOPLEFT", 12, -184); pg.rolls:SetPoint("BOTTOMRIGHT", -16, 10)

  local q = UI.Card(z, "En el cadáver", "Interface\\Icons\\INV_Box_01"); q:SetPoint("TOPLEFT", a, "TOPRIGHT", 8, 0); q:SetPoint("RIGHT"); q:SetHeight(160)
  pg.q = UI.List(q, 28, function(r)
    r.ic = UI.Icon(r, 22); r.ic:SetPoint("LEFT", 4, 0); r.n = UI.Line(r, 12); r.n:SetPoint("LEFT", 32, 0); r.n:SetPoint("RIGHT", -4, 0)
    r:SetScript("OnClick", function(s) L:SetItem(s.item) end); r.enter = function(s) itemTip(s, s.item.link) end
  end, function(r, e) r.ic:SetTexture(GetItemIcon(e.link)); r.n:SetText(e.link); r:Select(L.item and L.item.link == e.link) end)
  pg.q:SetPoint("TOPLEFT", 6, -34); pg.q:SetPoint("BOTTOMRIGHT", -14, 6)
  pg.qe = UI.Text(q, 11, C.dim); pg.qe:SetPoint("CENTER", 0, -10); pg.qe:SetWidth(300); pg.qe:SetJustifyH("CENTER"); pg.qe:SetText("Abre un cadáver siendo maestro despojador y aquí salen sus objetos.")
  local o = UI.Card(z); o:SetPoint("TOPLEFT", q, "BOTTOMLEFT", 0, -8); o:SetPoint("RIGHT"); o:SetHeight(110)
  local s1 = UI.SwitchRow(o, "Repartir solo al abrir", "Equipo al azar entre la banda; recetas, materiales y dinero para ti.", function() return D.db.loot.auto end, function(v) D.db.loot.auto = v end); s1:SetPoint("TOPLEFT", 4, -4); s1:SetPoint("RIGHT", -4, 0)
  local s2 = UI.SwitchRow(o, "Usar aquí aunque lo lleve otro addon", nil, function() return D.db.loot.autoForce end, function(v) D.db.loot.autoForce = v; D:Refresh() end); s2:SetPoint("TOPLEFT", 4, -46); s2:SetPoint("RIGHT", -4, 0)
  local tl = UI.Line(o, 12); tl:SetPoint("TOPLEFT", 12, -84); tl:SetText("Segundos para tirar"); UI.Slider(o, 180, 5, 60, 5, function() return D.db.loot.rollTime end, function(v) D.db.loot.rollTime = v end):SetPoint("TOPRIGHT", -10, -81)
  local hi = UI.Card(z, "Historial", "Interface\\Icons\\INV_Misc_Book_04"); hi:SetPoint("TOPLEFT", o, "BOTTOMLEFT", 0, -8); hi:SetPoint("BOTTOMRIGHT")
  local m = UI.Button(hi, "Opciones", 80, 20, "ghost", function(b) UI.Menu(b, {
    { text = "Anunciar lo de hoy", func = function()
      local day = date("%d/%m/%Y"); local hs = D.db.loot.history
      for i = #hs, 1, -1 do if date("%d/%m/%Y", hs[i].time) == day then D:Announce(hs[i].link .. " > " .. hs[i].winner .. " (" .. hs[i].kind .. ")") end end end },
    { text = "Borrar el historial", color = C.bad, func = function() UI.Confirm("¿Borrar todo el historial de botín?", function() wipe(D.db.loot.history); D:Refresh() end) end } }) end); m:SetPoint("TOPRIGHT", -6, -7)
  pg.h = UI.List(hi, 24, function(r)
    r.n = UI.Line(r, 11); r.n:SetPoint("LEFT", 6, 0); r.n:SetPoint("RIGHT", -104, 0); r.w = UI.Line(r, 11); r.w:SetPoint("RIGHT", -6, 0); r.w:SetWidth(94); r.w:SetJustifyH("RIGHT")
    r.enter = function(s) local e = s.item; itemTip(s, e.link); GameTooltip:AddLine(("%s · %s%s%s"):format(date("%d/%m/%Y %H:%M", e.time), e.kind, (e.roll or 0) > 0 and (" · " .. e.roll) or "", e.plan and (" · " .. e.plan) or ""), 0.7, 0.7, 0.7); GameTooltip:Show() end
  end, function(r, e) r.n:SetText("|cff888888" .. date("%d/%m", e.time) .. "|r " .. e.link); r.w:SetText(D:Colored(e.winner, classOf(e.winner))) end)
  pg.h:SetPoint("TOPLEFT", 6, -34); pg.h:SetPoint("BOTTOMRIGHT", -14, 6)
end
local function show(pg)
  pg.zone:SetPoint("TOPLEFT", 12, -12 - pg.own:Update())
  local it = L.item
  pg.slot.ic:SetTexture(it and GetItemIcon(it.link) or "Interface\\PaperDoll\\UI-Backpack-EmptySlot")
  pg.link:SetText(it and it.link or "|cff8a8286Arrastra aquí un objeto o elígelo del cadáver|r")
  local left = L.ends and math.max(0, L.ends - GetTime())
  pg.st:SetText(left and ("Tirando %s · quedan %d s · %d dados"):format(L.kind, left, #L.rolls) or L.winner and ("Se lo lleva |cff61d675" .. L.winner .. "|r. Pulsa «Dárselo».") or L.tied and ("Empate: " .. table.concat(L.tied, ", ")) or it and "¿Para qué se tira?" or "")
  pg.time:SetWidth(math.max(1, 470 * (left or 0) / math.max(1, D.db.loot.rollTime))); UI.Shown(pg.time, left)
  for _, b in ipairs(pg.kinds) do b:SetOn(it and not left) end
  pg.stop:SetOn(left); pg.tie:SetOn(L.tied and not left); pg.give:SetOn(it and L.winner and not left)
  pg.rolls:SetData(L.rolls); pg.q:SetData(L.queue); UI.Shown(pg.qe, #L.queue == 0); pg.h:SetData(D.db.loot.history)
end
D:AddSection({ key = "botin", order = 6, group = "Durante y después", name = "Botín", icon = "Interface\\Icons\\INV_Misc_Bag_10",
  desc = "Elige el objeto, pide dados y dáselo a quien gane.", build = build, show = show, badge = function() return #L.queue > 0 and #L.queue or "" end })

-------------------------------------------------------------------------------
-- Diario
-------------------------------------------------------------------------------
local night
local function buildD(pg)
  local left = UI.Card(pg, "Noches", "Interface\\Icons\\INV_Misc_Book_09"); left:SetPoint("TOPLEFT", 12, -12); left:SetPoint("BOTTOMLEFT", 12, 54); left:SetWidth(230)
  pg.nights = UI.List(left, 42, function(r)
    r.n = UI.Line(r, 12); r.n:SetPoint("TOPLEFT", 10, -6); r.n:SetPoint("RIGHT", -4, 0); r.s = UI.Line(r, 10, C.dim); r.s:SetPoint("TOPLEFT", 10, -22); r.s:SetPoint("RIGHT", -4, 0)
    r:SetScript("OnClick", function(s) night = s.item; D:Refresh() end)
  end, function(r, n)
    local k, w, p = D.NightSum(n)
    r.n:SetText(date("%d/%m", n.start) .. " · " .. n.zone); r.s:SetText(("%d jefes · %d derrotas · %d personas"):format(k, w, p)); r:Select(n == night)
  end)
  pg.nights:SetPoint("TOPLEFT", 6, -34); pg.nights:SetPoint("BOTTOMRIGHT", -14, 6)
  local mid = UI.Card(pg, "Combates", "Interface\\Icons\\Ability_Warrior_Challange"); mid:SetPoint("TOPLEFT", left, "TOPRIGHT", 8, 0); mid:SetWidth(400); mid:SetPoint("BOTTOM", 0, 54)
  pg.mid = mid
  pg.fights = UI.List(mid, 36, function(r)
    r.k = UI.Tex(r, "ARTWORK", C.good); r.k:SetWidth(4); r.k:SetPoint("TOPLEFT"); r.k:SetPoint("BOTTOMLEFT")
    r.n = UI.Line(r, 13); r.n:SetPoint("TOPLEFT", 14, -3); r.n:SetPoint("RIGHT", -70, 0); r.s = UI.Line(r, 10, C.dim); r.s:SetPoint("TOPLEFT", 14, -20); r.s:SetPoint("RIGHT", -70, 0)
    r.t = UI.Line(r, 13, C.gold); r.t:SetPoint("RIGHT", -10, 0)
    r:RegisterForClicks("RightButtonUp")
    r:SetScript("OnClick", function(s)
      local f = s.item
      UI.Menu(s, { { text = f.boss, title = true }, { text = f.kill and "En realidad fue una derrota" or "En realidad cayó", func = function() f.kill = not f.kill; D:Refresh() end },
        { text = "Borrar este combate", color = C.bad, func = function() for i, x in ipairs(night.fights) do if x == f then table.remove(night.fights, i) break end end D:Refresh() end } })
    end)
    r.enter = function(s) GameTooltip:SetOwner(s, "ANCHOR_LEFT"); GameTooltip:AddLine(s.item.boss, 1, 0.82, 0.4); GameTooltip:AddLine("Clic derecho: corregir o borrar", 0.7, 0.7, 0.7); GameTooltip:Show() end
  end, function(r, f)
    local k = f.kill and C.good or C.bad; r.k:SetVertexColor(k[1], k[2], k[3], 1)
    r.n:SetText(f.boss); r.t:SetText(D.Clock(f.time))
    r.s:SetText((f.kill and "Cayó" or ("Derrota al %d%%"):format(f.pct or 100)) .. " · " .. date("%H:%M", f.at) .. (f.dead > 0 and (" · %d bajas, primero %s"):format(f.dead, f.first or "?") or ""))
  end)
  pg.fights:SetPoint("TOPLEFT", 6, -34); pg.fights:SetPoint("BOTTOMRIGHT", -14, 6)
  local rt = UI.Card(pg, "Botín de la noche", "Interface\\Icons\\INV_Misc_Bag_10"); rt:SetPoint("TOPLEFT", mid, "TOPRIGHT", 8, 0); rt:SetPoint("RIGHT", -12, 0); rt:SetHeight(260)
  pg.loot = UI.List(rt, 24, function(r) r.n = UI.Line(r, 11); r.n:SetPoint("LEFT", 6, 0); r.n:SetPoint("RIGHT", -84, 0); r.w = UI.Line(r, 11); r.w:SetPoint("RIGHT", -6, 0); r.enter = function(s) itemTip(s, s.item.link) end end,
    function(r, e) r.n:SetText(e.link); r.w:SetText(D:Colored(e.who, night.people[e.who])) end)
  pg.loot:SetPoint("TOPLEFT", 6, -34); pg.loot:SetPoint("BOTTOMRIGHT", -14, 6)
  local as = UI.Card(pg, "Quién viene siempre", "Interface\\Icons\\INV_Misc_GroupLooking"); as:SetPoint("TOPLEFT", rt, "BOTTOMLEFT", 0, -8); as:SetPoint("BOTTOMRIGHT", -12, 54)
  pg.att = UI.List(as, 22, function(r)
    r.f = UI.Tex(r, "ARTWORK", C.accent, 0.35); if ns.Letra and ns.Letra.Barra then ns.Letra:Barra(r.f) end; r.f:SetPoint("TOPLEFT"); r.f:SetPoint("BOTTOMLEFT")
    r.n = UI.Line(r, 12); r.n:SetPoint("LEFT", 8, 0); r.v = UI.Line(r, 11, C.gold); r.v:SetPoint("RIGHT", -6, 0)
  end, function(r, x) r.n:SetText(D:Colored(x.name, x.class)); r.v:SetText(x.n .. "/" .. x.total); r.f:SetWidth(math.max(1, (r:GetWidth() or 200) * x.n / math.max(1, x.total))) end)
  pg.att:SetPoint("TOPLEFT", 6, -34); pg.att:SetPoint("BOTTOMRIGHT", -14, 6)
  pg.empty = UI.Text(pg, 13, C.dim); pg.empty:SetPoint("CENTER", mid, "CENTER"); pg.empty:SetWidth(320); pg.empty:SetJustifyH("CENTER"); pg.empty:SetText("El diario se escribe solo en cuanto luches contra un jefe estando en una banda.")
  local c = UI.Button(pg, "Copiar para Discord", 170, 32, "main", function() if night then UI.Long("Copia (Ctrl+C) y pega en Discord.", D:NightText(night)) end end); c:SetPoint("BOTTOMRIGHT", -12, 12)
  local a = UI.Button(pg, "Decir el resumen", 140, 32, "soft", function() if night then D:AnnounceNight(night) end end); a:SetPoint("RIGHT", c, "LEFT", -8, 0)
  local n = UI.Button(pg, "Empezar otra noche", 150, 32, "soft", function() D:StartNight(); night = D.db.diary.sessions[1]; D:Refresh() end); n:SetPoint("BOTTOMLEFT", 12, 12)
  local d = UI.Button(pg, "Borrar esta", 100, 32, "danger", function() if night then UI.Confirm("¿Borrar la noche del " .. date("%d/%m", night.start) .. "?", function()
    for i, x in ipairs(D.db.diary.sessions) do if x == night then table.remove(D.db.diary.sessions, i) break end end
    night = nil; D:Refresh() end) end end); d:SetPoint("LEFT", n, "RIGHT", 8, 0)
end
local function showD(pg)
  local s = D.db.diary.sessions
  local ok
  for _, n in ipairs(s) do if n == night then ok = true end end
  if not ok then night = s[1] end
  pg.nights:SetData(s)
  local f = {}
  for i = night and #night.fights or 0, 1, -1 do f[#f + 1] = night.fights[i] end
  pg.fights:SetData(f); pg.loot:SetData(night and night.loot or {}); pg.att:SetData((D:Attendance())); UI.Shown(pg.empty, #f == 0)
  pg.mid.title:SetText(night and (night.zone .. (night.diff and (" " .. night.diff) or "")) or "Combates")
end
D:AddSection({ key = "diario", order = 7, group = "Durante y después", name = "Diario", icon = "Interface\\Icons\\INV_Misc_Book_09",
  desc = "Se escribe solo: jefes, derrotas, quién vino y qué cayó. Listo para copiar a Discord.", build = buildD, show = showD })

-------------------------------------------------------------------------------
-- Objetivos
-------------------------------------------------------------------------------
local box
hooksecurefunc("ChatEdit_InsertLink", function(link) if box and box:HasFocus() and link and link:find("|Hitem:") then D:AddGoal(link); box:SetText(""); box:ClearFocus() end end)
local function buildO(pg)
  local a = UI.Card(pg, "Objetos que buscas", "Interface\\Icons\\INV_Misc_Spyglass_03"); a:SetPoint("TOPLEFT", 12, -12); a:SetPoint("BOTTOMLEFT", 12, 12); a:SetWidth(450)
  box = UI.Edit(a, 426, 26, "Haz clic aquí y luego Mayús+clic en un objeto", nil, function(t, e) local id = tonumber(t); local link = id and select(2, GetItemInfo(id)); if link then D:AddGoal(link) end e:SetText("") end); box:SetPoint("TOPLEFT", 12, -38)
  pg.items = UI.List(a, 34, function(r)
    r.ic = UI.Icon(r, 28); r.ic:SetPoint("LEFT", 4, 0); r.n = UI.Line(r, 13); r.n:SetPoint("LEFT", 40, 0); r.n:SetPoint("RIGHT", -90, 0)
    r.x = UI.Button(r, "Quitar", 70, 22, "ghost", function() for _, t in ipairs({ D:Goals().items, D:Goals().done }) do for i, l in ipairs(t) do if l == r.item.link then table.remove(t, i) D:Refresh() return end end end end); r.x:SetPoint("RIGHT", -6, 0)
    r.enter = function(s) itemTip(s, s.item.link) end
  end, function(r, e) r.ic:SetTexture(GetItemIcon(e.link)); r.n:SetText(e.link .. (e.done and "  |cff61d675conseguido|r" or "")); r:SetAlpha(e.done and 0.6 or 1) end)
  pg.items:SetPoint("TOPLEFT", 10, -74); pg.items:SetPoint("BOTTOMRIGHT", -16, 10)
  local b = UI.Card(pg, "Monedas por reunir", "Interface\\Icons\\INV_Misc_Coin_02"); b:SetPoint("TOPLEFT", a, "TOPRIGHT", 8, 0); b:SetPoint("BOTTOMRIGHT", -12, 12)
  local add = UI.Button(b, "+ Añadir moneda", 150, 26, "main", function(s)
    local items = { { text = "¿Cuál?", title = true } }
    for i = 1, GetCurrencyListSize() do local n, h, _, _, _, _, _, ic = GetCurrencyListInfo(i); if n and not h then items[#items + 1] = { text = n, icon = ic, func = function() UI.Ask("¿Cuántos quieres reunir de " .. n .. "?", D:Goals().money[n] or 100, function(t) local v = tonumber(t); if v and v > 0 then D:Goals().money[n] = v; D:Refresh() end end) end } end end
    if #items == 1 then items[2] = { text = "Todavía no tienes monedas.", color = C.dim } end
    UI.Menu(s, items)
  end); add:SetPoint("TOPLEFT", 12, -38)
  pg.money = UI.List(b, 44, function(r)
    r.ic = UI.Icon(r, 26); r.ic:SetPoint("LEFT", 6, 0); r.n = UI.Line(r, 12); r.n:SetPoint("TOPLEFT", 40, -6); r.v = UI.Line(r, 12, C.gold); r.v:SetPoint("TOPRIGHT", -80, -6)
    r.bg2 = UI.Tex(r, "ARTWORK", C.rail); r.bg2:SetPoint("TOPLEFT", 40, -26); r.bg2:SetPoint("RIGHT", -80, 0); r.bg2:SetHeight(6)
    r.f = UI.Tex(r, "OVERLAY", C.accent); if ns.Letra and ns.Letra.Barra then ns.Letra:Barra(r.f) end; r.f:SetPoint("LEFT", r.bg2, "LEFT"); r.f:SetHeight(6)
    r.x = UI.Button(r, "Quitar", 64, 22, "ghost", function() D:Goals().money[r.item.name] = nil; D:Refresh() end); r.x:SetPoint("RIGHT", -6, 0)
  end, function(r, e)
    r.ic:SetTexture(e.icon); r.n:SetText(e.name); r.v:SetText(e.have .. " / " .. e.want)
    local k = e.have >= e.want and C.good or C.accent; r.f:SetVertexColor(k[1], k[2], k[3], 1); r.f:SetWidth(math.max(1, ((r:GetWidth() or 400) - 120) * math.min(1, e.have / e.want)))
  end)
  pg.money:SetPoint("TOPLEFT", 10, -74); pg.money:SetPoint("BOTTOMRIGHT", -16, 10)
end
local function showO(pg)
  local g, t, m = D:Goals(), {}, {}
  for _, l in ipairs(g.items) do t[#t + 1] = { link = l } end
  for _, l in ipairs(g.done) do t[#t + 1] = { link = l, done = true } end
  pg.items:SetData(t)
  for n, want in pairs(g.money) do local have, ic = D:Currency(n); m[#m + 1] = { name = n, want = want, have = have, icon = ic } end
  table.sort(m, function(a, b) return a.name < b.name end); pg.money:SetData(m)
end
D:AddSection({ key = "objetivos", order = 9, group = "Lo tuyo", name = "Objetivos", icon = "Interface\\Icons\\INV_Misc_Spyglass_03",
  desc = "Lo que este personaje busca. Te aviso a lo grande si cae, o cuando reúnas las monedas.", build = buildO, show = showO })
