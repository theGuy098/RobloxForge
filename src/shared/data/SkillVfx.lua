--!nocheck
-- Effets visuels des 136 compétences de SkillData, au format de shared/logic/Vfx.lua.
-- Données uniquement. Chaque compétence a sa mise en scène (famille + variante, VfxMotifs.lua) dans
-- la couleur de sa classe ; deux compétences d'une même classe n'utilisent jamais la même famille.
-- La zone au sol et la préparation viennent de SkillData. Les couches ci-dessous sont de petits
-- accents joués à l'impact, un par effet de la compétence.

local function layer(kind, anchor, texture, color, size, duration, options)
	local result = {
		kind = kind,
		anchor = anchor,
		texture = texture,
		color = color,
		size = size,
		duration = duration,
	}
	if options then
		for key, value in options do
			result[key] = value
		end
	end
	return result
end

local function lighter(color)
	return {
		math.min(255, color[1] + 80),
		math.min(255, color[2] + 80),
		math.min(255, color[3] + 80),
	}
end

-- Les couleurs de classe très sombres sont relevées pour rester lisibles en néon.
local function readable(color)
	local brightest = math.max(color[1], color[2], color[3])
	if brightest >= 170 then
		return color
	end
	local factor = 170 / math.max(1, brightest)
	return {
		math.floor(color[1] * factor),
		math.floor(color[2] * factor),
		math.floor(color[3] * factor),
	}
end

-- Accent de chaque effet : une petite gerbe reconnaissable.
local accents = {
	burn = function()
		return layer("burst", "target", "flame", { 255, 120, 30 }, 2.5, 0.7, { count = 10 })
	end,
	stun = function()
		return layer("burst", "target", "bolt", { 255, 240, 120 }, 2.5, 0.5, { count = 8 })
	end,
	bleed = function()
		return layer("burst", "target", "drop", { 190, 20, 30 }, 2, 0.7, { count = 10 })
	end,
	slow = function()
		return layer("burst", "target", "shard", { 120, 200, 255 }, 2.2, 0.7, { count = 10 })
	end,
	shield = function()
		return layer("ring", "caster", "orb", { 120, 200, 255 }, 7, 0.7)
	end,
	regen = function()
		return layer("burst", "caster", "leaf", { 120, 255, 140 }, 2.5, 0.7, { count = 8 })
	end,
	lifesteal = function()
		return layer("burst", "caster", "feather", { 255, 60, 80 }, 2, 0.6, { count = 8 })
	end,
	power = function()
		return layer("burst", "caster", "spark", { 255, 170, 60 }, 3, 0.7, { count = 12 })
	end,
	guard = function()
		return layer("ring", "caster", "rune", { 180, 200, 255 }, 6, 0.7)
	end,
}

-- Poids du coup : durée de l'impact, et secousse + éclair pour les gros coups.
local weights = {
	leger = { tempo = 0.45 },
	moyen = { tempo = 0.6 },
	ample = { tempo = 0.75 },
	lourd = { tempo = 0.75, big = true },
	ultime = { tempo = 1.1, big = true, ultimate = true },
}

-- Classe -> { couleur RVB, texture thématique }.
local classes = {
	epeiste = { { 200, 210, 225 }, "spark" },
	hacheur = { { 190, 90, 60 }, "smoke" },
	lancier = { { 150, 180, 120 }, "spark" },
	assassin = { { 110, 60, 140 }, "smoke" },
	archer = { { 120, 160, 70 }, "feather" },
	arbaletrier = { { 140, 110, 80 }, "spark" },
	pyromancien = { { 255, 110, 30 }, "flame" },
	cryomancien = { { 130, 200, 255 }, "shard" },
	clerc = { { 255, 230, 150 }, "leaf" },
	occultiste = { { 90, 30, 110 }, "smoke" },
	massier = { { 160, 160, 170 }, "smoke" },
	fleautier = { { 170, 70, 70 }, "spark" },
	maitre_d_armes = { { 220, 200, 160 }, "spark" },
	garde_lige = { { 80, 120, 200 }, "orb" },
	veilleur_de_breche = { { 100, 110, 100 }, "smoke" },
	lame_de_la_couronne = { { 230, 190, 60 }, "rune" },
	briseur_de_siege = { { 130, 100, 70 }, "smoke" },
	tireur_d_elite = { { 90, 140, 90 }, "spark" },
	danseur_de_lames = { { 240, 130, 180 }, "feather" },
	piqueur_des_marches = { { 160, 150, 90 }, "spark" },
	mage_d_archives = { { 100, 150, 230 }, "rune" },
	flamme_liee = { { 255, 80, 40 }, "flame" },
	sentinelle_de_givre = { { 170, 220, 255 }, "shard" },
	oracle_d_aube = { { 255, 210, 180 }, "orb" },
	pretre_guerrier = { { 230, 170, 90 }, "orb" },
	chasseur_d_ombres = { { 70, 70, 120 }, "smoke" },
	hache_des_cairns = { { 140, 130, 120 }, "smoke" },
	fleau_des_ruines = { { 150, 90, 100 }, "smoke" },
	arbaletrier_royal = { { 210, 170, 50 }, "spark" },
	duelliste_de_la_cour = { { 220, 120, 220 }, "feather" },
	sceau_brise = { { 180, 100, 255 }, "rune" },
	garde_des_archives = { { 90, 100, 160 }, "rune" },
	champion_de_la_couronne = { { 255, 200, 40 }, "spark" },
	archimage_des_eclats = { { 120, 100, 255 }, "orb" },
	seigneur_des_lames = { { 215, 215, 235 }, "spark" },
	colosse_des_marches = { { 140, 120, 90 }, "smoke" },
	ombre_des_archives = { { 60, 50, 90 }, "smoke" },
	herault_de_l_aube = { { 255, 220, 120 }, "orb" },
	briseur_de_sceaux = { { 200, 80, 220 }, "rune" },
	veilleur_eternel = { { 120, 190, 190 }, "orb" },
	tempete_d_acier = { { 150, 200, 230 }, "feather" },
	prophete_des_cendres = { { 180, 150, 140 }, "flame" },
}

