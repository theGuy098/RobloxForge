--!nocheck
-- Génère le catalogue des monstres (espèces et boss) :
--   src/shared/data/monstres/catalogue.lua  (table { [id] = MonstreDef })
--   docs/monstres/catalogue.md              (fiches par région et section « À valider »)
-- Sources : src/shared/data/Bestiary.lua (zones, features, tailles) et art/export/monstres.json
-- (maillages, couleurs, triangles). Lancer depuis la racine du dépôt :
--   lune run tools/lune/generer_catalogue
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Bestiary = require("../../src/shared/data/Bestiary")

local SORTIE_LUA = "src/shared/data/monstres/catalogue.lua"
local SORTIE_MD = "docs/monstres/catalogue.md"
local EXPORT_JSON = "art/export/monstres.json"

local function ensemble(liste)
	local resultat = {}
	for _, valeur in liste do
		resultat[valeur] = true
	end
	return resultat
end

local ARMES_BIPEDE =
	ensemble({ "faux", "rateau", "pioche", "marteau", "epee", "crochet", "sceptre", "lance" })
local ALLONGE_BIPEDE = ensemble({ "faux", "rateau", "lance", "epee_geante" })
local ARMES_MASSIF = ensemble({ "marteau", "epee_geante", "lance" })
local ARMES_FLOTTANT = ensemble({ "marteau" })
local TETE_QUADRUPEDES =
	ensemble({ "cerf_spectre", "cerf_blanc_des_brumes", "bouquetin_ferreux", "sanglier_cuirasse" })

local ANGLE_CONE = {
	Morsure = 70,
	Tete = 70,
	Griffe = 90,
	Pince = 80,
	ArmeTenue = 110,
	Queue = 120,
	Ecrasement = 100,
	Sort = 60,
	Tir = 60,
}

-- Features qui correspondent à un membre visible (déduction, non vérifiée sur le maillage).
local MEMBRE_FEATURE = {
	pinces = "pinces",
	antennes = "antennes",
	pattes = "pattes",
	huit_pattes = "huit pattes",
	echasses = "échasses",
	mandibules = "mandibules",
	tentacules = "tentacules",
	dard = "dard",
	nageoires = "nageoires",
	ailes_insecte = "ailes",
	ailes_membrane = "ailes",
	ailes_moulin = "ailes",
	ailes_pierre = "ailes",
	queue_fine = "queue",
	queue_touffue = "queue",
	queue_epaisse = "queue",
}

-- Espèces dont la confiance n'est pas « haute », avec la raison à présenter au créateur.
local ALERTES = {
	crapaud_de_tourbe = "silhouette slime (Amorphe) alors qu'il a des « pattes ». Amorphe reste-t-il le bon morphotype, ou un Quadrupede (Melee/Morsure) ?",
	tortue_de_fange = "carapace sans pinces ni abdomen : Hexapode par règle, alors qu'une tortue a quatre pattes. Confirmer le morphotype.",
	scolopendre_de_veine = "serpent avec « pattes » (nombreuses pattes) : Serpentiforme par règle. Confirmer, ou passer en Hexapode ou Octopode.",
	heron_de_sel = "volant avec « échasses » : Volant par règle, alors qu'un échassier marche. Confirmer.",
	scorpion_de_verre = "carapace avec « pinces » et « dard » : la règle Octopode (dard) l'emporte, donc Melee/Queue et non Crustace. Confirmer.",
}
local BASSE =
	ensemble({ "crapaud_de_tourbe", "tortue_de_fange", "scolopendre_de_veine", "heron_de_sel" })
local MOYENNE_EXPLICITE = ensemble({ "scorpion_de_verre" })

local function empreinte(texte)
	local h = 0
	for i = 1, #texte do
		h = (h * 131 + string.byte(texte, i)) % 4294967296
	end
	return h / 4294967296
end

local function arrondi(valeur, decimales)
	local p = 10 ^ decimales
	return math.floor(valeur * p + 0.5) / p
end

