--!strict
-- La grande carte quand `voyage` est allumé : les villes à toucher, la fiche du lieu choisi, le brouillard de ce qui
-- n'est pas découvert et la route vers la destination. Chargé par CartePage seulement sous ce drapeau.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local Strings = require(Shared.data.Strings)
local CarteNoms = require(Shared.data.carte.CarteNoms)
local CarteVue = require(Shared.logic.CarteVue)
local Itineraire = require(Shared.logic.Itineraire)
local Trajet = require(Shared.logic.Trajet)
local Voyage = require(script.Parent.Parent.controllers.VoyageController)
local Theme = require(script.Parent.Theme)

type Lieu = { id: string, fr: string, en: string, x: number, z: number }
type Choix = { id: string, x: number, z: number, nom: string }

local CarteTrajet = {}

local PAS_POINT = 11 -- un point de route tous les 11 px
local POINTS_MAX = 140

local function nom(lieu: Lieu): string
	return if Strings.getLanguage() == "en" then lieu.en else lieu.fr
end

-- Les villes d'abord, puis les lieux que la carte montrait déjà.
function CarteTrajet.lieux(autres: { Lieu }): { Lieu }
	local tous: { Lieu } = {}
	for _, ville in CarteNoms.villes do
		table.insert(tous, ville)
	end
	for _, lieu in autres do
		table.insert(tous, lieu)
	end
	return tous
end

-- Le but de l'histoire, si une quête liée en a un.
function CarteTrajet.monBut(): Choix?
	if ServerConfig.features.quests ~= true then
		return nil
	end
	local cible = require(script.Parent.QuestMarker).target()
	return if cible ~= nil
		then { id = "", x = cible.x, z = cible.z, nom = Voyage.texte("mon_but") }
		else nil
end

function CarteTrajet.partir(choix: Choix)
	Voyage.aller({ x = choix.x, z = choix.z, nom = choix.nom })
end

-- Fiche du lieu choisi, à la place de la liste : le trajet d'abord, puis ce qu'on y trouve.
function CarteTrajet.fiche(liste: Instance, choix: Choix, retour: () -> ())
	local ordre = 0
	local function ligne(texte: string, taille: number, couleur: Color3?)
		ordre += 1
		local label = Theme.label(liste, texte, taille, couleur or Theme.colors.text)
		label.LayoutOrder = ordre
		label.Size = UDim2.new(1, -6, 0, 0)
		label.TextWrapped = true
	end
	ligne(choix.nom, 18)
	local estimation = Voyage.estimer(choix.x, choix.z)
	if estimation then
		ligne(
			string.format(
				Voyage.texte(if estimation.route then "route" else "tout_droit"),
				Voyage.distance(estimation.longueur)
			),
			15
		)
		ligne(string.format(Voyage.texte("a_pied"), Voyage.duree(estimation.aPied)), 15)
		if estimation.aMonture then
			ligne(string.format(Voyage.texte("a_monture"), Voyage.duree(estimation.aMonture)), 15)
		end
	end
	local id = if Trajet.ville(choix.id) ~= nil then choix.id else Trajet.villeEn(choix.x, choix.z)
	local fiche = if id ~= nil
		then Trajet.fiche(id, Voyage.connues(), ServerConfig.features)
		else nil
	if fiche then
		ligne(string.format(Voyage.texte("niveau"), fiche.niveauMin, fiche.niveauMax), 15)
		if not fiche.connue then
			ligne(Voyage.texte("inconnu"), 15, Theme.colors.muted)
		else
			local mots = {}
			for _, cle in fiche.services do
				table.insert(mots, Voyage.texte("service_" .. cle))
			end
			ligne(
				if #mots > 0
					then string.format(Voyage.texte("services"), table.concat(mots, ", "))
					else Voyage.texte("aucun_service"),
				15
			)
			if fiche.banniere then
				local langue = Strings.getLanguage()
				local banniere = if langue == "en" then fiche.banniere.en else fiche.banniere.fr
				ligne(string.format(Voyage.texte("banniere"), banniere), 15)
			end
		end
	end
	ordre += 1
	local bouton =
		Theme.button(liste, Voyage.texte("retour"), Theme.colors.accent, UDim2.new(1, -6, 0, 44))
	bouton.Name = "Retour"
	bouton.LayoutOrder = ordre
	bouton.Activated:Connect(retour)
end

-- Le brouillard, posé sur le fond de carte et sous les noms.
function CarteTrajet.brouillard(calque: Instance, vue: CarteVue.Vue)
	Theme.clear(calque)
	local vus = Trajet.vus(Voyage.connues(), Voyage.passages())
	for _, rect in Trajet.brouillard(vus) do
		local x0, y0 = CarteVue.versEcran(vue, rect.x0, rect.z0)
		local x1, y1 = CarteVue.versEcran(vue, rect.x1, rect.z1)
		if x1 < 0 or y1 < 0 or x0 > vue.w or y0 > vue.h then
			continue
		end
		-- Bords entiers : deux cadres voisins ne laissent ni jour ni double épaisseur.
		local gauche, haut = math.floor(x0 + 0.5), math.floor(y0 + 0.5)
		local cadre = Theme.frame(
			calque,
			Theme.night.panel,
			UDim2.fromOffset(math.floor(x1 + 0.5) - gauche, math.floor(y1 + 0.5) - haut)
		)
		cadre.Name = "Brume"
		cadre.Position = UDim2.fromOffset(gauche, haut)
		cadre.BackgroundTransparency = 0.35
	end
end

-- Pointillés de la route qui reste, dans la vue.
function CarteTrajet.route(calque: Instance, vue: CarteVue.Vue)
	local reste = Voyage.reste()
	if #reste < 2 then
		return
	end
	local total = Itineraire.longueur(reste)
	local pas = math.max(PAS_POINT * vue.echelle, total / POINTS_MAX)
	for _, p in Itineraire.devant(reste, 2, reste[1], pas, POINTS_MAX) do
		local px, py = CarteVue.versEcran(vue, p.x, p.z)
		if px > 0 and py > 0 and px < vue.w and py < vue.h then
			local point = Theme.frame(calque, Theme.gold.core, UDim2.fromOffset(5, 5))
			point.Name = "Trace"
			point.AnchorPoint = Vector2.new(0.5, 0.5)
			point.Position = UDim2.fromOffset(px, py)
			Theme.corner(point, 3)
		end
	end
end

-- La destination, pour la croix sur la carte.
function CarteTrajet.destination(): { x: number, z: number }?
	return Voyage.but()
end

function CarteTrajet.ouvrir()
	Voyage.rafraichir()
end

function CarteTrajet.quandChange(fonction: () -> ())
	Voyage.quandChange(fonction)
end

CarteTrajet.nom = nom

return CarteTrajet
