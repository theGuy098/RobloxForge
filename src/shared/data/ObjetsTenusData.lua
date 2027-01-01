--!strict
-- Vrais modèles à la place des objets en pièces (drapeau `objets3D`) : objets tenus pendant les gestes, objets posés aux
-- points de l'histoire. Lu par client/ui/HeldObjects, qui garde l'objet en pièces si un modèle manque.
-- Modèles : art/export/carte/objets_tenus et objets_histoire, installés par tools/studio/installer_objets3d.luau.

local ObjetsTenusData = {}

-- Dossiers de ReplicatedStorage.
ObjetsTenusData.dossiers = { tenus = "ObjetsTenus", histoire = "ObjetsHistoire" }

-- Un modèle se place comme une pièce de GestureTimeline (pivot, rot, along, on, délais) ; `size` est un facteur de
-- taille. L'origine du modèle est le point de prise.
export type Element = {
	modele: string,
	size: { number },
	color: string,
	at: { number }?,
	rot: { number }?,
	pivot: { number }?,
	openAt: { number }?,
	openRot: { number }?,
	openSize: { number }?,
	delay: number?,
	along: number?,
	stretch: number?,
	on: string?,
	seulement: string?, -- le facteur de taille ne touche que cette pièce du modèle
}
export type Tenu = {
	elements: { Element },
	garde: { number }?, -- pièces d'origine qui restent visibles
	chaud: number?, -- pièce d'origine dont la pièce `Chaud` du modèle suit la couleur et la matière
}

local PLEIN = { 1, 1, 1 }
-- Largeur de la carte modélisée : elle s'étire sur l'écart des mains.
local LARGEUR_CARTE = 2.16

local function el(modele: string, plus: { [string]: any }?): Element
	local element: any = { modele = modele, size = PLEIN, color = "wood" }
	for cle, valeur in (plus or {}) :: { [string]: any } do
		element[cle] = valeur
	end
	return element
end

local function un(modele: string, plus: { [string]: any }?): Tenu
	return { elements = { el(modele, plus) } }
end

local function carte(): { Element }
	local function baton(cote: number): Element
		return el(
			"carte_baton",
			{ along = cote, openSize = { 0.57, 1, 0.57 }, seulement = "Papier" }
		)
	end
	return {
		el("carte_feuille", { size = { 0.03, 1, 1 }, along = 0, stretch = 1 / LARGEUR_CARTE }),
		baton(0.5),
		baton(-0.5),
	}
end

local function reliure(nom: string): Tenu
	local function page(z: number, angle: number, delay: number): Element
		return el(nom .. "_page", {
			pivot = { 0, 0, z },
			rot = { 0, 177, 0 },
			openRot = { 0, angle, 0 },
			delay = delay,
		})
	end
	return {
		elements = {
			el(nom .. "_droit"),
			el(nom .. "_gauche", { rot = { 0, 179, 0 }, openRot = { 0, 0, 0 } }),
			page(0.032, 9, 0.05),
			page(0.044, 14, 0.1),
		},
	}
end

-- Le sac au dos, à l'échelle du buste.
local function carteDuSac(): Tenu
	local elements = carte()
	local dos = { 0.6, 0.6, 0.6 }
	table.insert(elements, el("sac_corps", { pivot = { 0, -0.12, 0.76 }, size = dos, on = "UT" }))
	table.insert(elements, el("sac_rabat", { pivot = { 0, 0.18, 0.562 }, size = dos, on = "UT" }))
	return { elements = elements, garde = { 18, 19, 20, 21 } } -- les bretelles
end

