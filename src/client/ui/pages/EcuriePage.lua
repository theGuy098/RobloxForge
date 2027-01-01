--!strict
-- Page Écurie (drapeau mounts) : les montures possédées (choisir celle qu'on appelle) et celles que vend le
-- dresseur. La page n'envoie que des identifiants ; le serveur vérifie la possession, le prix et le lieu.
-- Modèle de page unique (PageListeFiche).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MountData = require(Shared.data.MountData)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Montures)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local EcuriePage = {}

EcuriePage.id = "ecurie"
EcuriePage.titleKey = "ecurie_titre"

local state: any = nil
local failed = false
local waiting = false
local refused = false
local hooked = false
local view = PageListeFiche.newView()

local function T(key: string, ...: any): string
	local pack: { [string]: string } = if Strings.getLanguage() == "en"
		then Textes.en
		else Textes.fr
	local template = pack[key] or key
	return if select("#", ...) == 0 then template else string.format(template, ...)
end

EcuriePage.text = T

local function refresh()
	if PageManager.current() == EcuriePage.id then
		PageManager.refresh()
	end
end

local function ask(name: string, ...: any)
	if waiting then
		return
	end
	waiting = true
	local args = table.pack(...)
	task.spawn(function()
		local called, sent, reply = pcall(function()
			return RemoteClient.invoke(name, table.unpack(args, 1, args.n))
		end)
		waiting = false
		if called and sent and type(reply) == "table" then
			refused = reply.ok ~= true
			if type(reply.view) == "table" then
				state, failed = reply.view, false
			end
		else
			refused, failed = true, state == nil
		end
		refresh()
	end)
end

local function find(id: string): any
	for _, mount in MountData.list do
		if mount.id == id then
			return mount
		end
	end
	return nil
end

local function notes(mount: any): { string }
	return {
		T("ecurie_galop", math.floor((mount.speedMultiplier - 1) * 100 + 0.5)),
		T("ecurie_souffle", mount.enduranceSeconds),
	}
end

-- Lignes et fiches de la page pour la vue envoyée par le serveur.
function EcuriePage.content(
	shown: any
): ({ PageListeFiche.Row }, { [string]: PageListeFiche.Fiche })
	local rows: { PageListeFiche.Row } = {}
	local fiches: { [string]: PageListeFiche.Fiche } = {}
	local said = if refused then T("ecurie_refus") else nil
	for _, id in shown.owned do
		local mount = find(id)
		if mount == nil then
			continue
		end
		local chosen = id == shown.chosen
		local name = T("ecurie_nom_" .. id)
		table.insert(rows, {
			id = id,
			title = name,
			note = if chosen then T("ecurie_choisie") else nil,
			tone = if chosen then "positif" else nil,
			filter = "miennes",
		})
		fiches[id] = {
			title = name,
			notes = notes(mount),
			action = {
				caption = if chosen then T("ecurie_deja") else T("ecurie_choisir"),
				blocked = chosen,
				how = said,
				run = function()
					ask("EcurieChoisir", id)
				end,
			},
		}
	end
	for _, offer in shown.offers do
		local mount = find(offer.id)
		if mount == nil then
			continue
		end
		local id = offer.id
		local name = T("ecurie_nom_" .. id)
		local missing = offer.price - (shown.ecus or 0)
		local how = said
		if not shown.near then
			how = T("ecurie_loin")
		elseif missing > 0 then
			how = T("ecurie_manque", missing)
		end
		table.insert(rows, {
			id = id,
			title = name,
			note = T("ecurie_prix", offer.price),
			filter = "vente",
		})
		fiches[id] = {
			title = name,
			subtitle = T("ecurie_prix", offer.price),
			notes = notes(mount),
			action = {
				caption = T("ecurie_acheter", offer.price),
				blocked = not shown.near or missing > 0,
				how = how,
				hold = true,
				run = function()
					ask("EcurieAchat", id)
				end,
			},
		}
	end
	return rows, fiches
end

function EcuriePage.build(content: ScrollingFrame)
	Theme.clear(content)
	if content:FindFirstChildOfClass("UIListLayout") == nil then
		Theme.listLayout(content, Theme.gap)
	end
	if state == nil then
		content.ScrollingEnabled = true
		if failed then
			PageManager.stateCard(content, "error", T("ecurie_erreur"), nil, 1)
		else
			PageManager.stateCard(content, "loading", T("ecurie_chargement"), nil, 1)
		end
		return
	end
	local rows, fiches = EcuriePage.content(state)
	PageListeFiche.build(content, {
		help = T("ecurie_aide"),
		money = T("ecurie_bourse", state.ecus or 0),
		empty = T("ecurie_vide"),
		filters = {
			{ id = "miennes", label = T("ecurie_filtre_miennes") },
			{ id = "vente", label = T("ecurie_filtre_vente") },
		},
		rows = rows,
		fiche = function(id: string)
			return fiches[id]
		end,
	}, view)
end

function EcuriePage.start()
	if hooked then
		return
	end
	hooked = true
	PageManager.onChange(function(id: string?)
		if id == EcuriePage.id then
			state, failed, refused = nil, false, false
			view = PageListeFiche.newView()
			ask("EcurieEtat")
		end
	end)
end

return EcuriePage