-- Écriture d'un nombre sans zéros inutiles : 0.800 -> 0.8, 12.000 -> 12.
local function nombre(valeur, decimales)
	local texte = string.format("%." .. decimales .. "f", valeur)
	if decimales > 0 then
		texte = (string.gsub(texte, "0+$", ""))
		texte = (string.gsub(texte, "%.$", ""))
	end
	return texte
end

local function premiereArme(features, armes)
	for _, feature in features do
		if armes[feature] then
			return feature
		end
	end
	return nil
end

local function morphotype(espece, trait)
	local silhouette = espece.silhouette
	if silhouette == "slime" then
		return "Amorphe"
	elseif silhouette == "bete" then
		return "Quadrupede"
	elseif silhouette == "humanoide" then
		return "Bipede"
	elseif silhouette == "carapace" then
		if trait.abdomen or trait.huit_pattes or trait.dard then
			return "Octopode"
		end
		if trait.pinces then
			return "Crustace"
		end
		return "Hexapode"
	elseif silhouette == "volant" then
		return "Volant"
	elseif silhouette == "golem" then
		return "Massif"
	elseif silhouette == "serpent" then
		return "Serpentiforme"
	elseif silhouette == "spectre" then
		return "Flottant"
	end
	error("silhouette inconnue : " .. tostring(silhouette))
end

-- Renvoie portee, membre et arme tenue (ou nil).
local function attaque(espece, morpho, trait, boss)
	if morpho == "Amorphe" then
		return "Contact", "Ecrasement", nil
	elseif morpho == "Quadrupede" then
		if TETE_QUADRUPEDES[espece.id] then
			return "Melee", "Tete", nil
		end
		return "Melee", "Morsure", nil
	elseif morpho == "Bipede" then
		local arme = premiereArme(espece.features, ARMES_BIPEDE)
		if arme then
			return (if ALLONGE_BIPEDE[arme] then "Allonge" else "Melee"), "ArmeTenue", arme
		end
		return "Melee", "Griffe", nil
	elseif morpho == "Crustace" then
		if boss then
			return "Melee", "Pince", nil
		end
		return "Contact", "Pince", nil
	elseif morpho == "Octopode" then
		if trait.dard then
			return "Melee", "Queue", nil
		end
		return "Melee", "Morsure", nil
	elseif morpho == "Hexapode" then
		return "Contact", "Morsure", nil
	elseif morpho == "Serpentiforme" then
		return "Allonge", "Morsure", nil
	elseif morpho == "Volant" then
		return "Melee", "Griffe", nil
	elseif morpho == "Flottant" then
		local arme = premiereArme(espece.features, ARMES_FLOTTANT)
		if arme then
			return "Allonge", "ArmeTenue", arme
		end
		return "Distance", "Sort", nil
	elseif morpho == "Massif" then
		local arme = premiereArme(espece.features, ARMES_MASSIF)
		if arme then
			return "Allonge", "ArmeTenue", arme
		end
		return "Allonge", "Ecrasement", nil
	end
	error("morphotype sans attaque : " .. morpho)
end

local function cadenceDe(portee, boss, taille)
	if portee == "Distance" then
		return "distance"
	elseif boss or taille >= 7 then
		return "lente"
	elseif taille < 3 then
		return "rapide"
	end
	return "normale"
end

local function roles(entree)
	local liste = {}
	for nom, part in entree.parts do
		table.insert(liste, { nom = nom, tris = part.tris })
	end
	table.sort(liste, function(a, b)
		if a.tris ~= b.tris then
			return a.tris > b.tris
		end
		return a.nom < b.nom
	end)
	return liste
end

-- Luminance moyenne 0.2126R + 0.7152G + 0.0722B (0 à 1), pondérée par les triangles.
local function luminance(entree)
	local somme, total = 0, 0
	for _, role in roles(entree) do
		local part = entree.parts[role.nom]
		local r, g, b = part.rgb[1] / 255, part.rgb[2] / 255, part.rgb[3] / 255
		somme += (0.2126 * r + 0.7152 * g + 0.0722 * b) * part.tris
		total += part.tris
	end
	return somme / total
