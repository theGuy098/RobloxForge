--!strict
-- Résolution des modèles 3D de monstres : un GLB par zone, chargé dans ReplicatedStorage.MonsterModels.<zoneId>,
-- qui contient un nœud « Monstre_<id> » par monstre. Fonctions pures, testables dans Lune : le serveur
-- (MonsterModelService) charge les assets avec InsertService et lit les noms réels des nœuds ; ici on décide
-- de quoi charger, où trouver un monstre et si les données sont cohérentes avec le Bestiaire.
-- Aucune API Roblox ici.

local Bestiary = require("../data/Bestiary")
local MonsterModelIds = require("../data/MonsterModelIds")

-- Deux familles dans les données : les GLB de zone (une zone = un fichier) et les espèces quadrupèdes
-- (une espèce = une entrée, dans le fichier découpé qui la contient). Les alias évitent de répéter le chemin.
local ZONES = MonsterModelIds.zones
local QUADRUPEDES = MonsterModelIds.quadrupedes

local MonsterModelLoader = {}

-- Dossier replicated où vivent les modèles de zone (ReplicatedStorage.MonsterModels.<zoneId>).
MonsterModelLoader.dossier = "MonsterModels"

-- Préfixe des nœuds monstres dans les GLB (« Monstre_gelatin »), retiré pour comparer aux identifiants.
local PREFIXE = "monstre_"
-- Au-delà de 2^53, un numéro d'asset ne tient plus dans un nombre Lua exact.
local LIMITE_ASSET = 2 ^ 53

-- Forme canonique d'un nom, pour comparer sans tenir compte de la casse, des espaces, ni des suffixes de
-- duplication que Studio (« .001 ») ou Blender (« _1 ») ajoutent quand un nom existe déjà.
local function normaliser(nom: string): string
	local sansBords = string.match(string.lower(nom), "^%s*(.-)%s*$") or ""
	local sansDotDup = string.gsub(sansBords, "%.%d+$", "")
	local sansIndex = string.gsub(sansDotDup, "_%d+$", "")
	return (string.gsub(sansIndex, "%s+", "_"))
end