local skills = {}

local function add(id: string, family: string, variant: string, weight: string, effectNames)
	local classId = string.match(id, "^([%w_]+)%.")
	local palette = classes[classId]
	local color, texture = readable(palette[1]), palette[2]
	local timing = weights[weight]
	local anchor = if family == "egide" or family == "soin" then "caster" else "target"
	local layers = {
		layer("burst", anchor, texture, color, 2.5, 0.45, { count = 10, color2 = lighter(color) }),
	}
	for _, name in effectNames or {} do
		table.insert(layers, accents[name]())
	end
	skills[id] = {
		layers = layers,
		motif = {
			family = family,
			variant = variant,
			color = color,
			color2 = lighter(color),
			weight = weight,
			tempo = timing.tempo,
			big = timing.big,
			ultimate = timing.ultimate,
		},
	}
end

-- Communes ----------------------------------------------------------------------------------------
add("epeiste.taille", "taille", "diagonale", "leger")
add("epeiste.moulinet", "vent", "eventail", "moyen")
add("epeiste.garde", "egide", "mur", "moyen", { "guard" })

add("hacheur.entaille", "taille", "verticale", "leger", { "bleed" })
add("hacheur.fauchage", "vent", "eventail", "moyen")
add("hacheur.abattage", "seisme", "crater", "lourd", { "stun" })

add("lancier.estoc", "estoc", "simple", "leger")
add("lancier.charge", "vent", "ruee", "moyen")
add("lancier.hampe", "taille", "large", "moyen", { "slow" })

add("assassin.piqure", "taille", "croix", "leger", { "bleed" })
add("assassin.affut", "egide", "aura", "moyen", { "power" })
add("assassin.execution", "vide", "griffes", "lourd", { "lifesteal" })

add("archer.fleche", "trait", "fleche", "leger")
add("archer.volee", "pluie", "fleches", "ample")
add("archer.long_trait", "estoc", "perce", "lourd")

add("arbaletrier.carreau", "trait", "carreau", "leger")
add("arbaletrier.entrave", "chaines", "fouet", "leger", { "slow" })
add("arbaletrier.perforant", "estoc", "perce", "lourd", { "stun" })

add("pyromancien.braise", "trait", "orbe", "leger", { "burn" })
add("pyromancien.brasier", "pluie", "meteores", "ample", { "burn" })
add("pyromancien.deflagration", "flammes", "explosion", "ample")

add("cryomancien.eclat", "trait", "prisme", "leger", { "slow" })
add("cryomancien.gel", "givre", "champ", "ample", { "stun" })
add("cryomancien.carapace", "egide", "dome", "moyen", { "shield" })

add("clerc.baume", "soin", "croix", "moyen")
add("clerc.rayon", "colonne", "unique", "leger")
add("clerc.cantique", "runes", "orbite", "ample", { "regen" })

add("occultiste.malefice", "runes", "brise", "leger", { "bleed" })
add("occultiste.siphon", "vide", "siphon", "lourd", { "lifesteal" })
add("occultiste.nuee", "pluie", "cendres", "ample", { "slow" })

