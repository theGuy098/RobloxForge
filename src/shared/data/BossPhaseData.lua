--!strict
-- Phases des 12 boss du bestiaire (multi-phases, télégraphie, signature). Données pures : les
-- constructeurs ci-dessous ne font que fabriquer des tables. La logique est dans
-- shared/logic/BossPhases.lua (machine d'état) et shared/logic/Telegraph.lua (formes au sol).
-- Fiches de conception : docs/monstres/boss/<id>.md ; synthèse : docs/boss_phases.md.
--
-- Gabarit commun (archétype) : phase 1 à 100 % (attaques de base + compétence 1) ; phase 2 à 66 %
-- (compétences 1 et 2 + signature, invocation d'adds) ; phase 3 à 33 % (compétences 2 et 3 + signature,
-- adds plus nombreux, enrage). Ce qui distingue chaque boss : ses formes, sa signature, son espèce
-- d'add (prise dans la même zone du bestiaire) et ses annonces.
--
-- Ancre d'une forme : "joueur" = point visé à l'instant t0 ; "boss" = centre du boss. Le décalage
-- `delay` (secondes après le début de la compétence) date chaque vague ; `dz` décale une vague vers
-- l'avant du boss, à partir de l'ancre.

-- Durée d'annonce des compétences lourdes : 1,2 s couvre le minimum tactile (0,9 + 0,25 = 1,15 s).
-- Les fiches de conception donnaient 0,55 à 0,70 s : trop court pour être équitable, relevé ici.
local WINDUP_LOURD = 1.2

-- Entre deux vagues d'une même compétence (cercle puis anneau, deux vagues de disque).
local ECART_VAGUES = 0.35

-- Trois coups rapprochés : 1,3 s, supérieur à la recharge d'esquive (1,2 s), donc une esquive par coup.
local ESPACEMENT_CERCLES = 1.3

-- Seuils de PV de début de phase (fraction) et durée d'invulnérabilité à chaque transition.
local SEUILS = { 1, 0.66, 0.33 }
local TRANSITION = 2

-- Cadence des attaques par phase, et enrage de la dernière phase.
local CADENCE = { 1, 1.15, 1.35 }
local ENRAGE_APRES = 60
local ENRAGE_DEGATS = 1.25

-- Attaques génériques du moteur (shared/logic/monstres/Attaques.lua), présentes dans toutes les phases.
local ATTAQUES_DE_BASE = { "m1", "charge", "cone" }

local function disque(rayon: number, ancre: string, dz: number, delai: number)
	return { kind = "circle", x = 0, z = dz, radius = rayon, ancre = ancre, delay = delai }
end

local function anneau(interieur: number, exterieur: number, ancre: string, delai: number)
	return {
		kind = "ring",
		x = 0,
		z = 0,
		inner = interieur,
		outer = exterieur,
		ancre = ancre,
		delay = delai,
	}
end

local function cone(angle: number, portee: number, ancre: string, delai: number)
	return {
		kind = "cone",
		x = 0,
		z = 0,
		dirX = 0,
		dirZ = 1,
		radius = portee,
		angle = angle,
		ancre = ancre,
		delay = delai,
	}
end

-- Bande qui part de l'ancre vers l'avant. `decalage` la recentre (négatif = en arrière).
local function bande(
	largeur: number,
	longueur: number,
	ancre: string,
	delai: number,
	decalage: number?
)
	return {
		kind = "line",
		x = 0,
		z = decalage or 0,
		dirX = 0,
		dirZ = 1,
		width = largeur,
		length = longueur,
		ancre = ancre,
		delay = delai,
	}
end

-- Deux bandes qui se croisent sur l'ancre : quatre bras de `bras` studs, large de `largeur`.
local function croix(largeur: number, bras: number, ancre: string, delai: number)
	return {
		{
			kind = "line",
			x = 0,
			z = -bras,
			dirX = 0,
			dirZ = 1,
			width = largeur,
			length = 2 * bras,
			ancre = ancre,
			delay = delai,
		},
		{
			kind = "line",
			x = -bras,
			z = 0,
			dirX = 1,
			dirZ = 0,
			width = largeur,
			length = 2 * bras,
			ancre = ancre,
			delay = delai,
		},
	}
end

local function competence(id: string, nom: string, formes: { any })
	return { id = id, name = nom, kind = "lourd", windup = WINDUP_LOURD, shapes = formes }
end

local function attaques(...: string): { string }
	local liste = table.clone(ATTAQUES_DE_BASE)
	for _, identifiant in { ... } do
		table.insert(liste, identifiant)
	end
	return liste
end

-- Construit les trois phases d'un boss à partir de sa fiche (compétences, signature, adds, annonces).
local function phasesDe(fiche: any)
	local s1, s2, s3, signature = fiche.skills[1], fiche.skills[2], fiche.skills[3], fiche.signature
	return {
		{
			from = SEUILS[1],
			attacks = attaques(s1.id),
			attackSpeed = CADENCE[1],
			transition = 0,
		},
		{
			from = SEUILS[2],
			attacks = attaques(s1.id, s2.id, signature.id),
			attackSpeed = CADENCE[2],
			transition = TRANSITION,
			adds = { species = fiche.adds, count = 2, cap = 3, every = 20 },
			announce = fiche.announce[1],
		},
		{
			from = SEUILS[3],
			attacks = attaques(s2.id, s3.id, signature.id),
			attackSpeed = CADENCE[3],
			transition = TRANSITION,
			enrageAfter = ENRAGE_APRES,
			enrageDamage = ENRAGE_DEGATS,
			adds = { species = fiche.adds, count = 3, cap = 4, every = 15 },
			announce = fiche.announce[2],
		},
	}
end

-- Fiches des 12 boss, dans l'ordre des zones du bestiaire. Identifiants exacts de Bestiary.lua.
local FICHES = {
	{
		id = "vieux_crabe_roi",
		adds = "crabe_de_roche",
		announce = {
			"Le Vieux Crabe-Roi relève ses pinces !",
			"Le Vieux Crabe-Roi sort de sa carapace !",
		},
		skills = {
			competence(
				"claquement_de_pinces",
				"Claquement de pinces",
				{ disque(12.5, "joueur", 0, 0), disque(12.5, "joueur", 14, ECART_VAGUES) }
			),
			competence(
				"balayage_de_carapace",
				"Balayage de carapace",
				{ bande(25, 17, "boss", 0) }
			),
			competence("croix_de_couronne", "Croix de couronne", croix(25, 12, "boss", 0)),
		},
		signature = competence(
			"fauchage_au_crochet",
			"Fauchage au crochet",
			{ bande(25, 12, "boss", 0) }
		),
	},
	{
		id = "meunier_fendu",
		adds = "garde_des_moulins",
		announce = {
			"Le Meunier Fendu fait tourner ses meules !",
			"Le Meunier Fendu réduit tout en farine !",
		},
		skills = {
			competence("pales_du_moulin", "Pales du moulin", croix(23, 12, "boss", 0)),
			competence("tremie", "Trémie", { bande(23, 16, "boss", 0) }),
			competence(
				"meule",
				"Meule",
				{ disque(11.5, "joueur", 0, 0), disque(11.5, "joueur", 14, ECART_VAGUES) }
			),
		},
		signature = competence(
			"bond_de_farine",
			"Bond de farine",
			{ disque(11.5, "joueur", 0, 0) }
		),
	},
	{
		id = "cerf_blanc_des_brumes",
		adds = "cerf_spectre",
		announce = {
			"Le Cerf Blanc dresse sa ramure de lumière !",
			"Le Cerf Blanc fonce à travers les brumes !",
		},
		skills = {
			competence(
				"pluie_de_lueur",
				"Pluie de lueur",
				{ disque(11, "joueur", 0, 0), disque(11, "joueur", 14, ECART_VAGUES) }
			),
			competence("ramure", "Ramure", croix(22, 10, "joueur", 0)),
			competence("course_blanche", "Course blanche", { bande(22, 18, "boss", 0) }),
		},
		signature = competence(
			"balayage_des_defenses",
			"Balayage des défenses",
			{ bande(22, 8, "boss", 0) }
		),
	},
	{
		id = "mere_des_noyes",
		adds = "noye",
		announce = {
			"La Mère des Noyés chante sous les eaux !",
			"La Mère des Noyés déchaîne ses chaînes !",
		},
		skills = {
			competence(
				"chant_des_noyes",
				"Chant des noyés",
				{ disque(10.5, "joueur", 0, 0), disque(10.5, "joueur", 14, ECART_VAGUES) }
			),
			competence("chaines_croisees", "Chaînes croisées", croix(21, 10, "boss", 0)),
			competence("vague_tentaculaire", "Vague tentaculaire", { bande(21, 18, "boss", 0) }),
		},
		-- Bande centrée sur le joueur : décalée de la moitié de sa longueur (10 / 2) vers l'arrière.
		signature = competence(
			"trainee_de_fange",
			"Traînée de fange",
			{ bande(21, 10, "joueur", 0, -5) }
		),
	},
	{
		id = "contremaitre_de_fer",
		adds = "golem_de_schiste",
		announce = {
			"Le Contremaître de Fer lève son marteau-pilon !",
			"Les cheminées du Contremaître crachent la vapeur !",
		},
		skills = {
			competence(
				"marteau_pilon",
				"Marteau-pilon",
				{ disque(10, "joueur", 0, 0), disque(10, "joueur", 14, ECART_VAGUES) }
			),
			competence("fissures", "Fissures", croix(20, 9, "boss", 0)),
			competence("coulee_de_vapeur", "Coulée de vapeur", { bande(20, 17, "boss", 0) }),
		},
		signature = competence(
			"pietinement_fendu",
			"Piétinement fendu",
			{ bande(20, 8, "boss", 0) }
		),
	},
	{
		id = "matriarche_des_galeries",
		adds = "chauve_souris_de_fosse",
		announce = {
			"La Matriarche des galeries déploie ses ailes !",
			"La Matriarche plonge dans les galeries !",
		},
		skills = {
			competence(
				"rafale_de_crocs",
				"Rafale de crocs",
				{ disque(10, "joueur", 0, 0), disque(10, "joueur", 14, ECART_VAGUES) }
			),
			competence("toile_de_cornes", "Toile de cornes", croix(20, 9, "joueur", 0)),
			competence("vol_rasant", "Vol rasant", { bande(20, 16, "boss", 0) }),
		},
		signature = competence(
			"pique_de_schiste",
			"Piqué de schiste",
			{ disque(10, "joueur", 0, 0) }
		),
	},
	{
		id = "archiviste_desseche",
		adds = "momie_de_sel",
		announce = {
			"L'Archiviste Desséché ouvre son grand livre !",
			"Les pages s'envolent dans un vent de sable !",
		},
		skills = {
			competence(
				"cercle_de_sable",
				"Cercle de sable",
				{ disque(11, "joueur", 0, 0), anneau(16, 36, "boss", ECART_VAGUES) }
			),
			competence(
				"souffle_de_parchemin",
				"Souffle de parchemin",
				{ cone(120, 27, "boss", 0) }
			),
			competence("rangee_de_livres", "Rangée de livres", { bande(24, 36, "boss", 0) }),
		},
		signature = competence("sillon_du_ver", "Sillon du ver", { bande(22, 36, "boss", 0) }),
	},
	{
		id = "cendrier_premier",
		adds = "elementaire_de_lave",
		announce = { "Le colosse s'enflamme !", "Le sol se fend : le magma remonte !" },
		skills = {
			competence("ligne_de_fissure", "Ligne de fissure", { bande(24, 36, "boss", 0) }),
			competence("gerbe_de_braise", "Gerbe de braise", { cone(120, 25, "boss", 0) }),
			competence(
				"cercle_de_braise",
				"Cercle de braise",
				{ disque(11, "joueur", 0, 0), anneau(16, 36, "boss", ECART_VAGUES) }
			),
		},
		signature = competence("onde_de_magma", "Onde de magma", { anneau(6, 29, "boss", 0) }),
	},
	{
		id = "wyrm_de_la_faille",
		adds = "salamandre",
		announce = {
			"Le Wyrm de la Faille sort de sa fissure !",
			"Le Wyrm crache le feu de la faille !",
		},
		skills = {
			competence("trois_morsures", "Trois morsures", {
				disque(12, "joueur", 0, 0),
				disque(12, "joueur", 0, ESPACEMENT_CERCLES),
				disque(12, "joueur", 0, 2 * ESPACEMENT_CERCLES),
			}),
			competence("passe_de_la_gueule", "Passe de la gueule", { bande(23, 36, "boss", 0) }),
			competence(
				"vague_de_flammes",
				"Vague de flammes",
				{ disque(11, "joueur", 0, 0), anneau(16, 36, "boss", ECART_VAGUES) }
			),
		},
		signature = competence(
			"sillage_de_braise",
			"Sillage de braise",
			{ cone(100, 27, "boss", 0) }
		),
	},
	{
		id = "gardien_du_col_glace",
		adds = "yeti_de_crete",
		announce = {
			"Le Gardien du Col Glacé gèle le sol !",
			"Le Gardien se dresse dans un souffle de givre !",
		},
		skills = {
			competence("trois_cercles_de_givre", "Trois cercles de givre", {
				disque(12, "joueur", 0, 0),
				disque(12, "joueur", 0, ESPACEMENT_CERCLES),
				disque(12, "joueur", 0, 2 * ESPACEMENT_CERCLES),
			}),
			competence("croix_de_glace", "Croix de glace", croix(24, 18, "boss", 0)),
			competence(
				"vague_de_givre",
				"Vague de givre",
				{ disque(11, "joueur", 0, 0), anneau(16, 36, "boss", ECART_VAGUES) }
			),
		},
		signature = competence("balayage_glace", "Balayage glacé", { cone(120, 24, "boss", 0) }),
	},
	{
		id = "statue_veilleuse",
		adds = "sentinelle_de_pierre",
		announce = {
			"La Statue Veilleuse s'éveille et lève sa lance !",
			"Les runes de la Statue s'embrasent !",
		},
		skills = {
			competence("couronne_de_runes", "Couronne de runes", { anneau(6, 29, "boss", 0) }),
			competence("regard_de_pierre", "Regard de pierre", { cone(90, 28, "boss", 0) }),
			competence(
				"eclat_de_pierre",
				"Éclat de pierre",
				{ disque(11, "joueur", 0, 0), anneau(16, 36, "boss", ECART_VAGUES) }
			),
		},
		signature = competence(
			"estocade_runique",
			"Estocade runique",
			{ bande(22, 36, "boss", 0) }
		),
	},
	{
		id = "souvenir_du_premier_forgeron",
		adds = "ombre_des_archives",
		announce = {
			"Le Souvenir du Premier Forgeron frappe l'enclume !",
			"Le Premier Forgeron revient à la vie !",
		},
		skills = {
			competence("trois_coups_de_memoire", "Trois coups de mémoire", {
				disque(11, "joueur", 0, 0),
				disque(11, "joueur", 0, ESPACEMENT_CERCLES),
				disque(11, "joueur", 0, 2 * ESPACEMENT_CERCLES),
			}),
			competence("enclume", "Enclume", { bande(22, 36, "boss", 0) }),
			competence(
				"echo_du_marteau",
				"Écho du marteau",
				{ disque(11, "joueur", 0, 0), anneau(16, 36, "boss", ECART_VAGUES) }
			),
		},
		signature = competence(
			"marteau_de_memoire",
			"Marteau de mémoire",
			{ disque(11, "joueur", 0, 0) }
		),
	},
}

-- Table finale : identifiant de boss -> { id, phases, skills, signature }. Les phases sont
-- construites à partir de la fiche ci-dessus ; les champs `ancre` et `delay` servent au serveur.
local bosses: { [string]: any } = {}
local order: { string } = {}
for _, fiche in FICHES do
	bosses[fiche.id] = {
		id = fiche.id,
		phases = phasesDe(fiche),
		skills = fiche.skills,
		signature = fiche.signature.id,
		signatureSkill = fiche.signature,
	}
	table.insert(order, fiche.id)
end

local BossPhaseData = {
	-- Ordre des boss (identique à celui du bestiaire) ; utile pour les tests et les rapports.
	order = order,
	bosses = bosses,
	windupLourd = WINDUP_LOURD,
	transition = TRANSITION,
}

return BossPhaseData
