--!strict
-- GENERE par tools/gen/gen_wildlife.py (lots du manifeste art/export/faune/manifeste.json).
-- `lots` : identifiant d'asset de chaque GLB groupe, a renseigner apres l'envoi (tools/studio/installer_faune.luau
-- les charge). Vide : le modele n'est pas encore envoye, le jeu garde le volume provisoire.

local FauneModelIds = {
	lots = {
		lot_01 = "89767664935158",
		lot_02 = "118543301519064",
		lot_03 = "101465940657641",
		lot_04 = "81043899683082",
		lot_05 = "94292980991966",
		lot_06 = "124248451515226",
		lot_07 = "72297217242759",
	} :: { [string]: string },
	-- Lot du manifeste dans lequel se trouve le modele de chaque espece.
	species = {
		faune_sanglier = "lot_01",
		faune_cerf = "lot_01",
		faune_biche = "lot_01",
		faune_lapin = "lot_01",
		faune_lievre = "lot_01",
		faune_renard = "lot_01",
		faune_loup = "lot_04",
		faune_ours = "lot_04",
		faune_blaireau = "lot_04",
		faune_chevre = "lot_03",
		faune_mouflon = "lot_03",
		faune_bouquetin = "lot_03",
		faune_daim = "lot_03",
		faune_elan = "lot_03",
		faune_bison = "lot_04",
		faune_aurochs = "lot_02",
		faune_mouton = "lot_02",
		faune_cheval = "lot_04",
		faune_ecureuil = "lot_02",
		faune_lynx = "lot_05",
		faune_puma = "lot_05",
		faune_faisan = "lot_02",
		faune_perdrix = "lot_05",
		faune_canard = "lot_02",
		faune_oie = "lot_05",
		faune_dinde = "lot_05",
		faune_corbeau = "lot_06",
		faune_buse = "lot_06",
		faune_faucon = "lot_06",
		faune_aigle = "lot_07",
		faune_hibou = "lot_06",
		faune_pigeon = "lot_06",
		faune_heron = "lot_07",
		faune_mouette = "lot_02",
		faune_grue = "lot_07",
		faune_vautour = "lot_07",
		faune_cigogne = "lot_07",
	} :: { [string]: string },
}

return FauneModelIds
