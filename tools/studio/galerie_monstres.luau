--!strict
-- Galerie des monstres (document « PNJ et monstres », §2.3).
-- Script d'édition : à lancer en mode Édition (barre de commande ou execute_luau), jamais en Play.
-- Détruit puis recrée Workspace.Galerie_Monstres, centré en (30000, 5000, 0) : loin du jeu,
-- le streaming tient les joueurs à l'écart. Renvoie un compte rendu texte.
--
-- Cache de require : la barre de commande garde en mémoire les modules déjà chargés, donc une
-- source modifiée n'est pas relue. Chaque ModuleScript est donc chargé depuis un CLONE de son
-- dossier parent, rangé dans ServerStorage.GalerieTemp puis supprimé à la fin. On clone le dossier
-- et non le seul module, pour que les require entre frères restent valides dans le clone.
-- Limite : un require à chemin absolu (ReplicatedStorage.Shared...) pointe toujours vers
-- l'original, mis en cache.
--
-- Chemins attendus (le compte rendu signale ceux qui manquent) :
--   Shared.data.Bestiary            zones, espèces, boss
--   Shared.data.monstres.catalogue  { [id] = { morphotype, ... } }
--   Shared.logic.monstres.Apparence apply(modele, id)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local CENTRE = Vector3.new(30000, 5000, 0)
local NOM_GALERIE = "Galerie_Monstres"
local COLONNES = 6
local PAS_X = 36 -- une cellule : aperçu sur gris (gauche) et aperçu sur dalle de biome (droite)
local PAS_Z = 40 -- pas entre rangées
local HAUTEUR_TITRE = 10
local MARGE_GAUCHE = 14 -- place réservée au personnage de référence
local PAUSE_TOUS = 4 -- task.wait() tous les N monstres
local HAUTEUR_DALLE = 0.2
local GRIS_NEUTRE = Color3.fromRGB(140, 140, 140)
local COULEUR_SECOURS = Color3.fromRGB(160, 160, 160)

local ORDRE_MORPHOTYPES = {
	"Bipede",
	"BipedeBestial",
	"Quadrupede",
	"Hexapode",
	"Octopode",
	"Crustace",
	"Serpentiforme",
	"Amorphe",
	"Volant",
	"Flottant",
	"Massif",
}

-- Couleur de la dalle de biome par région (valeurs données par le créateur).
local COULEUR_BIOME: { [string]: { number } } = {
	rives = { 134, 190, 96 },
	champs_de_sel = { 134, 190, 96 },
	antique_couronne = { 134, 190, 96 },
	sylve_grise = { 112, 172, 90 },
	brume_noire = { 128, 114, 92 },
	col_noir = { 152, 150, 164 },
	sablerune = { 236, 218, 170 },
	cendres_vives = { 75, 72, 74 },
	couronne_blanche = { 238, 246, 255 },
}

type Entree = {
	id: string,
	nom: string,
	modele: string,
	zoneId: string,
	zoneNom: string,
	region: string,
	niveauMin: number,
	niveauMax: number,
	boss: boolean,
	morpho: string,
}

type Place = { entree: Entree, x: number, z: number }
type Point = { x: number, z: number }
type Titre = { nom: string, texte: string, x: number, z: number }

local function trouver(chemin: { string }): Instance?
	local noeud: Instance? = ReplicatedStorage
	for _, nom in chemin do
		if noeud == nil then
			return nil
		end
		noeud = noeud:FindFirstChild(nom)
	end
	return noeud
end

-- Charge un ModuleScript depuis un clone de son dossier parent. Renvoie (ok, valeur ou message).
local function chargerFrais(module: Instance, poubelle: Folder): (boolean, any)
	local dossier = module.Parent
	if dossier == nil then
		return false, "pas de dossier parent"
	end
	local copieDossier = dossier:Clone()
	if copieDossier == nil then
		return false, "dossier non clonable"
	end
	copieDossier.Parent = poubelle
	local copie = copieDossier:FindFirstChild(module.Name)
	if copie == nil or not copie:IsA("ModuleScript") then
		return false, "clone introuvable"
	end
	local ok, valeur = pcall(require, copie)
	if not ok then
		return false, tostring(valeur)
	end
	return true, valeur
