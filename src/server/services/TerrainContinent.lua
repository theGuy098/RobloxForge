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
local LECTURE = 0.15 -- attente après l'écriture d'un sol, avant d'y chercher un appui (s)
local SOUS_LE_SOL = 12 -- plus bas que le sol d'autant : le joueur est tombé avant l'écriture (studs)

local ALTITUDE_MIN, ALTITUDE_MAX = -2000, 20000 -- hors de là, la position d'un joueur n'est pas croyable (studs)

type Ouvrage = {
	i: number,
	k: number,
	rects: { File.Rect },
	rang: number,
	pressant: boolean, -- sol nécessaire à quelqu'un, et non paysage lointain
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
-- Arrivées à préparer, gardées jusqu'à `fin`.
local interets: { File.Arrivee } = {}
local dernierVoyage = false -- le dernier morceau pris était pour un voyage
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
-- Morceaux à moitié sculptés par quelqu'un d'autre : seules ces parties sont à nous, à l'écriture comme au retrait.
local partages: { [number]: { File.Rect } } = {}
local rayon = RaycastParams.new()
rayon.FilterType = Enum.RaycastFilterType.Include
rayon.FilterDescendantsInstances = { TERRAIN }
rayon.IgnoreWater = false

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
	local demande: File.Demande?, suite = nil, voyages
	for _, autre in suites do
		local candidate = tete(autre)
		if candidate and (not demande or candidate.cout < demande.cout) then
			demande, suite = candidate, autre
		end
	end
	local voyage = tete(voyages)
	dernierVoyage = File.tourVoyage(voyage, demande, dernierVoyage)
	if dernierVoyage then
		demande, suite = voyage, voyages
	end
	if demande then
		suite.rang += 1
	end
	return demande
end

-- Temps permis dans cette image, selon ce qui attend : beaucoup pour un voyage ou un sol nécessaire à un joueur,
-- peu pour le paysage lointain. Un serveur qui peine garde de quoi écrire sous les pieds.
local function permis(tendu: boolean): number
	local presse = tete(voyages) ~= nil or (ouvrage ~= nil and ouvrage.pressant)
	if not presse then
		for _, suite in suites do
			local demande = tete(suite)
			if demande and File.pressant(demande) then
				presse = true
				break
			end
		end
	end
	if presse then
		return if tendu then Data.budgetLointain else Data.budget
	end
	return if tendu then Data.budgetTendu else Data.budgetLointain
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

local function occupe(x: number, z: number): boolean
	local depart = Vector3.new(x, Data.sommet, z)
	return Workspace:Raycast(depart, Vector3.new(0, Data.fond - Data.sommet, 0), rayon) ~= nil
end

-- Parties d'un morceau à écrire. Un sol déjà là, que nous n'avons pas écrit, est une ville ou un chantier posé dans
-- Studio : on n'y touche pas, même si personne ne l'a déclaré.
local function partiesLibres(i: number, k: number): { File.Rect }
	local f = file :: File.File
	local rects, seul = File.libres(File.parties(Data, i, k), Data.maille, occupe)
	if #rects == 0 then
		f.sculptes[File.cle(i, k)] = true
	elseif not seul then
		partages[File.cle(i, k)] = rects
	end
	return rects
end

-- Efface un morceau par ses seules parties : une zone sculptée voisine n'est jamais touchée.
local function effacer(i: number, k: number)
	local cle = File.cle(i, k)
	local rects = partages[cle] or File.parties(Data, i, k)
	partages[cle] = nil
	for _, rect in rects do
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
		local clock = os.clock()
		local rects = partiesLibres(demande.i, demande.k)
		ouvrage = {
			i = demande.i,
			k = demande.k,
			rects = rects,
			rang = 1,
			pressant = File.pressant(demande),
			chantier = nil,
			debut = os.clock() - clock,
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
	for index = #interets, 1, -1 do
		if interets[index].fin < maintenant then
			table.remove(interets, index)
		end
	end
	voyages = { liste = File.classer(f, {}, interets :: any, maintenant), rang = 1 }
	for player in suites do
		if player.Parent ~= Players then
			suites[player] = nil
		end
	end
	arriere = math.max(#Players:GetPlayers(), 1)
	local reste = if ouvrage then 1 else 0
	-- Secondes de travail en attente, au rythme du lointain et à soixante images : la portée se règle sur le temps calme.
	File.ajuster(f, (enAttente() + reste) * moyenne / (Data.budgetLointain * 60))
	local retraits = File.perimes(f, joueurs, interets :: any, maintenant)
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
	local tendu = dt > Data.imageTendue
	-- Assez de joueurs par image pour en faire le tour entre deux plans, au plus la moitié du temps du lointain.
	local quota = math.ceil(#Players:GetPlayers() * dt / Data.replanifier)
	while arriere > 0 and quota > 0 and os.clock() < maintenant + Data.budgetLointain / 2 do
		quota -= 1
		classerSuivant(maintenant)
	end
	while os.clock() < maintenant + permis(tendu) do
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
	table.clear(partages)
end

function TerrainContinent.actif(): boolean
	return connection ~= nil
end

-- Attend que le sol existe autour de (x, z), avant d'y déplacer un joueur. Vrai si tout est prêt, ou si le service est
-- éteint (le terrain de la place suffit alors) ; faux si le point est hors du continent, si trop de voyages attendent ou
-- si le délai est passé : l'appelant ne déplace alors personne, et le travail fait reste acquis pour l'essai suivant.
-- Bloque le fil appelant, `passeurDelai` secondes au plus. `qui` : le voyageur ; une seule arrivée chacun.
function TerrainContinent.preparer(qui: Player, x: number, z: number): boolean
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
	local limite = os.clock() + Data.passeurDelai
	-- Gardée après une attente réussie : le voyageur n'est pas encore là, le retrait ne doit pas passer avant lui.
	local fin = limite + Data.passeurDelai
	if not File.reserver(interets, qui, x, z, Data.passeurRayon, fin, Data.voyagesMax) then
		return false
	end
	depuisPlan = math.huge
	while not File.pret(f, x, z, Data.passeurRayon) do
		if file ~= f then
			return true -- service arrêté pendant l'attente
		end
		if os.clock() >= limite then
			TerrainContinent.annuler(qui)
			return false
		end
		task.wait()
	end
	-- Un sol tout juste écrit n'arrête pas encore les rayons (mesuré dans Studio) : SafeTeleport ne trouverait rien.
	task.wait(LECTURE)
	return true
end

-- Voyage abandonné ou refusé : la place revient aux autres tout de suite.
function TerrainContinent.annuler(qui: Player)
	File.liberer(interets, qui)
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
