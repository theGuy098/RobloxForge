--!strict
-- Menu des quêtes : deux onglets bien séparés, « Principales » et « Secondaires ». Toucher une quête la suit :
-- le repère doré de l'écran et de la minimap y mène (GuideHud, Minimap). L'écran n'affiche que ce que le serveur a envoyé (QuestState) : un
-- état absent donne l'état vide, jamais une quête inventée. Toutes les cibles font au moins Theme.touchSize.
--
-- Enregistrement : PageManager.register(gui, QuestJournalPage.id, QuestJournalPage.titleKey, QuestJournalPage.build)
-- (voir docs/ui_quetes_integration.md). Le contrôleur est écouté une fois par QuestJournalPage.start().

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QuestViewModel = require(Shared.logic.QuestViewModel)
local ServerConfig = require(Shared.data.ServerConfig)
local Strings = require(Shared.data.Strings)
local Noms = require(Shared.data.noms.Noms)
local State = require(script.Parent.Parent.Parent.controllers.State)
local QuestController = require(script.Parent.Parent.Parent.controllers.QuestController)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local QuestJournalPage = {}

QuestJournalPage.id = "quests"
-- Clé du titre de la fenêtre. Doit exister dans Strings (menu_quests) : sinon le titre affiche la clé brute.
QuestJournalPage.titleKey = "menu_quests"

local ROW_MIN_HEIGHT = 56
local BADGE_WIDTH = 96
local BADGE_HEIGHT = 30
local BADGE_GAP = 8
local PERCENT_BAR_HEIGHT = 10

-- Dernier message d'action (échec d'un envoi, par exemple), affiché en haut de la liste.
local message = ""
local hooked = false
-- Onglet choisi par le joueur ; nil : celui de la quête suivie.
local chosenTab: string? = nil
-- Page unique : quête choisie.
local pageView = PageListeFiche.newView()
pageView.filter = ""

local function heading(parent: Instance, order: number, text: string)
	local label = Theme.label(parent, text, 18, Theme.colors.text)
	label.Font = Theme.fonts.title
	label.LayoutOrder = order
	return label
end

local function note(parent: Instance, order: number, text: string, color: Color3)
	local label = Theme.label(parent, text, 15, color)
	label.LayoutOrder = order
	return label
end

