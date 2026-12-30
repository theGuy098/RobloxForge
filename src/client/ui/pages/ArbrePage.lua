--!strict
-- Page de l'arbre de la marque. Trois zooms : ciel (les douze branches, en points et traits), région et nœud (l'arbre
-- déroulé : on monte vers le loin, on glisse de branche en branche, sans fin). Seul ce qui se voit est dessiné, avec au
-- plus MAX_DESSINES éléments réutilisés pendant le glissement. Achat par appui maintenu ; le serveur décide de tout.
--
-- Branchement : PageManager.register(gui, ArbrePage.id, ArbrePage.titleKey, ArbrePage.build), puis ArbrePage.start().

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArbreEffets = require(Shared.logic.ArbreEffets)
local ArbreMarque = require(Shared.logic.ArbreMarque)
local ArbreTechniques = require(Shared.logic.ArbreTechniques)
local ArbreData = require(Shared.data.ArbreConstellations)
local Noms = require(Shared.data.noms.Noms)
local ProgressionData = require(Shared.data.ProgressionData)
local SkillData = require(Shared.data.SkillData)
local Skills = require(Shared.logic.Skills)
local Strings = require(Shared.data.Strings)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local SfxController = require(script.Parent.Parent.Parent.controllers.SfxController)
local State = require(script.Parent.Parent.Parent.controllers.State)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local ArbrePage = {}

ArbrePage.id = "arbre"
ArbrePage.titleKey = "arbre_titre"

local competences = Skills.new(SkillData)

local MAX_DESSINES = 80 -- nœuds affichés au plus (téléphone)
local CASE = { proche = 64, region = 40 } -- px : écart minimal entre deux nœuds voisins
local TAILLE = { mineur = 44, notable = 48, technique = 50, clef = 54 } -- px, zoom nœud
local POINT = { mineur = 14, notable = 20, technique = 22, clef = 28 } -- px, zoom région
local BRANCHE = 3.35 -- largeur d'une branche, en cases (trois voies et un intervalle)
local TOUR = BRANCHE * ArbreMarque.SECTEURS
local GLISSE = 10 -- px : au-delà, c'est un glissement et non un toucher
local APPUI = 0.7 -- secondes de maintien pour acheter
local BARRE = Theme.touchSize
-- Anneau au milieu de la toile, au plus bas : au-delà, le premier anneau sort d'un écran de téléphone.
local BAS = 1.6

local vue: any = nil -- dernière réponse du serveur
local attente = false
local echec = false
local zoom = "proche"
local camX, camA = BRANCHE / 2, BAS -- caméra : colonne (en cases) et anneau
local centree = false
local choisi: string? = nil
local confirme: number? = nil -- réinitialisation à confirmer (0 : tout)
local message: string? = nil
local lignePanneau = Vector2.zero -- défilement du panneau, gardé d'un dessin à l'autre
local liaisons: { RBXScriptConnection } = {}

local function T(key: string, ...: any): string
	return Strings.get("arbre_" .. key, ...)
end

local function nombre(value: number): string
	if value % 1 == 0 then
		return string.format("%d", value)
	end
	return (string.gsub(string.format("%.1f", value), "%.", T("virgule")))
end

local function effet(points: number, stat: string): string
	local signe = if points < 0 then "-" else "+"
	return T("effet", signe .. nombre(math.abs(points)), Strings.get("stat_" .. stat))
end

local function pourcent(part: number): string
	return nombre(math.floor(math.abs(part) * 1000 + 0.5) / 10)
end

-- Ce que change en jeu la stat `stat` en passant de `avant` à `apres` points venus des nœuds (nil : rien à dire).
local function ligneEffet(stat: string, avant: number, apres: number): string?
	if not table.find(ArbreEffets.STATS, stat) then
		return nil
	end
	local delta = ArbreEffets.valeur(stat, apres) - ArbreEffets.valeur(stat, avant)
	if math.abs(delta) < 0.0005 then
		local plafond = ArbreEffets.plafond(stat)
		if apres > avant and ArbreEffets.valeur(stat, avant) >= plafond then
			return T("effet_max", Strings.get("stat_" .. stat), pourcent(plafond))
		end
		return nil
	end
	local key = "effet_" .. stat .. (if delta < 0 then "_moins" else "")
	return T(key, pourcent(delta), ProgressionData.arbre.regen.periode)
