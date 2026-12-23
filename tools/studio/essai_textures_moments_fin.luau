--!nocheck
-- Nettoyage de l'essai du cycle 3 : détruit la scène, les copies de code et les dossiers d'effets créés.
local W, SS = game:GetService("Workspace"), game:GetService("ServerStorage")
for _, n in { "_Test_particules_c3" } do local f = W:FindFirstChild(n) if f then f:Destroy() end end
local code = SS:FindFirstChild("_Test_particules_c3_code")
if code then code:Destroy() end
return "nettoyé : scène et copies de code détruites (les dossiers d'effets des copies étaient dans la scène)"
