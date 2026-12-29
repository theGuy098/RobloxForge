--!strict
-- La minicarte : un rond du monde vu de haut, le joueur au milieu, les points utiles et le repère autour. La toucher
-- ouvre la grande carte. Coût très faible : une seule image, dont on déplace la fenêtre (ImageRectOffset), et aucun
-- calcul tant que ni le joueur ni la caméra n'a bougé. Sur téléphone, elle s'efface en combat et sous la roue du menu.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local CarteImages = require(Shared.data.carte.CarteImages)
local CarteNoms = require(Shared.data.carte.CarteNoms)
local CarteVue = require(Shared.logic.CarteVue)
local HudLayout = require(Shared.logic.HudLayout)
local CartePage = require(script.Parent.CartePage)
local CarteReglages = require(script.Parent.CarteReglages)
local CombatPulse = require(script.Parent.CombatPulse)
local CarteTexte = require(script.Parent.CarteTexte)
local HudCurtain = require(script.Parent.HudCurtain)
local PageManager = require(script.Parent.PageManager)
local Theme = require(script.Parent.Theme)
local TouchMode = require(script.Parent.TouchMode)

local CartePageMini = {}

local COTE_BUREAU = 176 -- côté sur ordinateur (px) ; sur téléphone, HudLayout décide
local MARGE_BUREAU = 14
-- Le nom du lieu passe sous le cadre peint, qui dépasse du disque de 3 % (176 px : 6 px).
local DEBORD_NOM = 10
-- Changement minimal qui demande un nouveau calcul (studs, degrés).
local PAS_STUDS, PAS_DEGRES = 0.4, 0.8
-- Une image grossière montre au moins ce nombre de ses pixels de rayon : jamais une bouillie de trois couleurs.
local PIXELS_MIN = 14
-- Portée du nom écrit dessous (studs) : d'abord un point utile, sinon la ville.
local PRES_POINT, PRES_VILLE = 130, 1500
local PAS_NOM = 0.5 -- secondes entre deux recherches de nom
local ANNEAU = 9 -- largeur du cadre (px)
-- Dessins du téléphone et de l'ordinateur (px) : points utiles, puis flèche du joueur.
local POINT_TACTILE, POINT_BUREAU, FLECHE_TACTILE, FLECHE_BUREAU = 18, 24, 22, 32
local CORPS_NOM, CORPS_NOM_MIN = 14, 12

type Marque = { x: number, z: number, objet: GuiObject, garder: boolean }

local lancee = false

local function camera(): Vector3
	local vue = Workspace.CurrentCamera
	return if vue ~= nil then vue.CFrame.LookVector else Vector3.new(0, 0, -1)
end