end

local function redessiner()
	if PageManager.page() == ArbrePage.id then
		PageManager.refresh()
	end
end

-- La règle d'une clef et son défaut, avec les chiffres de ProgressionData.
local function regle(secteur: number): string
	local r = ProgressionData.arbre.clefs[secteur]
	if r == nil then
		return T("sans_regle")
	end
	local ordre: { [number]: { string } } = {
		[1] = { "ArbreDegats", "ArbreGarde" },
		[3] = { "ArbreEsquive", "ArbreSubis" },
		[4] = { "TechRecharge", "TechCout" },
		[5] = { "TechForce", "TechCout" },
		[7] = { "ArbreGarde", "ArbreEsquive" },
		[8] = { "ArbreSubis", "ArbreEsquive" },
		[9] = { "ArbreRegenCombat", "ArbreSubis" },
		[10] = { "TechDuree", "TechRecharge" },
		[11] = { "TechPortee", "ArbreGarde" },
	}
	return T("regle_" .. secteur, pourcent(r[ordre[secteur][1]]), pourcent(r[ordre[secteur][2]]))
end

local function colonne(secteur: number, voie: number): number
	return (secteur - 1) * BRANCHE + (voie - 0.5) + (BRANCHE - 3) / 2
end

-- Plus court écart horizontal sur l'arbre, qui boucle : la douzième branche touche la première.
local function ecart(x: number): number
	return (x - camX + TOUR / 2) % TOUR - TOUR / 2
end

local function centrer(id: string)
	local anneau, secteur, voie = ArbreMarque.lireId(id)
	if anneau and secteur and voie then
		camX, camA = colonne(secteur, voie), math.max(BAS, anneau)
	end
end

local function noeuds(): { string }
	return if vue then vue.noeuds else {}
end

local function classe(): string?
	local classes = State.classes
	return if classes then classes.classId else nil
end

-- Ce qu'une technique des premiers anneaux donne ou améliore, et le bouton pour l'avoir dans la barre.
local function technique(
	panneau: ScrollingFrame,
	secteur: number,
	acquise: boolean,
	bouton: (string) -> TextButton
)
	local rang = ArbreTechniques.rangs(noeuds())[secteur] or 0
	local def = ArbreTechniques.competence(secteur)
	local lignes = {}
	if not acquise then
		-- Ce que CE nœud apporterait.
		local suivant = math.min(4, rang + 1)
		local amelioration = ArbreTechniques.amelioration(secteur, suivant)
		if amelioration then
			local part = pourcent(ProgressionData.arbre.techniques.pas[amelioration])
			table.insert(
				lignes,
				T("tech_ameliore", Noms.dire(def.name), T("tech_" .. amelioration, part))
			)
		else
			table.insert(lignes, T("tech_nouvelle", Noms.dire(def.name)))
			table.insert(lignes, Noms.dire(def.description))
		end
	else
		table.insert(lignes, T("tech_tienne", Noms.dire(def.name), rang))
		for i = 2, rang do
			local amelioration = ArbreTechniques.amelioration(secteur, i) :: string
			local part = pourcent(ProgressionData.arbre.techniques.pas[amelioration])
			table.insert(lignes, T("tech_" .. amelioration, part))
		end
	end
	Theme.label(panneau, table.concat(lignes, "\n"), 16).LayoutOrder = 5
	if not acquise then
		return
	end
	local player = Players.LocalPlayer
	local classId = classe()
	local barre = ArbreTechniques.barre(
		competences.forClass(classId),
		ArbreTechniques.liste(noeuds(), classId),
		ArbreTechniques.choix(player)
	)
	local case: number? = nil
	for index, autre in barre do
		if autre.id == def.id then
			case = index
		end
	end
	local choisie = table.find(ArbreTechniques.choix(player), def.id) ~= nil
	if case then
		Theme.label(panneau, T("tech_case", case), 15).LayoutOrder = 5
	end
	-- Rien à faire quand elle est déjà là d'elle-même.
	if choisie or not case then
		local button = bouton(T(if choisie then "tech_retirer" else "tech_equiper"))
		button.Activated:Connect(function()
			ArbreTechniques.choisir(player, def.id)
			redessiner()
		end)
	end
end

