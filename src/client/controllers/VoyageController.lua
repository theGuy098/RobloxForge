--!strict
-- Voyager (drapeau `voyage`) : une destination choisie sur la carte, la route pour y aller (logic/Itineraire), une
-- trace de flèches au sol visible par ce joueur seul, un petit panneau avec la distance, et la monture qui suit la
-- route si on le demande. Le trajet s'arrête au premier danger (logic/Trajet). Rien n'est décidé ici pour le jeu :
-- la vitesse reste celle du serveur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Trajet)
local HudLayout = require(Shared.logic.HudLayout)
local Itineraire = require(Shared.logic.Itineraire)
local Trajet = require(Shared.logic.Trajet)
local ui = script.Parent.Parent.ui
local CombatPulse = require(ui.CombatPulse)
local PageManager = require(ui.PageManager)
local Theme = require(ui.Theme)
local TouchMode = require(ui.TouchMode)
local RemoteClient = require(script.Parent.RemoteClient)

type Point = Itineraire.Point
export type But = { x: number, z: number, nom: string }

local VoyageController = {}

local ATTRIBUT = "VoyageVisible"
local PAS_TRACE, NOMBRE_TRACE = 9, 16 -- une flèche tous les 9 studs, sur environ 140 studs
local HORS_ROUTE = 150 -- on recalcule au-delà (studs)
local PAS_PASSAGE = 1200 -- un passage retenu pour le brouillard tous les 1 200 studs
local DUREE_AVIS = 4
local LARGEUR_BOUTONS = 128 -- « suivre » (76), un écart, la croix (44)

local lance = false
local but: But? = nil
local chemin: Itineraire.Chemin? = nil
local rang = 2
local suit = false
local graphe: Itineraire.Graphe? = nil
local connues: { [string]: boolean } = {}
local passages: { Point } = {}
local abonnes: { () -> () } = {}

local avis, avisJusqua = "", 0
local sante, immobile = math.huge, 0
local dernier: Point? = nil
local horloge, horlogeLente, horlogeTrace = 0, 0, 0

local panneau: Frame? = nil
local titre: TextLabel
local detail: TextLabel
local boutonStop: TextButton
local boutonSuivre: TextButton
local trace: Folder? = nil
local barres: { BasePart } = {}

function VoyageController.texte(cle: string): string
	local pack: { [string]: string } = if Strings.getLanguage() == "en"
		then Textes.en
		else Textes.fr
	return pack[cle] or cle
end
local texte = VoyageController.texte

function VoyageController.distance(studs: number): string
	local metres = studs * 0.28
	return if metres < 1000
		then string.format(texte("metres"), math.floor(metres / 10 + 0.5) * 10)
		else string.format(texte("kilometres"), metres / 1000)
end

function VoyageController.duree(secondes: number): string
	return if secondes < 60
		then string.format(texte("secondes"), math.max(1, math.floor(secondes + 0.5)))
		else string.format(texte("minutes"), math.floor(secondes / 60 + 0.5))
end

local function racine(): BasePart?
	local personnage = Players.LocalPlayer.Character
	return if personnage ~= nil
		then personnage:FindFirstChild("HumanoidRootPart") :: BasePart?
		else nil
end

local function humain(): Humanoid?
	local personnage = Players.LocalPlayer.Character
	return if personnage ~= nil then personnage:FindFirstChildOfClass("Humanoid") else nil
end

local function ici(): Point?
	local corps = racine()
	return if corps ~= nil then { x = corps.Position.X, z = corps.Position.Z } else nil
end

local function enSelle(): boolean
	return Players.LocalPlayer:GetAttribute("MountPace") ~= nil
end

local function routes(): Itineraire.Graphe
	local deja = graphe
	if deja then
		return deja
	end
	local neuf = Itineraire.graphe((require :: any)(Shared.data.carte.Routes))
	graphe = neuf
	return neuf
end

-- La monture choisie (ou la première), pour la durée annoncée ; nil sans monture.
local function monture(): any
	if ServerConfig.features.mounts ~= true then
		return nil
	end
	local etat = require(script.Parent.MountController).state()
	local id = etat.mounted or etat.chosen or etat.owned[1]
	for _, m in require(Shared.data.MountData).list do
		if m.id == id then
			return m
		end
	end
	return nil
end

export type Estimation = {
	longueur: number,
	route: boolean,
	aPied: number,
	aMonture: number?,
}

