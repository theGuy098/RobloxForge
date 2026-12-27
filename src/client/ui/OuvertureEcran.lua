--!strict
-- Écran de l'ouverture : voile, phrases, répliques, geste à faire, ruban, compte et titre. Rien n'y reste : un texte
-- s'efface, un geste disparaît dès qu'il est fait. Tout passe par Theme ; l'or ne sert qu'à la phrase dorée, à la
-- marque et au symbole du titre.
-- Deux calques : `fond` couvre l'écran entier (voile, éclair, or dessiné par-dessus l'image) ; `avant` reste dans la
-- zone sûre, sous la barre de Roblox.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HudLayout = require(Shared.logic.HudLayout)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Ouverture)
local LivingGold = require(script.Parent.LivingGold)
local Theme = require(script.Parent.Theme)
local TouchMode = require(script.Parent.TouchMode)

export type Geste = {
	texte: string,
	touche: string?,
	bouton: boolean,
	tenir: boolean?,
	presse: (() -> ())?,
	relache: (() -> ())?,
}

local OuvertureEcran = {}

local ORDER = 90
local FADE = 0.6
local MARGIN = 12
local BUTTON_PADDING = 18
local TITLE_SIZE = 54
-- Anneau brisé du titre : trois arcs, des traits courts bout à bout.
local RING, RING_PIECES, RING_WIDTH, RING_GAP = 74, 11, 5, 16

local fond: ScreenGui? = nil
local avant: any = nil
local voile: Frame
local lueur: Frame
local vue: ViewportFrame
local pastille: Frame? = nil
local jauge: Frame? = nil
local ecrits: { [string]: GuiObject? } = {}
local pose = 0

-- Texte de la langue du joueur ; lit le module directement s'il n'est pas encore inscrit dans StringsExtra.
local function lire(cle: string, ...: any): string
	if Strings.has(cle) then
		return Strings.get(cle, ...)
	end
	local pack: { [string]: string } = if Strings.getLanguage() == "en"
		then Textes.en
		else Textes.fr
	local modele = pack[cle] or cle
	return if select("#", ...) > 0 then string.format(modele, ...) else modele
end
OuvertureEcran.lire = lire

local function glisser(objet: Instance, secondes: number, but: { [string]: any })
	TweenService:Create(objet, TweenInfo.new(math.max(secondes, 0.01)), but):Play()
end

local function couche(nom: string, ordre: number, insets: Enum.ScreenInsets): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = nom
	gui.ResetOnSpawn = false
	gui.DisplayOrder = ordre
	gui.ScreenInsets = insets
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

local function plein(parent: Instance, nom: string, couleur: Color3, zindex: number): Frame
	local cadre = Theme.frame(parent, couleur)
	cadre.Name = nom
	cadre.BackgroundTransparency = 1
	cadre.BorderSizePixel = 0
	cadre.ZIndex = zindex
	cadre.Active = false
	return cadre
end

function OuvertureEcran.ouvrir()
	if fond ~= nil then
		return
	end
	local dessous = couche("Ouverture", ORDER, Enum.ScreenInsets.None)
	fond = dessous
	avant = couche("OuvertureTextes", ORDER + 1, Enum.ScreenInsets.CoreUISafeInsets)
	vue = Instance.new("ViewportFrame")
	vue.Name = "Avant"
	vue.BackgroundTransparency = 1
	vue.Size = UDim2.fromScale(1, 1)
	vue.Ambient = Theme.gold.light
	vue.LightColor = Theme.gold.mask
	vue.Visible = false
	vue.ZIndex = 1
	vue.Parent = dessous
	lueur = plein(dessous, "Lueur", Theme.gold.light, 2)
	voile = plein(dessous, "Voile", Theme.night.shade, 3)
	voile.BackgroundTransparency = 0
end

function OuvertureEcran.fermer()
	local dessous, dessus: any = fond, avant
	if dessous ~= nil then
		dessous:Destroy()
	end
	if dessus ~= nil then
		dessus:Destroy()
	end
	fond, avant, pastille, jauge = nil, nil, nil, nil
	table.clear(ecrits)
end

-- Cadre où dessiner l'or en couleur pendant que l'image est grise.
function OuvertureEcran.vueOr(): ViewportFrame
	return vue
end

-- Voile sombre : 1 couvre tout, 0 découvre.
function OuvertureEcran.voiler(force: number, secondes: number)
	if fond ~= nil then
		glisser(voile, secondes, { BackgroundTransparency = 1 - force })
	end
end

