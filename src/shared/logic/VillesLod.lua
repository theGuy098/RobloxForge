--!strict
-- Quelle version d'un modèle de ville montrer : la proche (0), la lointaine (1) ou la très lointaine (2), d'après la
-- distance à la caméra. Deux distances différentes pour partir et revenir, contre le clignotement, et un travail
-- borné par passage. Logique pure, testée.

export type Niveau = number -- 0, 1 ou 2
export type Fiche = {
	x: number,
	z: number,
	rayon: number,
	niveau: Niveau,
	dispo1: boolean,
	dispo2: boolean,
}
export type Changement = { indice: number, niveau: Niveau }

local VillesLod = {}
VillesLod.SEUIL1 = 150 -- studs : au-delà, version lointaine
VillesLod.SEUIL2 = 350 -- studs : au-delà, très lointaine
VillesLod.MARGE = 20 -- studs : on s'éloigne à seuil + marge, on revient au seuil
VillesLod.PLANCHER = 110 -- studs : jamais plus près, même en qualité très basse
VillesLod.RAYON_MAX = 60 -- studs : demi-largeur prise en compte (navires, quais)
VillesLod.EXAMENS = 60 -- modèles regardés par image au plus
VillesLod.ECHANGES = 3 -- modèles échangés par image au plus

-- Distance utile : du bord du modèle, pas de son milieu.
function VillesLod.distance(
	fiche: { x: number, z: number, rayon: number },
	x: number,
	z: number
): number
	local d = math.sqrt((fiche.x - x) ^ 2 + (fiche.z - z) ^ 2)
	return math.max(d - math.min(fiche.rayon, VillesLod.RAYON_MAX), 0)
end

-- `echelle` vient du palier de qualité (0,5 à 1).
function VillesLod.niveau(distance: number, actuel: Niveau, echelle: number): Niveau
	local function seuil(base: number, rang: Niveau): number
		local s = math.max(base * echelle, VillesLod.PLANCHER)
		return if actuel >= rang then s else s + VillesLod.MARGE
	end
	if distance > seuil(VillesLod.SEUIL2, 2) then
		return 2
	elseif distance > seuil(VillesLod.SEUIL1, 1) then
		return 1
	end
	return 0
end

-- Modèle lointain absent : la très lointaine retombe sur la lointaine, sinon on garde la proche.
function VillesLod.disponible(voulu: Niveau, dispo1: boolean, dispo2: boolean): Niveau
	if voulu == 2 and dispo2 then
		return 2
	elseif voulu >= 1 and dispo1 then
		return 1
	end
	return 0
end

-- Nom du modèle d'une pose : l'attribut `Modele`, sinon la clé « nom_x_z » sans ses coordonnées.
function VillesLod.nomModele(nom: string, attribut: any): string
	if type(attribut) == "string" and attribut ~= "" then
		return attribut
	end
	return string.match(nom, "^(.-)_%-?%d+_%-?%d+$") or nom
end

-- Un passage : regarde à la suite de `curseur` et rend les changements à faire avec le nouveau curseur.
function VillesLod.passage(
	fiches: { Fiche },
	curseur: number,
	x: number,
	z: number,
	echelle: number
): ({ Changement }, number)
	local changements: { Changement } = {}
	local total = #fiches
	for _ = 1, math.min(total, VillesLod.EXAMENS) do
		local suivant = if curseur >= total then 1 else curseur + 1
		local fiche = fiches[suivant]
		local voulu = VillesLod.niveau(VillesLod.distance(fiche, x, z), fiche.niveau, echelle)
		local niveau = VillesLod.disponible(voulu, fiche.dispo1, fiche.dispo2)
		if niveau ~= fiche.niveau then
			if #changements >= VillesLod.ECHANGES then
				break -- celui-ci sera revu au prochain passage
			end
			table.insert(changements, { indice = suivant, niveau = niveau })
		end
		curseur = suivant
	end
	return changements, curseur
end

return VillesLod
