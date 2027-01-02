--!strict
-- Visuels des monstres du bestiaire : le modèle importé suit le Part serveur et joue ses poses.
-- Le Part reste la référence (position, hitbox, dégâts, étiquette) ; ici on ne fait que l'habiller.
-- L'état vient des attributs posés par MonsterService (lus par monstres/Lecteur), la pose du
-- module de morphotype (shared/logic/monstres/Poses) et ModelAnimator l'applique aux pièces.
-- Un seul RenderStepped pour tous les monstres, local à chaque client.
-- Budget (data/monstres/performance) : image par image tout près, à cadence réduite plus loin,
-- repos au-delà, et rien du tout hors de la vue.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bestiary = require(Shared.data.Bestiary)
local WildlifeData = require(Shared.data.WildlifeData)
local Catalogue = require(Shared.data.monstres.catalogue)
local Performance = require(Shared.data.monstres.performance)
local Types = require(Shared.data.monstres.types)
local Styles = require(Shared.logic.monstres.Styles)
local Teinte = require(Shared.logic.monstres.Teinte)
local VieStatique = require(Shared.logic.monstres.VieStatique)
local Cadence = require(Shared.logic.monstres.Cadence)
local ChoixGabarit = require(Shared.logic.monstres.ChoixGabarit)
local Gestes = require(Shared.logic.monstres.Gestes)
local GestesAnimaux = require(Shared.data.monstres.gestes_animaux)
local MonsterModelLoader = require(Shared.logic.MonsterModelLoader)
local AnnoncesBoss = require(script.Parent.monstres.AnnoncesBoss)
local Lecteur = require(script.Parent.monstres.Lecteur)
local MonsterBuilder = require(script.Parent.monstres.MonsterBuilder)
local ModelAnimator = require(script.Parent.ModelAnimator)
local QualitySafe = require(script.Parent.QualitySafe)
-- Dossier des modèles importés : peut manquer au chargement, on le recherche à chaque demande.
local Templates = {}
function Templates.FindFirstChild(_: any, id: string): Instance?
	local dossier = ReplicatedStorage:FindFirstChild("MonsterVisuals")
	return if dossier then dossier:FindFirstChild(id) else nil
end