-- Une seule lueur d'or, qui monte et retombe doucement : jamais un flash.
function OuvertureEcran.lueurDoree(force: number, secondes: number)
	if fond == nil then
		return
	end
	glisser(lueur, secondes * 0.35, { BackgroundTransparency = 1 - force })
	task.delay(secondes * 0.35, function()
		if fond ~= nil then
			glisser(lueur, secondes * 0.65, { BackgroundTransparency = 1 })
		end
	end)
end

-- Textes ----------------------------------------------------------------------------------------------

local function effacer(emplacement: string)
	local ancien = ecrits[emplacement]
	if ancien ~= nil then
		ecrits[emplacement] = nil
		ancien:Destroy()
	end
end

-- Panneau sombre et discret qui porte un texte : lisible sur un ciel clair comme dans le gris.
local function panneau(nom: string, position: UDim2, ancre: Vector2, largeur: number): CanvasGroup
	local cadre = Instance.new("CanvasGroup")
	cadre.Name = nom
	cadre.AnchorPoint = ancre
	cadre.Position = position
	cadre.AutomaticSize = Enum.AutomaticSize.Y
	cadre.Size = UDim2.fromScale(0.94, 0)
	cadre.BackgroundColor3 = Theme.night.panel
	cadre.BackgroundTransparency = 0.28
	cadre.GroupTransparency = 1
	cadre.Active = false
	cadre.Parent = avant
	Theme.corner(cadre, 8)
	local limite = Instance.new("UISizeConstraint")
	limite.MaxSize = Vector2.new(largeur, math.huge)
	limite.Parent = cadre
	return cadre
end

local function ligne(parent: Instance, texte: string, taille: number, couleur: Color3): TextLabel
	local label = Theme.label(parent, texte, taille, couleur)
	label.Font = Theme.fonts.title
	label.TextXAlignment = Enum.TextXAlignment.Center
	return label
end

local function tenir(emplacement: string, cadre: CanvasGroup, secondes: number)
	effacer(emplacement)
	ecrits[emplacement] = cadre
	glisser(cadre, FADE, { GroupTransparency = 0 })
	task.delay(math.max(secondes - FADE, FADE), function()
		if ecrits[emplacement] == cadre then
			glisser(cadre, FADE, { GroupTransparency = 1 })
			task.wait(FADE)
			if ecrits[emplacement] == cadre then
				effacer(emplacement)
			end
		end
	end)
end

local function anneau(parent: Instance)
	local cadre = Theme.frame(parent, nil, UDim2.fromOffset(RING, RING))
	cadre.Name = "Symbole"
	cadre.BackgroundTransparency = 1
	cadre.LayoutOrder = 1
	local rayon = RING / 2 - RING_WIDTH
	local arc = (360 - 3 * RING_GAP) / 3
	for part = 0, 2 do
		for piece = 0, RING_PIECES - 1 do
			local angle =
				math.rad(part * 120 + RING_GAP / 2 + arc * (piece + 0.5) / RING_PIECES - 90)
			-- Les trois morceaux s'écartent un peu : l'anneau est brisé, pas décoré.
			local ecart = math.rad(part * 120 + 60 - 90)
			local trait = Instance.new("Frame")
			trait.AnchorPoint = Vector2.new(0.5, 0.5)
			trait.BackgroundColor3 = Theme.gold.core
			trait.BorderSizePixel = 0
			trait.Position = UDim2.new(
				0.5,
				math.cos(angle) * rayon + math.cos(ecart) * 2,
				0.5,
				math.sin(angle) * rayon + math.sin(ecart) * 2
			)
			trait.Rotation = math.deg(angle) + 90
			trait.Size =
				UDim2.fromOffset(2 * math.pi * rayon * arc / 360 / RING_PIECES + 1.5, RING_WIDTH)
			trait.Parent = cadre
		end
	end
end

