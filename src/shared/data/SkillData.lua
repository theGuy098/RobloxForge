--!strict
-- Compétences actives des classes de combat (domaine "combat" de ClassData : 12 communes, 20 rares,
-- 10 épiques). Données uniquement : la logique est dans shared/logic/Skills.lua.
-- Aucun effet d'artisanat : une classe de combat n'apporte que du combat.
-- Aucune compétence n'exige une arme : la classe spécialise le joueur sans le bloquer.
-- Chiffres provisoires, à calibrer en jeu.
--
-- kind       : "damage" (multiplier x stat = dégâts), "heal" (multiplier x stat = soin),
--              "support" (aucun montant direct, seulement des effets).
-- shape      : "self" ; "single" (range) ; "cone" (range, angle en degrés) ; "line" (range, width) ;
--              "circle" (radius, et range = distance de lancer, 0 = centré sur le lanceur).
-- effects    : stun, slow, bleed, burn s'appliquent aux cibles touchées ; shield, regen, power,
--              guard au lanceur (aux alliés soignés pour un "heal") ; lifesteal soigne le lanceur.
--              bleed, burn, shield, regen : multiplier x stat ; slow, power, guard, lifesteal : ratio.
-- animation  : description pour le client (pose, préparation et durée en secondes, effet visuel,
--              nombre de particules, couleur RVB).

export type Shape = {
	kind: string,
	range: number?,
	angle: number?,
	width: number?,
	radius: number?,
}

export type Effect = {
	type: string,
	duration: number?,
	interval: number?,
	multiplier: number?,
	magnitude: number?,
}

export type Animation = {
	pose: string,
	windup: number,
	duration: number,
	effect: string,
	particles: number,
	color: { number },
}

export type SkillDef = {
	id: string,
	classId: string,
	name: string,
	description: string,
	kind: string,
	level: number,
	cost: number,
	cooldown: number,
	shape: Shape,
	stat: string,
	multiplier: number,
	effects: { Effect },
	animation: Animation,
}

-- Niveau de joueur requis pour la 1re, 2e, 3e et 4e compétence d'une classe.
local unlockLevels = { 1, 10, 25, 45 }

---------------------------------------------------------------------------------------------------
-- Gabarits : forme, coût, recharge, puissance et animation de base.
local function template(
	kind: string,
	cost: number,
	cooldown: number,
	multiplier: number,
	shape: Shape,
	pose: string,
	windup: number,
	duration: number,
	effect: string,
	particles: number
)
	return {
		kind = kind,
		cost = cost,
		cooldown = cooldown,
		multiplier = multiplier,
		shape = shape,
		animation = {
			pose = pose,
			windup = windup,
			duration = duration,
			effect = effect,
			particles = particles,
		},
	}
end

