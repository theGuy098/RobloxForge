--!strict
-- Catalogue d'armes (données) : 12 armes de départ + 312 variantes (26 par catégorie, rareté
-- commun / rare / epique / legendaire), issues de art/export/armes.json. Ajouter une arme = une ligne.

export type Weapon = {
	id: string,
	name: string,
	category: string,
	itemLevel: number,
	rarity: string,
	material: string,
}

local WeaponCatalog = {}

WeaponCatalog.categories = {
	"epees",
	"haches",
	"lances",
	"dagues",
	"arcs",
	"arbaletes",
	"batons_feu",
	"batons_givre",
	"batons_lumiere",
	"batons_damnes",
	"masses",
	"fleaux",
}

local METAL = { epees = true, haches = true, dagues = true, masses = true, fleaux = true }

local function materialOf(category: string): string
	return if METAL[category] then "lingot_fer" else "planche_cendre"
end

local STARTERS = {
	{ id = "epees_001", name = "Épée de départ", category = "epees" },
	{ id = "haches_001", name = "Hache de départ", category = "haches" },
	{ id = "lances_001", name = "Lance de départ", category = "lances" },
	{ id = "dagues_001", name = "Dague de départ", category = "dagues" },
	{ id = "arcs_001", name = "Arc de départ", category = "arcs" },
	{ id = "arbaletes_001", name = "Arbalète de départ", category = "arbaletes" },
	{ id = "batons_feu_001", name = "Bâton de feu de départ", category = "batons_feu" },
	{ id = "batons_givre_001", name = "Bâton de givre de départ", category = "batons_givre" },
	{
		id = "batons_lumiere_001",
		name = "Bâton de lumière de départ",
		category = "batons_lumiere",
	},
	{ id = "batons_damnes_001", name = "Bâton damné de départ", category = "batons_damnes" },
	{ id = "masses_001", name = "Masse de départ", category = "masses" },
	{ id = "fleaux_001", name = "Fléau de départ", category = "fleaux" },
}