add("massier.cogne", "taille", "verticale", "leger", { "stun" })
add("massier.secousse", "seisme", "pas", "ample", { "slow" })
add("massier.enclume", "colonne", "chute", "lourd", { "stun" })

add("fleautier.cinglant", "chaines", "fouet", "leger", { "bleed" })
add("fleautier.tournoiement", "taille", "cercle", "moyen")
add("fleautier.cyclone", "vent", "tornade", "ample", { "bleed" })

-- Rares -------------------------------------------------------------------------------------------
add("maitre_d_armes.botte", "estoc", "triple", "leger")
add("maitre_d_armes.discipline", "egide", "aura", "moyen", { "power" })
add("maitre_d_armes.demonstration", "taille", "triple", "moyen")

add("garde_lige.heurt", "colonne", "chute", "leger", { "stun" })
add("garde_lige.serment", "egide", "dome", "moyen", { "shield" })
add("garde_lige.ban", "runes", "sceau", "ample", { "slow" })

add("veilleur_de_breche.barrage", "seisme", "faille", "moyen", { "slow" })
add("veilleur_de_breche.tenir", "egide", "mur", "moyen", { "guard" })
add("veilleur_de_breche.riposte", "taille", "cercle", "ample", { "stun" })

add("lame_de_la_couronne.sentence", "taille", "croix", "leger")
add("lame_de_la_couronne.decret", "estoc", "ligne", "moyen")
add("lame_de_la_couronne.jugement", "colonne", "unique", "lourd", { "stun" })

add("briseur_de_siege.belier", "colonne", "chute", "lourd", { "stun" })
add("briseur_de_siege.enfoncement", "vent", "ruee", "moyen")
add("briseur_de_siege.ecroulement", "seisme", "ecroulement", "ample", { "slow" })

add("tireur_d_elite.mouche", "trait", "carreau", "leger")
add("tireur_d_elite.souffle", "runes", "orbite", "moyen", { "power" })
add("tireur_d_elite.unique", "foudre", "chaine", "lourd")

add("danseur_de_lames.pas_croise", "estoc", "triple", "leger")
add("danseur_de_lames.ronde", "taille", "large", "moyen", { "bleed" })
add("danseur_de_lames.final", "vent", "tornade", "ample")

add("piqueur_des_marches.aiguillon", "estoc", "simple", "leger", { "bleed" })
add("piqueur_des_marches.traversee", "vent", "ruee", "moyen")
add("piqueur_des_marches.javelot", "trait", "javelot", "leger", { "stun" })

add("mage_d_archives.glyphe", "runes", "brise", "leger")
add("mage_d_archives.pages", "pluie", "pages", "ample")
add("mage_d_archives.marge", "egide", "sceaux", "moyen", { "shield" })

add("flamme_liee.poing_ardent", "seisme", "crater", "leger", { "burn" })
add("flamme_liee.langue", "flammes", "souffle", "moyen", { "burn" })
add("flamme_liee.pacte_braise", "egide", "aura", "moyen", { "power" })

add("sentinelle_de_givre.stalactite", "trait", "javelot", "leger", { "slow" })
add("sentinelle_de_givre.rempart_gele", "egide", "mur", "moyen", { "shield" })
add("sentinelle_de_givre.blizzard", "givre", "couronne", "ample", { "stun" })

add("oracle_d_aube.presage", "soin", "spirale", "moyen", { "regen" })
add("oracle_d_aube.lueur", "foudre", "unique", "leger")
add("oracle_d_aube.aurore", "colonne", "aurore", "ample", { "shield" })

add("pretre_guerrier.chatiment", "taille", "verticale", "leger", { "lifesteal" })
add("pretre_guerrier.onction", "soin", "croix", "moyen")
add("pretre_guerrier.parvis", "colonne", "couronne", "ample", { "stun" })

add("chasseur_d_ombres.dague_ombre", "trait", "lame", "leger")
add("chasseur_d_ombres.filet", "chaines", "fouet", "leger", { "slow" })
add("chasseur_d_ombres.curee", "vide", "griffes", "lourd", { "lifesteal" })

add("hache_des_cairns.pierre_levee", "taille", "verticale", "leger", { "bleed" })
add("hache_des_cairns.moisson", "vent", "eventail", "moyen", { "lifesteal" })
add("hache_des_cairns.tombeau", "seisme", "crater", "lourd", { "stun" })

add("fleau_des_ruines.gravats", "seisme", "faille", "moyen", { "slow" })
add("fleau_des_ruines.morsure", "chaines", "fouet", "leger", { "bleed" })
add("fleau_des_ruines.effondrement", "pluie", "meteores", "ample", { "stun" })