local templates = {
	-- Coup rapide sur une cible au contact.
	frappe = template(
		"damage",
		15,
		4,
		1.8,
		{ kind = "single", range = 14 },
		"slash",
		0.1,
		0.4,
		"trail",
		12
	),
	-- Coup lourd sur une cible au contact.
	assaut = template(
		"damage",
		35,
		12,
		3.4,
		{ kind = "single", range = 14 },
		"overhead",
		0.4,
		0.8,
		"impact",
		30
	),
	-- Arc de cercle devant soi.
	balayage = template(
		"damage",
		25,
		8,
		2.0,
		{ kind = "cone", range = 14, angle = 120 },
		"sweep",
		0.2,
		0.6,
		"arc",
		24
	),
	-- Ligne droite devant soi.
	percee = template(
		"damage",
		25,
		9,
		2.3,
		{ kind = "line", range = 24, width = 6 },
		"thrust",
		0.2,
		0.5,
		"streak",
		20
	),
	-- Tout autour de soi.
	onde = template(
		"damage",
		40,
		15,
		2.4,
		{ kind = "circle", range = 0, radius = 14 },
		"slam",
		0.35,
		0.8,
		"ring",
		40
	),
	-- Projectile sur une cible lointaine.
	tir = template(
		"damage",
		15,
		4,
		1.7,
		{ kind = "single", range = 60 },
		"shoot",
		0.2,
		0.4,
		"projectile",
		10
	),
	-- Projectile lent et puissant.
	tir_charge = template(
		"damage",
		35,
		12,
		3.2,
		{ kind = "single", range = 70 },
		"aim",
		0.8,
		1.1,
		"projectile",
		28
	),
	-- Zone au sol visée à distance.
	pluie = template(
		"damage",
		40,
		14,
		2.2,
		{ kind = "circle", range = 50, radius = 10 },
		"cast",
		0.5,
		1.2,
		"rain",
		50
	),
	-- Soin d'un allié (ou de soi) à distance.
	soin = template(
		"heal",
		25,
		7,
		2.6,
		{ kind = "single", range = 40 },
		"cast",
		0.3,
		0.7,
		"glow",
		20
	),
	-- Soin de zone autour de soi.
	priere = template(
		"heal",
		45,
		18,
		1.8,
		{ kind = "circle", range = 0, radius = 16 },
		"raise",
		0.5,
		1.0,
		"ring",
		40
	),
	-- Renfort personnel.
	posture = template("support", 20, 20, 0, { kind = "self" }, "guard", 0.1, 0.6, "aura", 16),
}

---------------------------------------------------------------------------------------------------
-- Effets.
local function stun(duration: number): Effect
	return { type = "stun", duration = duration }
end
local function slow(magnitude: number, duration: number): Effect
	return { type = "slow", magnitude = magnitude, duration = duration }
end
local function bleed(multiplier: number, duration: number): Effect
	return { type = "bleed", multiplier = multiplier, duration = duration, interval = 1 }
end
local function burn(multiplier: number, duration: number): Effect
	return { type = "burn", multiplier = multiplier, duration = duration, interval = 1 }
end
local function shield(multiplier: number, duration: number): Effect
	return { type = "shield", multiplier = multiplier, duration = duration }
end
local function regen(multiplier: number, duration: number): Effect
	return { type = "regen", multiplier = multiplier, duration = duration, interval = 1 }
end
local function power(magnitude: number, duration: number): Effect
	return { type = "power", magnitude = magnitude, duration = duration }
end
local function guard(magnitude: number, duration: number): Effect
	return { type = "guard", magnitude = magnitude, duration = duration }
end
local function lifesteal(magnitude: number): Effect
	return { type = "lifesteal", magnitude = magnitude }
end

---------------------------------------------------------------------------------------------------
local classes: { [string]: { SkillDef } } = {}

-- Chaque entrée : { gabarit, identifiant, nom, description, effets?, stat? }.
local function class(classId: string, stat: string, color: { number }, entries: { { any } })
	local list: { SkillDef } = {}
	for index, entry in entries do
		local base = (templates :: any)[entry[1]]
		local animation = table.clone(base.animation)
		animation.color = color
		table.insert(list, {
			id = classId .. "." .. entry[2],
			classId = classId,
			name = entry[3],
			description = entry[4],
			kind = base.kind,
			level = unlockLevels[index],
			cost = base.cost,
			cooldown = base.cooldown,
			shape = table.clone(base.shape),
			stat = entry[6] or stat,
			multiplier = base.multiplier,
			effects = entry[5] or {},
			animation = animation,
		})
	end
	classes[classId] = list
end