function VoyageController.estimer(x: number, z: number): Estimation?
	local depart = ici()
	if depart == nil then
		return nil
	end
	local c = Itineraire.chemin(routes(), depart, { x = x, z = z })
	local m = monture()
	return {
		longueur = c.longueur,
		route = c.route,
		aPied = Itineraire.aPied(c.longueur),
		aMonture = if m ~= nil then Itineraire.aMonture(c.longueur, m) else nil,
	}
end

function VoyageController.but(): But?
	return but
end

function VoyageController.suit(): boolean
	return suit
end

-- Les points qui restent, du joueur à la destination (pour la carte).
function VoyageController.reste(): { Point }
	local c, depart = chemin, ici()
	local points: { Point } = {}
	if c == nil or depart == nil then
		return points
	end
	table.insert(points, depart)
	for k = rang, #c.points do
		table.insert(points, c.points[k])
	end
	return points
end

function VoyageController.connues(): { [string]: boolean }
	return connues
end

function VoyageController.passages(): { Point }
	local depart = ici()
	local tous = table.clone(passages)
	if depart then
		table.insert(tous, depart)
	end
	return tous
end

function VoyageController.quandChange(fonction: () -> ())
	table.insert(abonnes, fonction)
end

local function prevenir()
	for _, fonction in abonnes do
		fonction()
	end
end

-- Relit les villes découvertes auprès du serveur.
function VoyageController.rafraichir()
	task.spawn(function()
		local appel, ok, reponse = pcall(RemoteClient.invoke, "VoyageEtat")
		if appel and ok and type(reponse) == "table" and type(reponse.villes) == "table" then
			for _, id in reponse.villes do
				if type(id) == "string" then
					connues[id] = true
				end
			end
			prevenir()
		end
	end)
end

local function dire(cle: string)
	avis, avisJusqua = texte(cle), os.clock() + DUREE_AVIS
end

local function cacherTrace()
	for _, piece in barres do
		piece.Transparency = 1
	end
end

local function lacher(raison: string?)
	if not suit then
		return
	end
	suit = false
	local corps, vivant = racine(), humain()
	if corps ~= nil and vivant ~= nil then
		vivant:MoveTo(corps.Position)
	end
	if raison then
		dire("arret_" .. raison)
	end
end

function VoyageController.arreter()
	lacher(nil)
	but, chemin = nil, nil
	cacherTrace()
	prevenir()
end

local function recalculer(depart: Point)
	local vise = but
	if vise then
		chemin = Itineraire.chemin(routes(), depart, vise)
		rang = 2
	end
end

function VoyageController.aller(destination: But)
	local depart = ici()
	if depart == nil then
		return
	end
	lacher(nil)
	but = destination
	avisJusqua = 0
	recalculer(depart)
	horlogeTrace = math.huge
	prevenir()
end

-- La monture suit la route toute seule, ou le joueur reprend les rênes.
function VoyageController.suivre()
	if suit then
		lacher("pilote")
	elseif but ~= nil and enSelle() then
		local vivant = humain()
		suit, immobile = true, 0
		sante = if vivant then vivant.Health else math.huge
	end
end

local controles: any = nil
local function pilote(): boolean
	if controles == nil then
		local scripts = Players.LocalPlayer:FindFirstChild("PlayerScripts")
		local module = if scripts ~= nil then scripts:FindFirstChild("PlayerModule") else nil
		if module == nil then
			return false
		end
		local ok, lus = pcall(function(): any
			return (require :: any)(module):GetControls()
		end)
		controles = if ok then lus else false
	end
	if not controles then
		return false
	end
	local ok, vecteur = pcall(function(): any
		return controles:GetMoveVector()
	end)
	return ok and vecteur.Magnitude > 0.15
end

local function monstreProche(depart: Point): number?
	local dossier = Workspace:FindFirstChild("MonsterVisuals")
	if dossier == nil then
		return nil
	end
	local proche: number? = nil
	for _, monstre in dossier:GetChildren() do
		if monstre:IsA("Model") then
			local p = monstre:GetPivot().Position
			local d = math.sqrt((p.X - depart.x) ^ 2 + (p.Z - depart.z) ^ 2)
			if proche == nil or d < proche then
				proche = d
			end
		end
	end
	return proche
end

