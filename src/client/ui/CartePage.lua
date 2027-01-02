--!strict
-- La grande carte : le continent vu de haut, les lieux ouverts, un repère personnel. Un doigt déplace, deux doigts
-- (ou la molette) zooment, un toucher choisit un lieu ou pose le repère. Avec le voyage libre (balade), « Y aller »
-- et l'appui long emmènent le joueur. Tout se fait du pouce droit : liste, bouton et zoom sont à droite.
-- Calculs dans logic/CarteVue ; images dans data/carte/CarteImages ; rien n'est lu dans le monde.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local CarteImages = require(Shared.data.carte.CarteImages)
local ServerConfig = require(Shared.data.ServerConfig)
local CarteNoms = require(Shared.data.carte.CarteNoms)
local CarteVue = require(Shared.logic.CarteVue)
local CarteReglages = require(script.Parent.CarteReglages)
local CarteTexte = require(script.Parent.CarteTexte)
local CarteVoyage = require(script.Parent.CarteVoyage)
local PageManager = require(script.Parent.PageManager)
local Theme = require(script.Parent.Theme)
-- Drapeau `voyage`, éteint : rien n'est chargé et la carte reste telle quelle.
local Trajet: any = if (ServerConfig.features :: any).voyage == true
	then (require :: any)((script.Parent :: any)["CarteTrajet"]) -- envoyé par le bloc « voyage » d'init.client
	else nil

type Lieu = CarteVoyage.Lieu
type Choix = { id: string, x: number, z: number, nom: string }

local CartePage = {}

local CARTE = "map" -- nom de la carte pour PageManager (geste du rouleau)
local GAP = Theme.gap
local CIBLE = Theme.touchSize
-- Panneau de droite : part de la largeur, et bornes (px).
local PANNEAU_PART, PANNEAU_MIN, PANNEAU_MAX = 0.34, 204, 290
local RANGEE = 48 -- hauteur d'un lieu dans la liste (px)
local PIED = 40 -- hauteur du message au-dessus de « Y aller » (px)
local TAILLE_PASTILLE = 15 -- corps du nom dans une pastille
local MARGE_CADRAGE = 70 -- place des pastilles autour des lieux à l'ouverture (px)
-- Un appui qui bouge de plus de GLISSE px déplace la carte ; immobile LONG secondes, il fait partir.
local GLISSE, LONG = 9, 0.55
local PAS_ZOOM = 1.8
local TROP_FIN = 5 -- une image est demandée à partir de ce nombre de ses pixels par pixel d'écran
local VOISINAGE = 5000 -- la carte s'ouvre sur les lieux à cette distance du joueur (studs)
local VUE_LIEU = 1.6 -- zoom sur un lieu choisi dans la liste (studs par pixel)
-- Zooms (studs par pixel) où s'écrivent les villes et les régions.
local VILLES_DE, VILLES_A, REGIONS_DE = 9, 70, 22
local PASTILLES_A = 40 -- plus loin, les pastilles d'un même coin couvriraient le pays : seuls restent les points
local VITESSE = 13 -- glissement de la vue vers son but (par seconde)
local DUREE_MESSAGE = 4 -- secondes

local gui: ScreenGui? = nil
local carte: Frame
local couche: Frame
local etiquettes: Frame
local brume: Frame?
local liste: ScrollingFrame
local message: TextLabel
local partir: TextButton
local commandes: Frame
local boussole: TextLabel

local ouverte = false
local vue: CarteVue.Vue = { x = 0, z = 0, echelle = 64, w = 1, h = 1 }
local but: CarteVue.Vue? = nil
local sale = false
local lieux: { Lieu } = {}
local etatLieux: "attente" | "recus" | "panne" = "attente"
local choix: Choix? = nil
local repere: CarteVue.Point? = nil
local messageJusqua = 0
local connexions: { RBXScriptConnection } = {}
local images: { [string]: ImageLabel } = {}
local abonnes: { () -> () } = {}

local remplirListe: () -> ()

local function lieuxAffiches(): { Lieu }
	local connus: { Lieu } = if CarteVoyage.permis() then lieux else CarteNoms.points :: any
	return if Trajet then Trajet.lieux(connus) else connus
end

-- Lieux ouverts connus, pour la minicarte.
function CartePage.lieux(): { Lieu }
	return lieux
end

function CartePage.repere(): CarteVue.Point?
	return repere