-- Communes ----------------------------------------------------------------------------------------
class("epeiste", "Force", { 200, 210, 225 }, {
	{ "frappe", "taille", "Taille franche", "Un coup d'épée net sur la cible." },
	{ "balayage", "moulinet", "Moulinet", "La lame balaie les ennemis devant vous." },
	{
		"posture",
		"garde",
		"Garde haute",
		"Réduit les dégâts subis pendant quelques secondes.",
		{ guard(0.3, 6) },
	},
})
class("hacheur", "Force", { 190, 90, 60 }, {
	{ "frappe", "entaille", "Entaille", "Ouvre une plaie qui saigne.", { bleed(0.25, 4) } },
	{ "balayage", "fauchage", "Fauchage", "Un large coup de hache devant vous." },
	{ "assaut", "abattage", "Abattage", "Un coup vertical qui étourdit.", { stun(1.5) } },
})
class("lancier", "Force", { 150, 180, 120 }, {
	{ "frappe", "estoc", "Estoc", "Un coup de pointe précis." },
	{ "percee", "charge", "Charge de lance", "Transperce tous les ennemis en ligne." },
	{
		"balayage",
		"hampe",
		"Revers de hampe",
		"Repousse l'ardeur des ennemis, qui sont ralentis.",
		{ slow(0.4, 4) },
	},
})
class("assassin", "Agilite", { 110, 60, 140 }, {
	{ "frappe", "piqure", "Coup bas", "Une lame glissée qui fait saigner.", { bleed(0.3, 4) } },
	{
		"posture",
		"affut",
		"Affût",
		"Vos prochains coups frappent plus fort.",
		{ power(0.35, 6) },
	},
	{
		"assaut",
		"execution",
		"Coup de grâce",
		"Une frappe dévastatrice qui vous rend un peu de vie.",
		{ lifesteal(0.25) },
	},
})
class("archer", "Agilite", { 120, 160, 70 }, {
	{ "tir", "fleche", "Flèche vive", "Un tir rapide à longue portée." },
	{ "pluie", "volee", "Volée", "Une pluie de flèches sur une zone." },
	{ "tir_charge", "long_trait", "Long trait", "Un tir bandé à fond." },
})
class("arbaletrier", "Concentration", { 140, 110, 80 }, {
	{ "tir", "carreau", "Carreau", "Un tir sec et précis." },
	{
		"tir",
		"entrave",
		"Carreau d'entrave",
		"Ralentit fortement la cible.",
		{ slow(0.5, 4) },
	},
	{
		"tir_charge",
		"perforant",
		"Carreau perforant",
		"Assomme la cible sous le choc.",
		{ stun(1) },
	},
})
class("pyromancien", "Intelligence", { 255, 110, 30 }, {
	{ "tir", "braise", "Trait de braise", "Un projectile qui enflamme.", { burn(0.25, 4) } },
	{ "pluie", "brasier", "Brasier", "Embrase le sol sur une zone.", { burn(0.3, 5) } },
	{ "onde", "deflagration", "Déflagration", "Une explosion de flammes autour de vous." },
})
class("cryomancien", "Intelligence", { 130, 200, 255 }, {
	{ "tir", "eclat", "Éclat de givre", "Un projectile qui ralentit.", { slow(0.35, 3) } },
	{ "onde", "gel", "Cercle de gel", "Fige les ennemis proches.", { stun(2) } },
	{
		"posture",
		"carapace",
		"Carapace de glace",
		"Un bouclier de glace absorbe les coups.",
		{ shield(3, 8) },
	},
})
class("clerc", "Esprit", { 255, 230, 150 }, {
	{ "soin", "baume", "Baume de lumière", "Soigne un allié ou vous-même." },
	{ "tir", "rayon", "Rayon clair", "Un trait de lumière offensif." },
	{ "priere", "cantique", "Cantique", "Soigne tous les alliés proches.", { regen(0.2, 5) } },
})
class("occultiste", "Intelligence", { 90, 30, 110 }, {
	{
		"tir",
		"malefice",
		"Maléfice",
		"Un sort qui ronge la cible.",
		{ bleed(0.3, 5) },
	},
	{ "assaut", "siphon", "Siphon", "Draine la vie de la cible.", { lifesteal(0.4) } },
	{ "pluie", "nuee", "Nuée noire", "Une nuée qui englue les ennemis.", { slow(0.4, 4) } },
})
class("massier", "Force", { 160, 160, 170 }, {
	{ "frappe", "cogne", "Cogne", "Un coup de masse sonnant.", { stun(0.5) } },
	{ "onde", "secousse", "Secousse", "Frappe le sol et ralentit alentour.", { slow(0.35, 4) } },
	{ "assaut", "enclume", "Coup d'enclume", "Un choc qui assomme longuement.", { stun(2) } },
})
class("fleautier", "Force", { 170, 70, 70 }, {
	{ "frappe", "cinglant", "Coup cinglant", "La chaîne lacère la cible.", { bleed(0.2, 4) } },
	{ "balayage", "tournoiement", "Tournoiement", "Fait tourner le fléau devant vous." },
	{
		"onde",
		"cyclone",
		"Cyclone de chaînes",
		"Frappe tout autour de vous et fait saigner.",
		{ bleed(0.25, 4) },
	},
})