-- Clé = champ `modele` de l'objet (GestureData, AnimVieData, ForgeAnimData, EmoteData).
ObjetsTenusData.tenus = {
	-- Interfaces
	carte = { elements = carte() },
	carte_du_sac = carteDuSac(),
	sac = {
		elements = {
			el("sac_corps"),
			el("sac_rabat", { pivot = { 0, 0.5, -0.33 }, openRot = { -118, 0, 0 } }),
			el("sac_contenu", { openAt = { 0, 0.28, 0 } }),
		},
	},
	carnet = reliure("carnet"),
	grimoire = reliure("grimoire"),
	contrat = un("contrat"),
	-- La feuille de croquis sous l'outil reste : c'est elle qui devient la page.
	marteau_pose = {
		elements = { el("marteau_forge", { pivot = { 0.48, 0.2, 0 }, rot = { 0, 90, 90 } }) },
		garde = { 7 },
		chaud = 3,
	},

	-- Forge
	lingot = { elements = { el("lingot") }, chaud = 1 },
	marteau_forge = un("marteau_forge"),
	pince = { elements = { el("pince_forge"), el("lame_ebauche") }, chaud = 4 },
	pierre_a_polir = un("pierre_a_polir"),
	seau = un("seau"),
	epee_neuve = { elements = { el("epee_neuve") }, chaud = 4 },

	-- Récolte et pêche
	pioche = un("pioche"),
	hache = un("hache"),
	faucille = un("faucille"),
	gerbe = un("gerbe"),
	panier_garni = un("panier_garni"),
	panier_au_bras = un("panier_garni", { pivot = { 0, -0.28, 0 } }),
	champignon = un("champignon"),
	pomme = un("pomme"),
	canne_a_peche = un("canne_a_peche"),
	poisson = un("poisson"),

	-- Cuisine et maison
	couteau_cuisine = un("couteau_cuisine"),
	louche = un("louche"),
	broche = un("broche"),
	plat_garni = un("plat_garni"),
	cuillere = un("cuillere"),
	gobelet = un("gobelet"),
	bol = un("bol"),
	chope = un("chope"),
	marteau_fin = un("marteau_fin"),
	epee_brisee = un("epee_brisee"),
	petit_seau = un("seau", { size = { 0.65, 0.65, 0.65 } }),
} :: { [string]: Tenu }

export type Pose = {
	modele: string,
	at: { number }, -- x, z autour du point, dans le repère du bâtiment du point (façade vers +z)
	lacet: number?, -- degrés
}
export type Decor = {
	reste: boolean?, -- reste en place après le geste ; sinon l'objet part avec le point (ramassé, déblayé)
	objets: { Pose },
}

local function seul(modele: string, lacet: number?): Decor
	return { objets = { { modele = modele, at = { 0, 0 }, lacet = lacet } } }
end

-- Clé = point de l'histoire (data/histoire/Lieux.points).
ObjetsTenusData.histoire = {
	eclat_1 = seul("eclat_a", 20),
	eclat_2 = seul("eclat_b", -35),
	eclat_3 = seul("eclat_c", 70),
	herbe_1 = seul("touffe_pale_a"),
	herbe_2 = seul("touffe_pale_b", 40),
	herbe_3 = seul("touffe_pale_a", 130),
	-- Tombés devant la porte du fournil : on les déblaie.
	four_de_mahaut = { objets = { { modele = "gravats_a", at = { 0, -1 } } } },
	poulailler_de_bastien = {
		reste = true,
		objets = {
			{ modele = "poulailler_a", at = { 0, -1 } },
			{ modele = "planche_a", at = { 6, 1.5 }, lacet = 15 },
			{ modele = "poule_a", at = { 3, 5 }, lacet = -30 },
			{ modele = "poule_b", at = { -4, 4.5 }, lacet = 50 },
			{ modele = "poule_c", at = { 6.2, 4.2 }, lacet = 10 },
		},
	},
	marmite = { reste = true, objets = { { modele = "panier_a", at = { 4.5, 1.5 }, lacet = 25 } } },
	toit_de_bastien = seul("tas_bardeaux_a", 10),
	toit_de_mahaut = seul("tas_bardeaux_a", -20),
	toit_de_nils = seul("tas_bardeaux_a", 5),
	halle_aux_farines = {
		reste = true,
		objets = { { modele = "ardoise_a", at = { 3.5, -1 }, lacet = -15 } },
	},
	fond_de_la_cave = seul("gamelle_a"),
	grand_portrait = {
		reste = true,
		objets = { { modele = "fleurs_mot_a", at = { 0, 0 } } },
	},
} :: { [string]: Decor }

-- Ciel de l'ouverture (client/controllers/OuvertureDecor).
ObjetsTenusData.ouverture = {
	chute = { "fragment_a", "fragment_b", "fragment_c" },
	main = "fragment_petit",
}

return ObjetsTenusData