end

-- Prévient quand le repère ou les lieux changent.
function CartePage.quandChange(fonction: () -> ())
	table.insert(abonnes, fonction)
end

local function prevenir()
	for _, fonction in abonnes do
		fonction()
	end
end

local function racine(): BasePart?
	local personnage = Players.LocalPlayer.Character
	return if personnage ~= nil
		then personnage:FindFirstChild("HumanoidRootPart") :: BasePart?
		else nil
end

local function largeurTexte(texte: string, taille: number): number
	return TextService:GetTextSize(texte, taille, Theme.fonts.body, Vector2.new(1000, 100)).X
end

-- Dessin de la planche d'icônes, ou un losange d'or tant que la planche n'est pas en ligne.
function CartePage.icone(parent: Instance, nom: string, taille: number): GuiObject
	local case = CarteImages.icones.places[nom]
	if CarteImages.icones.image ~= "" and case ~= nil then
		local cote = CarteImages.icones.cote
		local image = Instance.new("ImageLabel")
		image.AnchorPoint = Vector2.new(0.5, 0.5)
		image.BackgroundTransparency = 1
		image.Image = CarteImages.icones.image
		image.ImageRectOffset = Vector2.new(case[1] * cote, case[2] * cote)
		image.ImageRectSize = Vector2.new(cote, cote)
		image.Size = UDim2.fromOffset(taille, taille)
		image.Parent = parent
		return image
	end
	local losange = Theme.frame(parent, Theme.gold.core, UDim2.fromOffset(taille / 2, taille / 2))
	losange.AnchorPoint = Vector2.new(0.5, 0.5)
	losange.Rotation = 45
	Theme.stroke(losange, Theme.map.ink, 1.5)
	return losange
end

-- Panneau ----------------------------------------------------------------------------------------------------------

local function dire(cle: string, mauvais: boolean)
	message.Text = CarteTexte.get(cle)
	message.TextColor3 = if mauvais then Theme.colors.bad else Theme.colors.text
	messageJusqua = os.clock() + DUREE_MESSAGE
end

-- Pied du panneau : le lieu choisi, ou ce qu'il faut faire. Un message en cours garde sa place.
local function ecrirePied()
	local actuel = choix
	if os.clock() >= messageJusqua then
		messageJusqua = 0
		message.TextColor3 = Theme.colors.text
		message.Text = if actuel ~= nil
			then actuel.nom
			else CarteTexte.get(if CarteVoyage.permis() then "choisir" else "voir")
	end
	partir.Visible = CarteVoyage.permis() or (Trajet ~= nil and actuel ~= nil)
	partir.BackgroundColor3 = if actuel ~= nil then Theme.gold.core else Theme.colors.panelAlt
	partir.TextColor3 = if actuel ~= nil then Theme.gold.ink else Theme.colors.muted
	PageManager.setInactive(partir, actuel == nil)
end

local function choisir(nouveau: Choix?)
	choix = nouveau
	messageJusqua = 0
	ecrirePied()
	remplirListe()
	sale = true
end

local function rapprocher(x: number, z: number, echelle: number)
	local vise = CarteVue.borner({ x = x, z = z, echelle = echelle, w = vue.w, h = vue.h })
	if GuiService.ReducedMotionEnabled then
		vue, but = vise, nil
	else
		but = vise
	end
	sale = true
end

local function voyager(ou: Choix)
	task.spawn(function()
		local refus = CarteVoyage.aller(ou.id, ou.x, ou.z, ou.nom, function()
			CartePage.fermer()
		end)
		if refus ~= nil and ouverte then
			dire(refus, true)
		end
	end)
end

local function poserRepere(x: number, z: number)
	repere = { x = x, z = z }
	choisir({ id = "", x = x, z = z, nom = CarteTexte.get("ce_point") })
	prevenir()
end

local function ligneListe(texte: string, ordre: number, choisie: boolean, quand: () -> ())
	local bouton = Theme.button(
		liste,
		texte,
		if choisie then Theme.colors.accentDeep else Theme.colors.accent,
		UDim2.new(1, -6, 0, RANGEE)
	)
	bouton.LayoutOrder = ordre
	bouton.Font = Theme.fonts.body
	bouton.TextSize = 16
	bouton.TextWrapped = true
	bouton.Activated:Connect(quand)
	PageManager.addPressFeedback(bouton)
	local contour = bouton:FindFirstChildOfClass("UIStroke")
	if choisie and contour ~= nil then
		contour.Color, contour.Thickness = Theme.gold.core, 2.5
	end
