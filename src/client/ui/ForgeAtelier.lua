--!strict
-- Écran de la forge en cinq gestes (plan directeur §15.4). À gauche, les cinq qualités de la lame et les chances ; en bas,
-- les cartes de choix et le geste. Le milieu reste libre : on y voit le forgeron et son métal. L'écran ne décide rien :
-- il affiche la `vue` du serveur et renvoie des intentions (controllers/ForgeController).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.ForgeGestesData)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Forge)
local ItemStats = require(Shared.logic.ItemStats)
local ItemIcon = require(script.Parent.ItemIcon)
local PressFeedback = require(script.Parent.PressFeedback)
local Theme = require(script.Parent.Theme)

local ForgeAtelier = {}

export type Actions = {
	choisir: (rubrique: string, choix: string) -> (),
	valider: () -> (),
	nommer: (sorte: string, texte: string) -> (),
	frapper: () -> (),
	quitter: () -> (),
	recommencer: () -> (),
	equiper: () -> (),
}

local M = 8 -- marge et écart (px)
local TETE = 44
local COTE = 196 -- largeur du panneau des qualités
local CARTE = Vector2.new(136, 96)
local LIGNE = 27 -- hauteur d'une qualité
local PETIT = 13 -- texte secondaire
local LARGEUR_MAX = 940 -- au-delà, l'écran reste groupé au milieu
local TRANSPARENCE = 0.12
local RARETES = { "commun", "rare", "epique", "legendaire" }
-- Ordre d'affichage des touches : une par carte.
ForgeAtelier.TOUCHES = 6

local gui: ScreenGui? = nil
local corps: Frame
local panneau: Frame
local tete: Frame
local titre: TextLabel
local parole: TextLabel
local points: { Frame } = {}
local bas: Frame
local onglets: Frame
local cartes: ScrollingFrame
local bouton: TextButton
local marteau: TextButton
local resultat: Frame?
local jauges: { [string]: { plage: Frame, valeur: TextLabel } } = {}
local chances: { [string]: TextLabel } = {}
local noteQualite: TextLabel
local reprendre: TextButton
local actions: Actions
local vue: any = nil
local rubrique: string? = nil
local boutonsCartes: { TextButton } = {}
-- Nom retenu avant le dernier geste.
local nom: { sorte: string, texte: string }? = nil
local connexions: { RBXScriptConnection } = {}

local function texte(key: string, ...: any): string
	if Strings.has(key) then
		return Strings.get(key, ...)
	end
	-- Module pas encore inscrit dans StringsExtra : on lit ses tables directement.
	local pack: { [string]: string } = if Strings.getLanguage() == "en"
		then Textes.en
		else Textes.fr
	local modele = pack[key]
	if modele == nil then
		return key
	end
	return if select("#", ...) == 0 then modele else string.format(modele, ...)
end
ForgeAtelier.texte = texte

local function etiquette(
	parent: Instance,
	contenu: string,
	taille: number,
	teinte: Color3
): TextLabel
	local label = Theme.label(parent, contenu, taille, teinte)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.TextSize = taille
	label.TextYAlignment = Enum.TextYAlignment.Center
	return label
end

local function plaque(parent: Instance, name: string): Frame
	local frame = Theme.frame(parent, Theme.night.panel)
	frame.Name = name
	frame.BackgroundTransparency = TRANSPARENCE
	frame.Active = true -- un doigt posé ici ne fait pas marcher le personnage
	Theme.corner(frame, 8)
	return frame
end

