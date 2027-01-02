--!strict
-- Page de l'informateur : ce qu'on peut apprendre (avec ce qu'on sait déjà) et ce qu'on peut lui raconter.
-- Ouverte en parlant à un informateur en ville. Modèle de page unique (PageListeFiche).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.MarcheInfosData)
local RegionMap = require(Shared.data.RegionMap)
local Strings = require(Shared.data.Strings)
local Decouvertes = require(Shared.data.textes.Decouvertes)
local Textes = require(Shared.data.textes.MarcheInfos)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local TAG = "Informateur"

local InformateurPage = {}

InformateurPage.id = "informateur"
InformateurPage.titleKey = "info_titre"

local state: any = nil
local received = 0
local failed = false
local waiting = false
local hooked = false
local message = ""
local view = PageListeFiche.newView()

local function T(key: string, ...: any): string
	local pack: { [string]: string } = if Strings.getLanguage() == "en"
		then Textes.en
		else Textes.fr
	local template = pack[key] or key
	return if select("#", ...) == 0 then template else string.format(template, ...)
end

local function placeName(id: string): string
	local pack: { [string]: string } = if Strings.getLanguage() == "en"
		then Decouvertes.en
		else Decouvertes.fr
	return pack["dec_" .. id] or id
end

local function townName(id: string): string
	for _, town in RegionMap.towns do
		if town.id == id then
			return town.name
		end
	end
	return id
end

