--!strict
-- Choix du gabarit d'un monstre : l'espèce elle-même, ou celle dont elle est la variante (boss agrandi).
-- Un gabarit marqué ModeleV2 (modèle refait par « bestiaire ») a déjà sa taille et ses couleurs : on le prend tel
-- quel, sans mise à l'échelle de variante ni retouche de couleur. Sans API Roblox : testable avec Lune.

local ChoixGabarit = {}

export type Entree = {
	espece: string,
	variante: string?, -- attribut VariantOf du Part serveur
	echelle: number?, -- attribut VariantScale
	existe: (id: string) -> boolean, -- un gabarit ou une définition existe pour cet identifiant
	modeleV2: (id: string) -> boolean, -- le gabarit de cet identifiant porte ModeleV2
}

export type Choix = {
	source: string, -- identifiant du gabarit à cloner
	v2: boolean, -- gabarit refait : ni échelle de variante, ni restyle, ni proportions de boss
	variante: boolean, -- le corps est celui d'une autre espèce (source ~= espece)
	echelle: number?, -- échelle de variante à appliquer au modèle, bornée ; nil : aucune
	boss: boolean, -- variante déclarée par le serveur (le contour et la teinte de boss suivent)
}

-- Bornes de l'échelle de variante : au-dessous, aucune différence visible ; au-dessus, un monstre hors cadre.
local ECHELLE_MIN = 1.2
local ECHELLE_MAX = 3

function ChoixGabarit.choisir(e: Entree): Choix
	local declaree = e.variante ~= nil and e.variante ~= e.espece
	if e.modeleV2(e.espece) then
		return { source = e.espece, v2 = true, variante = false, echelle = nil, boss = declaree }
	end
	local variante = e.variante
	local source = if variante ~= nil and e.existe(variante) then variante else e.espece
	local echelle = nil
	if source ~= e.espece and e.echelle ~= nil then
		echelle = math.clamp(e.echelle, ECHELLE_MIN, ECHELLE_MAX)
	end
	return {
		source = source,
		v2 = false,
		variante = source ~= e.espece,
		echelle = echelle,
		boss = declaree,
	}
end

return ChoixGabarit
