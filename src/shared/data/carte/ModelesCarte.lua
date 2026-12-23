--!strict
-- GÉNÉRÉ par tools/carte/importer_modeles.py (generer) : ne pas éditer à la main.
-- Numéros Roblox des modèles de carte : id = modèle complet, lod1 et lod2 = versions lointaines envoyées.
-- Matières, collisions et points sont posés dans la place par tools/studio/poser_modele.luau.

export type Modele = { id: number, lod1: number?, lod2: number?, sol: number, triangles: number }

local ModelesCarte: { [string]: Modele } = {
	porte_braise_fermee = { id = 83546335028563, sol = 0, triangles = 32182 },
	vigile_maison_1_foyer = { id = 138223550023339, sol = 0, triangles = 21526 },
	arbre_aux_rubans = { id = 83807045222269, sol = 0, triangles = 24703 },
	arbre_aux_rubans_couronne = { id = 128921268990401, sol = 0, triangles = 21608 },
	arbre_aux_rubans_offrandes = { id = 110507575226414, sol = 0, triangles = 19985 },
	arbre_aux_rubans_rubans = { id = 88827124036706, sol = 0, triangles = 22354 },
	colosse_bas = { id = 109976594874582, sol = 5, triangles = 34767 },
	colosse_haut = { id = 136820922324139, sol = 5, triangles = 40947 },
	colosse_main_fermee = { id = 106872919626396, sol = 5, triangles = 5044 },
	colosse_tete = { id = 114752619135027, sol = 5, triangles = 14161 },
}

return ModelesCarte
