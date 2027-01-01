--!strict
-- Applique une pose de monstre (shared/logic/monstres) à un modèle, local à chaque client.
--  * Modèle rigué (Motor6D, PrimaryPart « Racine », contrat à la fin de types.lua) : les
--    articulations reçoivent Motor6D.Transform ; à appeler depuis RunService.PreSimulation.
--  * Sinon (maillages groupés par couleur, sans articulation) : repli global, tout le modèle
--    bouge d'un bloc avec le décalage « Racine », puis « Corps » (à défaut « Bassin »).
-- Dans les deux cas, l'Echelle de la pose écrase ou étire le corps à partir du sol.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Types = require(ReplicatedStorage:WaitForChild("Shared").data.monstres.types)
local Performance = require(ReplicatedStorage:WaitForChild("Shared").data.monstres.performance)
local Pivots = require(ReplicatedStorage:WaitForChild("Shared").logic.monstres.Pivots)
local ServerConfig = require(ReplicatedStorage:WaitForChild("Shared").data.ServerConfig)
local Appuis = require(ReplicatedStorage:WaitForChild("Shared").logic.monstres.poses.Appuis)
local Outils = require(ReplicatedStorage:WaitForChild("Shared").logic.monstres.poses.Outils)
local Secondaires =
	require(ReplicatedStorage:WaitForChild("Shared").logic.monstres.poses.Secondaires)

-- Poses vivantes (drapeau animMonstres, éteint) : pieds posés par calcul, pièces qui traînent, lueurs qui meurent.
local VIVANT = (ServerConfig.features :: any).animMonstres == true

