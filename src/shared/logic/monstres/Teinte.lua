--!strict
-- Teinte d'affichage d'un monstre (client) : éclaircit les couleurs ternes sans jamais changer de teinte.
-- Ancienne règle : tout ce qui était sombre ou coloré passait à saturation 0,45 et valeur 0,74. Un yeux/une
-- gueule presque noirs (teinte rosée par hasard) devenaient roses ou mauves, et un pelage sombre devenait
-- bleu vif. Ici : les accents sombres restent sombres, les gris restent gris, seules les couleurs claires
-- et franches sont raffermies. Sans API Roblox.

local Teinte = {}

-- En dessous, la couleur est un gris ou une pierre pâle (marbre, grès clair) : on ne la sature pas (elle virerait au jaune).
Teinte.SATURATION_GRIS = 0.2
-- Une couleur franche est ramenée à cette saturation au moins.
Teinte.SATURATION_FRANCHE = 0.45
-- Valeur au-dessus de laquelle une pièce est une surface (en dessous : accent sombre, œil, griffe, bouche).
Teinte.VALEUR_SURFACE = 0.5
-- Valeur minimale d'une surface colorée (lisibilité sur le sol clair).
Teinte.VALEUR_SURFACE_MIN = 0.74
-- Un accent sombre n'est jamais plus noir que cela.
Teinte.VALEUR_ACCENT_MIN = 0.2

-- h, s, v en 0..1 -> h, s, v ajustés. La teinte ne change jamais.
function Teinte.ajuster(h: number, s: number, v: number): (number, number, number)
	if v < Teinte.VALEUR_SURFACE then
		return h, s, math.max(v, Teinte.VALEUR_ACCENT_MIN)
	end
	if s <= Teinte.SATURATION_GRIS then
		return h, s, v
	end
	return h, math.max(s, Teinte.SATURATION_FRANCHE), math.max(v, Teinte.VALEUR_SURFACE_MIN)
end

return Teinte