-- Rares -------------------------------------------------------------------------------------------
class("maitre_d_armes", "Force", { 220, 200, 160 }, {
	{ "frappe", "botte", "Botte apprise", "Une technique sûre et rapide." },
	{ "posture", "discipline", "Discipline", "Augmente vos dégâts.", { power(0.3, 8) } },
	{ "balayage", "demonstration", "Démonstration", "Un enchaînement large et maîtrisé." },
})
class("garde_lige", "Endurance", { 80, 120, 200 }, {
	{ "frappe", "heurt", "Heurt de pavois", "Un coup de bouclier étourdissant.", { stun(1) } },
	{ "posture", "serment", "Serment de garde", "Un bouclier protecteur.", { shield(3.5, 8) } },
	{ "onde", "ban", "Ban du protecteur", "Ralentit les ennemis proches.", { slow(0.45, 5) } },
})
class("veilleur_de_breche", "Endurance", { 100, 110, 100 }, {
	{ "percee", "barrage", "Barrage", "Bloque un couloir et ralentit.", { slow(0.4, 4) } },
	{
		"posture",
		"tenir",
		"Tenir la brèche",
		"Réduit fortement les dégâts.",
		{ guard(0.45, 6) },
	},
	{ "onde", "riposte", "Riposte du veilleur", "Étourdit les assaillants.", { stun(1.5) } },
})
class("lame_de_la_couronne", "Force", { 230, 190, 60 }, {
	{ "frappe", "sentence", "Sentence", "Une frappe nette au nom de la Couronne." },
	{ "percee", "decret", "Décret tranchant", "Une estocade qui traverse les rangs." },
	{ "assaut", "jugement", "Jugement royal", "Un coup solennel et écrasant.", { stun(1) } },
})
class("briseur_de_siege", "Force", { 130, 100, 70 }, {
	{ "assaut", "belier", "Coup de bélier", "Un impact qui assomme.", { stun(1.5) } },
	{ "percee", "enfoncement", "Enfoncement", "Fonce à travers les défenses." },
	{ "onde", "ecroulement", "Écroulement", "Fait trembler le sol.", { slow(0.5, 4) } },
})
class("tireur_d_elite", "Concentration", { 90, 140, 90 }, {
	{ "tir", "mouche", "Tir au but", "Un tir chirurgical." },
	{
		"posture",
		"souffle",
		"Souffle retenu",
		"Augmente nettement vos dégâts.",
		{ power(0.45, 6) },
	},
	{ "tir_charge", "unique", "Trait unique", "Un tir à très forte puissance." },
})
class("danseur_de_lames", "Agilite", { 240, 130, 180 }, {
	{ "frappe", "pas_croise", "Pas croisé", "Une coupe rapide en mouvement." },
	{ "balayage", "ronde", "Ronde d'acier", "Les lames dessinent un arc.", { bleed(0.2, 4) } },
	{ "onde", "final", "Final tourbillonnant", "Une rotation qui frappe tout autour." },
})
class("piqueur_des_marches", "Agilite", { 160, 150, 90 }, {
	{ "frappe", "aiguillon", "Aiguillon", "Une pointe vive qui fait saigner.", { bleed(0.2, 4) } },
	{ "percee", "traversee", "Traversée", "Transperce une file d'ennemis." },
	{ "tir", "javelot", "Javelot", "Un javelot qui cloue la cible sur place.", { stun(1) } },
})
class("mage_d_archives", "Intelligence", { 100, 150, 230 }, {
	{ "tir", "glyphe", "Glyphe lancé", "Un signe ancien projeté sur la cible." },
	{ "pluie", "pages", "Tempête de pages", "Des feuillets tranchants s'abattent." },
	{
		"posture",
		"marge",
		"Marge protectrice",
		"Un voile d'écriture vous protège.",
		{ shield(2.5, 8) },
	},
})
class("flamme_liee", "Intelligence", { 255, 80, 40 }, {
	{ "frappe", "poing_ardent", "Poing ardent", "Un coup brûlant au contact.", { burn(0.3, 4) } },
	{ "balayage", "langue", "Langue de feu", "Un éventail de flammes.", { burn(0.2, 4) } },
	{
		"posture",
		"pacte_braise",
		"Lien de braise",
		"La flamme décuple vos dégâts.",
		{ power(0.35, 8) },
	},
})
class("sentinelle_de_givre", "Intelligence", { 170, 220, 255 }, {
	{ "tir", "stalactite", "Stalactite", "Un pic de glace qui ralentit.", { slow(0.4, 3) } },
	{ "posture", "rempart_gele", "Mur de givre", "Un épais bouclier gelé.", { shield(3.5, 8) } },
	{ "onde", "blizzard", "Blizzard", "Un souffle glacé immobilise.", { stun(2) } },
})
class("oracle_d_aube", "Esprit", { 255, 210, 180 }, {
	{
		"soin",
		"presage",
		"Présage clément",
		"Soigne et régénère un allié.",
		{ regen(0.25, 6) },
	},
	{ "tir", "lueur", "Lueur révélatrice", "Un éclair de lumière.", {}, "Intelligence" },
	{ "priere", "aurore", "Aurore", "Une vague de soins.", { shield(1, 6) } },
})
class("pretre_guerrier", "Esprit", { 230, 170, 90 }, {
	{
		"frappe",
		"chatiment",
		"Châtiment",
		"Un coup béni qui vous soigne.",
		{ lifesteal(0.3) },
		"Force",
	},
	{ "soin", "onction", "Onction", "Soigne un allié ou vous-même." },
	{ "onde", "parvis", "Colère du parvis", "Une onde sacrée étourdissante.", { stun(1) } },
})
class("chasseur_d_ombres", "Agilite", { 70, 70, 120 }, {
	{ "tir", "dague_ombre", "Lame d'ombre", "Une lame obscure lancée au loin." },
	{ "tir", "filet", "Filet nocturne", "Entrave la proie.", { slow(0.55, 4) } },
	{ "assaut", "curee", "Curée", "Achève la proie et vous revigore.", { lifesteal(0.3) } },
})
class("hache_des_cairns", "Force", { 140, 130, 120 }, {
	{ "frappe", "pierre_levee", "Taille des cairns", "Un coup qui entaille.", { bleed(0.3, 4) } },
	{ "balayage", "moisson", "Moisson rouge", "Fauche et vous soigne.", { lifesteal(0.2) } },
	{ "assaut", "tombeau", "Pierre tombale", "Un coup écrasant.", { stun(1.5) } },
})
class("fleau_des_ruines", "Force", { 150, 90, 100 }, {
	{ "balayage", "gravats", "Gravats", "Projette des débris devant vous.", { slow(0.3, 3) } },
	{
		"frappe",
		"morsure",
		"Morsure de chaîne",
		"La chaîne déchire la cible.",
		{ bleed(0.3, 5) },
	},
	{ "onde", "effondrement", "Effondrement", "Tout s'écroule autour de vous.", { stun(1) } },
})
class("arbaletrier_royal", "Concentration", { 210, 170, 50 }, {
	{ "tir", "sommation", "Sommation", "Un tir qui fige brièvement.", { stun(0.5) } },
	{ "percee", "enfilade", "Enfilade", "Un carreau traverse plusieurs ennemis." },
	{ "tir_charge", "sceau_royal", "Carreau scellé", "Le tir lourd de la garde royale." },
})
class("duelliste_de_la_cour", "Agilite", { 220, 120, 220 }, {
	{ "frappe", "quarte", "Quarte", "Une touche élégante et vive." },
	{ "posture", "parade", "Parade de cour", "Pare une partie des coups.", { guard(0.4, 5) } },
	{ "assaut", "fente", "Fente décisive", "Une fente profonde qui saigne.", { bleed(0.4, 5) } },
})
class("sceau_brise", "Esprit", { 180, 100, 255 }, {
	{ "tir", "fragment", "Fragment instable", "Lance un morceau du sceau." },
	{
		"posture",
		"fissure",
		"Fissure ouverte",
		"Libère un surcroît de puissance.",
		{ power(0.4, 6) },
	},
	{ "onde", "rupture", "Rupture", "Le sceau éclate autour de vous.", { slow(0.4, 4) } },
})
class("garde_des_archives", "Endurance", { 90, 100, 160 }, {
	{ "frappe", "tranche", "Coup de reliure", "Un coup sourd qui sonne.", { stun(0.5) } },
	{ "posture", "scelles", "Scellés", "Un bouclier d'encre.", { shield(3, 10) } },
	{ "priere", "refuge", "Refuge", "Soigne les alliés proches.", { guard(0.2, 5) }, "Esprit" },
})

