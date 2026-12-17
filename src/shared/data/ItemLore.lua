--!strict
-- Textes des fiches d'objet : catégories d'armes, compétences d'arme (maintenir appuyé pour les lire),
-- raretés. Les compétences de classe et d'armure ont déjà leur description dans leurs données.

export type Rarity = { id: string, name: string, color: { number }, accent: { number } }

local ItemLore = {}

ItemLore.rarities = {
	commun = {
		id = "commun",
		name = "Commun",
		color = { 200, 196, 186 },
		accent = { 150, 146, 136 },
	},
	rare = { id = "rare", name = "Rare", color = { 80, 150, 255 }, accent = { 40, 90, 200 } },
	epique = {
		id = "epique",
		name = "Épique",
		color = { 176, 96, 236 },
		accent = { 110, 50, 170 },
	},
	legendaire = {
		id = "legendaire",
		name = "Légendaire",
		color = { 255, 205, 70 },
		accent = { 200, 130, 20 },
	},
} :: { [string]: Rarity }

ItemLore.categories = {
	epees = {
		name = "Épée",
		text = "Une lame équilibrée, tranchante et rapide. Convient à tous les styles de combat au corps à corps.",
	},
	dagues = {
		name = "Dague",
		text = "Deux lames courtes et vives. Frappe très vite, au prix d'une portée minime.",
	},
	lances = {
		name = "Lance",
		text = "Une hampe longue et pointue. Garde l'ennemi à distance et perce ses lignes.",
	},
	haches = { name = "Hache", text = "Un fer lourd qui fend les défenses. Chaque coup compte." },
	masses = {
		name = "Masse",
		text = "Une tête de métal massive. Brise les armures et fait trembler le sol.",
	},
	fleaux = {
		name = "Fléau",
		text = "Une boule de fer au bout d'une chaîne. Imprévisible, étourdissante, redoutable en mêlée.",
	},
	arcs = {
		name = "Arc",
		text = "Une arme de tir souple et rapide. Frappe de loin ; une attaque surprise inflige le double de dégâts.",
	},
	arbaletes = {
		name = "Arbalète",
		text = "Un carreau puissant, tiré avec précision. Moins rapide qu'un arc, plus lourd à l'impact.",
	},
	batons_feu = {
		name = "Bâton de feu",
		text = "Un bâton qui canalise les flammes. Brûle les ennemis et les zones qu'ils traversent.",
	},
	batons_givre = {
		name = "Bâton de givre",
		text = "Un bâton qui canalise le froid. Ralentit les ennemis et fige le terrain.",
	},
	batons_lumiere = {
		name = "Bâton de lumière",
		text = "Un bâton qui canalise la lumière. Frappe d'en haut et illumine le champ de bataille.",
	},
	batons_damnes = {
		name = "Bâton damné",
		text = "Un bâton chargé d'âmes perdues. Invoque des ombres et frappe à travers l'obscurité.",
	},
} :: { [string]: { name: string, text: string } }

-- Clé : « catégorie.identifiant » (voir data/combat/moves). Les quatre bâtons partagent leur jeu de gestes.
ItemLore.skills = {
	["epees.percee"] = "Un bond en avant lame tendue : tranche tout sur la ligne d'élan.",
	["epees.croix"] = "Deux grands coups croisés qui projettent une onde d'acier devant vous.",
	["dagues.ombre"] = "Un pas d'ombre jusqu'à la cible, suivi d'une entaille foudroyante.",
	["dagues.rafale"] = "Une pluie de coups de lames courtes sur la cible la plus proche.",
	["lances.charge"] = "Une charge à pleine vitesse, pointe en avant, qui transperce les ennemis alignés.",
	["lances.cercle"] = "La lance tourne autour de vous et repousse tout ce qui s'approche.",
	["haches.tournoyant"] = "Un tourbillon de fer : la hache frappe tout autour de vous.",
	["haches.fracas"] = "Un saut suivi d'un coup de hache qui fend le sol à l'atterrissage.",
	["masses.onde"] = "Un bond et un impact : une onde de choc étourdit les ennemis proches.",
	["masses.balayage"] = "Un coup chargé, immense, qui balaie un large arc devant vous.",
	["fleaux.tempete"] = "La chaîne tournoie et cingle tout autour de vous.",
	["fleaux.lancer"] = "Vous lancez la boule de fer : elle écrase la zone visée.",
	["arcs.pluie"] = "Une volée de flèches retombe sur une zone ciblée.",
	["arcs.perforante"] = "Une flèche chargée qui traverse tous les ennemis alignés.",
	["arbaletes.bond"] = "Un saut en arrière avec un tir : reprenez de la distance sans cesser d'attaquer.",
	["arbaletes.salve"] = "Une salve de carreaux en éventail devant vous.",
	["batons_feu.pilier"] = "Un pilier de flammes s'abat sur la zone visée.",
	["batons_feu.brasier"] = "Un flux de feu canalisé qui brûle tout ce qu'il touche.",
	["batons_givre.pics"] = "Un cercle de pics de glace jaillit du sol autour de vous.",
	["batons_givre.javelot"] = "Un javelot de glace file en ligne droite et ralentit la cible.",
	["batons_lumiere.colonne"] = "Une colonne de lumière descend du ciel sur la zone visée.",
	["batons_lumiere.rayon"] = "Un rayon d'aube balaie la ligne devant vous.",
	["batons_damnes.cercle"] = "Un cercle maudit invoque des esprits qui attaquent les ennemis proches.",
	["batons_damnes.ombres"] = "Des traits d'ombre frappent la cible et ses voisins.",
} :: { [string]: string }

ItemLore.rules = {
	equip = "Équipable à partir de 20 niveaux sous le niveau de l'objet.",
	cap = "Au-dessus de votre niveau, les stats de l'objet sont ramenées à votre niveau.",
	variant = "Le modèle apporte au plus +25 % ; c'est le niveau de l'objet qui compte.",
}

return ItemLore
