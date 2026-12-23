--!strict
-- Délai de réapparition de chaque boss du monde ouvert, en secondes. Un boss n'est pas un monstre de camp : tous les
-- participants doivent avoir le temps de se partager la nouvelle avant son retour.

return {
	default = 900,
	bosses = {
		vieux_crabe_roi = 900,
		meunier_fendu = 900,
		contremaitre_de_fer = 1200,
		matriarche_des_galeries = 1200,
		cerf_blanc_des_brumes = 1200,
		mere_des_noyes = 1500,
		archiviste_desseche = 1500,
		gardien_du_col_glace = 1800,
		cendrier_premier = 1800,
		wyrm_de_la_faille = 1800,
		statue_veilleuse = 1800,
		souvenir_du_premier_forgeron = 1800,
	} :: { [string]: number },
}
