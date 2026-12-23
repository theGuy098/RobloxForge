--!strict
-- Correctifs de couleur des gabarits de ReplicatedStorage.MonsterVisuals (rôle = dernier mot du nom de la pièce :
-- corps / second / detail pour les statiques ; furleg, skull... pour un gabarit issu d'une fiche).
-- Les couleurs du bestiaire (lecture seule) de certaines zones sont des teintes pures tirées au hasard :
-- un gardien de pierre rose, une statue verte, un totem fuchsia. Ce tableau donne à ces créatures de pierre
-- une palette de matière. Appliqué dans Studio par tools/monstres/studio/corriger_couleurs.luau (rejouable).
-- Clé : identifiant d'espèce ; valeur : rôle -> { r, g, b }. Un rôle absent n'est pas modifié.

export type Palette = { [string]: { number } }

local couleurs: { [string]: Palette } = {
	-- Pierre de grès, runes ambrées (rose et vert vif avant).
	gardien_des_sables = {
		corps = { 196, 168, 120 },
		second = { 148, 118, 84 },
		detail = { 255, 196, 72 },
	},
	-- Grès ocre plus pâle que le gardien des sables, pour les distinguer dans la même zone.
	gardien_des_dunes = {
		corps = { 214, 184, 134 },
		second = { 164, 132, 92 },
		detail = { 255, 220, 120 },
	},
	-- Gravats moussus du bourbier (mauve avant).
	eboulis_du_bourbier = {
		corps = { 118, 124, 102 },
		second = { 78, 94, 72 },
		detail = { 170, 230, 150 },
	},
	-- Totem de pierre givrée (fuchsia avant).
	totem_des_congeres = {
		corps = { 172, 196, 214 },
		second = { 112, 140, 168 },
		detail = { 130, 232, 255 },
	},
	-- Basalte à veines de braise (rouge vif et cyan avant).
	gardien_ardent = {
		corps = { 92, 72, 66 },
		second = { 62, 50, 48 },
		detail = { 255, 124, 40 },
	},
	gargouille_incandescente = {
		corps = { 104, 86, 80 },
		second = { 70, 58, 56 },
		detail = { 255, 150, 50 },
	},
	-- Marbre veiné d'or (vert vif avant).
	statue_des_mosaiques = {
		corps = { 208, 200, 180 },
		second = { 172, 162, 142 },
		detail = { 214, 168, 72 },
	},
	-- Pierre de sel (mauve rosé avant).
	gardien_des_bassins = {
		corps = { 204, 200, 190 },
		second = { 152, 150, 148 },
		detail = { 120, 200, 220 },
	},
	-- Loup des sillons (camp 3) : gris comme au bestiaire (112,112,118) ; squelette de la fiche 18 conservé.
	-- La fiche d'origine (loup_cristal_violet) n'est pas touchée : seul le gabarit loup_gris est recoloré.
	loup_gris = {
		-- Le pelage rend plus sombre que sa valeur (ombrage de la scène : 112 s'affiche vers 70) : le corps est donc
		-- posé à 130 pour que le loup se lise gris (112, 112, 118) à l'écran, avec une crête et un ventre plus clairs.
		furleg = { 150, 150, 156 }, -- pattes et flancs
		furdark = { 128, 128, 134 }, -- dos et poitrail : la masse du loup
		skull = { 108, 106, 112 },
		plate = { 168, 166, 172 },
		viollt = { 146, 146, 152 },
		violmid = { 122, 122, 128 },
		violdk = { 96, 96, 102 },
		ridge = { 178, 176, 178 },
		bladelo = { 112, 112, 118 },
		blademid = { 150, 150, 156 },
		crystalcyan = { 196, 194, 196 }, -- crête dorsale
		crystalwhite = { 226, 224, 220 },
		bone = { 190, 186, 180 }, -- second du bestiaire (176, 172, 166), éclairci
		clawwhite = { 232, 228, 220 },
		fangcream = { 244, 235, 208 },
		eyepink = { 230, 180, 60 }, -- detail du bestiaire : yeux ambrés
		mouthred = { 170, 84, 80 },
		roseglow = { 214, 170, 150 },
	},
}

-- Matière imposée aux pièces recolorées d'une espèce (sinon inchangée) : le pelage est mat.
local matieres: { [string]: string } = {
	loup_gris = "Plastic",
}

return { couleurs = couleurs, matieres = matieres }