end

local function membresVisibles(features)
	local liste, vus = {}, {}
	for _, feature in features do
		local membre = MEMBRE_FEATURE[feature]
		if membre and not vus[membre] then
			vus[membre] = true
			table.insert(liste, membre)
		end
	end
	return liste
end

local function controler(espece, zone, boss, entree, anomalies)
	local function signaler(texte)
		table.insert(anomalies, { id = espece.id, texte = texte })
	end
	if entree.boss ~= boss then
		signaler("boss : Bestiary " .. tostring(boss) .. ", JSON " .. tostring(entree.boss))
	end
	if entree.silhouette ~= espece.silhouette then
		signaler(
			"silhouette : Bestiary "
				.. espece.silhouette
				.. ", JSON "
				.. tostring(entree.silhouette)
		)
	end
	if entree.region ~= zone.region then
		signaler("région : Bestiary " .. zone.region .. ", JSON " .. tostring(entree.region))
	end
	if math.abs(entree.size_studs.height - espece.size) > 0.05 then
		signaler(
			"hauteur JSON "
				.. nombre(entree.size_studs.height, 2)
				.. " pour une taille Bestiary de "
				.. nombre(espece.size, 2)
		)
	end
	local totalParts = 0
	for _, part in entree.parts do
		totalParts += part.tris
	end
	if totalParts ~= entree.tris then
		signaler(
			"triangles : somme des parts "
				.. nombre(totalParts, 0)
				.. ", total JSON "
				.. nombre(entree.tris, 0)
		)
	end
end

local function construire(espece, zone, boss, entree)
	local trait = ensemble(espece.features)
	local morpho = morphotype(espece, trait)
	local portee, membre, arme = attaque(espece, morpho, trait, boss)
	local taille = espece.size
	local t = math.clamp((taille - 2) / 13, 0, 1)
	local preparation = arrondi(0.8 + 0.4 * t, 2)
	local f1 = empreinte(espece.id .. "|vitesse")
	local f2 = empreinte(espece.id .. "|amplitude")
	local f3 = empreinte(espece.id .. "|posture")
	local confiance = "haute"
	if BASSE[espece.id] then
		confiance = "basse"
	elseif MOYENNE_EXPLICITE[espece.id] or morpho == "Hexapode" then
		confiance = "moyenne"
	end
	return {
		id = espece.id,
		nom = espece.name,
		boss = boss,
		zone = zone,
		entree = entree,
		morphotype = morpho,
		portee = portee,
		membre = membre,
		arme = arme,
		trait = trait,
		coups = (if boss then 1 elseif taille < 3 then 2 else 1),
		cadence = cadenceDe(portee, boss, taille),
		taille = taille,
		vitesseMarche = arrondi(math.clamp(2 + taille * 0.5, 3, 7), 2),
		vitesseCourse = if boss then 8 else 12,
		vitesse = arrondi(0.85 + 0.30 * f1, 3),
		amplitude = arrondi(0.8 + 0.4 * f2, 3),
		posture = arrondi(-0.15 + 0.30 * f3, 3),
		longueur = arrondi(8 + 12 * t, 0),
		preparation = preparation,
		angle = ANGLE_CONE[membre],
		conePortee = arrondi(math.clamp(taille * 1.2 + 4, 6, 14), 2),
		confiance = confiance,
		luminance = luminance(entree),
	}
end