-- `style` : phrase, replique, or, compte, titre (OuvertureData). `qui` : nom de celui qui parle.
function OuvertureEcran.texte(style: string, texte: string, secondes: number, qui: string?)
	if avant == nil then
		return
	end
	if style == "replique" then
		-- En haut, sous la barre de Roblox : les pouces gardent le bas de l'écran.
		local cadre = panneau("Replique", UDim2.new(0.5, 0, 0, MARGIN), Vector2.new(0.5, 0), 460)
		Theme.padding(cadre, 10)
		Theme.listLayout(cadre, 2).HorizontalAlignment = Enum.HorizontalAlignment.Center
		if qui ~= nil then
			local nom = ligne(cadre, qui, 15, Theme.night.muted)
			nom.LayoutOrder = 1
		end
		ligne(cadre, texte, 20, Theme.night.text).LayoutOrder = 2
		tenir("haut", cadre, secondes)
		return
	end
	local cadre = panneau("Phrase", UDim2.fromScale(0.5, 0.42), Vector2.new(0.5, 0.5), 620)
	if style == "titre" then
		cadre.BackgroundTransparency = 1
		local liste = Theme.listLayout(cadre, 10)
		liste.HorizontalAlignment = Enum.HorizontalAlignment.Center
		anneau(cadre)
		local mot = ligne(cadre, texte, TITLE_SIZE, Theme.night.text)
		mot.LayoutOrder = 2
		mot.TextWrapped = false
		local contour = Instance.new("UIStroke")
		contour.Color = Theme.night.shade
		contour.Thickness = 2
		contour.Transparency = 0.35
		contour.Parent = mot
	else
		Theme.padding(cadre, 14)
		if style == "phrase" then
			cadre.BackgroundTransparency = 1
		end
		local taille = if style == "compte" then 24 else 27
		local mot = ligne(cadre, texte, taille, Theme.night.text)
		if style == "or" then
			mot.TextColor3 = Theme.gold.mask
			LivingGold.apply(mot, 20)
		end
	end
	tenir("centre", cadre, secondes)
end

-- Geste -----------------------------------------------------------------------------------------------

function OuvertureEcran.cacherGeste()
	pose += 1
	if pastille ~= nil then
		(pastille :: Frame):Destroy()
	end
	pastille, jauge = nil, nil
end

-- Montre le geste à faire. Un bouton au doigt, près du pouce droit ; au clavier, la touche et le mot.
-- `secondes` : s'efface seul après ce délai (gestes sans bouton).
function OuvertureEcran.geste(geste: Geste, secondes: number?)
	OuvertureEcran.cacherGeste()
	if avant == nil then
		return
	end
	local doigt = TouchMode.isTouch()
	local cadre = Instance.new("Frame")
	cadre.Name = "Geste"
	cadre.BackgroundTransparency = 1
	cadre.AutomaticSize = Enum.AutomaticSize.X
	cadre.Size = UDim2.fromOffset(0, 56)
	if doigt and geste.bouton then
		local place = HudLayout.get("attack")
		cadre.AnchorPoint = Vector2.new(1, 1)
		cadre.Position = UDim2.new(1, -place.x, 1, -place.y)
	else
		cadre.AnchorPoint = Vector2.new(0.5, 1)
		cadre.Position = UDim2.new(0.5, 0, 1, -MARGIN)
	end
	cadre.Parent = avant
	local rangee = Theme.listLayout(cadre, Theme.gap, true)
	rangee.VerticalAlignment = Enum.VerticalAlignment.Center

	local touche = geste.touche
	if touche ~= nil and not doigt then
		local cle = Theme.label(cadre, touche, 17, Theme.colors.text)
		cle.Name = "Touche"
		cle.AutomaticSize = Enum.AutomaticSize.X
		cle.TextWrapped = false
		cle.Size = UDim2.fromOffset(0, 36)
		cle.BackgroundTransparency = 0
		cle.BackgroundColor3 = Theme.colors.panel
		cle.TextXAlignment = Enum.TextXAlignment.Center
		cle.LayoutOrder = 1
		Theme.corner(cle, 6)
		local marge = Instance.new("UIPadding")
		marge.PaddingLeft, marge.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
		marge.Parent = cle
	end

	local mot: any
	if geste.bouton then
		local bouton = Theme.button(cadre, geste.texte, nil, UDim2.fromOffset(0, 56))
		bouton.TextSize = 20
		bouton.ClipsDescendants = true
		bouton.InputBegan:Connect(function(entree: InputObject)
			if
				geste.presse ~= nil
				and (
					entree.UserInputType == Enum.UserInputType.Touch
					or entree.UserInputType == Enum.UserInputType.MouseButton1
				)
			then
				geste.presse()
			end
		end)
		bouton.InputEnded:Connect(function(entree: InputObject)
			if
				geste.relache ~= nil
				and (
					entree.UserInputType == Enum.UserInputType.Touch
					or entree.UserInputType == Enum.UserInputType.MouseButton1
				)
			then
				geste.relache()
			end
		end)
		if geste.tenir then
			local barre = Theme.frame(bouton, Theme.colors.trim, UDim2.fromOffset(0, 6))
			barre.Name = "Jauge"
			barre.AnchorPoint = Vector2.new(0, 1)
			barre.Position = UDim2.fromScale(0, 1)
			barre.BorderSizePixel = 0
			jauge = barre
		end
		mot = bouton
	else
		local label = Theme.label(cadre, geste.texte, 18, Theme.night.text)
		label.BackgroundTransparency = 0.25
		label.BackgroundColor3 = Theme.night.panel
		label.TextWrapped = false
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.Size = UDim2.fromOffset(0, 36)
		Theme.corner(label, 6)
		mot = label
	end
	mot.Name = "Mot"
	mot.AutomaticSize = Enum.AutomaticSize.X
	mot.LayoutOrder = 2
	local marge = Instance.new("UIPadding")
	marge.PaddingLeft, marge.PaddingRight = UDim.new(0, BUTTON_PADDING), UDim.new(0, BUTTON_PADDING)
	marge.Parent = mot
	pastille = cadre
	if secondes ~= nil then
		local mien = pose
		task.delay(secondes, function()
			if pose == mien then
				OuvertureEcran.cacherGeste()
			end
		end)
	end