end

local function ancrerTout(modele: Model)
	for _, piece in modele:GetDescendants() do
		if piece:IsA("BasePart") then
			piece.Anchored = true
			piece.CanCollide = false
		end
	end
end

-- Pose le modèle pour que le bas de sa boîte englobante soit au point `sol`.
local function poserSurSol(modele: Model, sol: Vector3)
	local cadre, taille = modele:GetBoundingBox()
	modele:TranslateBy(sol + Vector3.new(0, taille.Y / 2, 0) - cadre.Position)
end

local function etiquette(
	adornee: BasePart,
	texte: string,
	largeur: number,
	hauteur: number,
	decalage: number
)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Etiquette"
	bb.Size = UDim2.fromOffset(largeur, hauteur)
	bb.StudsOffset = Vector3.new(0, decalage, 0)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Font = Enum.Font.GothamBold
	label.Text = texte
	label.Parent = bb
	bb.Adornee = adornee
	bb.Parent = adornee
end

-- Personnage de référence : silhouette simple d'environ 5 studs, posé sur `base`.
local function creerHumain(base: Vector3, parent: Folder)
	local modele = Instance.new("Model")
	modele.Name = "Humain_Reference"
	local morceaux: { { nom: string, taille: Vector3, decalage: Vector3, boule: boolean } } = {
		{
			nom = "Jambe_G",
			taille = Vector3.new(0.8, 2, 0.8),
			decalage = Vector3.new(-0.5, 1, 0),
			boule = false,
		},
		{
			nom = "Jambe_D",
			taille = Vector3.new(0.8, 2, 0.8),
			decalage = Vector3.new(0.5, 1, 0),
			boule = false,
		},
		{
			nom = "Torse",
			taille = Vector3.new(2, 2, 1),
			decalage = Vector3.new(0, 3, 0),
			boule = false,
		},
		{
			nom = "Bras_G",
			taille = Vector3.new(0.6, 2, 0.6),
			decalage = Vector3.new(-1.4, 3, 0),
			boule = false,
		},
		{
			nom = "Bras_D",
			taille = Vector3.new(0.6, 2, 0.6),
			decalage = Vector3.new(1.4, 3, 0),
			boule = false,
		},
		{
			nom = "Tete",
			taille = Vector3.new(1.2, 1.2, 1.2),
			decalage = Vector3.new(0, 4.6, 0),
			boule = true,
		},
	}
	for _, morceau in morceaux do
		local piece = Instance.new("Part")
		piece.Name = morceau.nom
		piece.Size = morceau.taille
		piece.CFrame = CFrame.new(base + morceau.decalage)
		piece.Color = Color3.fromRGB(163, 162, 165)
		piece.Material = Enum.Material.SmoothPlastic
		piece.Anchored = true
		piece.CanCollide = false
		if morceau.boule then
			piece.Shape = Enum.PartType.Ball
		end
		piece.Parent = modele
	end
	modele.Parent = parent
end

