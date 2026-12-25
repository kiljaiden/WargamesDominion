--[[ Wargames Dominion 2 - UI/Ventana.lua
     La ventana, con las secciones en el orden de una noche de banda: antes, durante y después.
     También el arrastre de jugadores, el aviso de «esto lo lleva otro addon» y el botón del minimapa.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local D, UI = ns.D, ns.UI
local C = UI.C
D.UI = UI

D.Window = UI.Window({
  name = "WargamesDominionFrame", title = "Dominion", sub = "Dirige tu banda", logo = D.MEDIA .. "Logo", w = 1120, h = 664,
  saved = function() return D.db.window end, credit = "v" .. D.version .. "\n" .. D.CREDITO, print = function(t) D:Print(t) end,
})
function D:AddSection(s) self.Window:Add(s) end

--- Franja «esto lo lleva X»: con botón para abrirlo. Se esconde sola si no está el otro addon. Devuelve su altura.
function D.Banner(parent, func, text)
  local b = UI.Card(parent)
  b:SetHeight(34); b.edge:Color(C.gold, 0.5)
  b.t = UI.Line(b, 11, C.text); b.t:SetPoint("LEFT", 12, 0)
  b.go = UI.Button(b, "", 150, 22, "soft", function() D:OpenOwner(func) end); b.go:SetPoint("RIGHT", -6, 0)
  b.t:SetPoint("RIGHT", b.go, "LEFT", -8, 0)
  function b:Update()
    local o = D:Owner(func)
    UI.Shown(self, o)
    if o then self.t:SetText(text:format(UI.Hex(C.gold) .. o.label .. "|r")); self.go:SetText("Abrir " .. o.label); self.go:Fit(20) end
    return o and 42 or 0
  end
  return b
end

-------------------------------------------------------------------------------
-- Arrastrar jugadores: cualquier fila puede ser origen, cualquier marco destino
-------------------------------------------------------------------------------
local drag = CreateFrame("Frame", nil, UIParent)
drag:SetFrameStrata("TOOLTIP"); drag:SetWidth(130); drag:SetHeight(24); drag:Hide()
drag.bg = UI.Tex(drag, "BACKGROUND", C.rail, 0.95); drag.bg:SetAllPoints(); drag.edge = UI.Border(drag, C.gold)
drag.ic = UI.Icon(drag, 18); drag.ic:SetPoint("LEFT", 4, 0)
drag.t = UI.Line(drag, 12); drag.t:SetPoint("LEFT", 28, 0); drag.t:SetPoint("RIGHT", -4, 0)
drag:SetScript("OnUpdate", function(s)
  local x, y = GetCursorPosition()
  local k = UIParent:GetEffectiveScale()
  s:ClearAllPoints(); s:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x / k + 8, y / k - 8)
end)
--- who(fila) -> { name, class } · drop(jugador) al soltar
function D.Draggable(f, who, drop)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function(s)
    local w = who(s)
    if not w or not w.name then return end
    drag.who = w
    UI.ClassIcon(drag.ic, w.class); drag.t:SetText(D:Colored(w.name, w.class)); drag:Show()
  end)
  f:SetScript("OnDragStop", function()
    local w = drag.who
    drag:Hide(); drag.who = nil
    if w then D.Safe(drop, w) end
  end)
end
function D.Dragging() return drag.who end

--- Clic derecho en un jugador: rol, objetivo, susurro, ficha.
function D.PlayerItems(m)
  local items = { { text = D:Colored(m.name, m.class), title = true } }
  for _, r in ipairs({ { "T", "Tanque" }, { "H", "Sanador" }, { "D", "Daño" } }) do
    items[#items + 1] = { text = r[2], checked = m.role == r[1], func = function() D.db.roles[D:Key(m.name)] = r[1]; D:Refresh() end }
  end
  items[#items + 1] = { text = "Susurrarle sus tareas", func = function()
    local t = D:WhisperText(m.name)
    if t then D:Whisper(m.name, t) else D:Toast(m.name .. " no tiene tareas en este plan.") end
  end }
  items[#items + 1] = { text = "Ver su ficha", func = function() D:Open("personas", m.name) end }
  return items
end

-------------------------------------------------------------------------------
-- Minimapa y menú rápido
-------------------------------------------------------------------------------
function D.QuickMenu(anchor)
  local items = { { text = "Dominion · " .. D.db.plan, title = true } }
  for _, q in ipairs(D.QUICK) do items[#items + 1] = { text = q[1], func = q[2] } end
  items[#items + 1] = { text = "Mi tarjeta", func = function() D.Card:Toggle() end }
  items[#items + 1] = { text = "Barra de mando", checked = D.db.bar.shown, func = function() D.Bar:Toggle() end }
  UI.Menu(anchor, items)
end
D:OnLoad(function()
  D.MinimapButton = UI.MinimapButton({ name = "WargamesDominionMinimap", texture = D.MEDIA .. "LogoOrbe", saved = function() return D.db.minimap end,
    onClick = function(s, m) if m == "RightButton" then D.QuickMenu(s) else D.Window:Toggle() end end,
    tip = { "Wargames Dominion", "Clic: abrir la ventana", "Clic derecho: pull, ¿listos?, marcas...", "Arrastra para moverlo" } })
  ns.Letra.escalaPropia = { leer = function() return D.db.window.scale or 1 end, poner = function(v) D.db.window.scale = v; if D.Window and D.Window.frame then D.Window:Fit() end end }
  ns.Letra.hayBarras = true
  ns.Letra:Init(function() return D.db.letra end)
  ns.Letra:Add("WargamesDominionFrame"); ns.Letra:Add("WargamesDominionCard"); ns.Letra:Add("WargamesDominionBar")
end)
D:On("RAID_ROSTER_UPDATE", function() D:Refresh() end)
D:On("PARTY_MEMBERS_CHANGED", function() D:Refresh() end)

for words, key in pairs({ ["hoy inicio"] = "hoy", ["plan mesa tareas"] = "plan", grupos = "grupos", ["bandas banda"] = "bandas", ["anuncios reclutar spam"] = "anuncios",
  ["botin botín loot"] = "botin", ["diario historial"] = "diario", ["personas jugadores personajes"] = "personas", ["objetivos metas"] = "objetivos",
  ["listas reglas"] = "listas", ["juego minijuego"] = "juego", ["ajustes opciones config"] = "ajustes", ["ayuda help"] = "ayuda" }) do
  D:Command(words, function(rest) D:Open(key, rest ~= "" and rest or nil) end)
end
