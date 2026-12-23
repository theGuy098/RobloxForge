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
	colosse_bas = { id = 134346045813529, sol = 5, triangles = 38535 },
	colosse_haut = { id = 91729940942457, sol = 5, triangles = 44670 },
	colosse_main_fermee = { id = 76866029031507, sol = 5, triangles = 5153 },
	colosse_tete = { id = 120062536025581, sol = 5, triangles = 14189 },
	maison_longere = { id = 104667561809363, sol = 0, triangles = 16409 },
	maison_longere_interieur = { id = 131781341185540, sol = 0, triangles = 8814 },
	maison_colombage = { id = 132659868800946, sol = 0, triangles = 14194 },
	maison_colombage_interieur = { id = 90641241966874, sol = 0, triangles = 11768 },
	maison_perron = { id = 75717830756319, sol = 0, triangles = 11253 },
	maison_ronde = { id = 128299352091456, sol = 0, triangles = 9592 },
	maison_tisserands = { id = 80350155549665, sol = 0, triangles = 14890 },
	forge_haldren = { id = 74490953093437, sol = 0, triangles = 18794 },
	forge_haldren_atelier = { id = 82822226137063, sol = 0, triangles = 20022 },
	forge_haldren_chambre = { id = 107693813874913, sol = 0, triangles = 6242 },
	auberge_lueur = { id = 122012403647542, sol = 0, triangles = 31336 },
	auberge_lueur_salle = { id = 110112185225517, sol = 0, triangles = 20130 },
	auberge_lueur_etage = { id = 102321783995919, sol = 0, triangles = 9240 },
	cloche_felee = { id = 107640099138267, sol = 0, triangles = 4494 },
	tour_cloche = { id = 119907692252834, sol = 0, triangles = 7557 },
	halle_marche = { id = 74061014024253, sol = 0, triangles = 16852 },
	lanterne_portee_allumee = { id = 124179909631812, sol = 0, triangles = 1264 },
	lanterne_posee_allumee = { id = 112645933296644, sol = 0, triangles = 1624 },
	guirlande_24 = { id = 76786222477410, sol = 0, triangles = 5420 },
	guirlande_40 = { id = 124256990223505, sol = 0, triangles = 4508 },
	mat_lanternes = { id = 121448803118042, sol = 0, triangles = 22118 },
	etal_lanternes = { id = 78785935978372, sol = 0, triangles = 11358 },
	etal_soupe = { id = 125883540977202, sol = 0, triangles = 3680 },
	etal_fruits_village = { id = 117269546046663, sol = 0, triangles = 6198 },
	etal_jouets = { id = 104310081777179, sol = 0, triangles = 2920 },
	etal_renverse = { id = 71345691578229, sol = 0, triangles = 2846 },
	estrade_musiciens = { id = 103911941916289, sol = 0, triangles = 7186 },
	banc_fete = { id = 111594631872718, sol = 0, triangles = 114 },
	table_fete = { id = 89322886950093, sol = 0, triangles = 5324 },
}

return ModelesCarte