local function executer(): string
	local erreurs: { string } = {}
	local manquants: { string } = {}
	local parMorphotype: { [string]: number } = {}
	local zonesVues: { [string]: boolean } = {}
	local nbPlaces = 0
	local nbBoss = 0

	local function erreur(message: string)
		if table.find(erreurs, message) == nil then
			table.insert(erreurs, message)
		end
	end

	-- Dossier temporaire des clones de modules, supprimé à la fin.
	local ancienTemp = ServerStorage:FindFirstChild("GalerieTemp")
	if ancienTemp then
		ancienTemp:Destroy()
	end
	local dossierTemp = Instance.new("Folder")
	dossierTemp.Name = "GalerieTemp"
	dossierTemp.Parent = ServerStorage

	local function charger(chemin: { string }, nom: string): any
		local module = trouver(chemin)
		if module == nil or not module:IsA("ModuleScript") then
			erreur("module absent : " .. nom)
			return nil
		end
		local ok, valeur = chargerFrais(module, dossierTemp)
		if not ok then
			erreur(nom .. " : " .. tostring(valeur))
			return nil
		end
		return valeur
	end

	local Bestiaire: any = charger({ "Shared", "data", "Bestiary" }, "Bestiary")
	local catalogue: any = charger({ "Shared", "data", "monstres", "catalogue" }, "catalogue")
	local Apparence: any = charger({ "Shared", "logic", "monstres", "Apparence" }, "Apparence")

	if Bestiaire == nil then
		dossierTemp:Destroy()
		return "Galerie_Monstres non créée : Bestiary introuvable.\nErreurs :\n- "
			.. table.concat(erreurs, "\n- ")
	end

	local dossierModeles = ReplicatedStorage:FindFirstChild("MonsterVisuals")
	if dossierModeles == nil then
		erreur("ReplicatedStorage.MonsterVisuals absent : aucun monstre posé")
	end

	local function morphotypeDe(id: string): string
		if catalogue == nil then
			return "Inconnu"
		end
		local fiche = catalogue[id]
		if fiche == nil or type(fiche.morphotype) ~= "string" then
			return "Inconnu"
		end
		return fiche.morphotype
	end

	local function modeleDe(e: Entree): Model?
		if dossierModeles == nil then
			return nil
		end
		local trouve = dossierModeles:FindFirstChild(e.id)
			or dossierModeles:FindFirstChild(e.modele)
		if trouve ~= nil and trouve:IsA("Model") then
			return trouve
		end
		return nil
	end

	local function appliquer(modele: Model, id: string)
		if Apparence == nil then
			return
		end
		if type(Apparence.apply) ~= "function" then
			erreur("Apparence.apply absent")
			return
		end
		local ok, err = pcall(Apparence.apply, modele, id)
		if not ok then
			erreur(id .. " : apparence : " .. tostring(err))
		end
	end

	-- Liste des entrées, dans l'ordre du bestiaire (zone, puis espèces, puis boss).
	local entrees: { Entree } = {}
	for _, zone in Bestiaire.zones do
		for _, categorie in { "species", "bosses" } do
			local liste = zone[categorie]
			if liste ~= nil then
				for _, espece in liste do
					table.insert(entrees, {
						id = espece.id,
						nom = espece.name or espece.id,
						modele = espece.model or espece.id,
						zoneId = zone.id,
						zoneNom = zone.name,
						region = zone.region,
						niveauMin = zone.minLevel,
						niveauMax = zone.maxLevel,
						boss = categorie == "bosses",
						morpho = morphotypeDe(espece.id),
					})
				end
			end
		end
	end

	-- Regroupement par morphotype, puis ordre d'affichage.
	local groupes: { [string]: { Entree } } = {}
	local presents: { [string]: boolean } = {}
	for _, e in entrees do
		presents[e.morpho] = true
		groupes[e.morpho] = groupes[e.morpho] or {}
		table.insert(groupes[e.morpho], e)
	end
	local ordre: { string } = {}
	for _, m in ORDRE_MORPHOTYPES do
		if presents[m] then
			table.insert(ordre, m)
		end
	end
	for m in presents do
		if m ~= "Inconnu" and table.find(ordre, m) == nil then
			table.insert(ordre, m)
		end
	end
	if presents["Inconnu"] then
		table.insert(ordre, "Inconnu")
	end

	-- Plan de disposition, en coordonnées relatives (x = 0 au bord gauche de la galerie).
	local places: { Place } = {}
	local titres: { Titre } = {}
	local humains: { Point } = {}
	local curseur = 0
	local colonneCentre = MARGE_GAUCHE + (COLONNES * PAS_X) / 2
	for _, morpho in ordre do
		local liste = groupes[morpho]
		table.insert(titres, {
			nom = "Titre_" .. morpho,
			texte = "Morphotype : " .. morpho .. " (" .. #liste .. ")",
			x = colonneCentre,
			z = curseur,
		})
		curseur += HAUTEUR_TITRE
		table.insert(humains, { x = MARGE_GAUCHE / 2, z = curseur + PAS_Z / 2 })
		local i = 1
		while i <= #liste do
			local zoneId = liste[i].zoneId
			local debut = i
			while i <= #liste and liste[i].zoneId == zoneId do
				i += 1
			end
			local nombre = i - debut
			local premier = liste[debut]
			table.insert(titres, {
				nom = "Region_" .. morpho .. "_" .. zoneId,
				texte = premier.zoneNom
					.. " (niv. "
					.. premier.niveauMin
					.. "-"
					.. premier.niveauMax
					.. ")",
				x = colonneCentre,
				z = curseur,
			})
			for k = 0, nombre - 1 do
				local col = k % COLONNES
				local rang = (k - col) / COLONNES
				table.insert(places, {
					entree = liste[debut + k],
					x = MARGE_GAUCHE + col * PAS_X,
					z = curseur + rang * PAS_Z + PAS_Z / 2,
				})
			end
			curseur += math.ceil(nombre / COLONNES) * PAS_Z
		end
		curseur += PAS_Z / 2
	end

	local largeur = MARGE_GAUCHE + COLONNES * PAS_X
	local profondeur = math.max(curseur, PAS_Z)
	local origine = CENTRE - Vector3.new(largeur / 2, 0, profondeur / 2)
	local function versMonde(x: number, z: number): Vector3
		return Vector3.new(origine.X + x, CENTRE.Y, origine.Z + z)
	end

	-- Galerie : on détruit l'ancienne, puis on recrée le dossier et ses sous-dossiers.
	local ancienne = Workspace:FindFirstChild(NOM_GALERIE)
	if ancienne then
		ancienne:Destroy()
	end
	local galerie = Instance.new("Folder")
	galerie.Name = NOM_GALERIE
	galerie.Parent = Workspace
	local function sousDossier(nom: string): Folder
		local dossier = Instance.new("Folder")
		dossier.Name = nom
		dossier.Parent = galerie
		return dossier
	end
	local dossierAncres = sousDossier("Ancres")
	local dossierFixes = sousDossier("Apercus_Biome")
	local dossierDalles = sousDossier("Dalles")
	local dossierTitres = sousDossier("Titres")
	local dossierHumains = sousDossier("Humains")

	local sol = Instance.new("Part")
	sol.Name = "Sol_Neutre"
	sol.Size = Vector3.new(largeur + 20, 1, profondeur + 20)
	sol.CFrame = CFrame.new(CENTRE.X, CENTRE.Y - 0.5, CENTRE.Z)
	sol.Anchored = true
	sol.CanCollide = true
	sol.Material = Enum.Material.Concrete
	sol.Color = GRIS_NEUTRE
	sol.Parent = galerie

	for _, point in humains do
		creerHumain(versMonde(point.x, point.z), dossierHumains)
	end

	for _, titre in titres do
		local support = Instance.new("Part")
		support.Name = titre.nom
		support.Size = Vector3.new(1, 1, 1)
		support.Transparency = 1
		support.Anchored = true
		support.CanCollide = false
		support.CanQuery = false
		support.CFrame = CFrame.new(versMonde(titre.x, titre.z) + Vector3.new(0, 3, 0))
		support.Parent = dossierTitres
		etiquette(support, titre.texte, 700, 60, 2)
	end

	local function placer(place: Place)
		local e = place.entree
		local modele = modeleDe(e)
		if modele == nil then
			table.insert(manquants, e.id)
			return
		end
		local centreA = versMonde(place.x + PAS_X * 0.25, place.z)
		local centreB = versMonde(place.x + PAS_X * 0.75, place.z)

		-- Aperçu A : sur le gris neutre, animé par la boucle de démo (Ancre).
		local apercu = modele:Clone()
		if apercu == nil or not apercu:IsA("Model") then
			erreur(e.id .. " : clone impossible")
			return
		end
		apercu.Name = "Apercu"
		appliquer(apercu, e.id)
		poserSurSol(apercu, centreA)
		ancrerTout(apercu)
		local _, taille = apercu:GetBoundingBox()

		local ancre = Instance.new("Part")
		ancre.Name = "Ancre_" .. e.id
		ancre.Size =
			Vector3.new(math.max(taille.X, 0.5), math.max(taille.Y, 0.5), math.max(taille.Z, 0.5))
		ancre.CFrame = CFrame.new(centreA + Vector3.new(0, taille.Y / 2, 0))
		ancre.Transparency = 1
		ancre.Anchored = true
		ancre.CanCollide = false
		ancre.CanQuery = false
		ancre.CanTouch = false
		ancre:SetAttribute("Species", e.id)
		ancre:SetAttribute("Demo", true)
		ancre:SetAttribute("AnimState", "idle")
		apercu.Parent = ancre
		ancre.Parent = dossierAncres

		local texte = e.nom .. "\nNiv. " .. e.niveauMin .. "-" .. e.niveauMax .. " - " .. e.morpho
		if e.boss then
			texte = texte .. "\nBOSS"
		end
		etiquette(ancre, texte, 260, 90, taille.Y / 2 + 3)

		-- Aperçu B : fixe, sur une dalle de la couleur du biome de la région.
		local rgb = COULEUR_BIOME[e.region]
		local couleur = COULEUR_SECOURS
		if rgb == nil then
			erreur("région sans couleur de biome : " .. e.region)
		else
			couleur = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
		end
		local dalle = Instance.new("Part")
		dalle.Name = "Dalle_" .. e.id
		dalle.Size = Vector3.new(PAS_X / 2 - 2, HAUTEUR_DALLE, PAS_X / 2 - 2)
		dalle.CFrame = CFrame.new(centreB + Vector3.new(0, HAUTEUR_DALLE / 2, 0))
		dalle.Anchored = true
		dalle.CanCollide = true
		dalle.Material = Enum.Material.Concrete
		dalle.Color = couleur
		dalle.Parent = dossierDalles

		local fixe = modele:Clone()
		if fixe ~= nil and fixe:IsA("Model") then
			fixe.Name = "ApercuFixe_" .. e.id
			appliquer(fixe, e.id)
			poserSurSol(fixe, centreB + Vector3.new(0, HAUTEUR_DALLE, 0))
			ancrerTout(fixe)
			fixe.Parent = dossierFixes
		else
			erreur(e.id .. " : aperçu fixe impossible")
		end

		parMorphotype[e.morpho] = (parMorphotype[e.morpho] or 0) + 1
		zonesVues[e.zoneId] = true
		nbPlaces += 1
		if e.boss then
			nbBoss += 1
		end
	end

	local compteur = 0
	for _, place in places do
		compteur += 1
		placer(place)
		if compteur % PAUSE_TOUS == 0 then
			task.wait()
		end
	end

	dossierTemp:Destroy()

	local nbRegions = 0
	for _ in zonesVues do
		nbRegions = nbRegions + 1
	end
	local lignes = {
		"Galerie_Monstres : "
			.. nbPlaces
			.. " monstres posés (dont "
			.. nbBoss
			.. " boss), "
			.. #ordre
			.. " morphotype(s), "
			.. nbRegions
			.. " région(s).",
		"Par morphotype :",
	}
	for _, m in ordre do
		table.insert(lignes, "  - " .. m .. " : " .. (parMorphotype[m] or 0))
	end
	local listeManquants = "aucun"
	if #manquants > 0 then
		listeManquants = table.concat(manquants, ", ")
	end
	table.insert(lignes, "Modèles manquants (MonsterVisuals) : " .. listeManquants)
	table.insert(lignes, "Erreurs :")
	if #erreurs == 0 then
		table.insert(lignes, "  aucune")
	else
		for _, message in erreurs do
			table.insert(lignes, "  - " .. message)
		end
	end
	return table.concat(lignes, "\n")
end

local rapport = executer()
print(rapport)
return rapport