-- Identifiant d'un monstre à partir d'un nom quelconque : « Monstre_Gelatin.001 » et « gelatin » donnent « gelatin ».
local function cleMonstre(nom: string): string
	local forme = normaliser(nom)
	if string.sub(forme, 1, #PREFIXE) == PREFIXE then
		forme = string.sub(forme, #PREFIXE + 1)
	end
	return forme
end

-- Toutes les entrées (espèces puis boss) d'une zone du Bestiaire. Le paramètre est volontairement non typé :
-- les entrées ont des champs différents d'une espèce à l'autre (variantOf, loot…), seul « id » nous intéresse.
local function entreesDeZone(zone: any, sortie: { { id: string } })
	for _, espece in zone.species do
		table.insert(sortie, espece)
	end
	for _, boss in zone.bosses do
		table.insert(sortie, boss)
	end
end

-- Espèces et boss d'une zone du Bestiaire (zone.region = identifiant de zone).
local function monstresDuBestiaire(zoneId: string): { { id: string } }
	local trouves: { { id: string } } = {}
	for _, zone in Bestiary.zones do
		if zone.region == zoneId then
			entreesDeZone(zone, trouves)
		end
	end
	return trouves
end

-- Plus bas niveau d'une zone du Bestiaire : sert à charger les zones de bas niveau en premier.
local function niveauMinimal(zoneId: string): number
	for _, zone in Bestiary.zones do
		if zone.region == zoneId then
			return zone.minLevel
		end
	end
	return math.huge
end

-- Identifiants de zone ayant un GLB, triés (ordre stable pour les tests et les journaux).
function MonsterModelLoader.zones(): { string }
	local liste: { string } = {}
	for zoneId in ZONES do
		table.insert(liste, zoneId)
	end
	table.sort(liste)
	return liste
end

-- Numéro d'asset Roblox d'une zone, ou nil si elle n'a pas de GLB.
function MonsterModelLoader.assetFor(zoneId: string): number?
	local entree = ZONES[zoneId]
	if entree == nil then
		return nil
	end
	return entree.assetId
end

-- Noms des nœuds « Monstre_<id> » attendus dans le GLB d'une zone (copie), ou nil si la zone est inconnue.
function MonsterModelLoader.expectedNames(zoneId: string): { string }?
	local entree = ZONES[zoneId]
	if entree == nil then
		return nil
	end
	local copie: { string } = {}
	for _, nom in entree.monsters do
		table.insert(copie, nom)
	end
	return copie
end

-- Identifiants des espèces quadrupèdes découpées, triés (ordre stable pour les tests et les journaux).
function MonsterModelLoader.quadrupedSpecies(): { string }
	local liste: { string } = {}
	for espece in QUADRUPEDES do
		table.insert(liste, espece)
	end
	table.sort(liste)
	return liste
end

-- Modèle d'une espèce quadrupède : numéro d'asset du fichier découpé qui la contient, nom de ce fichier et
-- nom du nœud racine « Monstre_<id> » à l'intérieur. Accepte l'identifiant avec ou sans préfixe, en toute casse.
-- Renvoie une copie, ou nil si l'espèce n'a pas de fichier découpé (espèce d'une autre famille ou inconnue).
function MonsterModelLoader.quadrupedFor(
	monsterId: string
): { assetId: number, fichier: string, noeud: string }?
	local cle = cleMonstre(monsterId)
	if cle == "" then
		return nil
	end
	local entree = QUADRUPEDES[cle]
	if entree == nil then
		return nil
	end
	return { assetId = entree.assetId, fichier = entree.fichier, noeud = entree.noeud }
end

-- Zone d'un monstre du Bestiaire (espèce ou boss), ou nil s'il n'y figure pas.
function MonsterModelLoader.zoneOf(monsterId: string): string?
	local cle = cleMonstre(monsterId)
	if cle == "" then
		return nil
	end
	for _, zone in Bestiary.zones do
		for _, espece in zone.species do
			if cleMonstre(espece.id) == cle then
				return zone.region
			end
		end
		for _, boss in zone.bosses do
			if cleMonstre(boss.id) == cle then
				return zone.region
			end
		end
	end
	return nil
end

-- Nom du nœud d'un monstre dans le modèle d'une zone, ou nil s'il n'y est pas.
-- Sans « nomsPresents », renvoie le nom attendu du GLB (« Monstre_<id> »). Avec, cherche parmi les noms
-- réellement présents dans le modèle chargé (qui peuvent porter un suffixe de duplication) et renvoie le
-- nom tel qu'il apparaît là, pour que l'appelant puisse le retrouver avec FindFirstChild.
function MonsterModelLoader.findMonsterNode(
	zoneId: string,
	monsterId: string,
	nomsPresents: { string }?
): string?
	if ZONES[zoneId] == nil then
		return nil
	end
	local cle = cleMonstre(monsterId)
	if cle == "" then
		return nil
	end
	local liste = nomsPresents or ZONES[zoneId].monsters
	for _, nom in liste do
		if cleMonstre(nom) == cle then
			return nom
		end
	end
	return nil
end

-- Zones à charger, sans doublon ni zone inconnue, dans l'ordre de priorité : niveau minimal croissant du
-- Bestiaire (les zones que le joueur atteint en premier d'abord), puis nom. Une zone sans niveau passe en dernier.
function MonsterModelLoader.plan(ids: { string }): { string }
	local vues: { [string]: boolean } = {}
	local aCharger: { string } = {}
	for _, zoneId in ids do
		if type(zoneId) == "string" and ZONES[zoneId] ~= nil and not vues[zoneId] then
			vues[zoneId] = true
			table.insert(aCharger, zoneId)
		end
	end
	table.sort(aCharger, function(a: string, b: string): boolean
		local niveauA, niveauB = niveauMinimal(a), niveauMinimal(b)
		if niveauA ~= niveauB then
			return niveauA < niveauB
		end
		return a < b
	end)
	return aCharger
end

-- Contrôle de cohérence entre les GLB, le Bestiaire et les numéros d'asset.
-- « ids » : zones à contrôler (toutes celles connues si nil). Renvoie { problems = { ... } }, vide si tout va bien.
-- Contrôles : asset absent ou hors limites, monstre du Bestiaire absent de son GLB, nœud du GLB absent du
-- Bestiaire ou rangé dans la mauvaise zone, identifiant de monstre présent dans deux zones.
function MonsterModelLoader.validate(ids: { string }?): { problems: { string } }
	local problemes: { string } = {}

	local aControler: { string } = {}
	if ids == nil then
		local vues: { [string]: boolean } = {}
		for _, zoneId in MonsterModelLoader.zones() do
			vues[zoneId] = true
		end
		for _, zone in Bestiary.zones do
			vues[zone.region] = true
		end
		for zoneId in vues do
			table.insert(aControler, zoneId)
		end
		table.sort(aControler)
	else
		aControler = ids
	end

	-- Un identifiant de monstre ne doit appartenir qu'à une seule zone du Bestiaire.
	local dejaVus: { [string]: string } = {}
	for _, zone in Bestiary.zones do
		local entrees: { { id: string } } = {}
		entreesDeZone(zone, entrees)
		for _, entree in entrees do
			local cle = cleMonstre(entree.id)
			if dejaVus[cle] ~= nil then
				table.insert(
					problemes,
					`identifiant de monstre en double « {entree.id} » ({dejaVus[cle]} et {zone.region})`
				)
			else
				dejaVus[cle] = zone.region
			end
		end
	end

	-- Espèces quadrupèdes : contrôlées une fois pour toutes quand on valide l'ensemble du contenu. Chacune doit
	-- être une espèce du Bestiaire (sinon elle ne serait jamais demandée), avoir un numéro d'asset entier
	-- positif et un nœud racine « Monstre_<id> » qui porte son propre identifiant.
	if ids == nil then
		for espece, entree in QUADRUPEDES do
			local asset: any = entree.assetId
			if
				type(asset) ~= "number"
				or asset <= 0
				or asset >= LIMITE_ASSET
				or asset ~= math.floor(asset)
			then
				table.insert(
					problemes,
					`espèce quadrupède « {espece} » : numéro d'asset hors limites ({asset})`
				)
			end
			if entree.noeud ~= "Monstre_" .. espece then
				table.insert(
					problemes,
					`espèce quadrupède « {espece} » : nœud « {entree.noeud} » inattendu`
				)
			end
			if dejaVus[espece] == nil then
				table.insert(problemes, `espèce quadrupède « {espece} » absente du Bestiaire`)
			end
		end
	end

	local controlees: { [string]: boolean } = {}
	for _, zoneId in aControler do
		if controlees[zoneId] then
			continue
		end
		controlees[zoneId] = true

		local entree = ZONES[zoneId]
		if entree == nil then
			table.insert(problemes, `zone « {zoneId} » : aucun GLB dans MonsterModelIds`)
			continue
		end
		local asset: any = entree.assetId
		if type(asset) ~= "number" then
			table.insert(problemes, `zone « {zoneId} » : numéro d'asset illisible`)
		elseif asset <= 0 or asset >= LIMITE_ASSET or asset ~= math.floor(asset) then
			table.insert(problemes, `zone « {zoneId} » : numéro d'asset hors limites ({asset})`)
		end

		for _, espece in monstresDuBestiaire(zoneId) do
			if MonsterModelLoader.findMonsterNode(zoneId, espece.id) == nil then
				table.insert(problemes, `« {espece.id} » absent du GLB de la zone « {zoneId} »`)
			end
		end

		for _, nom in entree.monsters do
			local cle = cleMonstre(nom)
			if dejaVus[cle] ~= zoneId then
				table.insert(
					problemes,
					`nœud « {nom} » du GLB de « {zoneId} » absent du Bestiaire de cette zone`
				)
			end
		end
	end

	return { problems = problemes }
end

-- Une demande de modèle : clé de cache, nombre de joueurs, genre (« zone » ou « fichier ») et référence
-- (identifiant de zone, ou numéro d'asset du fichier découpé).
export type Demande = {
	cle: string,
	joueurs: number,
	genre: string,
	ref: string | number,
}

-- Clé de cache d'un GLB de zone (« zone:rives »), ou nil si la zone n'a pas de GLB.
function MonsterModelLoader.cleZone(zoneId: string): string?
	if ZONES[zoneId] == nil then
		return nil
	end
	return "zone:" .. zoneId
end

-- Clé de cache d'un fichier découpé de quadrupèdes (« fichier:77823517278881 »). Le format %.0f garde
-- les chiffres exacts d'un numéro d'asset, sans notation scientifique.
function MonsterModelLoader.cleFichier(assetId: number): string
	return string.format("fichier:%.0f", assetId)
end

-- Demandes de modèles à partir de ce que font les joueurs :
-- - activite.zones : zone -> nombre de joueurs qui s'y trouvent ;
-- - activite.especes : identifiant de monstre -> nombre de joueurs qui s'en approchent.
-- Un quadrupède demande le fichier découpé qui le contient, les autres demandent le GLB de leur zone.
-- Les signalements d'une même clé s'additionnent. Un nombre non positif, une zone ou un monstre inconnu sont
-- ignorés. Renvoie une liste triée par clé, pour que les journaux et les tests restent stables.
function MonsterModelLoader.demandes(activite: {
	zones: { [string]: number },
	especes: { [string]: number },
}): { Demande }
	local totaux: { [string]: Demande } = {}

	local function ajouter(cle: string, joueurs: number, genre: string, ref: string | number)
		-- Un nombre non fini ou non positif ne compte pour rien : il ne doit jamais déclencher de chargement.
		if type(joueurs) ~= "number" or not (joueurs > 0) or joueurs == math.huge then
			return
		end
		local existante = totaux[cle]
		if existante == nil then
			totaux[cle] = { cle = cle, joueurs = joueurs, genre = genre, ref = ref }
		else
			existante.joueurs += joueurs
		end
	end

	for zoneId, joueurs in activite.zones do
		local cle = MonsterModelLoader.cleZone(zoneId)
		if cle ~= nil then
			ajouter(cle, joueurs, "zone", zoneId)
		end
	end

	for monstreId, joueurs in activite.especes do
		local quadrupede = MonsterModelLoader.quadrupedFor(monstreId)
		if quadrupede ~= nil then
			ajouter(
				MonsterModelLoader.cleFichier(quadrupede.assetId),
				joueurs,
				"fichier",
				quadrupede.assetId
			)
		else
			local zoneId = MonsterModelLoader.zoneOf(monstreId)
			if zoneId ~= nil then
				local cle = MonsterModelLoader.cleZone(zoneId)
				if cle ~= nil then
					ajouter(cle, joueurs, "zone", zoneId)
				end
			end
		end
	end

	local liste: { Demande } = {}
	for _, demande in totaux do
		table.insert(liste, demande)
	end
	table.sort(liste, function(a: Demande, b: Demande): boolean
		return a.cle < b.cle
	end)
	return liste
end

return MonsterModelLoader