local function entreeLua(r)
	return table.concat({
		string.format("\t%s = {", r.id),
		string.format('\t\tid = "%s",', r.id),
		string.format('\t\tmorphotype = "%s",', r.morphotype),
		string.format('\t\tapparence = "%s",', r.id),
		string.format("\t\ttaille = %s,", nombre(r.taille, 2)),
		string.format("\t\tvitesseMarche = %s,", nombre(r.vitesseMarche, 2)),
		string.format("\t\tvitesseCourse = %s,", nombre(r.vitesseCourse, 0)),
		string.format(
			"\t\tanimParams = { vitesse = %s, amplitude = %s, posture = %s },",
			nombre(r.vitesse, 3),
			nombre(r.amplitude, 3),
			nombre(r.posture, 3)
		),
		string.format(
			'\t\tm1 = { portee = "%s", membre = "%s", coups = %d, cadenceKey = "%s" },',
			r.portee,
			r.membre,
			r.coups,
			r.cadence
		),
		string.format(
			"\t\tcharge = { longueur = %s, preparation = %s },",
			nombre(r.longueur, 0),
			nombre(r.preparation, 2)
		),
		string.format(
			"\t\tcone = { angle = %d, portee = %s, preparation = %s },",
			r.angle,
			nombre(r.conePortee, 2),
			nombre(r.preparation, 2)
		),
		"\t},",
	}, "\n")
end

local function ligneTableau(r)
	local dimensions = r.entree.size_studs
	local rolesTexte = {}
	for _, role in roles(r.entree) do
		table.insert(rolesTexte, role.nom)
	end
	local membres = membresVisibles(r.features)
	local membresTexte = #membres > 0 and table.concat(membres, ", ") or "aucun"
	return string.format(
		"| %s%s | `%s` | `ReplicatedStorage/MonsterVisuals/%s` | %d à %d | %s × %s × %s | %s | %d | non | %s | %s | %s | %s | %s |",
		r.nom,
		if r.boss then " (boss)" else "",
		r.id,
		r.id,
		r.zone.minLevel,
		r.zone.maxLevel,
		nombre(dimensions.width, 2),
		nombre(dimensions.height, 2),
		nombre(dimensions.depth, 2),
		table.concat(rolesTexte, ", "),
		#rolesTexte,
		membresTexte,
		r.arme or "—",
		nombre(r.luminance, 3),
		r.morphotype,
		r.confiance
	)
end

local json = serde.decode("json", fs.readFile(EXPORT_JSON))

local records = {}
local anomalies = {}
local nbBoss = 0
for _, zone in Bestiary.zones do
	local groupes = { { liste = zone.species, boss = false }, { liste = zone.bosses, boss = true } }
	for _, groupe in groupes do
		for _, espece in groupe.liste do
			local entree = json[espece.model]
			assert(entree ~= nil, "absent de monstres.json : " .. espece.model)
			controler(espece, zone, groupe.boss, entree, anomalies)
			local r = construire(espece, zone, groupe.boss, entree)
			r.features = espece.features
			r.dimensions = entree.size_studs
			table.insert(records, r)
			if groupe.boss then
				nbBoss += 1
			end
		end
	end
end

-- Unicité des animParams au sein d'un même morphotype.
local vus = {}
for _, r in records do
	local cle = r.morphotype
		.. "|"
		.. nombre(r.vitesse, 3)
		.. "|"
		.. nombre(r.amplitude, 3)
		.. "|"
		.. nombre(r.posture, 3)
	assert(vus[cle] == nil, "animParams identiques : " .. r.id .. " et " .. tostring(vus[cle]))
	vus[cle] = r.id
end

-- Fichier Lua.
local lignesLua = {
	"--!strict",
	"-- Catalogue des monstres : espèces et boss (MonstreDef, voir monstres/types.lua).",
	"-- Fichier généré par `lune run tools/lune/generer_catalogue` à partir de Bestiary.lua",
	"-- et art/export/monstres.json : ne pas modifier à la main.",
	"",
	'local Types = require("./types")',
	"type MonstreDef = Types.MonstreDef",
	"",
	"local catalogue: { [string]: MonstreDef } = {",
}
for _, r in records do
	table.insert(lignesLua, entreeLua(r))
