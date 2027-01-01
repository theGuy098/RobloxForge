--!strict
-- Métiers et titres devant un prénom, et titres des quêtes d'habitants. Les noms propres ne changent jamais.

local TITRES: { [string]: string } = {}
local function ajouter(liste: string)
	for francais, anglais in string.gmatch(liste, "%s*([^=|]+)=([^|]+)|") do
		TITRES[francais :: string] = anglais :: string
	end
end
ajouter(
	[[Meunière=Miller|Meunier=Miller|Sergent=Sergeant|Colporteur=Peddler|Colporteuse=Peddler|Charretière=Carter|
Bûcheron=Woodcutter|Chasseuse=Hunter|Chasseur=Hunter|Fourreur=Furrier|Fourreuse=Furrier|Guide=Guide|Mère=Mother|
Apothicaire=Apothecary|Marchand=Merchant|Marchande=Merchant|Perchiste=Poler|Fondeuse=Smelter|Chef de fosse=Pit Boss|
Intendante=Steward|Intendant=Steward|Muletier=Muleteer|Grande Archiviste=Grand Archivist|
Haut Enclumier=High Anvilmaster|Maître des Halles=Master of the Halls|Maîtresse de poste=Postmistress|
Archiviste=Archivist|Négociant=Trader|Épicière=Grocer|Épicier=Grocer|Caravanier=Caravaneer|Cendrier=Ash Burner|
Forge-maître=Forgemaster|Revendeuse=Reseller|Convoyeur=Convoy Master|Guérisseuse=Healer|Guérisseur=Healer|
Maréchale=Farrier|Cantinier=Canteen Keeper|Traîneau=Sled Driver|Saunier=Salter|Cantonnière=Road Mender|
Postillon=Postilion|Lavandière=Washerwoman|Lavandier=Washer|Passeur d'eau=Ferryman|Boutiquière=Shopkeeper|
Cocher=Coachman|Veilleur=Watchman|Veilleuse=Watchwoman|Pisteuse=Tracker|Herboriste=Herbalist|Éclaireur=Scout|
Pêcheur=Fisher|Pêcheuse=Fisher|Batelière=Boatwoman|Vivandier=Sutler|Rameur=Rower|Forgeron=Smith|Maître=Master|
Artisane=Artisan|Artisan=Artisan|Greffier=Clerk|Greffière=Clerk|Capitaine=Captain|Bibliothécaire=Librarian|
Boulanger=Baker|Boulangère=Baker|Tisserande=Weaver|Tisserand=Weaver|Drapière=Draper|Drapier=Draper|Garde=Guard|
Potier=Potter|Potière=Potter|Couturière=Seamstress|Couturier=Tailor|Cordonnier=Cobbler|Cordonnière=Cobbler|
Chandelier=Chandler|Chandelière=Chandler|Veilleur de nuit=Night Watchman|Veilleuse de nuit=Night Watchwoman|
Palefrenier=Stablehand|Palefrenière=Stablehand|Docker=Docker|Poissonnier=Fishmonger|Poissonnière=Fishmonger|
Scribe=Scribe|Contremaître=Foreman|Contremaîtresse=Forewoman|Charpentière=Carpenter|Charpentier=Carpenter|
Paysan=Farmer|Paysanne=Farmer|Berger=Shepherd|Bergère=Shepherdess|Aubergiste=Innkeeper|Quincaillier=Ironmonger|
Quincaillière=Ironmonger|Sentinelle=Sentry|Cartographe=Mapmaker|Porteur d'eau=Water Carrier|
Porteuse d'eau=Water Carrier|Allumeur de lanternes=Lamplighter|Allumeuse de lanternes=Lamplighter|Maçon=Mason|
Maçonne=Mason|Conteuse=Storyteller|Conteur=Storyteller|Jardinier=Gardener|Jardinière=Gardener|Tonnelier=Cooper|
Tonnelière=Cooper|Ramoneur=Chimney Sweep|Ramoneuse=Chimney Sweep|Vannier=Basket Weaver|Vannière=Basket Weaver|
Fossoyeur=Gravedigger|Fossoyeuse=Gravedigger|Crieur public=Town Crier|Crieuse publique=Town Crier|Doyenne=Elder|]]
)
-- Rôles seuls (jamais devant un prénom).
local ROLES = {
	["Enfant"] = "Child",
	habitant = "villager",
	Habitante = "Villager",
	Habitant = "Villager",
	donneur = "quest giver",
	marchand = "merchant",
	passeur = "ferryman",
	["Maître de guilde"] = "Guild Master",
	["Greffier des Halles"] = "Clerk of the Halls",
	["Greffière des Halles"] = "Clerk of the Halls",
	["Capitaine des Passeurs"] = "Captain of the Ferrymen",
	["Tilda la Pêcheuse"] = "Tilda the Fisher",
	["Roulotte de Tam"] = "Tam's Wagon",
	["Veilleur d'Aube"] = "Dawn Watchman",
	["Apprentie boulangère"] = "Apprentice Baker",
	["Apprenti charpentier"] = "Apprentice Carpenter",
	["Éleveur"] = "Breeder",
	["Garçon d'auberge"] = "Inn Boy",
	["Ménestrel"] = "Minstrel",
	["Fromager"] = "Cheesemaker",
	["Maraîcher"] = "Market Gardener",
	["Fermière"] = "Farmer",
	["Bouvier"] = "Drover",
	["Messager"] = "Messenger",
	["Maître d'école"] = "Schoolmaster",
	["Veuve"] = "Widow",
	["Vieux soldat"] = "Old Soldier",
	["Sage-femme"] = "Midwife",
	["Tanneur"] = "Tanner",
	["Puisatier"] = "Well Digger",
}