-- Espèces du bestiaire par identifiant (pour construire un modèle en Parts à défaut d'import).
local Species: { [string]: MonsterBuilder.Spec } = {}
for _, zone in Bestiary.zones do
	for _, list in { zone.species :: any, zone.bosses :: any } do
		for _, entry in list do
			Species[entry.id] = entry :: any
		end
	end
end
for _, entry in WildlifeData.species do
	Species[entry.id] = entry :: any
end

local MonsterVisuals = {}

type Visuel = {
	model: Model,
	attend: string?, -- construit en Parts faute de mieux : espèce dont on guette le modèle 3D du serveur
	rig: ModelAnimator.Rig,
	lecteur: Lecteur.Lecteur,
	highlight: Highlight,
	color: Color3,
	flashing: boolean,
	shown: boolean,
	mortDepuis: number?, -- instant où le Part est devenu transparent
	derniere: number, -- dernière mise à jour de la pose
	prochaine: number, -- pas de mise à jour avant cet instant
	position: Vector3, -- position du Part à la dernière mise à jour
	cap: number, -- orientation affichée (radians autour de Y)
	vitesse: number, -- vitesse lissée, studs par seconde
	v2: boolean, -- gabarit refait (ModeleV2) : ses proportions sont celles voulues, pas celles du boss générique
	boss: boolean, -- variante agrandie ou Boss : proportions, buste penché et contour propres
	gestes: GestesAnimaux.Gestes?, -- gestes d'animal de l'espèce (brouter, picorer, envol, nage), nil : aucun
	dansEau: boolean, -- le sol sous le monstre est de l'eau (relevé toutes les EAU_PERIODE secondes)
	eauControle: number, -- dernier relevé de l'eau
	statique: boolean, -- modèle sans articulations : vie procédurale (VieStatique)
	phase: number, -- 0 à 1, décale les cycles de cet individu
	repos: boolean, -- le modèle est déjà en pose de repos (loin)
	mises: number, -- mises à jour de la pose faites (cadence du contact au sol)
	cleColle: string, -- animation lors de la dernière mise à jour
	depuisCle: number, -- mises à jour faites depuis que l'animation a changé
}

-- Temps sur lequel la vitesse mesurée est lissée : le serveur déplace le Part par à-coups.
local LISSAGE_VITESSE = 0.15
-- Rayon d'un monstre pour le test de champ de vision, en part de sa hauteur (les crabes sont larges et bas).
local RAYON_PART_HAUTEUR = 1.5
local PAUSE_MAX = 0.1 -- plus long, l'image est une reprise : on ne rattrape pas
local REPOS: Types.Pose = {}

local visuals: { [BasePart]: Visuel } = {}
local skipped: { [BasePart]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local container: Folder? = nil
local connection: RBXScriptConnection? = nil
local lastScan = 0
local qualite: string? = nil -- préréglage de qualité, relu à chaque recherche de monstres
local WHITE = Color3.new(1, 1, 1)
local random = Random.new()

-- Pose le modèle au sol du Part, centré sur lui (translation seulement).
local function place(model: Model, anchor: BasePart)
	local box, size = model:GetBoundingBox()
	local target = anchor.Position + Vector3.new(0, -anchor.Size.Y / 2 + size.Y / 2, 0)
	model:PivotTo(model:GetPivot() + (target - box.Position))
end

-- Orientation (radians autour de Y) d'un CFrame dont l'avant est -Z.
local function capDe(cf: CFrame): number
	local look = cf.LookVector
	return math.atan2(-look.X, -look.Z)
end

local function ecartAngle(a: number, b: number): number
	return (b - a + math.pi) % (2 * math.pi) - math.pi
end

-- Point au sol sous le Part, tourné vers l'avant du monstre.
local function sol(anchor: BasePart, cap: number): CFrame
	local p = anchor.Position
	return CFrame.new(p.X, p.Y - anchor.Size.Y / 2, p.Z) * CFrame.Angles(0, cap, 0)
end

-- Boss : silhouette propre, sans pièce ajoutée. Proportions du modèle (plus large et plus bas que l'espèce dont il
-- est la variante : une masse ramassée), buste penché vers l'avant (rad, rx négatif = museau et buste vers le bas),
-- contour chaud (une seule instance Highlight, déjà utilisée pour le flash des coups : coût déjà payé).
local BOSS_PROPORTIONS = { x = 1.18, y = 0.92, z = 1.12 }
local BOSS_PENCHE = 0.08
local BOSS_CONTOUR = true
local BOSS_CONTOUR_COULEUR = Color3.fromRGB(255, 170, 60)
local BOSS_CONTOUR_TRANSPARENCE = 0.4
-- Détection de l'eau pour les espèces qui nagent : un voxel de terrain lu sous le monstre, au plus toutes les
-- EAU_PERIODE secondes et seulement à distance proche (jamais pour les espèces sans geste de nage).
local EAU_PERIODE = 0.6 -- s
local VOXEL = 4 -- studs : taille d'un voxel de terrain, imposée par Terrain:ReadVoxels
local MARGE_EAU = 1 -- stud : on lit le voxel un peu au-dessus de la base du monstre

local MORPHOTYPES_SANS_BUSTE: { [string]: boolean } =
	{ Volant = true, Flottant = true, Amorphe = true }

-- Couleurs franches et claires (jamais noires), matière mate sans reflet ; les boss tirent vers le rouge.
local ANGRY = Color3.fromRGB(230, 70, 50)
-- `rigge` : modèle des fiches (articulé), dont les couleurs sont celles de la capture : on n'y touche pas,
-- sauf la teinte de colère des boss. Sinon la teinte est conservée (voir shared/logic/monstres/Teinte).
local function restyle(model: Model, angry: boolean, rigge: boolean)
	if rigge and not angry then
		return
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local color = item.Color
			if not rigge then
				local h, s, v = Teinte.ajuster(color:ToHSV())
				color = Color3.fromHSV(h, math.min(s, 1), math.min(v, 1))
				item.Material = Enum.Material.Plastic
				item.Reflectance = 0
			end
			if angry then
				color = color:Lerp(ANGRY, 0.2)
			end
			item.Color = color
		end
	end
end

-- Modèle 3D publié par le serveur (MonsterModelService.publier), ou nil s'il n'est pas arrivé.
local function modeleServeur(id: string): Model?
	local dossier = ReplicatedStorage:FindFirstChild(MonsterModelLoader.dossier)
	local modele = dossier and dossier:FindFirstChild(id)
	return if modele and modele:IsA("Model") then modele else nil
end

local function create(anchor: BasePart)
	local species = anchor:GetAttribute("Species")
	-- Boss : variante agrandie d'une espèce normale (même modèle, plus grand, teinte plus chaude).
	local variant = anchor:GetAttribute("VariantOf")
	local scale = anchor:GetAttribute("VariantScale")
	if type(species) ~= "string" then
		skipped[anchor] = true
		return
	end
	-- Un gabarit ModeleV2 (refait par « bestiaire ») est pris tel quel : ni variante, ni échelle, ni restyle.
	local choix = ChoixGabarit.choisir({
		espece = species,
		variante = if type(variant) == "string" then variant else nil,
		echelle = if type(scale) == "number" then scale else nil,
		existe = function(id: string): boolean
			return Templates:FindFirstChild(id) ~= nil or Species[id] ~= nil
		end,
		modeleV2 = function(id: string): boolean
			local gabarit = Templates:FindFirstChild(id)
			return gabarit ~= nil and gabarit:GetAttribute("ModeleV2") == true
		end,
	})
	local source = choix.source
	local template = if type(source) == "string" then Templates:FindFirstChild(source) else nil
	if container == nil or type(source) ~= "string" then
		skipped[anchor] = true
		return
	end
	local model: Model? = nil
	local attend: string? = nil
	local serveur = modeleServeur(source)
	if template ~= nil and template:IsA("Model") then
		model = template:Clone()
	elseif serveur then
		model = serveur:Clone()
	else
		-- Pas de modèle importé : on le construit en Parts d'après le bestiaire (style des vidéos de référence).
		local entry = Species[source]
		model = if entry then MonsterBuilder.build(entry) else nil
		attend = source
	end
	if model == nil then
		skipped[anchor] = true
		return
	end
	local rigge = model:FindFirstChildWhichIsA("Motor6D", true) ~= nil
	if not choix.v2 then
		restyle(model, choix.variante, rigge)
	end
	if choix.echelle ~= nil then
		model:ScaleTo(model:GetScale() * choix.echelle)
	end
	-- Boss de donjon : taille voulue par le serveur, au-delà des variantes ordinaires.
	local grand = anchor:GetAttribute("EchelleBoss")
	if type(grand) == "number" then
		model:ScaleTo(model:GetScale() * math.clamp(grand, 1, 12))
	end
	place(model, anchor)
	local rig = ModelAnimator.new(model)
	local def = Catalogue[source :: string]
	local style = Styles.pour(species :: string, source :: string)
	local animParams = Styles.animParams(def, style)
	local gestes = if type(species) == "string" then GestesAnimaux[species] else nil
	if animParams and gestes and gestes.fuite then
		animParams.allure = "fuite" -- course = galop de fuite, tête haute (poses/Quadrupede)
	end
	local phase = random:NextNumber()
	-- Un modèle du nouveau bestiaire dit lui-même son morphotype : il peut différer de l'ancienne espèce.
	local morphotype = model:GetAttribute("Morphotype")
	if type(morphotype) ~= "string" then
		morphotype = if def then def.morphotype else "Generique"
	end
	local lecteur = Lecteur.nouveau(morphotype :: string, animParams, rig.hauteur, phase)
	if rig.mesures then
		(lecteur.params :: any).mesures = rig.mesures -- poses vivantes seulement (animMonstres) ; nil sinon
	end
	(lecteur.params :: any).espece = species -- gestes d'attaque propres à l'espèce (animAttaques)
	-- Coup reçu : le serveur passe le Part en blanc (0,08 s), invisible ici ; on le reporte sur le modèle.
	local highlight = Instance.new("Highlight")
	highlight.FillColor = WHITE
	highlight.FillTransparency = 0.3
	highlight.OutlineTransparency = 1
	highlight.Enabled = false
	local boss = anchor:GetAttribute("Boss") == true or choix.boss or choix.variante
	if boss and BOSS_CONTOUR then
		highlight.FillTransparency = 1
		highlight.OutlineColor = BOSS_CONTOUR_COULEUR
		highlight.OutlineTransparency = BOSS_CONTOUR_TRANSPARENCE
		highlight.Enabled = true
	end
	highlight.Adornee = model
	highlight.Parent = model
	model.Parent = container
	-- Le Part est caché pour ce joueur seulement ; son étiquette (BillboardGui) reste visible.
	anchor.LocalTransparencyModifier = 1
	for _, child in anchor:GetChildren() do
		if child:IsA("BasePart") then
			child.LocalTransparencyModifier = 1
		end
	end
	local now = os.clock()
	visuals[anchor] = {
		model = model,
		attend = attend,
		rig = rig,
		lecteur = lecteur,
		highlight = highlight,
		color = anchor.Color,
		flashing = false,
		boss = boss,
		v2 = choix.v2,
		shown = true,
		mortDepuis = nil,
		derniere = now,
		prochaine = 0,
		position = anchor.Position,
		cap = capDe(anchor.CFrame),
		vitesse = 0,
		gestes = gestes,
		dansEau = false,
		eauControle = -1,
		statique = rig.racine == nil,
		phase = phase,
		repos = false,
		mises = 0,
		cleColle = "",
		depuisCle = 0,
	}
end

local function retirer(anchor: BasePart, v: Visuel)
	v.model:Destroy()
	visuals[anchor] = nil
end

local function scan()
	-- Le modèle 3D est arrivé après coup : on refait le visuel avec lui.
	for anchor, v in visuals do
		if v.attend and modeleServeur(v.attend) then
			retirer(anchor, v)
		end
	end
	local greybox = Workspace:FindFirstChild("Greybox")
	if greybox == nil then
		return
	end
	for _, item in greybox:GetChildren() do
		if item:IsA("BasePart") and visuals[item] == nil and not skipped[item] then
			if item:GetAttribute("Species") ~= nil then
				create(item)
			end
		end
	end
end

-- Mort : le Part est transparent côté serveur. Le modèle s'effondre, reste au sol un moment,
-- puis disparaît ; si le Part revient (réapparition), le modèle revient avec lui.
-- Renvoie false quand il n'y a plus rien à animer.
local function vivant(anchor: BasePart, v: Visuel, now: number): boolean
	if anchor.Transparency < 0.5 then
		if not v.shown then
			v.model.Parent = container
			v.shown = true
			v.repos = false
			Lecteur.reinitialiser(v.lecteur)
		end
		v.mortDepuis = nil
		return true
	end
	if not v.shown then
		return false
	end
	local depuis = v.mortDepuis
	if depuis == nil then
		v.mortDepuis = now
	elseif now - depuis > Performance.mort + Performance.mortTenue then
		v.model.Parent = nil
		v.shown = false
		return false
	end
	return true
end

-- Animations qui restent au sol : le monstre y est abaissé jusqu'au contact. Les autres (bonds, charges, cônes,
-- fuites) peuvent le quitter exprès. Les voleurs et les flottants n'y sont jamais abaissés.
local ANIMATIONS_AU_SOL = { "repos", "marche", "reaction", "etourdi", "mort", "m1" }
local MORPHOTYPES_EN_L_AIR: { [string]: boolean } = { Volant = true, Flottant = true }

local function collesAuSol(morphotype: string, cle: string): boolean
	if MORPHOTYPES_EN_L_AIR[morphotype] then
		return false
	end
	for _, nom in ANIMATIONS_AU_SOL do
		if string.sub(cle, 1, #nom) == nom then
			return true
		end
	end
	return false
end

-- Applique la pose du moment ; `proche` : sinon le modèle ne fait que suivre son Part, au repos.
-- Vrai si le voxel de terrain juste au-dessus de la base du monstre est de l'eau.
local function sousLEau(base: Vector3): boolean
	local centre = base + Vector3.new(0, MARGE_EAU, 0)
	local region = Region3.new(centre - Vector3.new(2, 2, 2), centre + Vector3.new(2, 2, 2))
		:ExpandToGrid(VOXEL)
	local ok, materiaux = pcall(function()
		local m = workspace.Terrain:ReadVoxels(region, VOXEL)
		return m
	end)
	if not ok then
		return false
	end
	return materiaux[1][1][1] == Enum.Material.Water
end

local function animer(
	anchor: BasePart,
	v: Visuel,
	now: number,
	alive: boolean,
	proche: boolean,
	lot: ModelAnimator.Lot
)
	local pause = now - v.derniere
	local dt = math.clamp(pause, 0, PAUSE_MAX)
	v.derniere = now

	-- Déplacement du Part depuis la dernière mise à jour : vitesse et orientation affichée.
	local position = anchor.Position
	local delta = Vector3.new(position.X - v.position.X, 0, position.Z - v.position.Z).Magnitude
	local saut = delta > Performance.teleportation
	local mesuree = if saut or pause > 4 * PAUSE_MAX or pause <= 0 then 0 else delta / pause
	v.vitesse += (mesuree - v.vitesse) * (1 - math.exp(-dt / LISSAGE_VITESSE))
	v.position = position
	local voulu = capDe(anchor.CFrame)
	if saut then
		v.cap = voulu
	else
		local pas = Performance.rotationMax * dt
		v.cap += math.clamp(ecartAngle(v.cap, voulu), -pas, pas)
	end
	local point = sol(anchor, v.cap)

	if not proche then
		-- Loin : plus de pose calculée, le modèle reprend le repos et suit son Part.
		if not v.repos then
			Lecteur.reinitialiser(v.lecteur)
			v.repos = true
		end
		v.rig.correction = 0 -- le repos du gabarit est posé au sol par construction
		ModelAnimator.apply(
			v.rig,
			point,
			REPOS,
			if v.boss and not v.v2 then BOSS_PROPORTIONS else nil,
			lot
		)
		return
	end
	v.repos = false
	AnnoncesBoss.suivre(v.lecteur, anchor)
	local pose, echelle = Lecteur.mettreAJour(v.lecteur, anchor, dt, v.vitesse, alive)
	if v.statique then
		local l = v.lecteur
		local coup = l.coupHorloge
		pose, echelle = VieStatique.ajouter(pose, echelle, {
			morphotype = l.morphotype,
			cle = l.cle,
			horloge = l.horloge,
			cycles = l.cycles,
			vitesse = v.vitesse,
			depuisCoup = if coup then l.horloge - coup else nil,
			phase = v.phase,
		})
	end
	-- Contact au sol : mesuré sur les pièces basses, il corrige les poses dont la jambe réelle diffère du modèle
	-- de pose (loup : +0,38 stud au repos, -0,55 mort). Les bonds, charges et cônes gardent leurs sauts.
	local l = v.lecteur
	local g = v.gestes
	local quitteLeSol = false
	if g then
		if g.nage and now - v.eauControle > EAU_PERIODE then
			v.eauControle = now
			v.dansEau = sousLEau(point.Position)
		end
		local entree: Gestes.Entree = {
			famille = g.famille :: any,
			envol = g.envol,
			nage = g.nage,
			morphotype = l.morphotype,
			cle = l.cle,
			horloge = l.horloge,
			depuisEtat = l.horloge - l.etatDepuis,
			cycles = l.cycles,
			phase = v.phase,
			statique = v.statique,
			dansEau = v.dansEau,
			alerte = anchor:GetAttribute("Alerte") == true,
		}
		pose, echelle = Gestes.ajouter(pose, echelle, entree)
		quitteLeSol = Gestes.quitteLeSol(entree)
	end
	if v.boss and not v.v2 then
		local e = echelle
		echelle = if e
			then {
				x = e.x * BOSS_PROPORTIONS.x,
				y = e.y * BOSS_PROPORTIONS.y,
				z = e.z * BOSS_PROPORTIONS.z,
			}
			else BOSS_PROPORTIONS
		if not MORPHOTYPES_SANS_BUSTE[l.morphotype] then
			local r = pose.Racine
			pose = table.clone(pose)
			pose.Racine = {
				x = if r then r.x else nil,
				y = if r then r.y else nil,
				z = if r then r.z else nil,
				rx = (if r then r.rx or 0 else 0) - BOSS_PENCHE,
				ry = if r then r.ry else nil,
				rz = if r then r.rz else nil,
			}
		end
	end
	-- Contact au sol : mesure complète à chaque image pendant la mort, les coups et un changement d'animation,
	-- légère (12 pièces) une mise à jour sur trois sinon (Cadence.modeColle ; mesuré, voir le rapport).
	v.mises += 1
	if l.cle ~= v.cleColle then
		v.cleColle = l.cle
		v.depuisCle = 0
	end
	local mode = Cadence.modeColle(l.cle, v.depuisCle, v.mises)
	v.depuisCle += 1
	if mode ~= "aucune" then
		ModelAnimator.colle(
			v.rig,
			point.Position.Y,
			collesAuSol(l.morphotype, l.cle) and not quitteLeSol,
			mode == "complete"
		)
	end
	ModelAnimator.apply(v.rig, point, pose, echelle, lot)
end

-- Préréglage de qualité courant (tres_bas, bas, moyen, haut), nil si QualityController est indisponible.
local function currentQualite(): string?
	local q: any = QualitySafe
	if type(q.current) ~= "function" then
		return nil
	end
	local ok, id = pcall(q.current)
	return if ok and type(id) == "string" then id else nil
end

local function step()
	local now = os.clock()
	if now - lastScan >= Performance.recherche then
		lastScan = now
		scan()
		qualite = currentQualite()
	end
	if next(visuals) == nil then
		return -- aucun monstre : ni caméra à lire ni lot à envoyer
	end
	local camera = Workspace.CurrentCamera
	local eye: Vector3? = nil
	local look = Vector3.zero
	if camera then
		eye, look = camera.CFrame.Position, camera.CFrame.LookVector
	else
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			eye = root.Position
		end
	end
	local lot = ModelAnimator.nouveauLot()
	local demiChamp = 0
	if camera then
		local vue = camera.ViewportSize
		demiChamp = Cadence.demiChamp(camera.FieldOfView, vue.X / math.max(1, vue.Y))
	end
	for anchor, v in visuals do
		if anchor.Parent == nil then
			retirer(anchor, v)
			continue
		end
		local alive = anchor.Transparency < 0.5
		if not vivant(anchor, v, now) then
			continue
		end
		-- Flash de coup reçu.
		local flashing = alive and anchor.Color == WHITE and v.color ~= WHITE
		if v.boss and BOSS_CONTOUR then
			-- Le contour chaud reste allumé ; le flash blanc passe par le remplissage, le contour s'efface pendant le coup.
			if flashing ~= v.flashing then
				v.highlight.FillTransparency = if flashing then 0.3 else 1
				v.highlight.OutlineTransparency = if flashing then 1 else BOSS_CONTOUR_TRANSPARENCE
			end
			v.highlight.Enabled = alive
		else
			v.highlight.Enabled = flashing
		end
		v.flashing = flashing

		local distance, proche = 0, true
		if eye then
			local ecart = anchor.Position - eye
			distance = ecart.Magnitude
			-- Hors du champ de la caméra (angle de vue, rayon du monstre compris) : rien n'est mis à jour.
			if
				distance > 0
				and camera
				and Cadence.horsChamp(
					distance,
					look:Dot(ecart) / distance,
					demiChamp,
					v.rig.hauteur * RAYON_PART_HAUTEUR
				)
			then
				v.prochaine = 0
				continue
			end
			proche = distance <= Performance.distanceCoupee
		end
		if now < v.prochaine then
			continue -- cadence réduite selon la distance et la qualité (Cadence.intervalle)
		end
		v.prochaine = now + Cadence.intervalle(distance, qualite)
		animer(anchor, v, now, alive, proche, lot)
	end
	ModelAnimator.envoyer(lot)
end

function MonsterVisuals.start()
	if connection then
		return
	end
	local folder = Workspace:FindFirstChild("MonsterVisuals")
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = "MonsterVisuals"
		folder.Parent = Workspace
	end
	container = folder
	connection = RunService.RenderStepped:Connect(step)
end

return MonsterVisuals