end

local function titreListe(texte: string, ordre: number, taille: number)
	local label = Theme.label(liste, texte, taille, Theme.colors.text)
	label.LayoutOrder = ordre
	label.Size = UDim2.new(1, -6, 0, 0)
end

remplirListe = function()
	Theme.clear(liste)
	local actuel = choix
	if Trajet and actuel ~= nil then
		Trajet.fiche(liste, actuel, function()
			choisir(nil)
		end)
		liste.CanvasPosition = Vector2.zero
		return
	end
	local histoire = Trajet and Trajet.monBut()
	if histoire then
		ligneListe(histoire.nom, 0, false, function()
			choisir(histoire)
			rapprocher(histoire.x, histoire.z, math.min(vue.echelle, VUE_LIEU))
		end)
	end
	if CarteVoyage.permis() and etatLieux ~= "recus" then
		local cle = if etatLieux == "attente" then "chargement" else "refus_panne"
		titreListe(CarteTexte.get(cle), 1, 16)
	elseif #lieuxAffiches() == 0 then
		titreListe(CarteTexte.get("aucun"), 1, 16)
	end
	for rang, lieu in lieuxAffiches() do
		local nom = CarteTexte.nom(lieu)
		ligneListe(nom, 1 + rang, actuel ~= nil and actuel.id == lieu.id, function()
			choisir({ id = lieu.id, x = lieu.x, z = lieu.z, nom = nom })
			rapprocher(lieu.x, lieu.z, math.min(vue.echelle, VUE_LIEU))
		end)
	end
	if CarteVoyage.permis() then
		titreListe(CarteTexte.get("aide"), 899, 15)
	end
	-- Réglages de la minicarte, au bas de la liste.
	titreListe(CarteTexte.get("minicarte"), 900, 18)
	local sens = CarteTexte.get(if CarteReglages.tourne() then "tourne" else "fixe")
	ligneListe(sens, 901, false, function()
		CarteReglages.mettreTourne(not CarteReglages.tourne())
		remplirListe()
	end)
	ligneListe(CarteTexte.get("portee_" .. CarteReglages.portee()), 902, false, function()
		CarteReglages.changerPortee()
		remplirListe()
	end)
end

-- Dessin ------------------------------------------------------------------------------------------------------------

local function imageDe(tuile: CarteVue.Tuile): ImageLabel
	local connue: ImageLabel? = images[tuile.id]
	if connue then
		return connue
	end
	local neuve = Instance.new("ImageLabel")
	neuve.Name = "Image_" .. tuile.id
	neuve.BackgroundTransparency = 1
	neuve.Image = tuile.image
	neuve.Parent = couche
	images[tuile.id] = neuve
	return neuve
end

local function poserImages()
	local voulues: { [string]: boolean } = {}
	for rang, tuile in CarteVue.tuilesVisibles(CarteImages.tuiles, vue, TROP_FIN) do
		voulues[tuile.id] = true
		local image = imageDe(tuile)
		local x0, y0 = CarteVue.versEcran(vue, tuile.x0, tuile.z0)
		local cote = tuile.cote / vue.echelle
		image.ZIndex = rang
		image.Position = UDim2.fromOffset(x0, y0)
		image.Size = UDim2.fromOffset(cote, cote)
		image.Visible = true
	end
	for id, image in images do
		if not voulues[id] then
			image.Visible = false
		end
	end
end

local function poserNom(texte: string, taille: number, rect: CarteVue.Rect)
	local label = Theme.label(etiquettes, texte, taille, Theme.map.ink)
	label.Name = "Nom"
	label.AutomaticSize = Enum.AutomaticSize.None
	label.Position = UDim2.fromOffset(rect.x0, rect.y0)
	label.Size = UDim2.fromOffset(rect.x1 - rect.x0, rect.y1 - rect.y0)
	label.TextStrokeColor3 = Theme.map.place
	label.TextStrokeTransparency = 0.25
	label.TextWrapped = false
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.ZIndex = 3
end