local function span(seconds: number): string
	local minutes = math.max(1, math.ceil(seconds / 60))
	if minutes < 60 then
		return T("info_minutes", minutes)
	end
	return T("info_heures", minutes // 60, minutes % 60)
end

-- La phrase d'un renseignement, au temps qu'il lui reste.
function InformateurPage.phrase(genre: string, info: any, left: number, found: boolean?): string
	if genre == "boss" then
		local name = T("info_boss_" .. info.boss)
		local region = T("info_region_" .. info.region)
		if info.ouvert then
			return T("info_su_boss_dehors", name, region, span(left))
		end
		return T("info_su_boss_revient", name, span(left), region)
	elseif genre == "lieu" then
		local where = T(
			"info_su_lieu",
			T("info_region_" .. info.region),
			T("info_cap_" .. info.cap),
			info.pas
		)
		return if found then where .. " " .. T("info_su_lieu_trouve") else where
	elseif genre == "matiere" then
		local id = string.gsub(info.objet, "^material:", "")
		return T("info_su_matiere", info.quantite, ItemIcon.materialName(id))
	end
	local key = if info.cause == "faille" then "info_su_faille" else "info_su_tempete"
	return T(key, townName(info.pres), T("info_region_" .. info.region), span(left))
end

local REFUSALS: { [string]: string } = {
	loin = "info_loin",
	deja = "info_deja",
	plafond = "info_plafond",
	ecus = "info_pauvre",
	rien = "info_neant",
}

local function fetch()
	if waiting then
		return
	end
	waiting = true
	local ok, reply = RemoteClient.invoke("MarcheInfosEtat")
	waiting = false
	failed = not ok or type(reply) ~= "table"
	if not failed then
		state, received = reply, os.clock()
	end
	if PageManager.current() == InformateurPage.id then
		PageManager.refresh()
	end
end

local function act(verb: string, what: string)
	if waiting then
		return
	end
	waiting = true
	local ok, reply = RemoteClient.invoke("MarcheInfosAction", verb, what)
	waiting = false
	if not ok or type(reply) ~= "table" then
		message = T("info_erreur")
	else
		if reply.etat ~= nil then
			state, received = reply.etat, os.clock()
		end
		message = if reply.ok
			then (if verb == "vendre" then T("info_vendu") else "")
			else T(REFUSALS[reply.raison] or "info_refus")
	end
	if PageManager.current() == InformateurPage.id then
		PageManager.refresh()
	end
end

function InformateurPage.content(
	shown: any,
	elapsed: number
): ({ PageListeFiche.Row }, { [string]: PageListeFiche.Fiche })
	local now = shown.now + elapsed
	local near = shown.ville ~= nil
	local rows: { PageListeFiche.Row } = {}
	local fiches: { [string]: PageListeFiche.Fiche } = {}
	for _, offer in shown.offres do
		local genre = offer.genre
		local id = "acheter:" .. genre
		local title = T("info_nom_" .. genre)
		local info = shown.infos[genre]
		local left = if info ~= nil then info.fin - now else 0
		local notes = { T("info_dit_" .. genre) }
		local action: any = nil
		local note, tone = T("info_prix", offer.prix), nil :: string?
		if info ~= nil and left > 0 then
			local found = shown.trouvees ~= nil and shown.trouvees[info.lieu] == true
			note, tone = T("info_connu", span(left)), "good"
			notes = { InformateurPage.phrase(genre, info, left, found) }
		else
			local blocked: string? = nil
			if not near then
				blocked = T("info_loin")
			elseif shown.achats >= shown.maxAchats then
				blocked = T("info_plafond")
			elseif shown.ecus < offer.prix then
				blocked = T("info_pauvre")
			end
			action = {
				caption = T("info_acheter", offer.prix),
				blocked = blocked,
				run = function()
					task.spawn(act, "acheter", genre)
				end,
			}
		end
		table.insert(rows, { id = id, title = title, note = note, tone = tone, filter = "acheter" })
		fiches[id] = {
			title = title,
			subtitle = T("info_compte", shown.achats, shown.maxAchats),
			notes = notes,
			action = action,
		}
	end
	for _, sale in shown.ventes do
		local id = "vendre:" .. sale.cle
		local title = if sale.genre == "lieu"
			then T("info_vente_lieu", placeName(sale.lieu))
			else T("info_vente_faille")
		local blocked: string? = nil
		if not near then
			blocked = T("info_loin")
		elseif shown.gains + sale.prix > shown.maxGains then
			blocked = T("info_plafond")
		end
		table.insert(
			rows,
			{ id = id, title = title, note = T("info_prix", sale.prix), filter = "vendre" }
		)
		fiches[id] = {
			title = title,
			subtitle = T("info_gains", shown.gains, shown.maxGains),
			notes = if sale.region ~= nil then { T("info_region_" .. sale.region) } else {},
			action = {
				caption = T("info_vendre", sale.prix),
				blocked = blocked,
				run = function()
					task.spawn(act, "vendre", sale.cle)
				end,
			},
		} :: any
	end
	return rows, fiches
end

function InformateurPage.build(content: ScrollingFrame)
	Theme.clear(content)
	if content:FindFirstChildOfClass("UIListLayout") == nil then
		Theme.listLayout(content, Theme.gap)
	end
	if state == nil then
		content.ScrollingEnabled = true
		PageManager.stateCard(
			content,
			if failed then "error" else "loading",
			T(if failed then "info_erreur" else "info_chargement"),
			nil,
			1
		)
		return
	end
	local rows, fiches = InformateurPage.content(state, os.clock() - received)
	PageListeFiche.build(content, {
		help = if message ~= "" then message else T("info_aide"),
		money = T("info_bourse", state.ecus),
		empty = T("info_rien"),
		filters = {
			{ id = "acheter", label = T("info_filtre_acheter") },
			{ id = "vendre", label = T("info_filtre_vendre") },
		},
		rows = rows,
		fiche = function(id: string)
			return fiches[id]
		end,
	}, view)
end

local function addPrompt(part: Instance)
	if not part:IsA("BasePart") or part:FindFirstChild("InformateurPrompt") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "InformateurPrompt"
	prompt.ActionText = T("info_parler")
	prompt.ObjectText = T("info_titre")
	prompt.MaxActivationDistance = Data.porteeInformateur - 6
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function()
		PageManager.open(InformateurPage.id)
	end)
	prompt.Parent = part
end

function InformateurPage.start()
	if hooked then
		return
	end
	hooked = true
	for _, part in CollectionService:GetTagged(TAG) do
		addPrompt(part)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(addPrompt)
	PageManager.onChange(function(id: string?)
		if id == InformateurPage.id then
			state, failed, message = nil, false, ""
			view = PageListeFiche.newView()
			task.spawn(fetch)
		end
	end)
end

return InformateurPage
