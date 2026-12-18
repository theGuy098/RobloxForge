--!strict
-- Page Journal de quêtes : quête suivie, étape du tutoriel, puis les quêtes groupées par statut avec leur
-- avancement et un bouton « Suivre ». L'écran n'affiche que ce que le serveur a envoyé (QuestState) : un
-- état absent donne l'état vide, jamais une quête inventée. Toutes les cibles font au moins Theme.touchSize.
--
-- Enregistrement : PageManager.register(gui, QuestJournalPage.id, QuestJournalPage.titleKey, QuestJournalPage.build)
-- (voir docs/ui_quetes_integration.md). Le contrôleur est écouté une fois par QuestJournalPage.start().

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QuestViewModel = require(Shared.logic.QuestViewModel)
local Strings = require(Shared.data.Strings)
local QuestController = require(script.Parent.Parent.Parent.controllers.QuestController)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local QuestJournalPage = {}

QuestJournalPage.id = "quests"
-- Clé du titre de la fenêtre. Doit exister dans Strings (menu_quests) : sinon le titre affiche la clé brute.
QuestJournalPage.titleKey = "menu_quests"

local ROW_MIN_HEIGHT = 56
local BUTTON_WIDTH = 112
local BUTTON_GAP = 8
local PERCENT_BAR_HEIGHT = 12

-- Dernier message d'action (échec d'un envoi, par exemple), affiché en haut de la liste.
local message = ""
local hooked = false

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

-- Carte d'une quête : texte à gauche (titre, source, objectif, barre), bouton « Suivre » à droite.
local function questRow(content: ScrollingFrame, order: number, row: QuestViewModel.JournalRow)
	local card = Theme.frame(content, Theme.colors.panelAlt, UDim2.fromScale(1, 0))
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.LayoutOrder = order
	Theme.corner(card)
	if row.tracked then
		Theme.stroke(card, Theme.colors.good, 2)
	end
	local constraint = Instance.new("UISizeConstraint")
	constraint.MinSize = Vector2.new(0, ROW_MIN_HEIGHT)
	constraint.Parent = card
	Theme.padding(card, 8)

	-- Colonne de texte : s'arrête avant le bouton, puis grandit avec le contenu.
	local column =
		Theme.frame(card, Theme.colors.panelAlt, UDim2.new(1, -(BUTTON_WIDTH + BUTTON_GAP), 0, 0))
	column.BackgroundTransparency = 1
	column.AutomaticSize = Enum.AutomaticSize.Y
	Theme.listLayout(column, 2)

	local title = Theme.label(column, row.title, 17, Theme.colors.text)
	title.Font = Theme.fonts.title
	title.LayoutOrder = 1
	local status = Theme.label(
		column,
		if row.tracked
			then Strings.get("ui_quetes_suivie", row.sourceLabel, row.statusLabel)
			else Strings.get("ui_quetes_statut", row.sourceLabel, row.statusLabel),
		15,
		Theme.colors.muted
	)
	status.LayoutOrder = 2
	if row.objective ~= "" then
		local objective = Theme.label(column, row.objective, 15, Theme.colors.text)
		objective.LayoutOrder = 3
	end
	if row.percent ~= nil then
		local bar, setRatio = Theme.bar(column, Theme.colors.good, PERCENT_BAR_HEIGHT)
		bar.LayoutOrder = 4
		setRatio(row.percent / 100)
		local percent = Theme.label(
			column,
			Strings.get("ui_quetes_pourcentage", row.percent),
			15,
			Theme.colors.muted
		)
		percent.LayoutOrder = 5
	end

	-- Le bouton ne sert qu'aux quêtes suivables ; une quête déjà suivie propose de ne plus la suivre.
	if row.tracked or row.trackable then
		local button = Theme.button(
			card,
			if row.tracked
				then Strings.get("ui_quetes_ne_plus_suivre")
				else Strings.get("ui_quetes_suivre"),
			if row.tracked then Theme.colors.bad else Theme.colors.accent,
			UDim2.fromOffset(BUTTON_WIDTH, Theme.touchSize)
		)
		button.AnchorPoint = Vector2.new(1, 0)
		button.Position = UDim2.fromScale(1, 0)
		button.TextSize = 15
		button.Activated:Connect(function()
			-- Chaîne vide = ne plus rien suivre ; sinon l'identifiant de la quête. Le serveur valide.
			local sent = QuestController.track(if row.tracked then "" else row.id)
			message = if sent then "" else Strings.get("ui_quetes_action_indisponible")
			PageManager.refresh()
		end)
	end
end

-- Le rendu proprement dit. Toute erreur est rattrapée par build() : la page reste ouverte.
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
			note(content, nextOrder(), tutorial.stepTitle, Theme.colors.text)
		end
		if tutorial.hint ~= nil then
			note(content, nextOrder(), tutorial.hint, Theme.colors.muted)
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

	-- Ligne de suivi envoyée par le serveur (« Titre : objectif (x/y) »).
	local tracked = if type(state) == "table" and type(state.tracked) == "string"
		then state.tracked
		else nil
	if tracked ~= nil and tracked ~= "" then
		note(content, nextOrder(), Strings.get("ui_quetes_suivi", tracked), Theme.colors.text)
	end

	-- Journal complet (toutes les quêtes connues du serveur) et quête suivie. Un serveur qui ne transmet pas
	-- encore le journal donne une liste vide : on retombe alors sur la quête principale, seule connue.
	local entries = QuestController.getJournal()
	if #entries == 0 then
		entries = QuestViewModel.entriesFromState(state)
	end
	local view = QuestViewModel.journal(entries, QuestController.getTrackedId(), Strings.get)
	if view.invalid then
		note(
			content,
			nextOrder(),
			Strings.get("ui_quetes_journal_indisponible"),
			Theme.colors.muted
		)
		return
	end
	if view.empty then
		note(content, nextOrder(), Strings.get("ui_quetes_aucune"), Theme.colors.muted)
		return
	end

	for _, section in view.sections do
		heading(
			content,
			nextOrder(),
			Strings.get("ui_quetes_section", section.title, #section.rows)
		)
		for _, row in section.rows do
			questRow(content, nextOrder(), row)
		end
	end
end

-- Construit la page. Une erreur d'affichage ne doit jamais fermer le jeu : on affiche un message neutre.
function QuestJournalPage.build(content: ScrollingFrame)
	local ok, err = pcall(function()
		render(content)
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