-- Épiques -----------------------------------------------------------------------------------------
class("champion_de_la_couronne", "Force", { 255, 200, 40 }, {
	{ "frappe", "defi", "Défi", "Une frappe qui ouvre le combat." },
	{ "balayage", "tournoi", "Coup de tournoi", "Un arc puissant devant vous." },
	{ "posture", "etendard", "Étendard intérieur", "Dégâts accrus.", { power(0.35, 8) } },
	{ "assaut", "sacre", "Sacre du champion", "Un coup royal qui étourdit.", { stun(2) } },
})
class("archimage_des_eclats", "Intelligence", { 120, 100, 255 }, {
	{ "tir", "prisme", "Prisme", "Un éclat concentré." },
	{ "percee", "rayon_fendu", "Rayon fendu", "Un rayon qui traverse tout." },
	{ "posture", "orbe", "Orbe gardien", "Un bouclier d'éclats.", { shield(3, 8) } },
	{ "pluie", "constellation", "Chute d'éclats", "Un déluge cristallin.", { slow(0.3, 4) } },
})
class("seigneur_des_lames", "Force", { 215, 215, 235 }, {
	{ "frappe", "fil", "Fil du rasoir", "Une coupe qui saigne.", { bleed(0.3, 4) } },
	{ "percee", "sillage", "Sillage d'acier", "Une ruée tranchante." },
	{ "balayage", "eventail", "Éventail de lames", "Les lames s'ouvrent devant vous." },
	{ "onde", "couronne_acier", "Couronne d'acier", "Un cercle de lames.", { bleed(0.35, 5) } },
})
class("colosse_des_marches", "Endurance", { 140, 120, 90 }, {
	{ "frappe", "poigne", "Poigne de roc", "Un coup lourd qui ralentit.", { slow(0.3, 3) } },
	{ "posture", "montagne", "Corps de montagne", "Presque inébranlable.", { guard(0.5, 6) } },
	{ "onde", "pas_geant", "Pas du géant", "La terre tremble.", { stun(1.5) } },
	{ "assaut", "avalanche", "Avalanche", "Tout votre poids s'abat.", { stun(1) } },
})
class("ombre_des_archives", "Agilite", { 60, 50, 90 }, {
	{ "frappe", "rature", "Rature", "Une entaille silencieuse.", { bleed(0.3, 4) } },
	{ "tir", "encre", "Jet d'encre", "Englue la cible.", { slow(0.5, 4) } },
	{ "posture", "effacement", "Effacement", "Dégâts reçus réduits.", { guard(0.4, 5) } },
	{ "assaut", "oubli", "Page arrachée", "Une exécution qui vous soigne.", { lifesteal(0.35) } },
})
class("herault_de_l_aube", "Esprit", { 255, 220, 120 }, {
	{ "tir", "dard_solaire", "Dard solaire", "Un trait brûlant.", { burn(0.2, 3) } },
	{ "soin", "reconfort", "Réconfort", "Soigne un allié.", { shield(1, 6) } },
	{ "onde", "fanfare", "Fanfare éclatante", "Éblouit les ennemis proches.", { stun(1.5) } },
	{ "priere", "lever_du_jour", "Lever du jour", "Grand soin de zone.", { regen(0.3, 6) } },
})
class("briseur_de_sceaux", "Force", { 200, 80, 220 }, {
	{ "frappe", "fele", "Coup fêlant", "Un coup qui fissure les défenses." },
	{ "tir", "onde_runique", "Rune projetée", "Une rune explosive.", {}, "Intelligence" },
	{ "posture", "descellement", "Descellement", "Puissance libérée.", { power(0.45, 6) } },
	{ "onde", "fracas", "Grand fracas", "Une onde de choc totale.", { stun(1.5) } },
})
class("veilleur_eternel", "Endurance", { 120, 190, 190 }, {
	{ "frappe", "vigile", "Coup de vigie", "Une frappe patiente." },
	{ "posture", "veille", "Longue veille", "Régénère votre vie.", { regen(0.4, 8) }, "Esprit" },
	{ "onde", "glas", "Glas", "Ralentit tout ce qui approche.", { slow(0.5, 5) } },
	{
		"priere",
		"garde_sans_fin",
		"Garde sans fin",
		"Soigne et protège.",
		{ shield(1.5, 8) },
		"Esprit",
	},
})
class("tempete_d_acier", "Agilite", { 150, 200, 230 }, {
	{ "frappe", "rafale", "Rafale", "Une pluie de coups.", { bleed(0.2, 3) } },
	{ "percee", "bourrasque", "Bourrasque", "Une charge éclair." },
	{ "balayage", "grain", "Grain tranchant", "Un arc de vent et d'acier." },
	{
		"onde",
		"oeil",
		"Œil de la tempête",
		"La tempête éclate autour de vous.",
		{ slow(0.4, 4) },
	},
})
class("prophete_des_cendres", "Intelligence", { 180, 150, 140 }, {
	{ "tir", "tison", "Tison", "Un projectile incandescent.", { burn(0.3, 4) } },
	{ "soin", "cendre_douce", "Cendre apaisante", "Soigne un allié.", {}, "Esprit" },
	{
		"pluie",
		"retombee",
		"Retombée ardente",
		"Les cendres brûlent la zone.",
		{ burn(0.35, 6) },
	},
	{
		"onde",
		"derniere_parole",
		"Dernière prophétie",
		"Une déflagration de cendres.",
		{ stun(1) },
	},
})

return {
	unlockLevels = unlockLevels,
	-- Réserve d'énergie commune à toutes les compétences.
	resource = { max = 100, regenPerSecond = 6 },
	-- Marge de portée (studs) accordée pour absorber la latence, comme CombatConfig.
	rangeTolerance = 4,
	classes = classes,
}