local function recentrer()
	local liste = noeuds()
	local dernier = liste[#liste]
	if dernier then
		centrer(dernier)
	else
		camX, camA = BRANCHE / 2, BAS
	end
end

local function niveau(): number
	local player = State.player
	return if player then player.level else (if vue then vue.niveau else 1)
end

local function recevoir(reponse: any)
	if type(reponse) == "table" and reponse.vue then
		vue = reponse.vue
	end
end

local function demander()
	if attente then
		return
	end
	attente = true
	task.spawn(function()
		local ok, reponse = RemoteClient.invoke("ArbreEtat")
		attente = false
		if ok then
			recevoir(reponse)
		end
		echec = vue == nil
		redessiner()
	end)
end

local function envoyer(remote: string, argument: any)
	if attente then
		return
	end
	attente = true
	task.spawn(function()
		local ok, reponse = RemoteClient.invoke(remote, argument)
		attente = false
		message = nil
		if ok then
			recevoir(reponse)
			if reponse.ok and remote == "ArbreAcheter" then
				SfxController.action("arbre.noeud", nil, true)
			end
			if not reponse.ok then
				local key = "refus_" .. tostring(reponse.reason)
				message = if Strings.has("arbre_" .. key) then T(key) else T("refus_autre")
			end
		else
			message = T("refus_autre")
		end
		redessiner()
	end)
end

local function delier()
	for _, liaison in liaisons do
		liaison:Disconnect()
	end
	table.clear(liaisons)
end

---------------------------------------------------------------------------------------------------
-- La toile (gauche)

local function rond(parent: Instance, rayon: UDim): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = rayon
	corner.Parent = parent
	return corner
end

local function trait(parent: Instance): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function ligne(parent: Instance, a: Vector2, b: Vector2, frame: Frame, acquis: boolean)
	local delta = b - a
	local milieu = (a + b) / 2
	frame.Position = UDim2.fromOffset(milieu.X, milieu.Y)
	frame.Size = UDim2.fromOffset(delta.Magnitude, if acquis then 4 else 2)
	frame.Rotation = math.deg(math.atan2(delta.Y, delta.X))
	frame.BackgroundColor3 = if acquis then Theme.gold.deep else Theme.colors.muted
	frame.BackgroundTransparency = if acquis then 0 else 0.45
	frame.Visible = true
	frame.Parent = parent
end

local function bloc(parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Parent = parent
	return frame
end

-- Couleur d'un nœud : acquis (or), à portée (bois), loin (ivoire foncé).
local function teinte(acquis: boolean, accessible: boolean): (Color3, Color3)
	if acquis then
		return Theme.gold.core, Theme.gold.ink
	elseif accessible then
		return Theme.colors.accent, Theme.colors.cream
	end
	return Theme.colors.panelAlt, Theme.colors.text
end

local function toileDeroulee(toile: TextButton, taille: Vector2)
	local proche = zoom == "proche"
	local case = if proche then CASE.proche else CASE.region
	while (taille.X // case + 1) * (taille.Y // case + 1) > MAX_DESSINES do
		case += 2
	end

	local fond = bloc(toile)
	fond.BackgroundTransparency = 1
	fond.Size = UDim2.fromScale(1, 1)
	fond.Position = UDim2.fromScale(0.5, 0.5)
	local dessus = bloc(toile)
	dessus.BackgroundTransparency = 1
	dessus.Size = UDim2.fromScale(1, 1)
	dessus.Position = UDim2.fromScale(0.5, 0.5)
	dessus.ZIndex = 2

	-- La marque elle-même, au pied de l'arbre.
	local marque = bloc(fond)
	marque.BackgroundColor3 = Theme.gold.deep

	local lignes: { Frame } = {}
	local boutons: { TextButton } = {}
	local contours: { [Instance]: UIStroke } = {}
	local coins: { [Instance]: UICorner } = {}
	local identifiants: { [Instance]: string } = {}

	local debut: Vector2? = nil
	local glisse = false
	local camDebut = Vector2.zero
	local dessiner: () -> ()

	local function appuyer(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			debut = Vector2.new(input.Position.X, input.Position.Y)
			camDebut = Vector2.new(camX, camA)
			glisse = false
		end
	end

	local function bouton(index: number): TextButton
		local found = boutons[index]
		if found then
			return found
		end
		local button = Instance.new("TextButton")
		button.AnchorPoint = Vector2.new(0.5, 0.5)
		button.AutoButtonColor = false
		button.BorderSizePixel = 0
		button.Font = Theme.fonts.body
		button.TextSize = 15
		button:SetAttribute("PressFeedback", true)
		button.Parent = dessus
		contours[button] = trait(button)
		coins[button] = rond(button, UDim.new(0.5, 0))
		button.InputBegan:Connect(appuyer)
		button.Activated:Connect(function()
			if not glisse then
				choisi = identifiants[button]
				confirme, message = nil, nil
				redessiner()
			end
		end)
		boutons[index] = button
		return button
	end

	function dessiner()
		camA = math.clamp(camA, 1, ArbreMarque.MAX_ANNEAU - 1)
		camX %= TOUR
		local acquis = ArbreMarque.ensemble(noeuds())
		local centre = taille / 2
		local function place(x: number, anneau: number): Vector2
			return Vector2.new(centre.X + ecart(x) * case, centre.Y - (anneau - camA) * case)
		end
		local nLignes, nNoeuds = 0, 0
		local function relier(a: Vector2, b: Vector2, or_: boolean)
			nLignes += 1
			local frame = lignes[nLignes]
			if not frame then
				frame = bloc(fond)
				lignes[nLignes] = frame
			end
			ligne(fond, a, b, frame, or_)
		end

		local bas = place(camX, 0)
		marque.Size = UDim2.fromOffset(taille.X, 8)
		marque.Position = UDim2.fromOffset(centre.X, bas.Y)
		marque.Visible = bas.Y >= 0 and bas.Y <= taille.Y

		local premier = math.max(1, math.ceil(camA - centre.Y / case))
		local dernier = math.min(ArbreMarque.MAX_ANNEAU, math.floor(camA + centre.Y / case))
		for anneau = premier, dernier do
			for secteur = 1, ArbreMarque.SECTEURS do
				for voie = 1, ArbreMarque.VOIES do
					local x = colonne(secteur, voie)
					-- Jamais à moitié hors de la toile sur les côtés.
					local bord = centre.X - TAILLE.clef / 2
					if math.abs(ecart(x)) * case > bord or nNoeuds >= MAX_DESSINES then
						continue
					end
					local at = place(x, anneau)
					local fiche = ArbreMarque.fiche(anneau, secteur, voie)
					local pris = acquis[fiche.id] == true
					local ouvert = not pris and ArbreMarque.accessible(acquis, fiche.id)
					for _, parent in ArbreMarque.parents(anneau, secteur, voie) do
						if parent == "marque" then
							relier(at, Vector2.new(at.X, bas.Y), pris)
						else
							local a, s, v = ArbreMarque.lireId(parent)
							if a and s and v then
								-- L'écart du parent se prend depuis l'enfant : un pont ne traverse pas la boucle.
								local dx = (colonne(s, v) - x + TOUR / 2) % TOUR - TOUR / 2
								relier(
									at,
									Vector2.new(at.X + dx * case, at.Y + (anneau - a) * case),
									pris and acquis[parent] == true
								)
							end
						end
					end
					nNoeuds += 1
					local button = bouton(nNoeuds)
					identifiants[button] = fiche.id
					local couleur, encre = teinte(pris, ouvert)
					local cote = if proche
						then (TAILLE :: any)[fiche.genre]
						else (POINT :: any)[fiche.genre]
					button.Size = UDim2.fromOffset(cote, cote)
					button.Position = UDim2.fromOffset(at.X, at.Y)
					button.BackgroundColor3 = couleur
					button.TextColor3 = encre
					-- De loin, des points seulement : le toucher rapproche.
					button.Text = if proche
						then T("abr_" .. ProgressionData.stats.names[fiche.stat])
						else ""
					button.Active = proche
					button.Interactable = proche
					button.Visible = true
					coins[button].CornerRadius = if fiche.genre == "mineur"
							or fiche.genre == "notable"
						then UDim.new(0.5, 0)
						else UDim.new(0, 6)
					local contour = contours[button]
					contour.Color = if fiche.id == choisi
						then Theme.colors.select
						elseif fiche.genre == "clef" then Theme.colors.bad
						elseif fiche.constellation then Theme.gold.deep
						else Theme.colors.stroke
					contour.Thickness = if fiche.id == choisi
						then 4
						elseif fiche.genre == "mineur" then 1
						else 3
				end
			end
		end
		for index = nLignes + 1, #lignes do
			lignes[index].Visible = false
		end
		for index = nNoeuds + 1, #boutons do
			boutons[index].Visible = false
		end
	end

	table.insert(liaisons, toile.InputBegan:Connect(appuyer))
	table.insert(
		liaisons,
		UserInputService.InputChanged:Connect(function(input: InputObject)
			local depart = debut
			if
				depart == nil
				or (
					input.UserInputType ~= Enum.UserInputType.MouseMovement
					and input.UserInputType ~= Enum.UserInputType.Touch
				)
			then
				return
			end
			local delta = Vector2.new(input.Position.X, input.Position.Y) - depart
			if glisse or delta.Magnitude > GLISSE then
				glisse = true
				camX = camDebut.X - delta.X / case
				camA = camDebut.Y + delta.Y / case
				dessiner()
			end
		end)
	)
	table.insert(
		liaisons,
		UserInputService.InputEnded:Connect(function(input: InputObject)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				debut = nil
			end
		end)
	)
	-- Vue région : toucher un endroit rapproche dessus.
	toile.Activated:Connect(function(input: InputObject?)
		if proche or glisse then
			return
		end
		if input then
			local at = Vector2.new(input.Position.X, input.Position.Y) - toile.AbsolutePosition
			camX += (at.X - taille.X / 2) / case
			camA -= (at.Y - taille.Y / 2) / case
		end
		zoom = "proche"
		redessiner()
	end)

	dessiner()
end

-- Le ciel : une carte par branche, avec un trait (la branche) et des points (ses constellations).
local function toileCiel(toile: TextButton, taille: Vector2)
	local colonnes = 4
	local rangees = ArbreMarque.SECTEURS // colonnes
	local large = (taille.X - (colonnes - 1) * Theme.gap) // colonnes
	local haut = (taille.Y - (rangees - 1) * Theme.gap) // rangees
	local horizon = 40 -- anneaux montrés au moins sur le trait
	for _, c in ArbreData.constellations do
		horizon = math.max(horizon, c.anneau + 2)
	end
	local acquis = ArbreMarque.ensemble(noeuds())
	local loin: { number } = {}
	local compte: { number } = {}
	local allumees: { [string]: boolean } = {}
	for id in acquis do
		local anneau, secteur, voie = ArbreMarque.lireId(id)
		if anneau and secteur and voie then
			loin[secteur] = math.max(loin[secteur] or 0, anneau)
			compte[secteur] = (compte[secteur] or 0) + 1
			local c = ArbreMarque.fiche(anneau, secteur, voie).constellation
			if c then
				allumees[c] = true
			end
		end
	end
	for secteur = 1, ArbreMarque.SECTEURS do
		local carte = Theme.button(toile, "", Theme.colors.panelAlt, UDim2.fromOffset(large, haut))
		carte.Position = UDim2.fromOffset(
			((secteur - 1) % colonnes) * (large + Theme.gap),
			((secteur - 1) // colonnes) * (haut + Theme.gap)
		)
		local nom = Theme.label(carte, T("branche_" .. secteur), 15)
		nom.TextXAlignment = Enum.TextXAlignment.Center
		local pied = Theme.label(carte, T("branche_acquis", compte[secteur] or 0), 15)
		pied.AnchorPoint = Vector2.new(0, 1)
		pied.Position = UDim2.fromScale(0, 1)
		pied.TextXAlignment = Enum.TextXAlignment.Center
		pied.TextColor3 = Theme.colors.muted
		pied.Visible = haut >= 56

		local ligneY = if haut >= 56 then haut // 2 else haut - 10
		local utile = large - 16
		local fil = bloc(carte)
		fil.BackgroundColor3 = Theme.colors.muted
		fil.Size = UDim2.fromOffset(utile, 2)
		fil.Position = UDim2.fromOffset(large // 2, ligneY)
		local parcouru = utile * math.min(1, (loin[secteur] or 0) / horizon)
		if parcouru > 0 then
			local dore = bloc(carte)
			dore.BackgroundColor3 = Theme.gold.deep
			dore.Size = UDim2.fromOffset(parcouru, 4)
			dore.Position = UDim2.fromOffset(8 + parcouru / 2, ligneY)
		end
		for _, c in ArbreData.constellations do
			if c.secteur == secteur then
				local point = bloc(carte)
				point.BackgroundColor3 = if allumees[c.id]
					then Theme.gold.core
					else Theme.colors.accent
				point.Size = UDim2.fromOffset(8, 8)
				point.Position = UDim2.fromOffset(8 + utile * c.anneau / horizon, ligneY)
				rond(point, UDim.new(0.5, 0))
			end
		end
		carte.Activated:Connect(function()
			camX = colonne(secteur, 2)
			camA = math.max(BAS, loin[secteur] or BAS)
			zoom = "region"
			redessiner()
		end)
	end
end

---------------------------------------------------------------------------------------------------
-- Le panneau (droite)

local function texte(parent: Instance, ordre: number, valeur: string, taille: number?): TextLabel
	local label = Theme.label(parent, valeur, taille or 15)
	label.LayoutOrder = ordre
	return label
end

local function boutonLarge(
	parent: Instance,
	ordre: number,
	legende: string,
	couleur: Color3?
): TextButton
	local button = Theme.button(parent, legende, couleur, UDim2.new(1, 0, 0, Theme.touchSize))
	button.LayoutOrder = ordre
	button.TextWrapped = true
	button.TextSize = 15
	return button
end

local function boutonAppui(parent: Instance, ordre: number, id: string)
	local button = boutonLarge(parent, ordre, "", Theme.colors.accent)
	local remplissage = Instance.new("Frame")
	remplissage.BorderSizePixel = 0
	remplissage.BackgroundColor3 = Theme.gold.core
	remplissage.BackgroundTransparency = 0.25
	remplissage.Size = UDim2.fromScale(0, 1)
	remplissage.Parent = button
	rond(remplissage, UDim.new(0, 6))
	local legende = Theme.label(button, T("acheter"), 16, Theme.colors.cream)
	legende.Size = UDim2.fromScale(1, 1)
	legende.AutomaticSize = Enum.AutomaticSize.None
	legende.TextXAlignment = Enum.TextXAlignment.Center
	legende.ZIndex = 2

	local jeton = 0
	local depart: Vector2? = nil
	local tween: Tween? = nil
	local function lacher()
		jeton += 1
		depart = nil
		if tween then
			tween:Cancel()
			tween = nil
		end
		remplissage.Size = UDim2.fromScale(0, 1)
	end
	local function presse(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
	end
	button.InputBegan:Connect(function(input: InputObject)
		if not presse(input) then
			return
		end
		lacher()
		depart = Vector2.new(input.Position.X, input.Position.Y)
		local mien = jeton
		local anime = TweenService:Create(
			remplissage,
			TweenInfo.new(APPUI, Enum.EasingStyle.Linear),
			{ Size = UDim2.fromScale(1, 1) }
		)
		tween = anime
		anime:Play()
		task.delay(APPUI, function()
			if jeton == mien and button.Parent then
				lacher()
				envoyer("ArbreAcheter", id)
			end
		end)
	end)
	button.InputEnded:Connect(function(input: InputObject)
		if presse(input) then
			lacher()
		end
	end)
	-- Un doigt qui glisse fait défiler le panneau : il n'achète pas.
	table.insert(
		liaisons,
		UserInputService.InputChanged:Connect(function(input: InputObject)
			local at = depart
			if
				at
				and input.UserInputType == Enum.UserInputType.Touch
				and (Vector2.new(input.Position.X, input.Position.Y) - at).Magnitude > GLISSE
			then
				lacher()
			end
		end)
	)
	table.insert(liaisons, button.MouseLeave:Connect(lacher))
end

local function ficheChoisie(panneau: ScrollingFrame, id: string, libres: number)
	local anneau, secteur, voie = ArbreMarque.lireId(id)
	if not (anneau and secteur and voie) then
		return
	end
	local fiche = ArbreMarque.fiche(anneau, secteur, voie)
	local titre = if fiche.genre == "clef"
		then T("clef_" .. secteur)
		else T("genre_" .. fiche.genre)
	local heading = texte(panneau, 2, titre, 19)
	heading.Font = Theme.fonts.title
	-- Points déjà apportés par l'arbre, sans ce nœud.
	local acquis = ArbreMarque.ensemble(noeuds())
	local avant = ArbreMarque.totalStats(noeuds())
	local lignes = {}
	for _, stat in ProgressionData.stats.names do
		local points = fiche.effets[stat]
		if points then
			table.insert(lignes, effet(points, stat))
			local sans = avant[stat] - (if acquis[id] then points else 0)
			local enJeu = ligneEffet(stat, sans, sans + points)
			if enJeu then
				table.insert(lignes, enJeu)
			end
		end
	end
	if fiche.genre == "clef" then
		table.insert(lignes, regle(secteur))
	end
	texte(panneau, 3, table.concat(lignes, "\n"), 17)
	texte(panneau, 4, T("cout", fiche.cout))
	local principale = ProgressionData.stats.names[fiche.stat]
	local competence = fiche.genre == "technique"
		and anneau <= ProgressionData.arbre.techniques.dernierAnneau

	if acquis[id] then
		texte(panneau, 5, T("acquis"))
	elseif not ArbreMarque.accessible(acquis, id) then
		texte(panneau, 5, T("non_relie"))
	elseif libres < fiche.cout then
		texte(panneau, 5, T("manque", fiche.cout - libres))
	else
		boutonAppui(panneau, 5, id)
	end
	-- Sous le bouton : il reste visible sans défiler sur un petit écran.
	if competence then
		technique(panneau, secteur, acquis[id] == true, function(legende: string): TextButton
			return boutonLarge(panneau, 5, legende, Theme.colors.accent)
		end)
	end
	texte(panneau, 5, T("sert_" .. principale))
	texte(panneau, 6, T("anneau", anneau, T("branche_" .. secteur)))
	if fiche.constellation then
		texte(panneau, 7, T("constellation", T("const_" .. fiche.constellation)))
	end
	if fiche.coeur then
		texte(panneau, 8, T("coeur_note"))
	elseif fiche.genre == "technique" and not competence then
		texte(panneau, 8, T("technique_note"))
	end
end

local function remplirPanneau(panneau: ScrollingFrame)
	local libres = ArbreMarque.disponibles(niveau(), noeuds())
	local entete = if libres < 0 then T("dette", -libres) else T("points", libres)
	texte(panneau, 1, entete, 17).Font = Theme.fonts.title
	if message then
		texte(panneau, 1, message).TextColor3 = Theme.colors.bad
	end
	if zoom ~= "ciel" then
		if choisi then
			ficheChoisie(panneau, choisi, libres)
		else
			texte(panneau, 2, T(if #noeuds() == 0 then "premier" else "choisir"))
		end
	end

	texte(panneau, 20, T("total"), 18).Font = Theme.fonts.title
	local total = ArbreMarque.totalStats(noeuds())
	local lignes = {}
	for _, stat in ProgressionData.stats.names do
		if total[stat] ~= 0 then
			table.insert(lignes, effet(total[stat], stat))
			local enJeu = ligneEffet(stat, 0, total[stat])
			if enJeu then
				table.insert(lignes, enJeu)
			end
		end
	end
	for secteur in ArbreEffets.clefs(noeuds()) do
		table.insert(lignes, regle(secteur))
	end
	texte(panneau, 21, if #lignes == 0 then T("total_vide") else table.concat(lignes, "\n"))

	if zoom == "ciel" then
		-- Les buts visibles de loin : un toucher y emmène.
		texte(panneau, 30, T("constellations"), 18).Font = Theme.fonts.title
		for index, c in ArbreData.constellations do
			local button = boutonLarge(
				panneau,
				30 + index,
				T("constellation_ligne", T("const_" .. c.id), c.anneau),
				Theme.colors.panelAlt
			)
			button.Activated:Connect(function()
				choisi = ArbreMarque.id(c.anneau + 1, c.secteur, 2)
				centrer(choisi :: string)
				zoom = "proche"
				redessiner()
			end)
		end
	end

	if #noeuds() > 0 and vue then
		local secteur: number? = nil
		if choisi then
			local _, s = ArbreMarque.lireId(choisi)
			secteur = s
		end
		local function reset(ordre: number, cible: number, legende: string)
			local button = boutonLarge(
				panneau,
				ordre,
				if confirme == cible then T("reset_confirme") else legende,
				Theme.colors.bad
			)
			button.Activated:Connect(function()
				if confirme == cible then
					confirme = nil
					envoyer("ArbreReinitialiser", cible)
				else
					confirme = cible
					redessiner()
				end
			end)
		end
		if secteur then
			reset(90, secteur, T("reset_branche", vue.prixBranche))
		end
		reset(91, 0, T("reset_tout", vue.prixTout))
	end
end

---------------------------------------------------------------------------------------------------

function ArbrePage.build(content: ScrollingFrame)
	delier()
	if vue == nil then
		if echec then
			PageManager.stateCard(content, "error", T("indisponible"))
			echec = false -- la prochaine ouverture redemande
		else
			PageManager.stateCard(content, "loading", T("chargement"))
			demander()
		end
		return
	end
	if not centree then
		centree = true
		recentrer()
	end
	content.ScrollingEnabled = false

	local largeur, hauteur = PageManager.contentWidth(), PageManager.contentHeight()
	local cote = math.floor(math.clamp(largeur * 0.33, 190, 280))
	local taille = Vector2.new(largeur - cote - Theme.gap, hauteur - BARRE - Theme.gap)

	local racine = Instance.new("Frame")
	racine.BackgroundTransparency = 1
	racine.Size = UDim2.new(1, 0, 0, hauteur)
	racine.Parent = content

	local choix = { "ciel", "region", "proche", "recentrer" }
	local pas = (taille.X - (#choix - 1) * Theme.gap) // #choix
	for index, nom in choix do
		local button = Theme.button(
			racine,
			T(nom),
			if nom == zoom then Theme.colors.accentDeep else Theme.colors.accent,
			UDim2.fromOffset(pas, BARRE)
		)
		button.Position = UDim2.fromOffset((index - 1) * (pas + Theme.gap), 0)
		button.Activated:Connect(function()
			if nom == "recentrer" then
				recentrer()
				if zoom == "ciel" then
					zoom = "proche"
				end
			else
				zoom = nom
			end
			redessiner()
		end)
	end

	local toile = Instance.new("TextButton")
	toile.Name = "Toile"
	-- Ni la toile ni les nœuds ne reculent sous le doigt : ils glissent. (PressFeedback ignore un bouton marqué.)
	toile:SetAttribute("PressFeedback", true)
	toile.Text = ""
	toile.AutoButtonColor = false
	toile.BorderSizePixel = 0
	toile.BackgroundColor3 = Theme.colors.panel
	toile.ClipsDescendants = true
	toile.Position = UDim2.fromOffset(0, BARRE + Theme.gap)
	toile.Size = UDim2.fromOffset(taille.X, taille.Y)
	toile.Parent = racine

	local panneau = Instance.new("ScrollingFrame")
	panneau.BackgroundTransparency = 1
	panneau.BorderSizePixel = 0
	panneau.Position = UDim2.fromOffset(taille.X + Theme.gap, 0)
	panneau.Size = UDim2.fromOffset(cote, hauteur)
	panneau.CanvasSize = UDim2.fromScale(0, 0)
	panneau.AutomaticCanvasSize = Enum.AutomaticSize.Y
	panneau.ScrollingDirection = Enum.ScrollingDirection.Y
	panneau.ScrollBarThickness = 6
	panneau.Parent = racine
	Theme.padding(panneau, 2)
	local pad = panneau:FindFirstChildOfClass("UIPadding") :: UIPadding
	pad.PaddingRight = UDim.new(0, 10)
	Theme.listLayout(panneau, Theme.gap)

	if zoom == "ciel" then
		toileCiel(toile, taille)
	else
		toileDeroulee(toile, taille)
	end
	remplirPanneau(panneau)
	panneau.CanvasPosition = lignePanneau
	table.insert(
		liaisons,
		panneau:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			lignePanneau = panneau.CanvasPosition
		end)
	)
end

-- À appeler une fois au démarrage (Hud). Le HUD redessine déjà la page à chaque changement d'état : ici on
-- redemande seulement la vue quand elle peut être périmée (réouverture, niveau changé, donc prix changés).
function ArbrePage.start()
	PageManager.onChange(function(id: string?)
		confirme, message = nil, nil
		if id == ArbrePage.id and vue ~= nil then
			demander()
		end
	end)
	State.onChange(function()
		if PageManager.page() == ArbrePage.id and vue ~= nil and vue.niveau ~= niveau() then
			demander()
		end
	end)
end

return ArbrePage