add("arbaletrier_royal.sommation", "foudre", "unique", "leger", { "stun" })
add("arbaletrier_royal.enfilade", "estoc", "ligne", "moyen")
add("arbaletrier_royal.sceau_royal", "trait", "lourd", "lourd")

add("duelliste_de_la_cour.quarte", "estoc", "triple", "leger")
add("duelliste_de_la_cour.parade", "egide", "plaques", "moyen", { "guard" })
add("duelliste_de_la_cour.fente", "taille", "diagonale", "lourd", { "bleed" })

add("sceau_brise.fragment", "trait", "prisme", "leger")
add("sceau_brise.fissure", "vide", "implosion", "moyen", { "power" })
add("sceau_brise.rupture", "runes", "brise", "ample", { "slow" })

add("garde_des_archives.tranche", "colonne", "chute", "leger", { "stun" })
add("garde_des_archives.scelles", "egide", "sceaux", "moyen", { "shield" })
add("garde_des_archives.refuge", "soin", "vague", "ample", { "guard" })

-- Épiques -----------------------------------------------------------------------------------------
add("champion_de_la_couronne.defi", "taille", "diagonale", "leger")
add("champion_de_la_couronne.tournoi", "vent", "eventail", "moyen")
add("champion_de_la_couronne.etendard", "egide", "aura", "moyen", { "power" })
add("champion_de_la_couronne.sacre", "colonne", "couronne", "ultime", { "stun" })

add("archimage_des_eclats.prisme", "trait", "prisme", "leger")
add("archimage_des_eclats.rayon_fendu", "foudre", "chaine", "moyen")
add("archimage_des_eclats.orbe", "egide", "plaques", "moyen", { "shield" })
add("archimage_des_eclats.constellation", "pluie", "eclats", "ultime", { "slow" })

add("seigneur_des_lames.fil", "taille", "croix", "leger", { "bleed" })
add("seigneur_des_lames.sillage", "vent", "ruee", "moyen")
add("seigneur_des_lames.eventail", "estoc", "eventail", "moyen")
add("seigneur_des_lames.couronne_acier", "pluie", "lames", "ultime", { "bleed" })

add("colosse_des_marches.poigne", "vide", "griffes", "leger", { "slow" })
add("colosse_des_marches.montagne", "egide", "dome", "moyen", { "guard" })
add("colosse_des_marches.pas_geant", "seisme", "pas", "ample", { "stun" })
add("colosse_des_marches.avalanche", "pluie", "meteores", "ultime", { "stun" })

add("ombre_des_archives.rature", "taille", "diagonale", "leger", { "bleed" })
add("ombre_des_archives.encre", "vide", "nuee", "leger", { "slow" })
add("ombre_des_archives.effacement", "egide", "plaques", "moyen", { "guard" })
add("ombre_des_archives.oubli", "runes", "brise", "ultime", { "lifesteal" })

add("herault_de_l_aube.dard_solaire", "trait", "javelot", "leger", { "burn" })
add("herault_de_l_aube.reconfort", "soin", "spirale", "moyen", { "shield" })
add("herault_de_l_aube.fanfare", "foudre", "couronne", "ample", { "stun" })
add("herault_de_l_aube.lever_du_jour", "colonne", "aurore", "ultime", { "regen" })

add("briseur_de_sceaux.fele", "foudre", "unique", "leger")
add("briseur_de_sceaux.onde_runique", "trait", "orbe", "leger")
add("briseur_de_sceaux.descellement", "runes", "orbite", "moyen", { "power" })
add("briseur_de_sceaux.fracas", "seisme", "ecroulement", "ultime", { "stun" })

add("veilleur_eternel.vigile", "estoc", "simple", "leger")
add("veilleur_eternel.veille", "soin", "spirale", "moyen", { "regen" })
add("veilleur_eternel.glas", "runes", "sceau", "ample", { "slow" })
add("veilleur_eternel.garde_sans_fin", "egide", "dome", "ultime", { "shield" })

add("tempete_d_acier.rafale", "taille", "triple", "leger", { "bleed" })
add("tempete_d_acier.bourrasque", "foudre", "chaine", "moyen")
add("tempete_d_acier.grain", "vent", "eventail", "moyen")
add("tempete_d_acier.oeil", "chaines", "cyclone", "ultime", { "slow" })

add("prophete_des_cendres.tison", "trait", "orbe", "leger", { "burn" })
add("prophete_des_cendres.cendre_douce", "soin", "vague", "moyen")
add("prophete_des_cendres.retombee", "pluie", "cendres", "ample", { "burn" })
add("prophete_des_cendres.derniere_parole", "flammes", "explosion", "ultime", { "stun" })

return skills