-- code|nom|catégorie|niveau|rareté
local VARIANTS =
	[==[EPE-01|Serment de Brume|epees|1|commun;EPE-02|Croc du Veilleur|epees|2|commun;EPE-03|Lame de Sel|epees|3|commun;EPE-04|Faucheuse d'Aube|epees|4|commun;EPE-05|Mémoire d'Acier|epees|5|commun;EPE-06|Glaive du Passeur|epees|6|commun;EPE-07|Trancheuse Blême|epees|7|commun;EPE-08|Verdict|epees|8|commun;EPE-09|Lame Sans Écho|epees|9|commun;EPE-10|Couperet Royal|epees|10|commun;EPE-11|Sabre des Cendres|epees|11|rare;EPE-12|Dernier Jour|epees|12|rare;EPE-13|Fil de Corbeau|epees|13|rare;EPE-14|Rayon d'Argent|epees|14|rare;EPE-15|Ombre Tranchante|epees|15|rare;EPE-16|Gardienne de Pierre|epees|16|rare;EPE-17|Éclat Brisé|epees|17|rare;EPE-18|Porte-Chagrin|epees|18|epique;EPE-19|Lame de l'Horloger|epees|19|epique;EPE-20|Sceau de Fer|epees|20|epique;EPE-21|Pleureuse|epees|21|epique;EPE-22|Silence d'Acier|epees|22|epique;EPE-23|Lame du Pèlerin|epees|23|legendaire;EPE-24|Croix de Bronze|epees|24|legendaire;EPE-25|Vigile Tranchant|epees|25|legendaire;EPE-26|Veuve de Lame|epees|26|legendaire;HAC-01|Fendoir des Marais|haches|1|commun;HAC-02|Cognée du Bûcheron Gris|haches|2|commun;HAC-03|Mordeuse de Chêne|haches|3|commun;HAC-04|Tranche-Lune|haches|4|commun;HAC-05|Marteau du Col Noir|haches|5|commun;HAC-06|Ravageuse|haches|6|commun;HAC-07|Fer de Lune Rompue|haches|7|commun;HAC-08|Croc des Forges Basses|haches|8|commun;HAC-09|Faucheur de Racines|haches|9|commun;HAC-10|Hachoir Funèbre|haches|10|commun;HAC-11|Coupe-Gorge du Nord|haches|11|rare;HAC-12|Brise-Tempête|haches|12|rare;HAC-13|Ébréchure|haches|13|rare;HAC-14|Sceau de Charbon|haches|14|rare;HAC-15|Tonnerre du Col|haches|15|rare;HAC-16|Griffe de Fer|haches|16|rare;HAC-17|Hache du Pèlerin|haches|17|rare;HAC-18|Dent de Loup|haches|18|epique;HAC-19|Fendeur de Brumes|haches|19|epique;HAC-20|Hachette des Gouffres|haches|20|epique;HAC-21|Éclat de Mine|haches|21|epique;HAC-22|Fracasse-Crâne|haches|22|epique;HAC-23|Mâchoire d'Ours|haches|23|legendaire;HAC-24|Tombe de Chêne|haches|24|legendaire;HAC-25|Hache de la Veuve Rouge|haches|25|legendaire;HAC-26|Gueule de Taïga|haches|26|legendaire;LAN-01|Pique de l'Aube Noire|lances|1|commun;LAN-02|Harpon des Mers Mortes|lances|2|commun;LAN-03|Épieu du Chasseur d'Ombre|lances|3|commun;LAN-04|Lance Sentinelle|lances|4|commun;LAN-05|Javeline du Vent|lances|5|commun;LAN-06|Trident de Cendre|lances|6|commun;LAN-07|Hallebarde du Gardien Vert|lances|7|commun;LAN-08|Croc-Bleu|lances|8|commun;LAN-09|Lance du Pèlerin Ailé|lances|9|commun;LAN-10|Flèche de Fer|lances|10|commun;LAN-11|Épieu Dentelé|lances|11|rare;LAN-12|Sceptre-Pique|lances|12|rare;LAN-13|Serre d'Aigle|lances|13|rare;LAN-14|Corbeau Perçant|lances|14|rare;LAN-15|Aiguille des Glaces|lances|15|rare;LAN-16|Lance du Fossoyeur|lances|16|rare;LAN-17|Pique de Vigie|lances|17|rare;LAN-18|Vrille de Tempête|lances|18|epique;LAN-19|Lance Fendue|lances|19|epique;LAN-20|Ronce Rouge|lances|20|epique;LAN-21|Estoc de Brume|lances|21|epique;LAN-22|Traverse Sanglante|lances|22|epique;LAN-23|Crocs de Bête|lances|23|legendaire;LAN-24|Éperon des Plaines|lances|24|legendaire;LAN-25|Lance du Dernier Rempart|lances|25|legendaire;LAN-26|Chant de la Pointe|lances|26|legendaire;DAG-01|Stylet de Veuve|dagues|1|commun;DAG-02|Mord-Silence|dagues|2|commun;DAG-03|Jumelles du Chat|dagues|3|commun;DAG-04|Crochet de Nuit|dagues|4|commun;DAG-05|Sourire de Rasoir|dagues|5|commun;DAG-06|Pointe de Verre|dagues|6|commun;DAG-07|Griffe d'Ombre|dagues|7|commun;DAG-08|Épine Noire|dagues|8|commun;DAG-09|Coupure Fine|dagues|9|commun;DAG-10|Lame du Marchand Aveugle|dagues|10|commun;DAG-11|Murmure|dagues|11|rare;DAG-12|Pénitent|dagues|12|rare;DAG-13|Morsure d'Argent|dagues|13|rare;DAG-14|Faux-Croissant|dagues|14|rare;DAG-15|Lèche-Lame|dagues|15|rare;DAG-16|Éclat de Minuit|dagues|16|rare;DAG-17|Corne Acide|dagues|17|rare;DAG-18|Dent de Serpent|dagues|18|epique;DAG-19|Tranche-Veine|dagues|19|epique;DAG-20|Clou de Fer|dagues|20|epique;DAG-21|Serrure Brisée|dagues|21|epique;DAG-22|Passe-Lame|dagues|22|epique;DAG-23|Ronce d'Ardoise|dagues|23|legendaire;DAG-24|Fil d'Araignée|dagues|24|legendaire;DAG-25|Silence des Rues|dagues|25|legendaire;DAG-26|Lame du Coupe-Bourse|dagues|26|legendaire;ARC-01|Veilleur des Cimes|arcs|1|commun;ARC-02|Chant de Corde|arcs|2|commun;ARC-03|Arc-Ronceux|arcs|3|commun;ARC-04|Souffle de Faucon|arcs|4|commun;ARC-05|Forêt Morte|arcs|5|commun;ARC-06|Flèche-Lune|arcs|6|commun;ARC-07|Braconnier|arcs|7|commun;ARC-08|Viperine|arcs|8|commun;ARC-09|Ébène Blanche|arcs|9|commun;ARC-10|Arc-Ciel Brisé|arcs|10|commun;ARC-11|Murmure d'If|arcs|11|rare;ARC-12|Longue Veille|arcs|12|rare;ARC-13|Reine Sylve|arcs|13|rare;ARC-14|Plume de Corbeau|arcs|14|rare;ARC-15|Corne de Cerf|arcs|15|rare;ARC-16|Trappeur|arcs|16|rare;ARC-17|Respiration du Vent|arcs|17|rare;ARC-18|Vipère Dorée|arcs|18|epique;ARC-19|Frêne Noir|arcs|19|epique;ARC-20|Sentinelle des Ravines|arcs|20|epique;ARC-21|Éclat d'If|arcs|21|epique;ARC-22|Cantique|arcs|22|epique;ARC-23|Sylvain|arcs|23|legendaire;ARC-24|Serment de Cordes|arcs|24|legendaire;ARC-25|Hurleur|arcs|25|legendaire;ARC-26|Arc des Brumes Basses|arcs|26|legendaire;ARB-01|Verrou de Fer|arbaletes|1|commun;ARB-02|Gueule de Hérisson|arbaletes|2|commun;ARB-03|Carreau Sanglant|arbaletes|3|commun;ARB-04|Geôlier|arbaletes|4|commun;ARB-05|Aiguille Lourde|arbaletes|5|commun;ARB-06|Piège à Tonnerre|arbaletes|6|commun;ARB-07|Dame de Verre|arbaletes|7|commun;ARB-08|Bouche-Fer|arbaletes|8|commun;ARB-09|Tonnerre Muet|arbaletes|9|commun;ARB-10|Rempart|arbaletes|10|commun;ARB-11|Marteau de Carreau|arbaletes|11|rare;ARB-12|Clé des Murailles|arbaletes|12|rare;ARB-13|Rouage Cassé|arbaletes|13|rare;ARB-14|Pointe Blême|arbaletes|14|rare;ARB-15|Complainte d'Acier|arbaletes|15|rare;ARB-16|Carreau d'Obsidienne|arbaletes|16|rare;ARB-17|Chasse-Tonnerre|arbaletes|17|rare;ARB-18|Sentinelle de Fer|arbaletes|18|epique;ARB-19|Ferrure|arbaletes|19|epique;ARB-20|Crochet du Gibet|arbaletes|20|epique;ARB-21|Dernier Mot|arbaletes|21|epique;ARB-22|Répétition des Mines|arbaletes|22|epique;ARB-23|Gardien d'Acier|arbaletes|23|legendaire;ARB-24|Bouche de Forge|arbaletes|24|legendaire;ARB-25|Murmure de Plomb|arbaletes|25|legendaire;ARB-26|Rempart Nord|arbaletes|26|legendaire;BFE-01|Braise Éternelle|batons_feu|1|commun;BFE-02|Sceptre du Brasier|batons_feu|2|commun;BFE-03|Flambeau du Pèlerin|batons_feu|3|commun;BFE-04|Crépitement|batons_feu|4|commun;BFE-05|Cendre Rougeoyante|batons_feu|5|commun;BFE-06|Volcan Ancien|batons_feu|6|commun;BFE-07|Souffle de Forge|batons_feu|7|commun;BFE-08|Lueur Carmin|batons_feu|8|commun;BFE-09|Ardeur Muette|batons_feu|9|commun;BFE-10|Fournaise Sainte|batons_feu|10|commun;BFE-11|Étincelle Première|batons_feu|11|rare;BFE-12|Brûle-Lune|batons_feu|12|rare;BFE-13|Aurore Rouge|batons_feu|13|rare;BFE-14|Pyre du Veilleur|batons_feu|14|rare;BFE-15|Griffe de Braise|batons_feu|15|rare;BFE-16|Chandelle du Deuil|batons_feu|16|rare;BFE-17|Vipère de Feu|batons_feu|17|rare;BFE-18|Brasero Errant|batons_feu|18|epique;BFE-19|Cœur de Magma|batons_feu|19|epique;BFE-20|Torchère Sanglante|batons_feu|20|epique;BFE-21|Salamandre|batons_feu|21|epique;BFE-22|Chant du Brasier|batons_feu|22|epique;BFE-23|Lueur d'Argile|batons_feu|23|legendaire;BFE-24|Tisonnier Royal|batons_feu|24|legendaire;BFE-25|Halo Ardent|batons_feu|25|legendaire;BFE-26|Pyromane Silencieux|batons_feu|26|legendaire;BGI-01|Hiver Silencieux|batons_givre|1|commun;BGI-02|Givre-Sépulture|batons_givre|2|commun;BGI-03|Sceptre de Glace Noire|batons_givre|3|commun;BGI-04|Cristal du Nord|batons_givre|4|commun;BGI-05|Aiguille Gelée|batons_givre|5|commun;BGI-06|Brume Blanche|batons_givre|6|commun;BGI-07|Couronne de Neige|batons_givre|7|commun;BGI-08|Éclat Gelé|batons_givre|8|commun;BGI-09|Sentence de Givre|batons_givre|9|commun;BGI-10|Dernier Hiver|batons_givre|10|commun;BGI-11|Gel des Anciens|batons_givre|11|rare;BGI-12|Stalactite|batons_givre|12|rare;BGI-13|Congère|batons_givre|13|rare;BGI-14|Brise-Glace|batons_givre|14|rare;BGI-15|Souffle Polaire|batons_givre|15|rare;BGI-16|Cloche de Givre|batons_givre|16|rare;BGI-17|Reliquaire Gelé|batons_givre|17|rare;BGI-18|Fracas Blanc|batons_givre|18|epique;BGI-19|Verglas|batons_givre|19|epique;BGI-20|Cristal Dormant|batons_givre|20|epique;BGI-21|Frimas du Passeur|batons_givre|21|epique;BGI-22|Griffe de Givre|batons_givre|22|epique;BGI-23|Tombe de Neige|batons_givre|23|legendaire;BGI-24|Rime Éternelle|batons_givre|24|legendaire;BGI-25|Silence Blanc|batons_givre|25|legendaire;BGI-26|Pointe de Gel|batons_givre|26|legendaire;BLU-01|Sceptre d'Aube|batons_lumiere|1|commun;BLU-02|Aurore Sacrée|batons_lumiere|2|commun;BLU-03|Veilleur Radieux|batons_lumiere|3|commun;BLU-04|Phare du Pèlerin|batons_lumiere|4|commun;BLU-05|Chant de Lumière|batons_lumiere|5|commun;BLU-06|Ostensoir|batons_lumiere|6|commun;BLU-07|Lumière Première|batons_lumiere|7|commun;BLU-08|Flamme Blanche|batons_lumiere|8|commun;BLU-09|Reliquaire Solaire|batons_lumiere|9|commun;BLU-10|Sceptre du Juste|batons_lumiere|10|commun;BLU-11|Halo de Verre|batons_lumiere|11|rare;BLU-12|Lueur d'Ange|batons_lumiere|12|rare;BLU-13|Étoile Tombée|batons_lumiere|13|rare;BLU-14|Cierge d'Or|batons_lumiere|14|rare;BLU-15|Tocsin d'Or|batons_lumiere|15|rare;BLU-16|Requiem Lumineux|batons_lumiere|16|rare;BLU-17|Pureté Brisée|batons_lumiere|17|rare;BLU-18|Rayon Sacré|batons_lumiere|18|epique;BLU-19|Sentinelle d'Azur|batons_lumiere|19|epique;BLU-20|Auréole|batons_lumiere|20|epique;BLU-21|Clarté du Matin|batons_lumiere|21|epique;BLU-22|Bénédiction Brûlée|batons_lumiere|22|epique;BLU-23|Lanterne du Culte|batons_lumiere|23|legendaire;BLU-24|Voix de l'Aube|batons_lumiere|24|legendaire;BLU-25|Croix Lumineuse|batons_lumiere|25|legendaire;BLU-26|Aube Dorée|batons_lumiere|26|legendaire;BDA-01|Bâton Maudit|batons_damnes|1|commun;BDA-02|Sceptre des Âmes Perdues|batons_damnes|2|commun;BDA-03|Murmure Noir|batons_damnes|3|commun;BDA-04|Reliquaire Damné|batons_damnes|4|commun;BDA-05|Crâne-Sceptre|batons_damnes|5|commun;BDA-06|Chant du Gouffre|batons_damnes|6|commun;BDA-07|Cierge Noir|batons_damnes|7|commun;BDA-08|Pacte Sanglant|batons_damnes|8|commun;BDA-09|Sanctuaire Rompu|batons_damnes|9|commun;BDA-10|Lueur Infernale|batons_damnes|10|commun;BDA-11|Griffe du Démon Muet|batons_damnes|11|rare;BDA-12|Bâton des Suppliants|batons_damnes|12|rare;BDA-13|Liturgie Noire|batons_damnes|13|rare;BDA-14|Ossuaire|batons_damnes|14|rare;BDA-15|Serment Damné|batons_damnes|15|rare;BDA-16|Sceptre du Chaos|batons_damnes|16|rare;BDA-17|Vigile Noire|batons_damnes|17|rare;BDA-18|Éclipse Vive|batons_damnes|18|epique;BDA-19|Âme Captive|batons_damnes|19|epique;BDA-20|Bouche de Charogne|batons_damnes|20|epique;BDA-21|Litanie Morte|batons_damnes|21|epique;BDA-22|Brûlure d'Âme|batons_damnes|22|epique;BDA-23|Sceptre d'Os|batons_damnes|23|legendaire;BDA-24|Vent Funèbre|batons_damnes|24|legendaire;BDA-25|Fer Damné|batons_damnes|25|legendaire;BDA-26|Stèle Noire|batons_damnes|26|legendaire;MAS-01|Marteau du Juge|masses|1|commun;MAS-02|Frappe-Ciel|masses|2|commun;MAS-03|Ermite|masses|3|commun;MAS-04|Écraseur des Plaines|masses|4|commun;MAS-05|Brise-Os|masses|5|commun;MAS-06|Maillet de Pierre|masses|6|commun;MAS-07|Massue Sainte|masses|7|commun;MAS-08|Fléau des Carrières|masses|8|commun;MAS-09|Tonnerre de Fer|masses|9|commun;MAS-10|Marteau de Croyance|masses|10|commun;MAS-11|Pilon de Forge|masses|11|rare;MAS-12|Boulet Royal|masses|12|rare;MAS-13|Briseur de Tombes|masses|13|rare;MAS-14|Crâne de Plomb|masses|14|rare;MAS-15|Coup de Gong|masses|15|rare;MAS-16|Forgeron Gris|masses|16|rare;MAS-17|Concorde|masses|17|rare;MAS-18|Pierre Tombale|masses|18|epique;MAS-19|Bourrasque de Fer|masses|19|epique;MAS-20|Gardien Massif|masses|20|epique;MAS-21|Marteau Cloche|masses|21|epique;MAS-22|Chute Lourde|masses|22|epique;MAS-23|Brisure|masses|23|legendaire;MAS-24|Verdict Lourd|masses|24|legendaire;MAS-25|Haute Justice|masses|25|legendaire;MAS-26|Écho de Plomb|masses|26|legendaire;FLE-01|Fléau des Veuves|fleaux|1|commun;FLE-02|Chaîne Vive|fleaux|2|commun;FLE-03|Fouet du Bagne|fleaux|3|commun;FLE-04|Serpent d'Acier|fleaux|4|commun;FLE-05|Mors de Chaîne|fleaux|5|commun;FLE-06|Ronce Mécanique|fleaux|6|commun;FLE-07|Sarment|fleaux|7|commun;FLE-08|Lierre de Fer|fleaux|8|commun;FLE-09|Chapelet de Fer|fleaux|9|commun;FLE-10|Fouet des Mines|fleaux|10|commun;FLE-11|Traîne-Vent|fleaux|11|rare;FLE-12|Crochet Errant|fleaux|12|rare;FLE-13|Marionnette|fleaux|13|rare;FLE-14|Griffe Enchaînée|fleaux|14|rare;FLE-15|Serpent des Marais|fleaux|15|rare;FLE-16|Liens du Juge|fleaux|16|rare;FLE-17|Harnais|fleaux|17|rare;FLE-18|Fléau du Pénitent|fleaux|18|epique;FLE-19|Tresse Sanglante|fleaux|19|epique;FLE-20|Chaîne du Tocsin|fleaux|20|epique;FLE-21|Fouet de Cuir Noir|fleaux|21|epique;FLE-22|Nœud Coulant|fleaux|22|epique;FLE-23|Ferraille|fleaux|23|legendaire;FLE-24|Chant de Chaîne|fleaux|24|legendaire;FLE-25|Queue de Scorpion|fleaux|25|legendaire;FLE-26|Épine Traînante|fleaux|26|legendaire]==]

local weapons: { Weapon } = {}
for _, s in STARTERS do
	table.insert(weapons, {
		id = s.id,
		name = s.name,
		category = s.category,
		itemLevel = 1,
		rarity = "commun",
		material = materialOf(s.category),
	})
end
for row in string.gmatch(VARIANTS, "[^;]+") do
	local code, name, category, level, rarity =
		string.match(row, "^([^|]+)|([^|]+)|([^|]+)|(%d+)|([^|]+)$")
	if code and name and category and rarity then
		table.insert(weapons, {
			id = string.lower((string.gsub(code, "-", "_"))),
			name = name,
			category = category,
			itemLevel = tonumber(level) or 1,
			rarity = rarity,
			material = materialOf(category),
		})
	end
end

WeaponCatalog.weapons = weapons

return WeaponCatalog
