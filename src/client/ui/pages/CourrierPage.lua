--!strict
-- Page Courrier : ce qui s'est passé sans le joueur et ce qui l'attend. Lecture seule : un bouton ouvre la page où
-- l'on récupère. Modèle de page unique (PageListeFiche). Pastille sur la marque tant qu'il reste à lire.
-- Branchement : PageManager.register(gui, CourrierPage.id, CourrierPage.titleKey, CourrierPage.build) puis start().

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local CarteNoms = require(Shared.data.carte.CarteNoms)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Courrier)
local ContratTextes = require(Shared.data.textes.ContratsJoueurs)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local LootToast = require(script.Parent.Parent.LootToast)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local CourrierPage = {}

CourrierPage.id = "courrier"
CourrierPage.titleKey = "courrier_titre"

-- Page à ouvrir selon le lieu (celles des services, telles que le HUD les enregistre).
local PAGES: { [string]: string } = {
	halles = "market",
	contrat = "contrats_joueurs",
	encheres = "encheres",
	guilde = "guildeJoueurs",
}

local state: any = nil
local failed = false
local waiting = false
local hooked = false
local unread = 0
local view = PageListeFiche.newView()

local function T(key: string, ...: any): string
	local pack: { [string]: string } = if Strings.getLanguage() == "en"
		then Textes.en
		else Textes.fr
	local template = pack[key] or key
	return if select("#", ...) == 0 then template else string.format(template, ...)
end

local function townName(id: string?): string
	for _, place in CarteNoms.villes do
		if place.id == id then
			return if Strings.getLanguage() == "en" then place.en else place.fr
		end
	end
	return id or ""
end

local function familyName(family: string): string
	local slot = string.match(family, "^armure_(.+)$")
	if slot == nil then
		return Strings.get("category_" .. family)
	end
	local pack: any = if Strings.getLanguage() == "en" then ContratTextes.en else ContratTextes.fr
	return pack["contratj_armure_" .. slot] or slot
end

local function nameOf(objet: string?, detail: any): string
	local kind, id = string.match(objet or "", "^(%a+):(.+)$")
	if kind == "material" then
		return ItemIcon.materialName(id :: string)
	elseif kind == "consumable" then
		return Strings.get("consumable_" .. (id :: string))
	elseif kind == "famille" then
		return T("courrier_famille", familyName(id :: string))
	elseif kind == "book" and detail ~= nil and detail.classId ~= nil then
		return T("courrier_livre", Strings.get("class_" .. detail.classId))
	elseif kind == "item" and detail ~= nil and detail.defId ~= nil then
		local armor = ArmorData.byId[detail.defId]
		local name = if armor then armor.name else Strings.get("weapon_" .. detail.defId)
		return T("courrier_arme", detail.givenName or name, detail.itemLevel or 1)
	end
	return T("courrier_un_objet")
end

local function titleOf(line: any): string
	if line.genre == "vente" then
		return T("courrier_vente", nameOf(line.objet, line.detail), line.q or 1)
	elseif line.genre == "commande" and line.lieu == "encheres" then
		return T("courrier_enchere_gagnee", nameOf(line.objet, line.detail), line.q or 1)
	elseif line.genre == "commande" then
		return T("courrier_commande", nameOf(line.objet, line.detail), line.q or 1)
	elseif line.objet == nil then
		return T("courrier_don_ecus", line.qui or "?", line.ecus or 0)
	end
	return T("courrier_don_objet", line.qui or "?", nameOf(line.objet, line.detail), line.q or 1)
end

local function placeOf(lieu: string, ville: string?): string
	if lieu == "guilde" then
		return T("courrier_lieu_guilde")
	end
	return T("courrier_lieu_" .. lieu, townName(ville))
end

-- Ouvre la page où l'on récupère ; c'est elle qui vérifie qu'on est sur place.
local function go(lieu: string): PageListeFiche.Action
	return {
		caption = T("courrier_bouton_" .. lieu),
		run = function()
			if lieu == "etal" then
				-- La page des étals redemande son état à l'ouverture.
				local module = script.Parent:FindFirstChild("BoutiqueLoueePage")
				if module ~= nil then
					((require :: any)(module)).open()
				end
			else
				PageManager.open(PAGES[lieu])
			end
		end,
	}
end

local function amountOf(entry: any): string
	if entry.objets > 0 and entry.ecus > 0 then
		return T("courrier_attente_les_deux", entry.objets, entry.ecus)
	elseif entry.ecus > 0 then
		return T("courrier_attente_ecus", entry.ecus)
	end
	return T("courrier_attente_objets", entry.objets)
end