local function manette(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end

-- 0,0123 -> « 1,2 » ; les très petites chances gardent leurs chiffres utiles.
local function pourcent(part: number): string
	local p = part * 100
	local ecrit = if p >= 10
		then string.format("%.1f", p)
		elseif p >= 0.1 then string.format("%.2f", p)
		else string.format("%.3f", p)
	return if Strings.getLanguage() == "en" then ecrit else (string.gsub(ecrit, "%.", ","))
end

-- « +2 Tranchant » : signe et mot ; la couleur ne fait qu'appuyer.
local function changements(option: any): { { texte: string, bon: boolean } }
	local lignes = {}
	for _, signe in { 1, -1 } do
		for _, qualite in Data.qualites do
			local ecart = option.points[qualite] or 0
			if ecart * signe > 0 then
				table.insert(lignes, {
					texte = `{if ecart > 0 then "+" else "−"}{math.abs(ecart)} {texte(
						"forge5_q_" .. qualite
					)}`,
					bon = ecart > 0,
				})
			end
		end
	end
	return lignes
end

local function nomOption(id: string, option: any): string
	if option.nom ~= nil and option.id ~= Data.premierFeu.id then
		return option.nom
	elseif option.quantite ~= nil then
		return ItemIcon.materialName(option.id)
	end
	return texte(`forge5_{id}_{option.id}`)
end

local function rubriqueDe(id: string?): any
	for _, r in vue.rubriques do
		if r.id == id then
			return r
		end
	end
	return nil
end

-- Rubriques à montrer : celles qui offrent un vrai choix, ou qui manquent. Le nom vient en dernier.
local function visibles(): { string }
	local liste = {}
	for _, r in vue.rubriques do
		if #r.options ~= 1 then
			table.insert(liste, r.id)
		end
	end
	if vue.etape == "finir" then
		table.insert(liste, "nom")
	end
	return liste
end

local function pret(): boolean
	return vue.complet and (vue.etape ~= "finir" or nom ~= nil)
end

local afficher: () -> ()

local function carte(
	index: number,
	principal: string,
	choisi: boolean,
	largeur: number?
): TextButton
	local button = Instance.new("TextButton")
	button.Name = "Carte" .. index
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = if choisi then Theme.night.accent else Theme.night.panelAlt
	button.LayoutOrder = index
	button.Size = UDim2.fromOffset(largeur or CARTE.X, CARTE.Y)
	button.Parent = cartes
	Theme.corner(button, 6)
	Theme.stroke(
		button,
		if choisi then Theme.night.text else Theme.night.stroke,
		if choisi then 3 else 1
	)
	local label = etiquette(button, principal, 15, Theme.night.text)
	label.Name = "Nom"
	label.Font = Theme.fonts.title
	label.Position = UDim2.fromOffset(M, 4)
	label.Size = UDim2.new(1, -M * 2, 0, 32)
	label.TextTruncate = Enum.TextTruncate.AtEnd
	PressFeedback.attach(button)
	table.insert(boutonsCartes, button)
	return button
end

local function cartesDeChoix(r: any)
	if #r.options == 0 then
		local vide = etiquette(cartes, texte("forge5_vide"), 15, Theme.night.warn)
		vide.Size = UDim2.fromOffset(260, CARTE.Y)
		return
	end
	for index, option in r.options do
		local choisi = r.choisi == option.id
		local button = carte(index, nomOption(r.id, option), choisi)
		local lignes = changements(option)
		for rang, ligne in lignes do
			-- Au-delà de trois lignes, deux colonnes seraient illisibles : on réduit l'interligne.
			local pas = if #lignes > 3 then 14 else 17
			local label = etiquette(
				button,
				ligne.texte,
				PETIT,
				if ligne.bon then Theme.night.good else Theme.night.bad
			)
			label.Position = UDim2.fromOffset(M, 36 + (rang - 1) * pas)
			label.Size = UDim2.new(1, -M * 2, 0, pas)
		end
		if option.quantite ~= nil then
			local reste = etiquette(
				button,
				`{option.quantite} / {option.possede or 0}`,
				PETIT,
				Theme.night.muted
			)
			reste.Position = UDim2.new(0, M, 1, -20)
			reste.Size = UDim2.new(1, -M * 2, 0, 16)
		end
		button.Activated:Connect(function()
			actions.choisir(r.id, option.id)
		end)
	end
end

local function cartesDeNom()
	local function choisir(sorte: string, valeur: string)
		nom = { sorte = sorte, texte = valeur }
		afficher()
	end
	local courant = nom
	for index, cle in vue.noms or {} do
		local choisi = courant ~= nil and courant.sorte == "propose" and courant.texte == cle
		carte(index, texte(cle), choisi).Activated:Connect(function()
			choisir("propose", cle)
		end)
	end
	local rang = #(vue.noms or {}) + 1
	local libre = plaque(cartes, "NomLibre")
	libre.LayoutOrder = rang
	libre.Size = UDim2.fromOffset(236, CARTE.Y)
	local ecrit = courant ~= nil and courant.sorte == "libre"
	Theme.stroke(
		libre,
		if ecrit then Theme.night.text else Theme.night.stroke,
		if ecrit then 3 else 1
	)
	local box = Instance.new("TextBox")
	box.Name = "Saisie"
	box.Text = if courant ~= nil and courant.sorte == "libre" then courant.texte else ""
	box.PlaceholderText = texte("forge5_nom_invite")
	box.PlaceholderColor3 = Theme.night.muted
	box.ClearTextOnFocus = false
	box.Font = Theme.fonts.body
	box.TextSize = 15
	box.TextColor3 = Theme.night.text
	box.TextTruncate = Enum.TextTruncate.AtEnd
	box.BackgroundColor3 = Theme.night.panelAlt
	box.BorderSizePixel = 0
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.new(1, -M * 2, 0, Theme.touchSize)
	box.Parent = libre
	Theme.corner(box, 6)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		local longueur: any = utf8.len(box.Text)
		if type(longueur) == "number" and longueur > Data.NOM_MAX then
			local fin = utf8.offset(box.Text, Data.NOM_MAX + 1)
			box.Text = string.sub(box.Text, 1, (fin or 1) - 1)
		end
	end)
	box.FocusLost:Connect(function()
		if string.match(box.Text, "%S") ~= nil then
			choisir("libre", box.Text)
		end
	end)
	local sans = courant ~= nil and courant.sorte == "sans"
	carte(rang + 1, texte("forge5_nom_sans"), sans, 104).Activated:Connect(function()
		choisir("sans", "")
	end)