-- Une étape : avancer le rang, constater l'arrivée, et mener la monture si elle suit.
local function avancer(dt: number)
	local vise, c, depart = but, chemin, ici()
	if vise == nil or c == nil or depart == nil then
		return
	end
	if Itineraire.distance(depart, vise) <= Trajet.ARRIVE then
		VoyageController.arreter()
		dire("arrive")
		return
	end
	rang = Itineraire.avancer(c.points, rang, depart, 14)
	local avant = c.points[math.max(1, rang - 1)]
	if c.route and rang > 2 and Itineraire.ecart(depart, avant, c.points[rang]) > HORS_ROUTE then
		recalculer(depart)
		return
	end
	if not suit then
		return
	end
	local vivant, corps = humain(), racine()
	if vivant == nil or corps == nil then
		lacher("pied")
		return
	end
	local precedent = dernier
	local avance = if precedent then Itineraire.distance(depart, precedent) else math.huge
	immobile = if avance < 2 * dt then immobile + dt else 0
	dernier = depart
	local blesse = vivant.Health < sante - 0.5
	sante = vivant.Health
	local raison = Trajet.arret({
		enSelle = enSelle(),
		pilote = pilote(),
		blesse = blesse,
		combat = CombatPulse.active(),
		monstre = monstreProche(depart),
		immobile = immobile,
	})
	if raison then
		lacher(raison)
		return
	end
	-- Un point un peu loin devant : la monture ne freine pas à chaque nœud.
	local vers = c.points[rang]
	local k = rang
	while k < #c.points and Itineraire.distance(depart, c.points[k]) < 24 do
		k += 1
		vers = c.points[k]
	end
	vivant:MoveTo(Vector3.new(vers.x, corps.Position.Y, vers.z))
end

-- Trace au sol -------------------------------------------------------------------------------------------------------

-- Un chevron : deux barres fines qui se rejoignent vers l'avant.
local function barre(numero: number): BasePart
	local deja: BasePart? = barres[numero]
	if deja ~= nil and deja.Parent ~= nil then
		return deja
	end
	local dossier = trace
	if dossier == nil or dossier.Parent == nil then
		local neuf = Instance.new("Folder")
		neuf.Name = "TraceVoyage"
		neuf.Parent = Workspace.CurrentCamera
		dossier, trace = neuf, neuf
	end
	local piece = Instance.new("Part")
	piece.Name = "Fleche"
	piece.Anchored = true
	piece.CanCollide = false
	piece.CanQuery = false
	piece.CanTouch = false
	piece.CastShadow = false
	piece.Material = Enum.Material.Neon
	piece.Color = Theme.gold.core
	piece.Size = Vector3.new(0.45, 0.2, 2)
	piece.Parent = dossier
	barres[numero] = piece
	return piece
end

local function cacherChevron(numero: number)
	for k = 2 * numero - 1, 2 * numero do
		if barres[k] then
			barres[k].Transparency = 1
		end
	end
end

local function poserTrace()
	local c, depart, corps = chemin, ici(), racine()
	if c == nil or depart == nil or corps == nil then
		cacherTrace()
		return
	end
	local points = Itineraire.devant(c.points, rang, depart, PAS_TRACE, NOMBRE_TRACE)
	local regle = RaycastParams.new()
	regle.FilterType = Enum.RaycastFilterType.Exclude
	local exclus: { Instance } = {}
	if Players.LocalPlayer.Character then
		table.insert(exclus, Players.LocalPlayer.Character)
	end
	if Workspace.CurrentCamera then
		table.insert(exclus, Workspace.CurrentCamera)
	end
	regle.FilterDescendantsInstances = exclus
	for numero = 1, NOMBRE_TRACE do
		local p = points[numero]
		if p == nil then
			cacherChevron(numero)
			continue
		end
		local touche = Workspace:Raycast(
			Vector3.new(p.x, corps.Position.Y + 60, p.z),
			Vector3.new(0, -200, 0),
			regle
		)
		local y = if touche then touche.Position.Y else corps.Position.Y - 3
		local pied = Vector3.new(p.x, y + 0.2, p.z)
		local sens = CFrame.lookAt(pied, pied + Vector3.new(p.dx, 0, p.dz))
		for cote = 1, 2 do
			local signe = if cote == 1 then -1 else 1
			local piece = barre(2 * numero - 2 + cote)
			piece.CFrame = sens
				* CFrame.new(signe * 0.65, 0, 0)
				* CFrame.Angles(0, signe * math.rad(40), 0)
			piece.Transparency = 0.15
		end
	end
end

-- Panneau --------------------------------------------------------------------------------------------------------------

local function occupe(): boolean
	local joueur = Players.LocalPlayer
	return PageManager.current() ~= nil
		or joueur:GetAttribute(HudLayout.DRAWER_ATTRIBUTE) == true
		or CombatPulse.active()
		or HudLayout.outranked(ATTRIBUT, function(nom: string): boolean
			return joueur:GetAttribute(nom) == true
		end)