function CartePageMini.start()
	if lancee then
		return
	end
	lancee = true
	local joueur = Players.LocalPlayer
	local tactile = TouchMode.isTouch()

	local gui = Instance.new("ScreenGui")
	gui.Name = "Minicarte"
	gui.DisplayOrder = 3
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = joueur:WaitForChild("PlayerGui")
	HudCurtain.add(gui)

	-- Bloc entier : c'est lui qu'on masque en combat.
	local bloc = Instance.new("Frame")
	bloc.Name = "Bloc"
	bloc.BackgroundTransparency = 1
	bloc.Size = UDim2.fromScale(1, 1)
	bloc.Parent = gui

	local cote = if tactile then HudLayout.get("minicarte").w else COTE_BUREAU
	local demi = cote / 2
	local bouton = Instance.new("TextButton")
	bouton.Name = "Rond"
	bouton.AutoButtonColor = false
	bouton.BackgroundColor3 = Theme.map.paper
	bouton.BorderSizePixel = 0
	bouton.Size = UDim2.fromOffset(cote, cote)
	bouton.Text = ""
	bouton.Parent = bloc
	Theme.corner(bouton, demi)

	local nom = Theme.label(bloc, "", 15, Theme.night.text)
	nom.Name = "Lieu"
	nom.AutomaticSize = Enum.AutomaticSize.None
	nom.TextStrokeColor3 = Theme.night.panel
	nom.TextStrokeTransparency = 0.25
	nom.TextScaled = true
	nom.TextXAlignment = Enum.TextXAlignment.Center
	nom.TextYAlignment = Enum.TextYAlignment.Top
	local corps = Instance.new("UITextSizeConstraint")
	corps.MaxTextSize = CORPS_NOM
	corps.MinTextSize = CORPS_NOM_MIN
	corps.Parent = nom
	if tactile then
		TouchMode.place(bouton, "minicarte")
		TouchMode.place(nom, "minicarte_nom")
		nom.Size = TouchMode.size("minicarte_nom")
		-- À gauche du rond : le nom se colle contre lui.
		nom.TextXAlignment = Enum.TextXAlignment.Right
	else
		bouton.AnchorPoint = Vector2.new(1, 0)
		bouton.Position = UDim2.new(1, -MARGE_BUREAU, 0, MARGE_BUREAU)
		nom.AnchorPoint = Vector2.new(1, 0)
		nom.Position = UDim2.new(1, -MARGE_BUREAU, 0, MARGE_BUREAU + cote + DEBORD_NOM)
		nom.Size = UDim2.fromOffset(cote, 34)
	end

	-- Le monde : une image ronde, tournée sur elle-même.
	local monde = Instance.new("ImageLabel")
	monde.Name = "Monde"
	monde.BackgroundTransparency = 1
	monde.Size = UDim2.fromScale(1, 1)
	monde.ZIndex = 1
	-- Couches d'un même disque : la flèche et le nord se posent exprès sur le monde et le cadre.
	monde:SetAttribute("CalqueVoulu", true)
	monde.Parent = bouton
	Theme.corner(monde, demi)

	-- Cadre d'ivoire et d'or peint ; à défaut, un simple filet d'or.
	if CarteImages.cadre ~= "" then
		local cadre = Instance.new("ImageLabel")
		cadre.Name = "Cadre"
		cadre.AnchorPoint = Vector2.new(0.5, 0.5)
		cadre.BackgroundTransparency = 1
		cadre.Image = CarteImages.cadre
		cadre.Position = UDim2.fromScale(0.5, 0.5)
		cadre.Size = UDim2.fromScale(1.06, 1.06)
		cadre.ZIndex = 4
		cadre:SetAttribute("CalqueVoulu", true)
		cadre.Parent = bouton
	else
		Theme.stroke(bouton, Theme.night.trim, 3)
	end

	local fleche =
		CartePage.icone(bouton, "fleche", if tactile then FLECHE_TACTILE else FLECHE_BUREAU)
	fleche.Name = "Joueur"
	fleche.Position = UDim2.fromScale(0.5, 0.5)
	fleche.ZIndex = 5

	local nord = Theme.label(bouton, CarteTexte.get("nord"), 15, Theme.gold.light)
	nord.Name = "Nord"
	nord.AnchorPoint = Vector2.new(0.5, 0.5)
	nord.AutomaticSize = Enum.AutomaticSize.None
	nord.BackgroundColor3 = Theme.night.panel
	nord.BackgroundTransparency = 0.1
	nord.Font = Theme.fonts.title
	nord.Size = UDim2.fromOffset(18, 18)
	nord.TextXAlignment = Enum.TextXAlignment.Center
	nord.TextYAlignment = Enum.TextYAlignment.Center
	nord.ZIndex = 6
	Theme.corner(nord, 9)

	bouton.Activated:Connect(CartePage.ouvrir)

	-- Points utiles, lieux ouverts et repère : refaits quand la grande carte change quelque chose.
	local taille = if tactile then POINT_TACTILE else POINT_BUREAU
	local marques: { Marque } = {}
	local proches: { CarteNoms.Lieu } = {}
	local neuf = true
	local function refaire()
		for _, marque in marques do
			marque.objet:Destroy()
		end
		table.clear(marques)
		proches = table.clone(CarteNoms.points)
		local function ajouter(x: number, z: number, dessin: string, garder: boolean)
			local objet = CartePage.icone(bouton, dessin, taille)
			objet.Name = "Point_" .. dessin
			objet.ZIndex = 3
			table.insert(marques, { x = x, z = z, objet = objet, garder = garder })
		end
		for _, point in CarteNoms.points do
			ajouter(point.x, point.z, point.icone or "lieu", false)
		end
		for _, lieu in CartePage.lieux() do
			table.insert(
				proches,
				{ id = lieu.id, fr = lieu.fr, en = lieu.en, x = lieu.x, z = lieu.z }
			)
		end
		local repere = CartePage.repere()
		if repere ~= nil then
			ajouter(repere.x, repere.z, "repere", true)
		end
		neuf = true
	end
	refaire()
	CartePage.quandChange(refaire)
	joueur:GetAttributeChangedSignal("CarteTourne"):Connect(function()
		neuf = true
	end)
	joueur:GetAttributeChangedSignal("CartePortee"):Connect(function()
		neuf = true
	end)

	local vuX, vuZ, vuCap, vuCamera = math.huge, math.huge, 0, 0
	local tuileVue: CarteVue.Tuile? = nil

	local function dessiner(x: number, z: number, cap: number, capCamera: number)
		local rayon = CarteReglages.RAYONS[CarteReglages.portee()]
		local tuile = CarteVue.tuilePour(CarteImages.tuiles, x, z, rayon)
		if tuile == nil then
			return
		end
		rayon = math.max(rayon, PIXELS_MIN * tuile.cote / tuile.pixels)
		local tour = if CarteReglages.tourne() then -capCamera else 0
		if tuile ~= tuileVue then
			tuileVue = tuile
			monde.Image = tuile.image
		end
		local u, v, large = CarteVue.fenetre(tuile, x, z, rayon)
		monde.ImageRectOffset = Vector2.new(u, v)
		monde.ImageRectSize = Vector2.new(large, large)
		monde.Rotation = tour
		fleche.Rotation = if fleche:IsA("ImageLabel") then cap + tour else 45
		local points = table.create(#marques) :: { CarteVue.Dessin }
		for rang, marque in marques do
			local px, py, dedans =
				CarteVue.surMinicarte(marque.x - x, marque.z - z, rayon, demi, tour, ANNEAU + 8)
			points[rang] =
				{ x = px, y = py, voulu = dedans or marque.garder, garder = marque.garder }
		end
		-- Deux dessins ne se touchent jamais : le plus proche du joueur reste.
		for rang, visible in CarteVue.eclaircir(points, taille, demi / 3.5) do
			marques[rang].objet.Visible = visible
			marques[rang].objet.Position = UDim2.new(0.5, points[rang].x, 0.5, points[rang].y)
		end
		local nx, ny = CarteVue.surMinicarte(0, -1e6, rayon, demi, tour, ANNEAU + 2)
		nord.Position = UDim2.new(0.5, nx, 0.5, ny)
	end

	local function nommer(x: number, z: number)
		local rang, distance = CarteVue.proche(proches :: any, x, z)
		if rang > 0 and distance < PRES_POINT then
			nom.Text = CarteTexte.nom(proches[rang])
			return
		end
		rang, distance = CarteVue.proche(CarteNoms.villes :: any, x, z)
		nom.Text = if rang > 0 and distance < PRES_VILLE
			then CarteTexte.nom(CarteNoms.villes[rang])
			else ""
	end

	local prochainNom = 0
	RunService.RenderStepped:Connect(function()
		local personnage = joueur.Character
		local racine = if personnage ~= nil
			then personnage:FindFirstChild("HumanoidRootPart") :: BasePart?
			else nil
		-- Sur téléphone, les boutons de combat prennent ce coin.
		local cachee = racine == nil
			or tactile and CombatPulse.active()
			or tactile
				and ((personnage :: Model):GetAttribute("Sheathed") == false or joueur:GetAttribute(
					HudLayout.DRAWER_ATTRIBUTE
				) == true)
		bloc.Visible = not cachee
		if cachee or racine == nil or not gui.Enabled then
			return
		end
		local ici, regard, vise = racine.Position, racine.CFrame.LookVector, camera()
		local cap = CarteVue.cap(regard.X, regard.Z)
		local capCamera = CarteVue.cap(vise.X, vise.Z)
		if
			neuf
			or math.abs(ici.X - vuX) + math.abs(ici.Z - vuZ) > PAS_STUDS
			or math.abs(cap - vuCap) > PAS_DEGRES
			or math.abs(capCamera - vuCamera) > PAS_DEGRES
		then
			neuf = false
			vuX, vuZ, vuCap, vuCamera = ici.X, ici.Z, cap, capCamera
			dessiner(ici.X, ici.Z, cap, capCamera)
		end
		local maintenant = os.clock()
		if maintenant >= prochainNom then
			prochainNom = maintenant + PAS_NOM
			nommer(ici.X, ici.Z)
		end
	end)
	PageManager.addPressFeedback(bouton)
end

return CartePageMini