end

local function peindreJauges()
	for _, qualite in Data.qualites do
		local borne = vue.fourchette[qualite]
		local jauge = jauges[qualite]
		local debut, fin = borne.min / Data.MAX, borne.max / Data.MAX
		jauge.plage.Position = UDim2.fromScale(math.clamp(debut - 0.02, 0, 0.96), 0)
		jauge.plage.Size = UDim2.fromScale(math.clamp(fin - debut + 0.04, 0.04, 1), 1)
		jauge.valeur.Text = if borne.min == borne.max
			then tostring(borne.min)
			else `{borne.min} – {borne.max}`
	end
	local q = vue.qualite
	noteQualite.Text =
		texte("forge5_qualite", if q.min == q.max then tostring(q.min) else `{q.min} – {q.max}`)
	for _, rarete in RARETES do
		chances[rarete].Text = texte(
			"forge5_chance",
			Strings.get("item_rarity_" .. rarete),
			pourcent(vue.chances[rarete] or 0)
		)
	end
end

local function peindreOnglets()
	for _, child in onglets:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local liste = visibles()
	onglets.Visible = #liste > 1
	for index, id in liste do
		local courant = id == rubrique
		local fait = if id == "nom" then nom ~= nil else rubriqueDe(id).choisi ~= nil
		local button = Theme.button(
			onglets,
			(if fait and not courant then "• " else "") .. texte("forge5_rub_" .. id),
			if courant then Theme.night.accent else Theme.night.panel,
			UDim2.new(1 / #liste, -M * (#liste - 1) / #liste, 1, 0)
		)
		button.Name = "Onglet_" .. id
		button.LayoutOrder = index
		button.TextSize = 15
		button.TextTruncate = Enum.TextTruncate.AtEnd
		PressFeedback.attach(button)
		button.Activated:Connect(function()
			rubrique = id
			afficher()
		end)
	end
end

afficher = function()
	if gui == nil or vue == nil then
		return
	end
	peindreJauges()
	peindreOnglets()
	table.clear(boutonsCartes)
	Theme.clear(cartes)
	cartes.CanvasPosition = Vector2.zero
	if rubrique == "nom" then
		cartesDeNom()
	elseif rubrique ~= nil then
		cartesDeChoix(rubriqueDe(rubrique))
	end
	local ok = pret()
	bouton.Text = texte("forge5_faire_" .. vue.etape)
	bouton.BackgroundColor3 = if ok then Theme.colors.good else Theme.night.accentDeep
	bouton.TextColor3 = if ok then Theme.colors.cream else Theme.night.muted
	bouton:SetAttribute("Inactive", if ok then nil else true)
	for index, point in points do
		point.BackgroundColor3 = if index < vue.index
			then Theme.night.good
			elseif index == vue.index then Theme.night.trim
			else Theme.night.accentDeep
	end
	titre.Text = texte("forge5_etape_" .. vue.etape)
	if manette() then
		GuiService.SelectedObject = boutonsCartes[1] or bouton
	end
end

-- Passe à la première rubrique qui attend une décision, sinon reste où l'on est.
local function avancer()
	for _, id in visibles() do
		local attend = if id == "nom" then nom == nil else rubriqueDe(id).choisi == nil
		if attend then
			rubrique = id
			return
		end
	end
end

-- Affiche l'état reçu du serveur. `suivant` : un choix vient d'être fait, on passe à la rubrique d'après.
function ForgeAtelier.montrer(nouvelle: any, suivant: boolean?)
	local change = vue == nil or vue.etape ~= nouvelle.etape
	vue = nouvelle
	if change then
		nom = nil
		rubrique = visibles()[1]
		avancer()
		parole.Text = if vue.premiere then texte("forge5_mot_" .. vue.etape) else ""
		parole.TextColor3 = Theme.night.text
	elseif suivant then
		avancer()
	end
	bas.Visible = true
	panneau.Visible = true
	marteau.Visible = false
	-- Un geste est fait : on peut encore tout reprendre, rien n'est pris avant la fin.
	reprendre.Visible = vue.index > 1
	afficher()
end

-- Le geste se joue : l'écran s'efface pour laisser voir. `coups` : le joueur donne le rythme du marteau.
function ForgeAtelier.regarder(etape: string, coups: boolean)
	titre.Text = texte("forge5_etape_" .. etape)
	bas.Visible = false
	panneau.Visible = false
	reprendre.Visible = false
	marteau.Visible = coups
	if coups and manette() then
		GuiService.SelectedObject = marteau
	end
end

function ForgeAtelier.dire(message: string, grave: boolean?)
	if gui ~= nil then
		parole.Text = message
		parole.TextColor3 = if grave then Theme.night.warn else Theme.night.text
	end
end

-- Touches : une carte par son rang, une rubrique voisine, ou le geste.
function ForgeAtelier.carte(rang: number)
	local r = if vue ~= nil and bas.Visible then rubriqueDe(rubrique) else nil
	if r ~= nil and r.options[rang] ~= nil then
		actions.choisir(r.id, r.options[rang].id)
	elseif rubrique == "nom" and vue.noms[rang] ~= nil then
		nom = { sorte = "propose", texte = vue.noms[rang] }
		afficher()
	end
end

function ForgeAtelier.onglet(sens: number)
	if vue == nil or not bas.Visible then
		return
	end
	local liste = visibles()
	local index = table.find(liste, rubrique or "") or 1
	rubrique = liste[(index - 1 + sens) % #liste + 1]
	afficher()
end

function ForgeAtelier.geste()
	if resultat ~= nil then
		actions.equiper()
	elseif marteau.Visible then
		actions.frapper()
	elseif vue ~= nil and bas.Visible then
		if not pret() then
			avancer()
			afficher()
		elseif vue.etape == "finir" then
			local retenu = nom :: any
			actions.nommer(retenu.sorte, retenu.texte)
		else
			actions.valider()
		end
	end
end

-- Refus d'un nom : on garde tout le reste et on rouvre la rubrique du nom.
function ForgeAtelier.renommer()
	nom = nil
	rubrique = "nom"
	bas.Visible, panneau.Visible = true, true
	afficher()
end

-- L'arme finie : son nom, qui l'a faite, comment, et ses qualités.
function ForgeAtelier.resultat(reponse: any)
	bas.Visible, panneau.Visible, marteau.Visible = false, false, false
	reprendre.Visible = false
	parole.Text = ""
	local card = plaque(corps, "Resultat")
	resultat = card
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.Position = UDim2.fromScale(0.5, 1)
	card.Size = UDim2.new(1, 0, 0, 212)
	local limite = Instance.new("UISizeConstraint")
	limite.MaxSize = Vector2.new(620, 212)
	limite.Parent = card
	Theme.stroke(card, Theme.night.rarity[reponse.rarity] or Theme.night.stroke, 2)

	local image = Theme.frame(card, Theme.night.panelAlt, UDim2.fromOffset(84, 84))
	image.BackgroundTransparency = 1
	image.Position = UDim2.fromOffset(M, M)
	ItemIcon.create(
		image,
		{ kind = "weapon", id = reponse.defId, rarity = reponse.rarity } :: any,
		84
	)

	local x = 84 + M * 2
	local grand = etiquette(
		card,
		reponse.nom or texte("forge5_arme_" .. string.match(reponse.defId, "^(%a+)") :: string),
		24,
		Theme.night.text
	)
	grand.Font = Theme.fonts.title
	grand.TextTruncate = Enum.TextTruncate.AtEnd
	grand.Position = UDim2.fromOffset(x, 6)
	grand.Size = UDim2.new(1, -x - M, 0, 28)
	local rare = etiquette(
		card,
		texte(
			"forge5_rarete",
			Strings.get("item_rarity_" .. reponse.rarity),
			tostring(reponse.itemLevel)
		)
			.. "  ·  "
			.. texte(
				if reponse.lieu == "val_daube" then "forge5_ne_lieu" else "forge5_ne",
				reponse.artisan
			),
		15,
		Theme.night.rarity[reponse.rarity] or Theme.night.text
	)
	rare.Position = UDim2.fromOffset(x, 36)
	rare.Size = UDim2.new(1, -x - M, 0, 20)
	rare.TextTruncate = Enum.TextTruncate.AtEnd
	local note: number = reponse.qualite
	local jugement = etiquette(
		card,
		texte(
			"forge_qualite",
			tostring(note),
			texte("forge_qualite_" .. ItemStats.qualityWord(note))
		),
		15,
		Theme.night.text
	)
	jugement.Name = "QualiteNote"
	jugement.Position = UDim2.fromOffset(x, 56)
	jugement.Size = UDim2.new(1, -x - M, 0, 18)
	local fiche = reponse.fiche
	if fiche ~= nil then
		local gestes = fiche.gestes
		local recit = etiquette(
			card,
			os.date("!%d/%m/%Y", reponse.jour * 86400)
				.. "  ·  "
				.. texte(
					"forge5_ligne",
					if fiche.matiere then ItemIcon.materialName(fiche.matiere) else "",
					texte("forge5_chauffe_" .. gestes.chauffe),
					texte("forge5_frappe_" .. gestes.frappe),
					if gestes.feu == Data.premierFeu.id
						then texte("forge5_feu_eau")
						else reponse.feu or "",
					texte("forge5_finition_" .. gestes.finition)
				),
			PETIT + 1,
			Theme.night.muted
		)
		recit.Position = UDim2.fromOffset(x, 75)
		recit.Size = UDim2.new(1, -x - M, 0, 34)
		recit.TextYAlignment = Enum.TextYAlignment.Top
		-- Les cinq qualités, en une ligne : valeur puis mot.
		for index, qualite in Data.qualites do
			local case = Theme.frame(card, Theme.night.panelAlt)
			case.Name = "Qualite_" .. qualite
			case.Position = UDim2.new((index - 1) / 5, M, 0, 112)
			case.Size = UDim2.new(1 / 5, -M * 1.4, 0, 40)
			Theme.corner(case, 6)
			local valeur = etiquette(case, tostring(fiche.points[qualite]), 18, Theme.night.text)
			valeur.Font = Theme.fonts.title
			valeur.TextXAlignment = Enum.TextXAlignment.Center
			valeur.Size = UDim2.new(1, 0, 0, 22)
			local mot = etiquette(case, texte("forge5_q_" .. qualite), PETIT, Theme.night.muted)
			mot.TextXAlignment = Enum.TextXAlignment.Center
			mot.Position = UDim2.fromOffset(0, 21)
			mot.Size = UDim2.new(1, 0, 0, 16)
		end
	end
	local prendre = Theme.button(
		card,
		texte("forge5_equiper"),
		Theme.colors.good,
		UDim2.new(0.6, -M * 1.5, 0, Theme.touchSize)
	)
	prendre.Name = "Prendre"
	prendre.Position = UDim2.new(0, M, 1, -Theme.touchSize - M)
	PressFeedback.attach(prendre)
	prendre.Activated:Connect(function()
		actions.equiper()
	end)
	local tard = Theme.button(
		card,
		texte("forge5_fermer"),
		Theme.night.accent,
		UDim2.new(0.4, -M * 1.5, 0, Theme.touchSize)
	)
	tard.Name = "PlusTard"
	tard.Position = UDim2.new(0.6, M / 2, 1, -Theme.touchSize - M)
	PressFeedback.attach(tard)
	tard.Activated:Connect(function()
		actions.quitter()
	end)
	if manette() then
		GuiService.SelectedObject = prendre
	end
end

local function construireTete()
	tete = plaque(corps, "Tete")
	tete.Size = UDim2.new(1, 0, 0, TETE)
	titre = etiquette(tete, "", 20, Theme.night.text)
	titre.Font = Theme.fonts.title
	titre.Position = UDim2.fromOffset(12, 0)
	titre.Size = UDim2.new(0, 92, 1, 0)
	for index in Data.etapes do
		local point = Theme.frame(tete, Theme.night.accentDeep, UDim2.fromOffset(12, 12))
		point.AnchorPoint = Vector2.new(0, 0.5)
		point.Position = UDim2.new(0, 108 + (index - 1) * 17, 0.5, 0)
		Theme.corner(point, 6)
		points[index] = point
	end
	parole = etiquette(tete, "", 16, Theme.night.text)
	parole.Name = "Parole"
	parole.Font = Theme.fonts.title
	parole.Position = UDim2.fromOffset(COTE + M, 0)
	parole.Size = UDim2.new(1, -COTE - M - 120, 1, 0)
	local sortie = Theme.button(
		tete,
		texte("forge5_quitter"),
		Theme.night.accent,
		UDim2.fromOffset(104, Theme.touchSize)
	)
	sortie.Name = "Quitter"
	sortie.TextSize = 15
	sortie.AnchorPoint = Vector2.new(1, 0)
	sortie.Position = UDim2.fromScale(1, 0)
	PressFeedback.attach(sortie)
	sortie.Activated:Connect(function()
		actions.quitter()
	end)
end

local function construirePanneau()
	panneau = plaque(corps, "Qualites")
	panneau.Position = UDim2.fromOffset(0, TETE + M)
	panneau.Size = UDim2.fromOffset(COTE, LIGNE * 5 + 94)
	for index, qualite in Data.qualites do
		local ligne = Instance.new("Frame")
		ligne.Name = qualite
		ligne.BackgroundTransparency = 1
		ligne.Position = UDim2.fromOffset(M, 4 + (index - 1) * LIGNE)
		ligne.Size = UDim2.new(1, -M * 2, 0, LIGNE)
		ligne.Parent = panneau
		local mot = etiquette(ligne, texte("forge5_q_" .. qualite), 14, Theme.night.text)
		mot.Size = UDim2.fromOffset(72, 18)
		local effet = etiquette(ligne, texte("forge5_e_" .. qualite), 12, Theme.night.muted)
		effet.TextTruncate = Enum.TextTruncate.AtEnd
		effet.Position = UDim2.fromOffset(72, 0)
		effet.Size = UDim2.new(1, -72 - 44, 0, 18)
		local valeur = etiquette(ligne, "", 14, Theme.night.text)
		valeur.TextXAlignment = Enum.TextXAlignment.Right
		valeur.AnchorPoint = Vector2.new(1, 0)
		valeur.Position = UDim2.fromScale(1, 0)
		valeur.Size = UDim2.fromOffset(46, 18)
		local barre = Theme.frame(ligne, Theme.night.accentDeep, UDim2.new(1, 0, 0, 5))
		barre.Position = UDim2.fromOffset(0, 19)
		Theme.corner(barre, 2)
		local plage = Theme.frame(barre, Theme.night.trim, UDim2.fromScale(0.1, 1))
		Theme.corner(plage, 2)
		-- Repère de la lame neutre : 10 points.
		local milieu = Theme.frame(barre, Theme.night.text, UDim2.new(0, 2, 1, 4))
		milieu.AnchorPoint = Vector2.new(0.5, 0.5)
		milieu.Position = UDim2.fromScale(0.5, 0.5)
		jauges[qualite] = { plage = plage, valeur = valeur }
	end
	local haut = 6 + LIGNE * 5
	local en = etiquette(panneau, texte("forge5_chances"), 14, Theme.night.text)
	en.Position = UDim2.fromOffset(M, haut)
	en.Size = UDim2.new(1, -M * 2, 0, 18)
	for index, rarete in RARETES do
		local label = etiquette(panneau, "", 12, Theme.night.rarity[rarete])
		label.Name = "Chance_" .. rarete
		label.TextWrapped = false
		local rang = index - 1
		label.Position =
			UDim2.new((rang % 2) * 0.5, M - (rang % 2) * 6, 0, haut + 20 + (rang // 2) * 19)
		label.Size = UDim2.new(0.5, -2, 0, 18)
		chances[rarete] = label
	end
	noteQualite = etiquette(panneau, "", 14, Theme.night.text)
	noteQualite.Name = "Qualite"
	noteQualite.Position = UDim2.fromOffset(M, haut + 60)
	noteQualite.Size = UDim2.new(1, -M * 2, 0, 18)
end

local function construireBas()
	bas = Instance.new("Frame")
	bas.Name = "Choix"
	bas.AnchorPoint = Vector2.new(1, 1)
	bas.BackgroundTransparency = 1
	bas.Position = UDim2.fromScale(1, 1)
	bas.Size = UDim2.new(1, -COTE - M, 0, Theme.touchSize * 2 + CARTE.Y + M * 3)
	bas.Parent = corps
	onglets = Instance.new("Frame")
	onglets.Name = "Onglets"
	onglets.BackgroundTransparency = 1
	onglets.Size = UDim2.new(1, 0, 0, Theme.touchSize)
	onglets.Parent = bas
	Theme.listLayout(onglets, M, true)
	cartes = Instance.new("ScrollingFrame")
	cartes.Name = "Cartes"
	cartes.BackgroundTransparency = 1
	cartes.BorderSizePixel = 0
	cartes.Position = UDim2.fromOffset(0, Theme.touchSize + M)
	cartes.Size = UDim2.new(1, 0, 0, CARTE.Y + M)
	cartes.AutomaticCanvasSize = Enum.AutomaticSize.X
	cartes.CanvasSize = UDim2.new()
	cartes.ScrollingDirection = Enum.ScrollingDirection.X
	cartes.ScrollBarThickness = 5
	cartes.ScrollBarImageColor3 = Theme.night.trim
	cartes.Parent = bas
	Theme.listLayout(cartes, M, true)
	bouton = Theme.button(bas, "", Theme.colors.good, UDim2.new(1, 0, 0, Theme.touchSize))
	bouton.Name = "Geste"
	bouton.TextSize = 19
	bouton.AnchorPoint = Vector2.new(0, 1)
	bouton.Position = UDim2.fromScale(0, 1)
	PressFeedback.attach(bouton)
	bouton.Activated:Connect(ForgeAtelier.geste)
end

function ForgeAtelier.ouvrir(callbacks: Actions)
	ForgeAtelier.fermer()
	actions = callbacks
	local screen = Instance.new("ScreenGui")
	screen.Name = "ForgeAtelier"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 11
	screen.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = screen
	corps = Instance.new("Frame")
	corps.Name = "Corps"
	corps.AnchorPoint = Vector2.new(0.5, 0)
	corps.BackgroundTransparency = 1
	corps.Position = UDim2.new(0.5, 0, 0, M)
	corps.Size = UDim2.new(1, -M * 2, 1, -M * 2)
	corps.Parent = screen
	local limite = Instance.new("UISizeConstraint")
	limite.MaxSize = Vector2.new(LARGEUR_MAX, math.huge)
	limite.Parent = corps
	construireTete()
	construirePanneau()
	construireBas()
	-- Le marteau : un grand bouton au pouce droit, seulement pendant la frappe.
	marteau =
		Theme.button(corps, texte("forge5_coup"), Theme.colors.accent, UDim2.fromOffset(150, 64))
	marteau.Name = "Marteau"
	marteau.TextSize = 22
	marteau.AnchorPoint = Vector2.new(1, 1)
	marteau.Position = UDim2.fromScale(1, 1)
	marteau.Visible = false
	PressFeedback.attach(marteau)
	marteau.Activated:Connect(function()
		actions.frapper()
	end)
	reprendre = Theme.button(
		corps,
		texte("forge5_recommencer"),
		Theme.night.accent,
		UDim2.fromOffset(COTE, Theme.touchSize)
	)
	reprendre.Name = "Recommencer"
	reprendre.TextSize = 15
	reprendre.AnchorPoint = Vector2.new(0, 1)
	reprendre.Position = UDim2.fromScale(0, 1)
	reprendre.Visible = false
	PressFeedback.attach(reprendre)
	reprendre.Activated:Connect(function()
		actions.recommencer()
	end)
	bas.Visible, panneau.Visible = false, false
	table.insert(
		connexions,
		UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
			if manette() then
				GuiService.SelectedObject = if resultat ~= nil
					then resultat:FindFirstChild("Prendre") :: GuiObject?
					else boutonsCartes[1]
			else
				GuiService.SelectedObject = nil
			end
		end)
	)
end

function ForgeAtelier.fermer()
	for _, connexion in connexions do
		connexion:Disconnect()
	end
	table.clear(connexions)
	if gui ~= nil then
		if GuiService.SelectedObject ~= nil and GuiService.SelectedObject:IsDescendantOf(gui) then
			GuiService.SelectedObject = nil
		end
		gui:Destroy()
		gui = nil
	end
	table.clear(points)
	table.clear(jauges)
	table.clear(chances)
	table.clear(boutonsCartes)
	resultat, vue, rubrique, nom = nil, nil, nil, nil
end

return ForgeAtelier
