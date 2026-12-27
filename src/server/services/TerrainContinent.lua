--!strict
-- Terrain du continent, écrit autour des joueurs. Les zones sculptées (Val d'Aube, villes, couloirs des routes) sont
-- déjà dans la place : elles ne sont ni écrites ni effacées. Le reste vient de la carte dessinée, morceau par morceau,
-- dans un temps borné à chaque image ; un morceau que plus personne n'approche est retiré.
-- Le calcul est pur (TerrainContinentFile, TerrainContinentMorceau) ; ce service tient l'horloge et écrit.
-- Avant tout voyage (passeur, carte, réapparition) : `preparer(x, z)` attend que le sol existe.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarteRelief = require(Shared.logic.CarteRelief)
local CarteSols = require(Shared.logic.CarteSols)
local Data = require(Shared.data.TerrainContinentData) :: any
local File = require(Shared.logic.TerrainContinentFile)
local Morceau = require(Shared.logic.TerrainContinentMorceau)

local TERRAIN = Workspace.Terrain
-- Un personnage sans sol est tenu sur place : attributs posés sur sa racine.
local TENU = "TerrainContinentTenu"
local ECRIT = "TerrainEcrit" -- attribut du terrain : morceaux déjà dans la place
local ENTREE_MARGE = 6 -- hauteur ajoutée quand un joueur est reposé sur un sol écrit sous lui (studs)
local SOUS_LE_SOL = 12 -- plus bas que le sol d'autant : le joueur est tombé avant l'écriture (studs)

local ALTITUDE_MIN, ALTITUDE_MAX = -2000, 20000 -- hors de là, la position d'un joueur n'est pas croyable (studs)

type Ouvrage = {
	i: number,
	k: number,
	rects: { File.Rect },
	rang: number,
	chantier: Morceau.Chantier?,
	debut: number,
}

export type Mesures = {
	morceaux: number, -- écrits depuis le départ
	retires: number,
	presents: number,
	attente: number, -- morceaux demandés, pas encore écrits
	rayon: number, -- portée écrite en ce moment (studs)
	calculMs: number, -- coût moyen d'un morceau
	ecritureMs: number, -- dont l'appel à WriteVoxelChannels
	pireImageMs: number, -- plus longue image de travail
	refus: number, -- positions impossibles ramenées au dernier point sûr
	retards: number, -- fois où un joueur est arrivé avant son sol
}

local TerrainContinent = {}

local connection: RBXScriptConnection? = nil
local file: File.File? = nil
local lecteur: any = nil
local outils: Morceau.Outils? = nil
-- Demandes de chaque joueur, de la plus urgente à la moins urgente, refaites à tour de rôle : classer cinquante joueurs
-- d'un coup prendrait plus d'une image. `voyages` : endroits à préparer, toujours servis d'abord.
type Suite = { liste: { File.Demande }, rang: number }
local suites: { [Player]: Suite } = {}
local voyages: Suite = { liste = {}, rang = 1 }
local tour = 0
local arriere = 0 -- joueurs qui attendent leur classement
local ouvrage: Ouvrage? = nil
local interets: { File.Interet } = {}
local depuisPlan = math.huge
local moyenne = 0.03 -- secondes par morceau, affinée en marche
local mesures: Mesures = {
	morceaux = 0,
	retires = 0,
	presents = 0,
	attente = 0,
	rayon = 0,
	calculMs = 0,
	ecritureMs = 0,
	pireImageMs = 0,
	refus = 0,
	retards = 0,
}
-- Dernier endroit où chaque joueur avait un sol sous lui.
local surs: { [Player]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
local ecritureTotale, calculTotal = 0, 0

local function racine(player: Player): BasePart?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root else nil
end

-- Position utilisable d'un joueur, ou nil. Le client commande la physique de son personnage : tout peut arriver ici.
local function croyable(root: BasePart): boolean
	local p = root.Position
	return File.plausible(Data, p.X, p.Z) and p.Y > ALTITUDE_MIN and p.Y < ALTITUDE_MAX
end

local function etat(player: Player): File.Joueur?
	local root = racine(player)
	if not root or not croyable(root) then
		return nil
	end
	local p, v = root.Position, root.AssemblyLinearVelocity
	return { x = p.X, z = p.Z, vx = v.X, vz = v.Z }
end

local function positions(): { File.Joueur }
	local liste: { File.Joueur } = {}
	for _, player in Players:GetPlayers() do
		local joueur = etat(player)
		if joueur then
			table.insert(liste, joueur)
		end
	end
	return liste
end

local function tete(suite: Suite): File.Demande?
	local f = file :: File.File
	local demande = suite.liste[suite.rang]
	while demande and f.charges[File.cle(demande.i, demande.k)] do
		suite.rang += 1
		demande = suite.liste[suite.rang]
	end
	return demande
end

-- La demande la plus urgente de toutes, retirée de sa suite.
local function prendre(): File.Demande?
	local demande, suite = tete(voyages), voyages
	if not demande then
		for _, autre in suites do
			local candidate = tete(autre)
			if candidate and (not demande or candidate.cout < demande.cout) then
				demande, suite = candidate, autre
			end
		end
	end
	if demande then
		suite.rang += 1
	end
	return demande
end

local function enAttente(): number
	local total = math.max(#voyages.liste - voyages.rang + 1, 0)
	for _, suite in suites do
		total += math.max(#suite.liste - suite.rang + 1, 0)
	end
	return total
end

local function ecrire(r: Morceau.Resultat)
	if r.largeur == 0 or r.profondeur == 0 then
		return
	end
	local voxel = Data.voxel
	TERRAIN:WriteVoxelChannels(
		Region3.new(
			Vector3.new(r.x0, r.y0, r.z0),
			Vector3.new(
				r.x0 + r.largeur * voxel,
				r.y0 + r.hauteur * voxel,
				r.z0 + r.profondeur * voxel
			)
		),
		voxel,
		{
			SolidMaterial = r.matieres,
			SolidOccupancy = r.solides,
			LiquidOccupancy = r.liquides,
		}
	)
end

-- Efface un morceau par ses seules parties : une zone sculptée voisine n'est jamais touchée.
local function effacer(i: number, k: number)
	for _, rect in File.parties(Data, i, k) do
		TERRAIN:FillBlock(
			CFrame.new(
				(rect.x0 + rect.x1) / 2,
				(Data.fond + Data.sommet) / 2,
				(rect.z0 + rect.z1) / 2
			),
			Vector3.new(rect.x1 - rect.x0, Data.sommet - Data.fond, rect.z1 - rect.z0),
			Enum.Material.Air
		)
	end
	mesures.retires += 1
end

-- Un pas de travail : une rangée calculée, ou un morceau écrit. Faux quand il n'y a plus rien à faire.
local function avancer(maintenant: number): boolean
	local f, o = file :: File.File, ouvrage
	if not o then
		local demande = prendre()
		if not demande then
			return false
		end
		ouvrage = {
			i = demande.i,
			k = demande.k,
			rects = File.parties(Data, demande.i, demande.k),
			rang = 1,
			chantier = nil,
			debut = 0,
		}
		return true
	end
	local rect = o.rects[o.rang]
	if not rect then
		File.poser(f, o.i, o.k, maintenant)
		mesures.morceaux += 1
		moyenne += (o.debut - moyenne) * 0.1
		ouvrage = nil
		return true
	end
	local clock = os.clock()
	local chantier = o.chantier or Morceau.ouvrir(outils :: Morceau.Outils, rect)
	o.chantier = chantier
	if Morceau.avancer(chantier) then
		local avant = os.clock()
		ecrire(chantier.resultat)
		ecritureTotale += os.clock() - avant
		o.chantier = nil
		o.rang += 1
	end
	local duree = os.clock() - clock
	calculTotal += duree
	o.debut += duree
	return true
end

-- Dernier filet : un joueur dont le sol n'existe pas encore est tenu sur place, puis reposé dessus.
local function tenir()
	local f = file :: File.File
	for _, player in Players:GetPlayers() do
		local root = racine(player)
		if not root then
			continue
		end
		if not croyable(root) then
			local retour = surs[player] or CFrame.new(Data.repli.x, Data.repli.y, Data.repli.z)
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero;
			(root.Parent :: Model):PivotTo(retour)
			mesures.refus += 1
			continue
		end
		local p = root.Position
		local pret = File.pret(f, p.X, p.Z, 8)
		if not pret and not root.Anchored then
			root:SetAttribute(TENU, true)
			root.Anchored = true
			mesures.retards += 1
		elseif pret and root:GetAttribute(TENU) then
			local sol = lecteur.height(p.X, p.Z)
			if p.Y < sol - SOUS_LE_SOL or p.Y < sol + ENTREE_MARGE / 2 then
				(root.Parent :: Model):PivotTo(
					root.CFrame.Rotation + Vector3.new(p.X, sol + ENTREE_MARGE, p.Z)
				)
			end
			root.AssemblyLinearVelocity = Vector3.zero
			root:SetAttribute(TENU, nil)
			root.Anchored = false
		elseif pret then
			surs[player] = CFrame.new(p)
		end
	end
end

local function planifier(maintenant: number)
	local f = file :: File.File
	local joueurs = positions()
	voyages = { liste = File.classer(f, {}, interets, maintenant), rang = 1 }
	for player in suites do
		if player.Parent ~= Players then
			suites[player] = nil
		end
	end
	arriere = math.max(#Players:GetPlayers(), 1)
	local reste = if ouvrage then 1 else 0
	-- Part de temps réellement disponible par seconde, à soixante images.
	File.ajuster(f, (enAttente() + reste) * moyenne / (Data.budget * 60))
	local retraits = File.perimes(f, joueurs, interets, maintenant)
	for index, morceau in retraits do
		if index > Data.retraitsParPlan then
			break
		end
		effacer(morceau.i, morceau.k)
		File.oter(f, morceau.i, morceau.k)
	end
end

-- Reclasse les demandes d'un joueur, chacun son tour.
local function classerSuivant(maintenant: number)
	local liste = Players:GetPlayers()
	arriere -= 1
	tour = tour % math.max(#liste, 1) + 1
	local player = liste[tour]
	local joueur = if player then etat(player) else nil
	if joueur then
		suites[player] =
			{ liste = File.classer(file :: File.File, { joueur }, {}, maintenant), rang = 1 }
	elseif player then
		suites[player] = nil
	end
end

local function battre(dt: number)
	local maintenant = os.clock()
	depuisPlan += dt
	if depuisPlan >= Data.replanifier then
		depuisPlan = 0
		planifier(maintenant)
	end
	tenir()
	local budget = if #interets > 0
		then Data.budgetPasseur
		elseif dt > Data.imageTendue then Data.budgetTendu
		else Data.budget
	local fin = maintenant + budget
	-- Assez de joueurs par image pour en faire le tour entre deux plans, au plus la moitié du temps permis.
	local quota = math.ceil(#Players:GetPlayers() * dt / Data.replanifier)
	while arriere > 0 and quota > 0 and os.clock() < maintenant + budget / 2 do
		quota -= 1
		classerSuivant(maintenant)
	end
	while os.clock() < fin do
		if not avancer(maintenant) then
			break
		end
	end
	mesures.pireImageMs = math.max(mesures.pireImageMs, (os.clock() - maintenant) * 1000)
end

function TerrainContinent.start()
	if connection then
		return
	end
	lecteur = CarteRelief.new(require(Shared.data.carte) :: any)
	local matieres = setmetatable({}, {
		__index = function(_, nom: string)
			return (Enum.Material :: any)[nom]
		end,
	})
	outils = {
		lecteur = lecteur,
		sols = CarteSols :: any,
		matieres = matieres :: any,
		air = Enum.Material.Air,
		voxel = Data.voxel,
		epaisseur = Data.epaisseur,
		vides = Data.vides,
	} :: Morceau.Outils
	-- Villes et couloirs sculptés dans Studio : tools/studio/ecrire_terrain.luau les inscrit sur le terrain lui-même.
	local reglages: any = table.clone(Data)
	local ecrit = TERRAIN:GetAttribute(ECRIT)
	if type(ecrit) == "string" then
		reglages.couloirs = `{reglages.couloirs};{ecrit}`
	end
	file = File.new(reglages)
	depuisPlan = math.huge
	connection = RunService.Heartbeat:Connect(battre)
end

function TerrainContinent.stop()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	for _, player in Players:GetPlayers() do
		local root = racine(player)
		if root and root:GetAttribute(TENU) then
			root:SetAttribute(TENU, nil)
			root.Anchored = false
		end
	end
	suites, voyages, ouvrage, file = {}, { liste = {}, rang = 1 }, nil, nil
	table.clear(interets)
end

function TerrainContinent.actif(): boolean
	return connection ~= nil
end

-- Attend que le sol existe autour de (x, z), avant d'y déplacer un joueur. Vrai si tout est prêt ; faux si le délai
-- est passé : l'appelant ne déplace alors personne. Sans service démarré, seules les zones sculptées comptent.
function TerrainContinent.preparer(x: number, z: number): boolean
	local f = file
	if not connection or not f then
		return true
	end
	if not File.plausible(Data, x, z) then
		return false
	end
	if File.pret(f, x, z, Data.passeurRayon) then
		return true
	end
	local interet = { x = x, z = z, rayon = Data.passeurRayon }
	table.insert(interets, interet)
	depuisPlan = math.huge
	local limite = os.clock() + Data.passeurDelai
	while not File.pret(f, x, z, Data.passeurRayon) and os.clock() < limite and connection do
		task.wait()
	end
	-- Gardé quelques secondes : le voyageur n'est pas encore là, le retrait ne doit pas passer avant lui.
	task.delay(Data.passeurDelai, function()
		local index = table.find(interets, interet)
		if index then
			table.remove(interets, index)
		end
	end)
	return File.pret(f, x, z, Data.passeurRayon)
end

-- Altitude du sol de la carte, même là où rien n'est écrit.
function TerrainContinent.altitude(x: number, z: number): number?
	return if lecteur then lecteur.height(x, z) else nil
end

function TerrainContinent.mesurer(): Mesures
	local f = file
	mesures.presents = if f then f.nombre else 0
	mesures.rayon = if f then f.rayon else 0
	mesures.attente = enAttente()
	local n = math.max(mesures.morceaux, 1)
	mesures.calculMs, mesures.ecritureMs = calculTotal / n * 1000, ecritureTotale / n * 1000
	return table.clone(mesures)
end

return TerrainContinent