-- Quêtes d'habitants : « <motif> : <cible> » et « <bien> pour <ville> ».
local MOTIFS = {
	["Nuisance"] = "Nuisance",
	["Nettoyage"] = "Cleanup",
	["Traque"] = "Tracking",
	["Battue"] = "Beat Hunt",
	["Tour de chasse"] = "Hunting Round",
	["Prime de chasse"] = "Bounty",
	["Retour de chasse"] = "After the Hunt",
	["Chemin à dégager"] = "Clear the Path",
	["Alerte aux abords"] = "Trouble Nearby",
	["Passage dangereux"] = "Dangerous Crossing",
	["Mauvaise rencontre"] = "Bad Encounter",
	["Ronde des fossés"] = "Ditch Patrol",
}
local BIENS = {
	["Du fer"] = "Iron",
	["Du bois"] = "Wood",
	["Des herbes"] = "Herbs",
	["Des planches"] = "Planks",
	["Des lingots"] = "Ingots",
	["Des vivres"] = "Supplies",
}
local ENTIERS = {
	["Un message du tribunal"] = "A message from the court",
	["Des vivres pour la garde"] = "Supplies for the guard",
	["Une commande prête"] = "An order ready",
	["Un outil prêté"] = "A borrowed tool",
	["Une dette à régler"] = "A debt to settle",
	["Un souvenir de famille"] = "A family keepsake",
	["Un remède attendu"] = "A remedy awaited",
	["Un cadeau d'anniversaire"] = "A birthday present",
	["Un pli à porter"] = "A letter to deliver",
	["Un colis fragile"] = "A fragile parcel",
	["Des nouvelles à donner"] = "News to pass on",
	["Une lettre de noces"] = "A wedding letter",
}

-- `autre` traduit la cible d'une quête (un monstre).
local function traduire(francais: string, autre: (string) -> string?): string?
	local exact = ENTIERS[francais] or ROLES[francais] or TITRES[francais]
	if exact then
		return exact
	end
	local motif, cible = string.match(francais, "^(.-) : (.+)$")
	if motif and MOTIFS[motif] then
		local anglais = autre(cible :: string)
		return if anglais then `{MOTIFS[motif]}: {anglais}` else nil
	end
	local bien, ville = string.match(francais, "^(D%a+ %S+) pour (%u.+)$")
	if bien and BIENS[bien] then
		return `{BIENS[bien]} for {ville}`
	end
	-- Le plus long titre qui précède un nom propre (« Veilleur de nuit Aubin »).
	local meilleur: string? = nil
	for titre in TITRES do
		local suite = string.sub(francais, #titre + 2)
		if
			string.sub(francais, 1, #titre + 1) == titre .. " "
			and string.match(suite, "^%u")
			and (meilleur == nil or #titre > #meilleur)
		then
			meilleur = titre
		end
	end
	if meilleur then
		return `{TITRES[meilleur]} {string.sub(francais, #meilleur + 2)}`
	end
	return nil
end

return { traduire = traduire }