local function poserPastille(lieu: Lieu, rect: CarteVue.Rect, choisie: boolean)
	local nom = CarteTexte.nom(lieu)
	local bouton = Instance.new("TextButton")
	bouton.Name = "Pastille_" .. lieu.id
	bouton.AutoButtonColor = false
	bouton.BackgroundColor3 = if choisie then Theme.gold.light else Theme.gold.core
	bouton.Font = Theme.fonts.body
	bouton.Position = UDim2.fromOffset(rect.x0, rect.y0)
	bouton.Size = UDim2.fromOffset(rect.x1 - rect.x0, rect.y1 - rect.y0)
	bouton.Text = nom
	bouton.TextColor3 = Theme.gold.ink
	bouton.TextSize = TAILLE_PASTILLE
	bouton.ZIndex = 5
	bouton.Parent = etiquettes
	Theme.corner(bouton, CIBLE // 2)
	local bord = if choisie then Theme.map.place else Theme.map.ink
	Theme.stroke(bouton, bord, if choisie then 3 else 1.5)
	bouton.Activated:Connect(function()
		choisir({ id = lieu.id, x = lieu.x, z = lieu.z, nom = nom })
	end)
end

local function poserPoint(
	x: number,
	z: number,
	nom: string,
	taille: number,
	rang: number
): GuiObject?
	local px, py = CarteVue.versEcran(vue, x, z)
	if px < 0 or py < 0 or px > vue.w or py > vue.h then
		return nil
	end
	local objet = CartePage.icone(etiquettes, nom, taille)
	objet.Name = "Point_" .. nom
	objet.Position = UDim2.fromOffset(px, py)
	objet.ZIndex = rang
	return objet
end

-- Rectangle d'une commande posée sur la carte, dans le repère de la carte.
local function obstacle(objet: GuiObject): CarteVue.Rect
	local coin = objet.AbsolutePosition - carte.AbsolutePosition
	local taille = objet.AbsoluteSize
	return { x0 = coin.X, y0 = coin.Y, x1 = coin.X + taille.X, y1 = coin.Y + taille.Y }
end

local function dessiner()
	poserImages()
	Theme.clear(etiquettes)
	if Trajet and brume then
		Trajet.brouillard(brume, vue)
		Trajet.route(etiquettes, vue)
		local vise = Trajet.destination()
		if vise then
			poserPoint(vise.x, vise.z, "repere", 30, 6)
		end
	end
	local boss = (require(script.Parent.QuestMarker) :: any).evenement()
	if boss then
		poserPoint(boss.x, boss.z, "repere", 34, 7)
	end
	local demandes: { CarteVue.Etiquette } = {}
	local textes: { [string]: { texte: string, taille: number } } = {}
	local parId: { [string]: Lieu } = {}
	local actuel = choix

	for rang, lieu in lieuxAffiches() do
		local id = "lieu_" .. lieu.id
		parId[id] = lieu
		local px, py = CarteVue.versEcran(vue, lieu.x, lieu.z)
		local choisi = actuel ~= nil and actuel.id == lieu.id
		if choisi or vue.echelle < PASTILLES_A then
			table.insert(demandes, {
				id = id,
				x = px,
				y = py,
				w = math.ceil(largeurTexte(CarteTexte.nom(lieu), TAILLE_PASTILLE)) + 26,
				h = CIBLE,
				priorite = if choisi then 0 else rang,
			})
		end
		poserPoint(lieu.x, lieu.z, "lieu", 20, 4)
	end
	local function noms(
		source: { CarteNoms.Lieu },
		prefixe: string,
		taille: number,
		priorite: number
	)
		for _, nom in source do
			local id = prefixe .. nom.id
			local texte = CarteTexte.nom(nom)
			local px, py = CarteVue.versEcran(vue, nom.x, nom.z)
			textes[id] = { texte = texte, taille = taille }
			table.insert(demandes, {
				id = id,
				x = px,
				y = py,
				w = math.ceil(largeurTexte(texte, taille)) + 6,
				h = taille + 6,
				priorite = priorite,
				centree = true,
			})
		end
	end
	if vue.echelle > REGIONS_DE then
		noms(CarteNoms.regions, "region_", 17, 100)
	end
	if vue.echelle > VILLES_DE and vue.echelle < VILLES_A then
		noms(CarteNoms.villes, "ville_", 15, 200)
	end

	local gardes = { obstacle(commandes), obstacle(boussole) }
	for id, rect in CarteVue.disposer(demandes, gardes, vue.w, vue.h, GAP) do
		local lieu = parId[id]
		if lieu ~= nil then
			poserPastille(lieu, rect, actuel ~= nil and actuel.id == lieu.id)
		else
			poserNom(textes[id].texte, textes[id].taille, rect)
		end
	end

	local marque = repere
	if marque ~= nil then
		poserPoint(marque.x, marque.z, "repere", 30, 6)
	end
	local corps = racine()
	if corps ~= nil then
		local fleche = poserPoint(corps.Position.X, corps.Position.Z, "fleche", 30, 7)
		if fleche ~= nil and fleche:IsA("ImageLabel") then
			local regard = corps.CFrame.LookVector
			fleche.Rotation = CarteVue.cap(regard.X, regard.Z)
		end
	end
end

-- Chaque image, carte ouverte : la vue glisse vers son but ; rien n'est redessiné si rien n'a bougé.
local function avancer(dt: number)
	local vise = but
	if vise ~= nil then
		local part = 1 - math.exp(-dt * VITESSE)
		vue.x += (vise.x - vue.x) * part
		vue.z += (vise.z - vue.z) * part
		-- Le zoom avance en proportion : même vitesse apparente de près et de loin.
		vue.echelle *= (vise.echelle / vue.echelle) ^ part
		if
			math.abs(vise.x - vue.x) + math.abs(vise.z - vue.z) < vue.echelle / 2
			and math.abs(vise.echelle / vue.echelle - 1) < 0.005
		then
			vue, but = vise, nil
		end
		sale = true
	end
	if messageJusqua > 0 and os.clock() >= messageJusqua then
		ecrirePied()
	end
	if sale then
		sale = false
		dessiner()
	end
end

-- Doigts et souris --------------------------------------------------------------------------------------------------

type Appui = { entree: InputObject, depart: Vector2, bouge: boolean, consomme: boolean }
local appui: Appui? = nil
local doigts: { [InputObject]: Vector2 } = {}

local function position(entree: InputObject): Vector2
	return Vector2.new(entree.Position.X, entree.Position.Y) - carte.AbsolutePosition
end

-- Doigts posés sur la carte, toujours dans le même ordre tant qu'aucun ne se lève.
local function poses(): { Vector2 }
	local tous: { Vector2 } = {}
	for _, ou in doigts do
		table.insert(tous, ou)
	end
	return tous
end

local function commence(entree: InputObject)
	local genre = entree.UserInputType
	if genre ~= Enum.UserInputType.Touch and genre ~= Enum.UserInputType.MouseButton1 then
		return
	end
	but = nil
	doigts[entree] = position(entree)
	if #poses() > 1 then
		-- Deux doigts : ni toucher, ni appui long.
		if appui ~= nil then
			appui.consomme = true
		end
		return
	end
	local mien: Appui =
		{ entree = entree, depart = position(entree), bouge = false, consomme = false }
	appui = mien
	if not CarteVoyage.permis() then
		return
	end
	task.delay(LONG, function()
		if appui == mien and not mien.bouge and not mien.consomme and ouverte then
			mien.consomme = true
			local x, z = CarteVue.versMonde(vue, mien.depart.X, mien.depart.Y)
			poserRepere(x, z)
			voyager({ id = "", x = x, z = z, nom = CarteTexte.get("ce_point") })
		end
	end)
end

local function bouge(entree: InputObject)
	local ici = position(entree)
	-- La souris bouge sous un autre objet que celui de son appui.
	if entree.UserInputType == Enum.UserInputType.MouseMovement then
		if appui == nil or appui.entree.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		entree = appui.entree
	end
	local avant: Vector2? = doigts[entree]
	if not avant then
		return
	end
	local avants = poses()
	if #avants > 1 then
		doigts[entree] = ici
		local a, b = avants[1], avants[2]
		local apres = poses()
		local c, d = apres[1], apres[2]
		local milieuAvant, milieu = (a + b) / 2, (c + d) / 2
		vue = CarteVue.glisser(vue, milieu.X - milieuAvant.X, milieu.Y - milieuAvant.Y)
		local facteur = math.max((c - d).Magnitude, 20) / math.max((a - b).Magnitude, 20)
		vue = CarteVue.zoomer(vue, facteur, milieu.X, milieu.Y)
		sale = true
		return
	end
	local mien = appui
	if mien == nil or mien.entree ~= entree then
		return
	end
	mien.bouge = mien.bouge or (ici - mien.depart).Magnitude > GLISSE
	if mien.bouge then
		vue = CarteVue.glisser(vue, ici.X - avant.X, ici.Y - avant.Y)
		doigts[entree] = ici
		sale = true
	end
end

local function finit(entree: InputObject)
	if not doigts[entree] then
		return
	end
	doigts[entree] = nil
	local mien = appui
	if mien == nil or mien.entree ~= entree then
		return
	end
	appui = nil
	if not mien.bouge and not mien.consomme then
		poserRepere(CarteVue.versMonde(vue, mien.depart.X, mien.depart.Y))
	end
end

local function molette(entree: InputObject)
	if entree.UserInputType == Enum.UserInputType.MouseWheel then
		local ici = position(entree)
		but = nil
		vue = CarteVue.zoomer(vue, 1.25 ^ entree.Position.Z, ici.X, ici.Y)
		sale = true
	end
end

local function zoomCentre(facteur: number)
	local vise = CarteVue.zoomer(but or vue, facteur, vue.w / 2, vue.h / 2)
	rapprocher(vise.x, vise.z, vise.echelle)
end

-- Construction ------------------------------------------------------------------------------------------------------

local function commande(nom: string, texte: string, ordre: number, quand: () -> ())
	local bouton = Theme.button(commandes, texte, Theme.night.panel, UDim2.fromOffset(CIBLE, CIBLE))
	bouton.Name = nom
	bouton.Font = Theme.fonts.body
	bouton.LayoutOrder = ordre
	bouton.TextColor3 = Theme.night.text
	bouton.TextSize = if #texte > 1 then 15 else 28
	local contour = bouton:FindFirstChildOfClass("UIStroke")
	if contour ~= nil then
		contour.Color = Theme.night.trim
	end
	bouton.Activated:Connect(quand)
	PageManager.addPressFeedback(bouton)
end

local function construireCarte(cadre: Frame)
	carte = Theme.frame(cadre, Theme.rgb(CarteImages.mer))
	carte.Name = "Monde"
	carte.ClipsDescendants = true
	Theme.corner(carte, 3) -- presque carré : ClipsDescendants coupe les images à angle droit
	Theme.stroke(carte, Theme.colors.trim, 3)

	local function plan(nom: string, rang: number): Frame
		local calque = Instance.new("Frame")
		calque.Name = nom
		calque.BackgroundTransparency = 1
		calque.Size = UDim2.fromScale(1, 1)
		calque.ZIndex = rang
		calque.Parent = carte
		return calque
	end
	couche = plan("Images", 1)
	-- Le fond de carte : commandes, nord et repères se posent exprès dessus.
	couche:SetAttribute("CalqueVoulu", true)

	local surface = Instance.new("TextButton")
	surface.Name = "Surface"
	surface.AutoButtonColor = false
	surface.BackgroundTransparency = 1
	surface.Size = UDim2.fromScale(1, 1)
	surface.Text = ""
	surface.ZIndex = 2
	surface.Parent = carte
	surface.InputBegan:Connect(commence)
	surface.InputChanged:Connect(molette)

	if Trajet then
		local calque = plan("Brouillard", 2)
		calque:SetAttribute("CalqueVoulu", true)
		brume = calque
	end

	etiquettes = plan("Etiquettes", 3)

	boussole = Theme.label(carte, CarteTexte.get("nord"), 18, Theme.night.text)
	boussole.Name = "Nord"
	boussole.AutomaticSize = Enum.AutomaticSize.None
	boussole.BackgroundColor3 = Theme.night.panel
	boussole.BackgroundTransparency = 0.2
	boussole.Font = Theme.fonts.title
	boussole.Position = UDim2.fromOffset(GAP, GAP)
	boussole.Size = UDim2.fromOffset(30, 30)
	boussole.TextXAlignment = Enum.TextXAlignment.Center
	boussole.TextYAlignment = Enum.TextYAlignment.Center
	boussole.ZIndex = 8
	Theme.corner(boussole, 15)
	Theme.stroke(boussole, Theme.night.trim, 1.5)

	commandes = plan("Commandes", 8)
	commandes.AnchorPoint = Vector2.new(1, 1)
	commandes.Position = UDim2.new(1, -GAP, 1, -GAP)
	commandes.Size = UDim2.fromOffset(CIBLE, CIBLE * 3 + GAP * 2)
	Theme.listLayout(commandes, GAP)
	commande("Plus", "+", 1, function()
		zoomCentre(PAS_ZOOM)
	end)
	commande("Moins", "-", 2, function()
		zoomCentre(1 / PAS_ZOOM)
	end)
	commande("Moi", CarteTexte.get("moi"), 3, function()
		local corps = racine()
		if corps ~= nil then
			rapprocher(corps.Position.X, corps.Position.Z, math.min(vue.echelle, VUE_LIEU))
		end
	end)
end

local function construirePanneau(panneau: Frame)
	local titre = Theme.title(panneau, CarteTexte.get("titre"))
	titre.Name = "Titre"
	titre.AutomaticSize = Enum.AutomaticSize.None
	titre.Position = UDim2.fromOffset(12, 6)
	titre.Size = UDim2.new(1, -(CIBLE + 28), 0, CIBLE)
	titre.TextYAlignment = Enum.TextYAlignment.Center
	local fermer = Theme.button(panneau, "X", Theme.colors.bad, UDim2.fromOffset(CIBLE, CIBLE))
	fermer.Name = "Fermer"
	fermer.AnchorPoint = Vector2.new(1, 0)
	fermer.Position = UDim2.new(1, -6, 0, 6)
	fermer.Activated:Connect(function()
		CartePage.fermer()
	end)
	PageManager.addPressFeedback(fermer)

	partir = Theme.button(
		panneau,
		CarteTexte.get("y_aller"),
		Theme.gold.core,
		UDim2.new(1, -16, 0, RANGEE)
	)
	partir.Name = "YAller"
	partir.AnchorPoint = Vector2.new(0.5, 1)
	partir.Position = UDim2.new(0.5, 0, 1, -8)
	partir.TextSize = 20
	partir.Activated:Connect(function()
		local actuel = choix
		if actuel == nil then
			dire("choisir", false)
		elseif Trajet then
			CartePage.fermer()
			Trajet.partir(actuel)
		else
			voyager(actuel)
		end
	end)

	local bas = 8 + (if CarteVoyage.permis() or Trajet then RANGEE + 4 else 0)
	message = Theme.label(panneau, "", 15, Theme.colors.text)
	message.Name = "Message"
	message.AnchorPoint = Vector2.new(0, 1)
	message.AutomaticSize = Enum.AutomaticSize.None
	message.Position = UDim2.new(0, 8, 1, -bas)
	message.Size = UDim2.new(1, -16, 0, PIED)
	message.TextXAlignment = Enum.TextXAlignment.Center
	message.TextYAlignment = Enum.TextYAlignment.Center

	local haut = CIBLE + 14
	liste = Instance.new("ScrollingFrame")
	liste.Name = "Lieux"
	liste.AutomaticCanvasSize = Enum.AutomaticSize.Y
	liste.BackgroundTransparency = 1
	liste.BorderSizePixel = 0
	liste.CanvasSize = UDim2.new()
	liste.Position = UDim2.fromOffset(8, haut)
	liste.ScrollBarThickness = 6
	liste.ScrollingDirection = Enum.ScrollingDirection.Y
	liste.Size = UDim2.new(1, -12, 1, -(haut + bas + PIED + 4))
	liste.Parent = panneau
	Theme.listLayout(liste, GAP)
	-- Place du contour des boutons, que la liste couperait.
	Theme.padding(liste, 3)
end

local function construire(): ScreenGui
	local ecran = Instance.new("ScreenGui")
	ecran.Name = "Carte"
	ecran.ClipToDeviceSafeArea = false
	ecran.DisplayOrder = 30
	ecran.Enabled = false
	ecran.ResetOnSpawn = false
	ecran.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	ecran.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- Couvre aussi l'encoche et la barre du haut ; prend tous les appuis.
	local fond = Instance.new("TextButton")
	fond.Name = "Fond"
	fond.AutoButtonColor = false
	fond.BackgroundColor3 = Theme.colors.backdrop
	fond.BackgroundTransparency = 0.25
	fond.BorderSizePixel = 0
	fond.Position = UDim2.fromOffset(-120, -120)
	fond.Size = UDim2.new(1, 240, 1, 240)
	fond.Text = ""
	fond.ZIndex = 0
	fond.Parent = ecran

	local cadre = Instance.new("Frame")
	cadre.Name = "Cadre"
	cadre.BackgroundTransparency = 1
	cadre.Position = UDim2.fromOffset(GAP, 4)
	cadre.Size = UDim2.new(1, -2 * GAP, 1, -(4 + GAP))
	cadre.Parent = ecran

	construireCarte(cadre)
	local panneau = Theme.parchment(cadre)
	panneau.Name = "Panneau"
	panneau.AnchorPoint = Vector2.new(1, 0)
	panneau.Position = UDim2.fromScale(1, 0)
	construirePanneau(panneau)

	local function mesurer()
		local taille = cadre.AbsoluteSize
		local largeur = math.clamp(math.floor(taille.X * PANNEAU_PART), PANNEAU_MIN, PANNEAU_MAX)
		local pris = largeur + GAP + 4
		panneau.Size = UDim2.new(0, largeur, 1, 0)
		carte.Size = UDim2.new(1, -pris, 1, 0)
		vue = CarteVue.borner({
			x = vue.x,
			z = vue.z,
			echelle = vue.echelle,
			w = math.max(1, taille.X - pris),
			h = math.max(1, taille.Y),
		})
		but, sale = nil, true
	end
	cadre:GetPropertyChangedSignal("AbsoluteSize"):Connect(mesurer)
	mesurer()
	return ecran
end

-- À l'ouverture : les lieux ouverts autour du joueur (les autres sont dans la liste) ; sans aucun lieu, les alentours du joueur.
local function cadrer()
	local points: { CarteVue.Point } = {}
	for _, lieu in lieuxAffiches() do
		table.insert(points, { x = lieu.x, z = lieu.z })
	end
	local corps = racine()
	if corps ~= nil then
		local x, z = corps.Position.X, corps.Position.Z
		if #points == 0 then
			points = { { x = x - 400, z = z - 400 }, { x = x + 400, z = z + 400 } }
		else
			points = CarteVue.voisins(points, x, z, VOISINAGE)
			table.insert(points, { x = x, z = z })
		end
	end
	-- La colonne des commandes, à droite, ne compte pas dans la place libre.
	local colonne = CIBLE + 2 * GAP
	local cadree = CarteVue.cadrer(points, vue.w - colonne, vue.h, MARGE_CADRAGE)
	vue = CarteVue.borner({
		x = cadree.x + colonne / 2 * cadree.echelle,
		z = cadree.z,
		echelle = cadree.echelle,
		w = vue.w,
		h = vue.h,
	})
	but, sale = nil, true
end

-- Demande les lieux au serveur ; sans effet hors du voyage libre.
function CartePage.chercherLieux()
	if not CarteVoyage.permis() then
		return
	end
	task.spawn(function()
		local recus = CarteVoyage.lieux()
		local premiers = etatLieux ~= "recus"
		if recus ~= nil then
			lieux, etatLieux = recus, "recus"
			prevenir()
		elseif premiers then
			etatLieux = "panne"
		end
		if ouverte then
			remplirListe()
			sale = true
			if recus ~= nil and premiers and choix == nil then
				cadrer()
			end
		end
	end)
end

local function montrer()
	if ouverte then
		return
	end
	local ecran = gui or construire()
	gui = ecran
	ouverte = true
	PageManager.capture(CARTE, CartePage.fermer)
	ecran.Enabled = true
	choix, messageJusqua, appui = nil, 0, nil
	table.clear(doigts)
	cadrer()
	ecrirePied()
	remplirListe()
	liste.CanvasPosition = Vector2.zero
	CartePage.chercherLieux()
	if Trajet then
		Trajet.ouvrir()
	end
	table.insert(connexions, UserInputService.InputChanged:Connect(bouge))
	table.insert(connexions, UserInputService.InputEnded:Connect(finit))
	table.insert(connexions, RunService.RenderStepped:Connect(avancer))
end

function CartePage.ouvrir()
	if ouverte or CarteVoyage.enCours() or PageManager.page() ~= nil then
		return
	end
	PageManager.dismiss()
	PageManager.request(CARTE, montrer)
end

function CartePage.fermer()
	if not ouverte then
		return
	end
	ouverte = false
	for _, connexion in connexions do
		connexion:Disconnect()
	end
	table.clear(connexions)
	if gui ~= nil then
		gui.Enabled = false
	end
	PageManager.release(CARTE)
	PageManager.finished(CARTE)
end

if Trajet then
	Trajet.quandChange(function()
		if ouverte then
			sale = true
		end
	end)
end

function CartePage.estOuverte(): boolean
	return ouverte
end

return CartePage