end

local function ecrire()
	local cadre = panneau
	if cadre == nil then
		return
	end
	local vise, c = but, chemin
	local annonce = os.clock() < avisJusqua
	local montre = (vise ~= nil or annonce) and not occupe()
	cadre.Visible = montre
	Players.LocalPlayer:SetAttribute(ATTRIBUT, if montre then true else nil)
	if not montre then
		return
	end
	boutonStop.Visible = vise ~= nil and not annonce
	boutonSuivre.Visible = vise ~= nil and not annonce and (suit or enSelle())
	boutonSuivre.Text = texte(if suit then "lacher" else "suivre")
	if annonce or vise == nil or c == nil then
		-- Un avis prend tout le panneau, sur deux lignes.
		titre.Text, titre.TextWrapped = avis, true
		titre.Size = UDim2.new(1, -12, 0, 40)
		detail.Visible = false
		return
	end
	titre.Text, titre.TextWrapped = string.format(texte("vers"), vise.nom), false
	titre.Size = UDim2.new(1, -LARGEUR_BOUTONS - 8, 0, 20)
	local reste = Itineraire.longueur(VoyageController.reste())
	local m = if enSelle() then monture() else nil
	local secondes = if m then Itineraire.aMonture(reste, m) else Itineraire.aPied(reste)
	detail.Text = string.format(
		texte("reste"),
		VoyageController.distance(reste),
		VoyageController.duree(secondes)
	)
	detail.Visible = true
end

local function construire()
	local ecran = Instance.new("ScreenGui")
	ecran.Name = "Voyage"
	ecran.ResetOnSpawn = false
	ecran.DisplayOrder = 3
	ecran.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	ecran.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	ecran.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local element = HudLayout.get("voyage")
	local cadre = Theme.parchment(ecran, UDim2.fromOffset(element.w, element.h))
	cadre.Name = "Trajet"
	cadre.Visible = false
	TouchMode.place(cadre, "voyage")

	local function ligne(nom: string, y: number): TextLabel
		local label = Theme.label(cadre, "", 15, Theme.colors.text)
		label.Name = nom
		label.AutomaticSize = Enum.AutomaticSize.None
		label.Position = UDim2.fromOffset(6, y)
		label.Size = UDim2.new(1, -LARGEUR_BOUTONS - 8, 0, 20)
		label.TextTruncate = Enum.TextTruncate.AtEnd
		label.TextWrapped = false
		return label
	end
	titre = ligne("Titre", 2)
	detail = ligne("Detail", 22)

	local function bouton(nom: string, droite: number, largeur: number, couleur: Color3): TextButton
		local b = Theme.button(cadre, "", couleur, UDim2.fromOffset(largeur, 44))
		b.Name = nom
		b.TextSize = 15
		b.AnchorPoint = Vector2.new(1, 0)
		b.Position = UDim2.new(1, -droite, 0, 0)
		PageManager.addPressFeedback(b)
		return b
	end
	boutonStop = bouton("Arreter", 0, 44, Theme.colors.bad)
	boutonStop.Text = "X"
	boutonSuivre = bouton("Suivre", 52, LARGEUR_BOUTONS - 52, Theme.gold.core)
	boutonSuivre.Activated:Connect(function()
		VoyageController.suivre()
		ecrire()
	end)
	boutonStop.Activated:Connect(function()
		VoyageController.arreter()
		ecrire()
	end)
	panneau = cadre
end

local function etape(dt: number)
	horloge += dt
	horlogeLente += dt
	horlogeTrace += dt
	if horloge >= 0.1 then
		avancer(horloge)
		horloge = 0
	end
	if horlogeTrace >= 0.25 then
		horlogeTrace = 0
		poserTrace()
	end
	if horlogeLente >= 0.4 then
		horlogeLente = 0
		local depart = ici()
		local dernierPassage = passages[#passages]
		if
			depart
			and (dernierPassage == nil or Itineraire.distance(depart, dernierPassage) >= PAS_PASSAGE)
			and #passages < 400
		then
			table.insert(passages, depart)
		end
		ecrire()
	end
end

function VoyageController.start()
	if lance or (ServerConfig.features :: any).voyage ~= true then
		return
	end
	lance = true
	construire()
	RunService.Heartbeat:Connect(etape)
	VoyageController.rafraichir()
end

return VoyageController