end

function OuvertureEcran.avancement(part: number)
	local barre = jauge
	if barre ~= nil then
		-- En pixels : une largeur relative ferait grandir le bouton, qui prend la taille de son contenu.
		local place = (barre.Parent :: GuiObject).AbsoluteSize.X - 2 * BUTTON_PADDING
		barre.Size = UDim2.fromOffset(math.max(0, place * math.clamp(part, 0, 1)), 6)
	end
end

-- Choix -----------------------------------------------------------------------------------------------

-- Quatre rubans. `choisir(identifiant)` est appelé une seule fois.
function OuvertureEcran.rubans(ids: { string }, choisir: (id: string) -> ())
	OuvertureEcran.cacherGeste()
	if avant == nil then
		return
	end
	effacer("haut")
	local cadre = panneau("Rubans", UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), 560)
	cadre.BackgroundColor3 = Theme.colors.panel
	cadre.BackgroundTransparency = 0
	cadre.Active = true
	Theme.padding(cadre, 16)
	local liste = Theme.listLayout(cadre, 12)
	liste.HorizontalAlignment = Enum.HorizontalAlignment.Center
	ligne(cadre, lire("ouv_ruban_titre"), 23, Theme.colors.text).LayoutOrder = 1
	local fini = false
	local premier: TextButton? = nil
	for rang = 1, #ids, 2 do
		local rangee = Theme.frame(cadre, nil, UDim2.new(1, 0, 0, 62))
		rangee.BackgroundTransparency = 1
		rangee.LayoutOrder = 1 + rang
		for cote = 0, 1 do
			local id = ids[rang + cote]
			if id == nil then
				continue
			end
			local bouton =
				Theme.button(rangee, lire("ouv_ruban_" .. id), nil, UDim2.new(0.5, -6, 1, 0))
			bouton.Name = "Ruban_" .. id
			bouton.TextSize = 18
			bouton.TextWrapped = true
			bouton.Position = UDim2.new(0.5 * cote, 6 * cote, 0, 0)
			local marge = Instance.new("UIPadding")
			marge.PaddingLeft, marge.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
			marge.Parent = bouton
			bouton.Activated:Connect(function()
				if not fini then
					fini = true
					effacer("centre")
					choisir(id)
				end
			end)
			premier = premier or bouton
		end
	end
	effacer("centre")
	ecrits.centre = cadre
	glisser(cadre, FADE, { GroupTransparency = 0 })
	-- Manette : le premier ruban est déjà en main.
	if UserInputService.GamepadEnabled and not TouchMode.isTouch() then
		GuiService.SelectedObject = premier
	end
end

-- Petit bouton de coin : version calme (pendant le noir) ou « Passer » (scène déjà vue).
function OuvertureEcran.coin(cle: string?, presse: (() -> ())?)
	effacer("coin")
	if cle == nil or avant == nil then
		return
	end
	local bouton = Theme.button(
		avant,
		lire(cle),
		Theme.colors.accentDeep,
		UDim2.fromOffset(0, Theme.touchSize)
	)
	bouton.Name = "Coin"
	bouton.AutomaticSize = Enum.AutomaticSize.X
	bouton.AnchorPoint = Vector2.new(1, 0)
	bouton.Position = UDim2.new(1, -MARGIN, 0, MARGIN)
	local marge = Instance.new("UIPadding")
	marge.PaddingLeft, marge.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
	marge.Parent = bouton
	bouton.Activated:Connect(function()
		if presse ~= nil then
			presse()
		end
	end)
	ecrits.coin = bouton
end

return OuvertureEcran