-- Lignes de la liste et fiches : ce qui attend d'abord, puis les nouvelles, la plus récente en tête.
function CourrierPage.content(
	shown: any
): ({ PageListeFiche.Row }, { [string]: PageListeFiche.Fiche })
	local rows: { PageListeFiche.Row } = {}
	local fiches: { [string]: PageListeFiche.Fiche } = {}
	for _, entry in shown.attente do
		local id = "a:" .. entry.lieu .. ":" .. entry.ville
		local place = placeOf(entry.lieu, entry.ville)
		table.insert(rows, {
			id = id,
			title = place,
			note = T("courrier_attente", amountOf(entry)),
			tone = "positif",
			filter = "attente",
		})
		fiches[id] = {
			title = place,
			subtitle = T("courrier_attente", amountOf(entry)),
			notes = { T("courrier_aller_" .. entry.lieu, townName(entry.ville)) },
			action = go(entry.lieu),
		}
	end
	for index = #shown.lignes, 1, -1 do
		local line = shown.lignes[index]
		local id = "l:" .. line.n
		local new = line.n > shown.lu
		local place = placeOf(line.lieu, line.ville)
		table.insert(rows, {
			id = id,
			title = titleOf(line),
			note = if new then T("courrier_neuf") .. " · " .. place else place,
			tone = if new then "positif" else nil,
			filter = "nouvelles",
		})
		local notes = {}
		if line.genre == "vente" then
			table.insert(notes, T("courrier_gain", line.ecus or 0))
			table.insert(notes, T("courrier_paye_" .. line.lieu, townName(line.ville)))
		else
			table.insert(notes, T("courrier_recu_" .. line.lieu, townName(line.ville)))
		end
		fiches[id] =
			{ title = titleOf(line), subtitle = place, notes = notes, action = go(line.lieu) }
	end
	return rows, fiches
end

-- ---- Pastille « à lire » ------------------------------------------------------------------------

local function badge(count: number)
	unread = count
	local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local menu = gui and gui:FindFirstChild("MarkMenu")
	local mark = menu and menu:FindFirstChild("Mark")
	if mark == nil then
		return
	end
	local disc = mark:FindFirstChild("Courrier") :: TextLabel?
	if disc == nil then
		local made = Theme.label(mark, "", 15, Theme.gold.ink)
		made.Name = "Courrier"
		made.AutomaticSize = Enum.AutomaticSize.None
		made.AnchorPoint = Vector2.new(0.5, 0.5)
		-- En haut à gauche : les points de compétence tiennent le coin droit.
		made.Position = UDim2.fromScale(0.15, 0.15)
		made.Size = UDim2.fromOffset(24, 24)
		made.BackgroundColor3 = Theme.gold.core
		made.BackgroundTransparency = 0
		made.TextXAlignment = Enum.TextXAlignment.Center
		made.TextYAlignment = Enum.TextYAlignment.Center
		made.ZIndex = 3
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = made
		disc = made
	end
	local label = disc :: TextLabel
	label.Text = tostring(count)
	label.Visible = count > 0
end

-- Texte de l'entrée du menu en rond, avec le nombre à lire.
function CourrierPage.caption(): string
	return if unread > 0 then T("courrier_menu_nombre", unread) else T("courrier_menu")
end

-- ---- Page ---------------------------------------------------------------------------------------

local function redraw()
	if PageManager.current() == CourrierPage.id then
		PageManager.refresh()
	end
end

local function fetch()
	if waiting then
		return
	end
	waiting = true
	local ok, reply = RemoteClient.invoke("CourrierEtat")
	waiting = false
	failed = not ok or type(reply) ~= "table"
	if not failed then
		state = reply
		local last = reply.lignes[#reply.lignes]
		if last ~= nil and last.n > reply.lu then
			RemoteClient.fire("CourrierLu", last.n)
		end
		badge(0)
	end
	redraw()
end

function CourrierPage.build(content: ScrollingFrame)
	Theme.clear(content)
	if content:FindFirstChildOfClass("UIListLayout") == nil then
		Theme.listLayout(content, Theme.gap)
	end
	if state == nil then
		content.ScrollingEnabled = true
		if failed then
			PageManager.stateCard(content, "error", T("courrier_erreur"), nil, 1)
		else
			PageManager.stateCard(content, "loading", T("courrier_chargement"), nil, 1)
		end
		return
	end
	local rows, fiches = CourrierPage.content(state)
	PageListeFiche.build(content, {
		help = T("courrier_aide"),
		money = T("courrier_bourse", state.ecus),
		empty = T("courrier_rien"),
		filters = {
			{ id = "attente", label = T("courrier_filtre_attente") },
			{ id = "nouvelles", label = T("courrier_filtre_nouvelles") },
		},
		rows = rows,
		fiche = function(id: string)
			return fiches[id]
		end,
	}, view)
end

function CourrierPage.start()
	if hooked then
		return
	end
	hooked = true
	PageManager.onChange(function(id: string?)
		if id == CourrierPage.id then
			state, failed = nil, false
			view = PageListeFiche.newView()
			task.spawn(fetch)
		end
	end)
	task.spawn(function()
		RemoteClient.listen("CourrierAvis", function(payload: any)
			badge(payload.nonLus)
			LootToast.announce(
				if payload.nonLus > 0
					then T("courrier_retour_nouvelles", payload.nonLus)
					else T("courrier_retour_attente")
			)
		end)
		RemoteClient.listen("CourrierPastille", function(payload: any)
			badge(payload.nonLus)
		end)
	end)
end

return CourrierPage
