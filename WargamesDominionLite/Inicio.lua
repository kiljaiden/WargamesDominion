-- Wargames Dominion Lite: si el completo está activado, la Lite se queda en reposo y solo guarda una copia de tus datos.
-- Creado por Don Arequipa - Líder de la Comunidad Wargames.
local nombre, _, _, activado, _, motivo = GetAddOnInfo("WargamesDominion")
WargamesDominionLite = { reposo = nombre and activado and activado ~= 0 and motivo ~= "MISSING" and motivo ~= "DISABLED" and true or false }
if not WargamesDominionLite.reposo then
  local f = CreateFrame("Frame")
  f:RegisterEvent("PLAYER_LOGOUT")
  f:SetScript("OnEvent", function() WargamesDominionLiteDBPuente = WargamesDominionLiteDBPuente or {}; WargamesDominionLiteDBPuente.usado = time() end)
end