-- Carte d'une quête : toute la carte est le bouton (cible large au pouce). Titre, état, objectif, avancement et
-- récompense à gauche ; à droite une pastille dit « Suivre » ou « Suivie » (le mot, pas seulement la couleur).
local function questRow(content: ScrollingFrame, order: number, row: QuestViewModel.MenuRow)
	local card = Instance.new("TextButton")
	card.Name = "Quest_" .. row.id
	card.Text = ""
	card.AutoButtonColor = row.trackable
	card.BackgroundColor3 = Theme.colors.panelAlt
	card.BorderSizePixel = 0
	card.Size = UDim2.fromScale(1, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.LayoutOrder = order
	card.Parent = content
	Theme.corner(card)
	if row.tracked then
		Theme.stroke(card, Theme.colors.accent, 3)
	end
	local constraint = Instance.new("UISizeConstraint")
	constraint.MinSize = Vector2.new(0, ROW_MIN_HEIGHT)
	constraint.Parent = card
	Theme.padding(card, 8)

	-- Colonne de texte : s'arrête avant la pastille, puis grandit avec le contenu.
	local column =
		Theme.frame(card, Theme.colors.panelAlt, UDim2.new(1, -(BADGE_WIDTH + BADGE_GAP), 0, 0))
	column.BackgroundTransparency = 1
	column.AutomaticSize = Enum.AutomaticSize.Y
	Theme.listLayout(column, 2)

	local title = Theme.label(column, Noms.dire(row.title), 17, Theme.colors.text)
	title.Font = Theme.fonts.title
	title.LayoutOrder = 1
	if row.objective ~= "" then
		local objective = Theme.label(column, Noms.dire(row.objective), 15, Theme.colors.text)
		objective.LayoutOrder = 2
	end
	if row.percent ~= nil and row.trackable then
		local bar, setRatio = Theme.bar(column, Theme.colors.good, PERCENT_BAR_HEIGHT)
		bar.LayoutOrder = 3
		setRatio(row.percent / 100)
	end
	local detail = row.statusLabel
	if row.trackable and (row.xp > 0 or row.ecus > 0) then
		detail ..= "  ·  " .. Strings.get("quests_reward", row.xp, row.ecus)
	end
	local status = Theme.label(column, detail, 14, Theme.colors.muted)
	status.LayoutOrder = 4

	if row.trackable then
		local badge = Instance.new("TextLabel")
		badge.Name = "Badge"
		badge.AnchorPoint = Vector2.new(1, 0)
		badge.Position = UDim2.fromScale(1, 0)
		badge.Size = UDim2.fromOffset(BADGE_WIDTH, BADGE_HEIGHT)
		badge.BorderSizePixel = 0
		badge.BackgroundColor3 = if row.tracked then Theme.colors.accent else Theme.colors.panel
		badge.Text = if row.tracked
			then "◆ " .. Strings.get("quests_linked")
			else Strings.get("quests_link")
		badge.Font = Theme.fonts.title
		badge.TextSize = 14
		badge.TextColor3 = if row.tracked then Theme.colors.panel else Theme.colors.text
		badge.Parent = card
		Theme.corner(badge)
		Theme.stroke(badge, Theme.colors.accent, 1)
		card.Activated:Connect(function()
			if row.tracked then
				return
			end
			-- Le serveur valide, enregistre le choix et renvoie le nouveau repère.
			local sent = QuestController.track(row.id)
			message = if sent then "" else Strings.get("ui_quetes_action_indisponible")
			PageManager.refresh()
		end)
	end
end

-- Les deux onglets : le nombre de quêtes à faire est écrit dans chacun.
local function tabs(
	content: ScrollingFrame,
	order: number,
	view: QuestViewModel.MenuView,
	current: string
)
	local row = Theme.frame(content, Theme.colors.panel, UDim2.new(1, 0, 0, Theme.touchSize))
	row.BackgroundTransparency = 1
	row.LayoutOrder = order
	for index, source in { "main", "side" } do
		local list: QuestViewModel.MenuList = (view :: any)[source]
		local active = source == current
		local button = Theme.button(
			row,
			Strings.get("quests_tab_" .. source, list.open),
			if active then Theme.colors.accent else Theme.colors.panelAlt,
			UDim2.new(0.5, -4, 1, 0)
		)
		button.Position =
			UDim2.new(if index == 1 then 0 else 0.5, if index == 1 then 0 else 4, 0, 0)
		button.TextSize = 16
		if not active then
			button.TextColor3 = Theme.colors.text
		end
		button.Activated:Connect(function()
			chosenTab = source
			PageManager.refresh()
		end)
	end
end

-- Le rendu proprement dit. Toute erreur est rattrapée par build() : la page reste ouverte.
local function replayIntro()
	PageManager.close()
	-- Chargé à la demande : la page ne dépend pas de la cinématique.
	local ok, Cinematic = pcall(function(): any
		return (require :: any)(script.Parent.Parent.Cinematic)
	end)
	if ok then
		task.spawn(Cinematic.play)
	end
end

-- ───── Page unique (drapeau pageUnique) : liste, fiche, un seul bouton ─────

local function questFiche(row: QuestViewModel.MenuRow): PageListeFiche.Fiche
	local text = PageListeFiche.text
	local notes = {}
	if row.objective ~= "" then
		table.insert(notes, Noms.dire(row.objective))
	end
	if row.percent ~= nil and row.trackable then
		table.insert(notes, text("pages_avancement", math.floor(row.percent)))
	end
	if row.trackable and (row.xp > 0 or row.ecus > 0) then
		table.insert(notes, Strings.get("quests_reward", row.xp, row.ecus))
	end
	local action: PageListeFiche.Action? = nil
	if row.tracked then
		action = {
			caption = text("pages_suivie"),
			blocked = true,
			how = text("pages_deja_suivie"),
			run = function() end,
		}
	elseif row.trackable then
		action = {
			caption = text("pages_suivre"),
			how = if message ~= "" then message else nil,
			run = function()
				-- Le serveur valide, enregistre le choix et renvoie le nouveau repère.
				local sent = QuestController.track(row.id)
				message = if sent then "" else Strings.get("ui_quetes_action_indisponible")
				PageManager.refresh()
			end,
		}
	elseif row.status == "locked" then
		action = {
			caption = row.statusLabel,
			blocked = true,
			how = text("pages_verrouille_comment"),
			run = function() end,
		}
	end
	return {
		title = Noms.dire(row.title),
		subtitle = row.statusLabel,
		notes = notes,
		action = action,
	}
end

local function renderUnique(content: ScrollingFrame)
	local text = PageListeFiche.text
	local state = QuestController.getState()
	local entries = QuestController.getJournal()
	if #entries == 0 then
		entries = QuestViewModel.entriesFromState(state)
	end
	local menu = QuestViewModel.menu(entries, QuestController.getTrackedId(), Strings.get)
	local current = chosenTab or menu.trackedSource
	-- Le ruban a changé d'onglet depuis le dernier dessin.
	if pageView.filter ~= "" and pageView.filter ~= current then
		if pageView.filter == "main" or pageView.filter == "side" then
			current = pageView.filter
			chosenTab = current
		end
	end
	pageView.filter = current

	local rows: { PageListeFiche.Row } = {}
	local fiches: { [string]: () -> PageListeFiche.Fiche } = {}
	local tutorial = QuestViewModel.tutorial(state)
	if tutorial.visible and current == "main" then
		local id = "tutorial"
		local name = if tutorial.stepTitle
			then Noms.dire(tutorial.stepTitle)
			else text("pages_tutoriel")
		local step: PageListeFiche.Row =
			{ id = id, title = name, note = text("pages_tutoriel"), filter = current }
		table.insert(rows, step)
		fiches[id] = function(): PageListeFiche.Fiche
			return {
				title = name,
				subtitle = text("pages_tutoriel"),
				notes = if tutorial.hint then { Noms.dire(tutorial.hint) } else {},
				links = {
					{
						caption = Strings.get("ui_quetes_passer_tutoriel"),
						run = function()
							QuestController.skipTutorial("tutorial")
						end,
					},
				},
				action = if tutorial.canSkipStep
					then {
						caption = Strings.get("ui_quetes_passer_etape"),
						run = function()
							QuestController.skipTutorial("step")
						end,
					}
					else nil,
			}
		end
	end
	local list: QuestViewModel.MenuList = (menu :: any)[current]
	for _, row in list.rows do
		table.insert(rows, {
			id = row.id,
			title = Noms.dire(row.title),
			note = if row.tracked then text("pages_suivie") else row.statusLabel,
			tone = if row.tracked then "positif" else nil,
			filter = current,
		})
		fiches[row.id] = function()
			return questFiche(row)
		end
	end
	local player = State.player
	PageListeFiche.build(content, {
		help = text("pages_quetes_aide"),
		money = if player then Strings.get("hud_ecus_short", player.ecus) else "",
		empty = Strings.get(
			if #entries == 0
				then "ui_quetes_aucune"
				elseif current == "main" then "quests_none_main"
				else "quests_none_side"
		),
		filters = {},
		tabs = {
			{ id = "main", label = text("pages_principales", menu.main.open) },
			{ id = "side", label = text("pages_secondaires", menu.side.open) },
		},
		rows = rows,
		fiche = function(id: string)
			local make = fiches[id]
			return if make then make() else nil
		end,
		extra = if current == "main"
			then { caption = Strings.get("quests_replay_intro"), run = replayIntro }
			else nil,
	}, pageView)
end

local function render(content: ScrollingFrame)
	local state = QuestController.getState()
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	if message ~= "" then
		note(content, nextOrder(), message, Theme.colors.bad)
	end

	-- Étape du tutoriel, tant qu'il reste en cours.
	local tutorial = QuestViewModel.tutorial(state)
	if tutorial.visible then
		heading(content, nextOrder(), Strings.get("ui_quetes_tutoriel"))
		if tutorial.stepTitle ~= nil then
			note(content, nextOrder(), Noms.dire(tutorial.stepTitle), Theme.colors.text)
		end
		if tutorial.hint ~= nil then
			note(content, nextOrder(), Noms.dire(tutorial.hint), Theme.colors.muted)
		end
		if tutorial.canSkipStep then
			local skip = Theme.button(
				content,
				Strings.get("ui_quetes_passer_etape"),
				Theme.colors.accent,
				UDim2.new(1, 0, 0, Theme.touchSize)
			)
			skip.LayoutOrder = nextOrder()
			skip.Activated:Connect(function()
				QuestController.skipTutorial("step")
			end)
		end
		local skipAll = Theme.button(
			content,
			Strings.get("ui_quetes_passer_tutoriel"),
			Theme.colors.accent,
			UDim2.new(1, 0, 0, Theme.touchSize)
		)
		skipAll.LayoutOrder = nextOrder()
		skipAll.Activated:Connect(function()
			QuestController.skipTutorial("tutorial")
		end)
	end

	-- Journal complet (toutes les quêtes connues du serveur) et quête suivie. Un serveur qui ne transmet pas
	-- encore le journal donne une liste vide : on retombe alors sur la quête principale, seule connue.
	local entries = QuestController.getJournal()
	if #entries == 0 then
		entries = QuestViewModel.entriesFromState(state)
	end
	local view = QuestViewModel.menu(entries, QuestController.getTrackedId(), Strings.get)
	local current = chosenTab or view.trackedSource
	tabs(content, nextOrder(), view, current)

	local list: QuestViewModel.MenuList = (view :: any)[current]
	if list.open == 0 then
		PageManager.stateCard(
			content,
			"empty",
			Strings.get(
				if #entries == 0
					then "ui_quetes_aucune"
					elseif current == "main" then "quests_none_main"
					else "quests_none_side"
			),
			nil,
			nextOrder()
		)
	else
		note(content, nextOrder(), Strings.get("quests_hint"), Theme.colors.muted)
	end
	local doneShown = false
	for _, row in list.rows do
		if row.status == "done" and not doneShown then
			doneShown = true
			heading(content, nextOrder(), Strings.get("ui_quetes_vm_section_done"))
		end
		questRow(content, nextOrder(), row)
	end

	if current == "main" then
		local replay = Theme.button(
			content,
			Strings.get("quests_replay_intro"),
			Theme.colors.panelAlt,
			UDim2.new(1, 0, 0, Theme.touchSize)
		)
		replay.TextColor3 = Theme.colors.text
		replay.LayoutOrder = nextOrder()
		replay.Activated:Connect(replayIntro)
	end
end

-- Construit la page. Une erreur d'affichage ne doit jamais fermer le jeu : on affiche un message neutre.
function QuestJournalPage.build(content: ScrollingFrame)
	local ok, err = pcall(function()
		if (ServerConfig.features :: any).pageUnique == true then
			renderUnique(content)
		else
			render(content)
		end
	end)
	if not ok then
		warn("[RobloxForge] QuestJournalPage : affichage impossible : " .. tostring(err))
		Theme.clear(content)
		note(content, 1, Strings.get("ui_quetes_journal_indisponible"), Theme.colors.muted)
	end
end

-- Relit le contrôleur à chaque changement d'état, et ne redessine que si la page est ouverte.
-- Idempotent : un second appel n'ajoute pas d'abonnement.
function QuestJournalPage.start()
	if hooked then
		return
	end
	hooked = true
	QuestController.onChanged(function()
		if PageManager.current() == QuestJournalPage.id then
			PageManager.refresh()
		end
	end)
end

return QuestJournalPage