end
table.insert(lignesLua, "}")
table.insert(lignesLua, "")
table.insert(
	lignesLua,
	"-- La faune (WildlifeData) est calculée, pas écrite : voir catalogue_faune.lua."
)
table.insert(lignesLua, 'for id, def in require("./catalogue_faune").construire() do')
table.insert(lignesLua, "\tcatalogue[id] = def")
table.insert(lignesLua, "end")
table.insert(lignesLua, "")
table.insert(lignesLua, "return catalogue")
table.insert(lignesLua, "")
fs.writeFile(SORTIE_LUA, table.concat(lignesLua, "\n"))

-- Document Markdown.
local nbEspeces = #records - nbBoss
local md = {
	"# Catalogue des monstres",
	"",
	"> Fichier généré par `lune run tools/lune/generer_catalogue` : ne pas modifier à la main.",
	"",
	string.format(
		"%d entrées : %d espèces et %d boss. Source : `src/shared/data/monstres/catalogue.lua`.",
		#records,
		nbEspeces,
		nbBoss
	),
	"",
	"## Règles de lecture",
	"",
	"- Dimensions : largeur × hauteur × longueur, en studs (`size_studs` de `monstres.json`).",
	"- Maillages : un maillage par groupe de couleur (rôle). Ils sont soudés entre eux, sans articulation : Humanoid/Motor6D : non pour toutes les espèces, donc non articulables en l'état.",
	"- Membres visibles : déduits des features nommées dans `Bestiary.lua`, non vérifiés sur le maillage. Les membres implicites du morphotype ne sont pas listés.",
	"- Luminance : 0.2126R + 0.7152G + 0.0722B sur les couleurs de chaque rôle (0 à 1), moyenne pondérée par les triangles.",
	"- Niveaux : ceux de la zone. Les boss sont placés 20 niveaux au-dessus du maximum de la zone (`bossLevelOffset`).",
	"- Confiance : haute (règle directe), moyenne (Hexapode par défaut ou cas ambigu), basse (cas à valider).",
	"",
}

for _, zone in Bestiary.zones do
	table.insert(
		md,
		string.format(
			"## %s (région %s, niveaux %d à %d)",
			zone.name,
			zone.region,
			zone.minLevel,
			zone.maxLevel
		)
	)
	table.insert(md, "")
	table.insert(
		md,
		"| Nom | Id | Chemin | Niveaux | l × h × L (studs) | Maillages (rôles) | Nb | Humanoid/Motor6D | Membres visibles | Arme tenue | Luminance | Morphotype | Confiance |"
	)
	table.insert(md, "|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for _, r in records do
		if r.zone == zone then
			table.insert(md, ligneTableau(r))
		end
	end
	table.insert(md, "")
end

table.insert(md, "## À valider par le créateur")
table.insert(md, "")
local aValider = 0
for _, r in records do
	if r.confiance ~= "haute" then
		aValider += 1
		local raison = ALERTES[r.id]
			or "carapace sans pinces, abdomen ni huit pattes : Hexapode par défaut, à confirmer."
		table.insert(md, string.format("- `%s` (%s) : %s", r.id, r.confiance, raison))
	end
end
table.insert(md, "")
table.insert(
	md,
	"- Boss : `attaqueReprise` et `competences` (exigés par `BossDef`) ne sont pas définis. Le catalogue ne fournit que `MonstreDef`, comme demandé."
)
table.insert(
	md,
	"- Boss : `coups` = 1 et `cadenceKey` « lente » par règle (« distance » pour la Mère des Noyés, dont l'attaque est à distance)."
)
table.insert(md, "")
table.insert(md, "## Contrôles automatiques")
table.insert(md, "")
if #anomalies == 0 then
	table.insert(md, "Aucune incohérence entre `Bestiary.lua` et `monstres.json`.")
else
	for _, a in anomalies do
		table.insert(md, string.format("- `%s` : %s", a.id, a.texte))
	end
end
table.insert(md, "")

fs.writeDir("docs/monstres")
fs.writeFile(SORTIE_MD, table.concat(md, "\n"))

print(
	string.format(
		"catalogue : %d entrées (%d espèces, %d boss), %d à valider, %d anomalies",
		#records,
		nbEspeces,
		nbBoss,
		aValider,
		#anomalies
	)
)