-- axes : les trois axes de la pièce dans le repère du modèle (pour l'échelle).
type Piece = { part: BasePart, rel: CFrame, taille: Vector3, axes: { Vector3 } }
-- reduit : part de l'angle conservée si le pivot est loin de son maillage (Pivots), nil : tout l'angle.
type Articulation = {
	moteur: Motor6D,
	repere: CFrame,
	inverse: CFrame,
	dernier: CFrame?,
	reduit: number?,
	parent: Articulation?, -- articulation qui porte la pièce parente (nil : la pièce parente est la racine)
	ancre: boolean?, -- attribut « Ancre » du Motor6D : la pièce reste à sa place de repos, quoi que fassent ses ancêtres
}
type Liaison = {
	joint: JointInstance,
	c0: CFrame,
	c1: CFrame,
	axes0: { Vector3 },
	axes1: { Vector3 },
}

-- Ce que les poses vivantes savent du modèle (nil : drapeau éteint ou modèle d'un bloc).
type Vivant = {
	geometrie: Appuis.Geometrie,
	appuis: Appuis.Appuis?,
	suiveurs: Secondaires.Suiveurs?,
	tronc: { BasePart }, -- seul à relever le corps quand les pieds sont posés par calcul
	buste: { BasePart }, -- tronc sans la tête : porte le corps couché
	tete: { BasePart },
	corps: { BasePart }, -- mesuré à la mort : sans chapeau, cape ni arme
	lueurs: { { part: BasePart, transparence: number } },
	porte: boolean, -- la dernière pose posait les pieds
	couche: number, -- mort : 0 debout, 1 couché (le tronc porte)
	eteint: number, -- 0 : vivant, 1 : lueurs éteintes
	horloge: number, -- dernier passage, pour le retard des suiveurs
}

export type Rig = {
	hauteur: number,
	racine: BasePart?, -- nil : modèle d'un bloc
	racineRel: CFrame,
	articulations: { [string]: Articulation },
	ancrees: { Articulation }, -- celles marquées « Ancre », du parent à l'enfant
	liaisons: { Liaison },
	soudees: { Piece }, -- tenues par les joints : seule leur taille change
	libres: { Piece }, -- déplacées une à une
	parts: { BasePart }, -- celles de « libres », pour BulkMoveTo
	echelle: Vector3,
	bas: { BasePart }, -- pièces visibles proches du sol au repos : elles servent à poser le monstre (colle)
	correction: number, -- décalage vertical (studs) appliqué par colle pour que le point le plus bas touche le sol
	vivant: Vivant?,
	mesures: Outils.Mesures?, -- à donner à Lecteur.params.mesures : longueur des pas, façon de tomber
	suivies: { BasePart }?, -- les pièces les plus basses dans la pose du moment : la mesure légère de colle ne lit que celles-là
}

-- Pièces à déplacer en une fois pour tous les monstres d'une image (BulkMoveTo unique), voir nouveauLot et envoyer.
export type Lot = { parts: { BasePart }, cibles: { CFrame }, n: number }

local ModelAnimator = {}

-- Pièces suivies pour le contact au sol : au plus ce nombre, les plus basses au repos. Toutes les pièces visibles d'un
-- modèle riggué de fiche (jusqu'à 47 maillages) doivent être suivies : une queue, une corne ou une tête qui devient
-- le point le plus bas dans une pose (recul, mort sur le flanc) traversait le sol quand seules les pièces de la moitié
-- basse comptaient (audit des fiches : jusqu'à 1,6 stud sous le sol à la mort). Coût : une lecture CFrame et Size par
-- pièce et par image, à distance proche seulement (mesuré, voir le rapport).
local BAS_MAX = 64
-- Décalage maximal que colle peut imposer, en part de la hauteur : au-delà, la pose est fausse, pas le contact.
local CORRECTION_MAX_PART = 0.35
-- Même borne pour une mesure complète (mort, coup reçu, étourdissement, changement d'animation) : le corps s'y
-- effondre ou bascule, et la pose du module peut l'enfoncer de plus d'un tiers de sa hauteur (audit des fiches :
-- jusqu'à 1,6 stud sous le sol à la mort avec la borne de 0,35 seule). Un corps ne doit jamais rester dans le sol.
local CORRECTION_MAX_COMPLETE = 0.9
-- Part de l'écart résorbée à chaque image : le mouvement du pied reste lisse, le contact converge en 2 ou 3 images.
local CORRECTION_VITESSE = 0.8

local function axesDe(repere: CFrame, part: BasePart): { Vector3 }
	local r = repere:ToObjectSpace(part.CFrame)
	return { r.RightVector, r.UpVector, r.LookVector }
end

-- Échelle le long des axes d'une pièce, pour une échelle donnée dans le repère du modèle.
local function echelleLocale(axes: { Vector3 }, s: Vector3): Vector3
	local x, y, z = axes[1], axes[2], axes[3]
	return Vector3.new((x * x):Dot(s), (y * y):Dot(s), (z * z):Dot(s))
end

-- Boîte des pièces visibles, alignée sur les axes du monde.
local function boite(parts: { BasePart }): (Vector3, Vector3)
	local min = Vector3.one * math.huge
	local max = -min
	for _, part in parts do
		if part.Transparency < 1 then
			local cf, s = part.CFrame, part.Size
			local demi = (
				cf.RightVector:Abs() * s.X
				+ cf.UpVector:Abs() * s.Y
				+ cf.LookVector:Abs() * s.Z
			) / 2
			min = min:Min(cf.Position - demi)
			max = max:Max(cf.Position + demi)
		end
	end
	if min.X > max.X then
		return Vector3.zero, Vector3.one
	end
	return min, max
end

local function piece(repere: CFrame, part: BasePart): Piece
	return {
		part = part,
		rel = repere:ToObjectSpace(part.CFrame),
		taille = part.Size,
		axes = axesDe(repere, part),
	}
end

-- Part de l'angle conservée pour une articulation dont le pivot est loin de son maillage (nil : pivot bien placé).
local function reduction(liste: { BasePart }?, pivot: Vector3, hauteur: number): number?
	if liste == nil then
		return nil
	end
	local mini = math.huge
	for _, part in liste do
		local l = part.CFrame:PointToObjectSpace(pivot)
		local h = part.Size / 2
		mini = math.min(mini, Pivots.distanceBoite(l.X, l.Y, l.Z, h.X, h.Y, h.Z))
	end
	local facteur = Pivots.facteur(mini, hauteur)
	return if facteur < 1 then facteur else nil
end

-- Prépare les joints d'un modèle rigué et renvoie les pièces reliées à « Racine ».
local function relier(
	rig: Rig,
	model: Model,
	repere: CFrame,
	racine: BasePart
): { [BasePart]: true }
	local voisins: { [BasePart]: { { joint: JointInstance, autre: BasePart } } } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("WeldConstraint") then
			-- Remplacée par un Weld, dont les décalages peuvent suivre l'échelle.
			local a, b = item.Part0, item.Part1
			if a and b then
				local weld = Instance.new("Weld")
				weld.Part0 = a
				weld.Part1 = b
				weld.C0 = a.CFrame:ToObjectSpace(b.CFrame)
				weld.Parent = a
			end
			item:Destroy()
		end
	end
	for _, item in model:GetDescendants() do
		if item:IsA("JointInstance") then
			local a, b = item.Part0, item.Part1
			if a and b then
				voisins[a] = voisins[a] or {}
				voisins[b] = voisins[b] or {}
				table.insert(voisins[a], { joint = item, autre = b })
				table.insert(voisins[b], { joint = item, autre = a })
			end
		end
	end
	-- Maillages visibles par articulation : « Monstre_<id>__<Articulation>__<rôle> » (fiches).
	local maillages: { [string]: { BasePart } } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item.Transparency < 1 then
			local nom = string.match(item.Name, "__(.-)__")
			if nom then
				local liste = maillages[nom] or {}
				maillages[nom] = liste
				table.insert(liste, item)
			end
		end
	end
	local parents: { [BasePart]: Articulation } = {} -- articulation qui porte chaque pièce
	local reliees: { [BasePart]: true } = { [racine] = true }
	local vus: { [JointInstance]: true } = {}
	local file = { racine }
	while #file > 0 do
		local part = table.remove(file) :: BasePart
		local liens: { { joint: JointInstance, autre: BasePart } } = voisins[part] or {}
		for _, lien in liens do
			local joint = lien.joint
			if not vus[joint] then
				vus[joint] = true
				local a, b = joint.Part0 :: BasePart, joint.Part1 :: BasePart
				table.insert(rig.liaisons, {
					joint = joint,
					c0 = joint.C0,
					c1 = joint.C1,
					axes0 = axesDe(repere, a),
					axes1 = axesDe(repere, b),
				})
				if joint:IsA("Motor6D") then
					local repereJoint = repere:ToObjectSpace(a.CFrame * joint.C0).Rotation
					local art: Articulation = {
						moteur = joint,
						parent = parents[a],
						ancre = joint:GetAttribute("Ancre") == true,
						repere = repereJoint,
						inverse = repereJoint:Inverse(),
						reduit = reduction(
							maillages[b.Name],
							(a.CFrame * joint.C0).Position,
							rig.hauteur
						),
					}
					rig.articulations[joint.Name] = art
					parents[b] = art
					if art.ancre then
						table.insert(rig.ancrees, art)
					end
				end
			end
			if not reliees[lien.autre] then
				reliees[lien.autre] = true
				table.insert(file, lien.autre)
			end
		end
	end
	return reliees
end

-- Ancre des serpents (poses/VivantAutres) : anneau qui reste au sol.
local ANNEAU_ANCRE = "S5"
-- Un pas à dt démesuré (monstre revenu dans le champ) ne doit pas lancer les suiveurs.
local DT_MAX = 0.1

-- Os d'une patte ou d'une jambe : la capture est le nom de l'appui (« Sol » + capture dans la pose).
local OS_DE_PATTE = {
	"^Epaule(Av[GD])$",
	"^Coude(Av[GD])$",
	"^Patte(A[vr][GD])$",
	"^Hanche(.-[GD])$",
	"^Genou(.-[GD])$",
	"^Pied([GD])$",
}

-- Mesures du modèle au repos pour les poses vivantes : pivots, boîtes des pieds et du tronc, lueurs.
local function mesurer(rig: Rig, repere: CFrame, racine: BasePart)
	local porteurs: { [BasePart]: string } = { [racine] = "Racine" }
	local pivots: { [string]: { number } } = { Racine = { 0, 0, 0 } }
	local parents: { [string]: string } = {}
	local exclure: { [string]: boolean } = {}
	local reduits: { [string]: number } = {}
	for nom, art in rig.articulations do
		local a, b = art.moteur.Part0 :: BasePart, art.moteur.Part1 :: BasePart
		local p = repere:PointToObjectSpace((a.CFrame * art.moteur.C0).Position)
		pivots[nom] = { p.X, p.Y, p.Z }
		parents[nom] = if art.parent then art.parent.moteur.Name else "Racine"
		porteurs[b] = nom
		if art.reduit then
			-- Pivot loin de son maillage : l'angle est réduit, ce pied n'irait pas où il faut.
			reduits[nom] = art.reduit
			for _, os in OS_DE_PATTE do
				local sol = string.match(nom, os)
				if sol then
					exclure[sol] = true
				end
			end
		end
	end
	-- Pièces soudées, de proche en proche.
	local reste = true
	while reste do
		reste = false
		for _, lien in rig.liaisons do
			local a, b = lien.joint.Part0 :: BasePart, lien.joint.Part1 :: BasePart
			if not lien.joint:IsA("Motor6D") then
				if porteurs[a] and not porteurs[b] then
					porteurs[b] = porteurs[a]
					reste = true
				elseif porteurs[b] and not porteurs[a] then
					porteurs[a] = porteurs[b]
					reste = true
				end
			end
		end
	end

	local H = rig.hauteur
	local mins: { [string]: Vector3 }, maxs: { [string]: Vector3 } = {}, {}
	local tronc: { BasePart }, corps: { BasePart } = {}, {}
	local buste: { BasePart }, tete: { BasePart } = {}, {}
	local lueurs: { { part: BasePart, transparence: number } } = {}
	for part, nom in porteurs do
		if part.Transparency >= 1 then
			continue
		end
		local axes, centre = axesDe(repere, part), repere:PointToObjectSpace(part.Position)
		local demi = (
			axes[1]:Abs() * part.Size.X
			+ axes[2]:Abs() * part.Size.Y
			+ axes[3]:Abs() * part.Size.Z
		) / 2
		mins[nom] = (mins[nom] or Vector3.one * math.huge):Min(centre - demi)
		maxs[nom] = (maxs[nom] or -Vector3.one * math.huge):Max(centre + demi)
		if Appuis.estTronc(nom) then
			table.insert(tronc, part)
			table.insert(if Appuis.estTete(nom) then tete else buste, part)
		end
		if Appuis.compteMort(nom) then
			table.insert(corps, part)
		end
		if string.find(part.Name, "__lueur") or part.Material == Enum.Material.Neon then
			table.insert(lueurs, { part = part, transparence = part.Transparency })
		end
	end

	local pieds: { [string]: Appuis.Pied } = {}
	local centres: { [string]: { number } } = {}
	local gauche, droite, ventre = math.huge, -math.huge, math.huge
	for nom, mini in mins do
		local maxi = maxs[nom]
		local milieu = (mini + maxi) / 2
		centres[nom] = { milieu.X, milieu.Y, milieu.Z }
		gauche, droite = math.min(gauche, mini.X), math.max(droite, maxi.X)
		if string.find(nom, "^Patte") or string.find(nom, "^Pied") then
			local p = pivots[nom]
			pieds[nom] = { avant = mini.Z - p[3], arriere = maxi.Z - p[3], bas = mini.Y - p[2] }
		elseif nom == "Bassin" or nom == "Colonne" or nom == "Poitrine" or nom == "Corps" then
			ventre = math.min(ventre, mini.Y)
		end
	end
	local crane = mins.Tete
	local torse = mins.Corps
	local long = if torse then maxs.Corps - torse else nil
	local defaut = Outils.MESURES_DEFAUT
	local geometrie: Appuis.Geometrie =
		{ hauteur = H, pivots = pivots, parents = parents, pieds = pieds, reduits = reduits }
	local appuis = Appuis.preparer(geometrie, exclure)
	local patte, plie = nil, false
	if appuis then
		patte, plie = Appuis.portee(appuis)
	end
	local bout = maxs.Queue2 or maxs.Queue1
	rig.mesures = {
		jambe = Appuis.jambe(geometrie) or defaut.jambe,
		garde = if ventre < math.huge then math.max(0, ventre / H) else defaut.garde,
		envergure = if droite > gauche then (droite - gauche) / H else defaut.envergure,
		couche = long ~= nil and long.Z > long.Y,
		tete = if crane then (maxs.Tete.X - crane.X) / H else 0,
		patte = patte,
		plie = plie,
		aile = pivots.AileG ~= nil,
		queue = if bout and pivots.Queue1 then (bout.Z - pivots.Queue1[3]) / H else 0,
	}
	rig.vivant = {
		geometrie = geometrie,
		appuis = appuis,
		suiveurs = Secondaires.preparer(H, pivots, parents, centres),
		tronc = tronc,
		buste = buste,
		tete = tete,
		corps = corps,
		lueurs = lueurs,
		porte = false,
		couche = 0,
		eteint = 0,
		horloge = os.clock(),
	}
end

-- Prend le modèle dans sa pose de repos, debout, l'avant vers -Z.
function ModelAnimator.new(model: Model): Rig
	local parts: { BasePart } = {}
	local moteurs = false
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			table.insert(parts, item)
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			item.Massless = true
		elseif item:IsA("Motor6D") then
			moteurs = true
		elseif item:IsA("AnimationController") or item:IsA("Humanoid") then
			item:Destroy() -- son Animator remettrait les Transform à zéro
		end
	end

	local min, max = boite(parts)
	local racine = if moteurs then model.PrimaryPart else nil
	local repere = if racine
		then CFrame.new(racine.Position.X, min.Y, racine.Position.Z) * racine.CFrame.Rotation
		else CFrame.new((min.X + max.X) / 2, min.Y, (min.Z + max.Z) / 2)

	-- Pièces visibles, les plus basses d'abord : au-delà de BAS_MAX, ce sont les plus hautes qu'on laisse de côté.
	local candidates: { { part: BasePart, bas: number } } = {}
	for _, part in parts do
		if part.Transparency < 1 then
			local cf, taille = part.CFrame, part.Size
			local demiY = (
				math.abs(cf.RightVector.Y) * taille.X
				+ math.abs(cf.UpVector.Y) * taille.Y
				+ math.abs(cf.LookVector.Y) * taille.Z
			) / 2
			table.insert(candidates, { part = part, bas = cf.Position.Y - demiY })
		end
	end
	table.sort(candidates, function(a, b)
		return a.bas < b.bas
	end)
	local bas: { BasePart } = {}
	for i = 1, math.min(#candidates, BAS_MAX) do
		table.insert(bas, candidates[i].part)
	end

	local rig: Rig = {
		bas = bas,
		correction = 0,
		hauteur = math.max(0.2, max.Y - min.Y),
		racine = racine,
		racineRel = if racine then repere:ToObjectSpace(racine.CFrame) else CFrame.identity,
		articulations = {},
		ancrees = {},
		liaisons = {},
		soudees = {},
		libres = {},
		parts = {},
		echelle = Vector3.one,
	}

	local reliees: { [BasePart]: true } = {}
	if racine then
		reliees = relier(rig, model, repere, racine)
		if VIVANT then
			mesurer(rig, repere, racine)
		end
	else
		for _, item in model:GetDescendants() do
			if item:IsA("JointInstance") or item:IsA("WeldConstraint") then
				item:Destroy()
			end
		end
	end

	for _, part in parts do
		if reliees[part] then
			part.Anchored = part == racine
			table.insert(rig.soudees, piece(repere, part))
		else
			part.Anchored = true
			table.insert(rig.libres, piece(repere, part))
			table.insert(rig.parts, part)
		end
	end
	return rig
end

local function redimensionner(rig: Rig, s: Vector3)
	rig.echelle = s
	for _, liste in { rig.soudees, rig.libres } do
		for _, item in liste do
			item.part.Size = item.taille * echelleLocale(item.axes, s)
		end
	end
	for _, lien in rig.liaisons do
		local c0, c1 = lien.c0, lien.c1
		lien.joint.C0 = CFrame.new(c0.Position * echelleLocale(lien.axes0, s)) * c0.Rotation
		lien.joint.C1 = CFrame.new(c1.Position * echelleLocale(lien.axes1, s)) * c1.Rotation
	end
end

local function versCFrame(t: Types.Transform, hauteur: number, reduit: number?): CFrame
	local k = reduit or 1
	return CFrame.new((t.x or 0) * hauteur, (t.y or 0) * hauteur, (t.z or 0) * hauteur)
		* CFrame.fromOrientation((t.rx or 0) * k, (t.ry or 0) * k, (t.rz or 0) * k)
end

local function identiques(a: Types.Transform, b: Types.Transform): boolean
	return a.x == b.x
		and a.y == b.y
		and a.z == b.z
		and a.rx == b.rx
		and a.ry == b.ry
		and a.rz == b.rz
end

-- Position de la pièce enfant de `art` par rapport à la racine, avec les Transform en cours (`repos` faux) ou au repos.
local function chaine(art: Articulation, repos: boolean): CFrame
	local joint = art.moteur
	local avant = if art.parent then chaine(art.parent, repos) else CFrame.identity
	local transform = if repos then CFrame.identity else joint.Transform
	return avant * joint.C0 * transform * joint.C1:Inverse()
end

-- Transform qui remet la pièce de `art` à sa place de repos (par rapport à la racine) : ses ancêtres ont déjà bougé.
local function ancrage(art: Articulation): CFrame
	local joint = art.moteur
	local parent = if art.parent then chaine(art.parent, false) else CFrame.identity
	return joint.C0:Inverse() * parent:Inverse() * chaine(art, true) * joint.C1
end

-- Point le plus bas de la boîte d'une pièce.
local function basDe(part: BasePart): number
	local cf, taille = part.CFrame, part.Size
	return cf.Position.Y
		- (
				math.abs(cf.RightVector.Y) * taille.X
				+ math.abs(cf.UpVector.Y) * taille.Y
				+ math.abs(cf.LookVector.Y) * taille.Z
			)
			/ 2
end

local function plusBasDe(parts: { BasePart }): number
	local bas = math.huge
	for _, part in parts do
		bas = math.min(bas, basDe(part))
	end
	return bas
end

-- Pose le monstre sur le sol d'après la dernière image : le point le plus bas de ses pièces basses doit toucher
-- `solY`. Toujours relevé s'il s'enfonce ; abaissé seulement si `descendre` (repos, marche, coups, mort : pas
-- les bonds, les charges ni les vols, qui quittent le sol exprès). À appeler avant `apply`, une fois par image.
-- Pas de GetDescendants : la liste des pièces est faite à la construction.
function ModelAnimator.colle(rig: Rig, solY: number, descendre: boolean, complete: boolean?)
	local vivant = rig.vivant
	if vivant and vivant.porte then
		-- Pieds posés par calcul : le corps n'est relevé que si le tronc touche le sol, sinon il revient à zéro.
		local tronc = plusBasDe(vivant.tronc)
		local voulue =
			math.clamp(rig.correction - (tronc - solY), 0, rig.hauteur * CORRECTION_MAX_COMPLETE)
		rig.correction += (voulue - rig.correction) * CORRECTION_VITESSE
		return
	end
	if vivant and vivant.eteint > 0 and #vivant.corps > 0 then
		-- Mort : le corps repose sur ses membres, puis sur son tronc une fois couché.
		local membres = plusBasDe(vivant.corps)
		local tronc =
			Appuis.porteCouche(plusBasDe(vivant.buste), plusBasDe(vivant.tete), rig.hauteur)
		if tronc < math.huge then
			membres += (tronc - membres) * vivant.couche
		end
		local ecart = membres - solY
		if ecart < 0 or descendre then
			local borne = rig.hauteur * CORRECTION_MAX_COMPLETE
			rig.correction = math.clamp(rig.correction - ecart * CORRECTION_VITESSE, -borne, borne)
		end
		return
	end
	local suivies = rig.suivies
	local liste: { BasePart } = rig.bas
	if not complete and suivies ~= nil then
		liste = suivies
	end
	local plusBas = math.huge
	-- Mesure complète : on retient aussi les pièces les plus basses de cette pose, pour les mesures légères suivantes.
	local choix: { { part: BasePart, y: number } }? = if liste == rig.bas then {} else nil
	local maxSuivies = Performance.colleSuivies
	for _, part in liste do
		local cf, taille = part.CFrame, part.Size
		local demiY = (
			math.abs(cf.RightVector.Y) * taille.X
			+ math.abs(cf.UpVector.Y) * taille.Y
			+ math.abs(cf.LookVector.Y) * taille.Z
		) / 2
		local y = cf.Position.Y - demiY
		if y < plusBas then
			plusBas = y
		end
		if choix then
			-- Insertion dans une liste triée de taille bornée : pas de table.sort sur toutes les pièces.
			local n = #choix
			if n < maxSuivies or y < choix[n].y then
				local k = math.min(n + 1, maxSuivies)
				while k > 1 and choix[k - 1].y > y do
					choix[k] = choix[k - 1]
					k -= 1
				end
				choix[k] = { part = part, y = y }
			end
		end
	end
	if choix then
		local nouvelles = table.create(#choix)
		for i, c in choix do
			nouvelles[i] = c.part
		end
		rig.suivies = nouvelles
	end
	if plusBas == math.huge then
		return
	end
	local ecart = plusBas - solY -- > 0 : le monstre flotte
	if ecart < 0 or descendre then
		local borne = rig.hauteur
			* (if complete then CORRECTION_MAX_COMPLETE else CORRECTION_MAX_PART)
		rig.correction = math.clamp(rig.correction - ecart * CORRECTION_VITESSE, -borne, borne)
	end
end

function ModelAnimator.nouveauLot(): Lot
	return { parts = {}, cibles = {}, n = 0 }
end

-- Déplace d'un coup les pièces libres de tous les monstres posées dans le lot, puis le vide.
function ModelAnimator.envoyer(lot: Lot)
	if lot.n > 0 then
		Workspace:BulkMoveTo(lot.parts, lot.cibles, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(lot.parts)
		table.clear(lot.cibles)
		lot.n = 0
	end
end

-- Étapes propres aux poses vivantes : pieds posés, serpent ancré, pièces qui traînent, lueurs qui s'éteignent.
local function animerVivant(v: Vivant, pose: Types.Pose): Types.Pose
	local now = os.clock()
	local dt = math.clamp(now - v.horloge, 0, DT_MAX)
	v.horloge = now
	local vie = pose.Vie
	local eteint = if vie then vie.x or 0 else 0
	v.couche = if vie then vie.y or 0 else 0
	if eteint ~= v.eteint then
		v.eteint = eteint
		for _, lueur in v.lueurs do
			lueur.part.Transparency = lueur.transparence + (1 - lueur.transparence) * eteint
		end
	end
	if next(pose) == nil then
		v.porte = false
		return pose -- trop loin : modèle au repos
	end
	if v.appuis then
		v.porte = Appuis.portent(v.appuis, pose)
		pose = Appuis.resoudre(v.appuis, pose)
	end
	pose = Appuis.ancrer(v.geometrie, pose, ANNEAU_ANCRE)
	if v.suiveurs then
		pose = Secondaires.avancer(v.suiveurs, pose, dt)
	end
	return pose
end

-- sol : point au sol sous le monstre, orienté comme lui.
-- `lot` : s'il est donné, les pièces libres y sont ajoutées au lieu d'être déplacées tout de suite (voir envoyer).
function ModelAnimator.apply(
	rig: Rig,
	sol: CFrame,
	pose: Types.Pose,
	echelle: Types.Echelle?,
	lot: Lot?
)
	local s = if echelle then Vector3.new(echelle.x, echelle.y, echelle.z) else Vector3.one
	if (s - rig.echelle).Magnitude > Performance.seuilEchelle then
		redimensionner(rig, s)
	end
	local racine = rig.racine
	if rig.vivant then
		pose = animerVivant(rig.vivant, pose)
	end
	local base = sol
	if rig.correction ~= 0 then
		sol = sol * CFrame.new(0, rig.correction, 0)
		base = sol
	end
	if racine == nil then
		-- Modèle d'un bloc : tout le corps suit le décalage de la racine, puis celui du corps
		-- (ou, à défaut, du bassin : c'est lui qui rebondit à la marche d'un quadrupède).
		local general = pose.Racine
		local suite = pose.Corps or pose.Bassin
		if general then
			base = base * versCFrame(general, rig.hauteur)
		end
		if suite then
			base = base * versCFrame(suite, rig.hauteur)
		end
	else
		local corps: Types.Transform? = pose.Racine
		if corps and pose.Corps and rig.articulations.Corps and identiques(corps, pose.Corps) then
			corps = nil -- même décalage écrit deux fois : « Corps » suffit
		end
		base = if corps then sol * versCFrame(corps, rig.hauteur) else sol
	end

	if racine then
		racine.CFrame = base * rig.racineRel
		for nom, art in rig.articulations do
			local t = pose[nom]
			local transform = if t
				then art.inverse * versCFrame(t, rig.hauteur, art.reduit) * art.repere
				else CFrame.identity
			-- Une propriété réécrite à l'identique coûte quand même : on n'écrit que ce qui a bougé.
			if transform ~= art.dernier then
				art.dernier = transform
				art.moteur.Transform = transform
			end
		end
		for _, art in rig.ancrees do
			local transform = ancrage(art)
			if transform ~= art.dernier then
				art.dernier = transform
				art.moteur.Transform = transform
			end
		end
	end
	local nombre = #rig.libres
	if nombre > 0 then
		if lot then
			local parts, cibles, n = lot.parts, lot.cibles, lot.n
			for i, item in rig.libres do
				parts[n + i] = item.part
				cibles[n + i] = base * CFrame.new(item.rel.Position * s) * item.rel.Rotation
			end
			lot.n = n + nombre
		else
			local cibles = table.create(nombre, CFrame.identity)
			for i, item in rig.libres do
				cibles[i] = base * CFrame.new(item.rel.Position * s) * item.rel.Rotation
			end
			Workspace:BulkMoveTo(rig.parts, cibles, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
end

return ModelAnimator
