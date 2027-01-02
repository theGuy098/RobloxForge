--!strict
-- Chefs-d'œuvre de forge (drapeau `chefsOeuvre`). Sans pari : les conditions réunies, le résultat est certain.
-- Aucun avantage de force. TOUS LES CHIFFRES SONT INVENTÉS.

local Data = {}

Data.quality = 90 -- qualité minimale : le mot « chef-d'œuvre » de la forge
Data.ecus = 3000 -- perdus (puits d'argent)
Data.materials = 5 -- matériaux épiques ou légendaires, les épiques d'abord
Data.rarities = { "epique", "legendaire" } -- ordre dans lequel ils sont pris
Data.gesture = "salut_maitre"
Data.auraAttribute = "ChefOeuvre" -- personnage : rang du chef-d'œuvre tenu

return Data
