--!strict
-- Page Succès : bilan, puis les succès groupés par catégorie avec leur palier et leur progression.
-- Les succès cachés non commencés ne sont pas listés (seul leur nombre est indiqué).
--
-- Limite connue : le serveur ne transmet que les déblocages (AchievementUnlocked), pas la progression
-- complète. Ce module retient donc les paliers reçus pendant la session ; les paliers acquis avant la
-- connexion n'apparaissent pas tant que le serveur ne les enverra pas (voir docs/ui_quetes_integration.md).
-- Aucune valeur n'est devinée : sans progression exacte, la barre n'est pas affichée.
--
-- Enregistrement : PageManager.register(gui, AchievementsPage.id, AchievementsPage.titleKey, AchievementsPage.build).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AchievementData = require(Shared.data.AchievementData)
local Strings = require(Shared.data.Strings)
local QuestViewModel = require(Shared.logic.QuestViewModel)
local PageManager = require(script.Parent.Parent.PageManager)
local RewardController = require(script.Parent.Parent.Parent.controllers.RewardController)
local Theme = require(script.Parent.Parent.Theme)

local AchievementsPage = {}

AchievementsPage.id = "achievements"
-- Clé du titre de la fenêtre. Doit exister dans Strings (menu_achievements).
AchievementsPage.titleKey = "menu_achievements"

local BAR_HEIGHT = 12

-- Rang de chaque palier, du plus modeste au plus exigeant (AchievementData.tierOrder).
local tierRank: { [string]: number } = {}
for rank, name in AchievementData.tierOrder do
	tierRank[name] = rank
end

-- Plus haut palier reçu par succès pendant cette session. Un palier inférieur ne remplace jamais un supérieur.
local highestTier: { [string]: string } = {}
local hooked = false

local function rememberUnlock(unlock: any)
	if type(unlock) ~= "table" or type(unlock.id) ~= "string" or type(unlock.tier) ~= "string" then
		return
	end
	local current = highestTier[unlock.id]
	local newRank = tierRank[unlock.tier] or 0
	local currentRank = if current ~= nil then (tierRank[current] or 0) else 0
	if newRank > currentRank then
		highestTier[unlock.id] = unlock.tier
	end
end

local function note(parent: Instance, order: number, text: string, color: Color3)
	local label = Theme.label(parent, text, 15, color)
	label.LayoutOrder = order
	return label
end

local function heading(parent: Instance, order: number, text: string)
	local label = Theme.label(parent, text, 18, Theme.colors.text)
	label.Font = Theme.fonts.title
	label.LayoutOrder = order
	return label
end

-- Carte d'un succès : nom, description, palier et progression. Tout passe par du texte, jamais par la couleur seule.
local function achievementCard(
	content: ScrollingFrame,
	order: number,
	row: QuestViewModel.AchievementRow
)
	local card = Theme.frame(content, Theme.colors.panelAlt, UDim2.fromScale(1, 0))
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.LayoutOrder = order
	Theme.corner(card)
	if row.completed then
		Theme.stroke(card, Theme.colors.good, 2)
	end
	Theme.padding(card, 8)
	Theme.listLayout(card, 2)

	local name = Theme.label(card, row.name, 17, Theme.colors.text)
	name.Font = Theme.fonts.title
	name.LayoutOrder = 1
	local description = Theme.label(card, row.description, 15, Theme.colors.muted)
	description.LayoutOrder = 2
	local tier = Theme.label(
		card,
		if row.completed
			then Strings.get("ui_succes_termine", row.tierLabel)
			else Strings.get("ui_succes_progression", row.tierLabel, row.progressText),
		15,
		Theme.colors.text
	)
	tier.LayoutOrder = 3
	if row.nextTarget ~= nil and not row.completed then
		local next = Theme.label(
			card,
			Strings.get("ui_succes_prochain_palier", row.nextTarget),
			15,
			Theme.colors.muted
		)
		next.LayoutOrder = 4
	end
	if row.percent ~= nil then
		local bar, setRatio = Theme.bar(card, Theme.colors.good, BAR_HEIGHT)
		bar.LayoutOrder = 5
		setRatio(row.percent / 100)
	end
end

-- Le rendu proprement dit. Toute erreur est rattrapée par build().
local function render(content: ScrollingFrame)
	local definitions: { any } = AchievementData.achievements
	local input = { highestTier = highestTier }
	local view = QuestViewModel.achievements(definitions, input)

	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	note(content, nextOrder(), Strings.get("ui_succes_paliers_avant_connexion"), Theme.colors.muted)
	note(
		content,
		nextOrder(),
		Strings.get("ui_succes_bilan", view.unlocked, view.total, view.completed),
		Theme.colors.text
	)
	if view.hiddenRemaining > 0 then
		note(
			content,
			nextOrder(),
			Strings.get("ui_succes_secrets", view.hiddenRemaining),
			Theme.colors.muted
		)
	end

	for _, section in view.sections do
		heading(
			content,
			nextOrder(),
			Strings.get("ui_succes_section", section.label, section.unlocked, section.total)
		)
		for _, row in section.rows do
			achievementCard(content, nextOrder(), row)
		end
	end
end

-- Construit la page. Une erreur d'affichage ne doit jamais fermer le jeu : on affiche un message neutre.
function AchievementsPage.build(content: ScrollingFrame)
	local ok, err = pcall(function()
		render(content)
	end)
	if not ok then
		warn("[RobloxForge] AchievementsPage : affichage impossible : " .. tostring(err))
		Theme.clear(content)
		note(content, 1, Strings.get("ui_succes_indisponible"), Theme.colors.muted)
	end
end

-- Écoute les déblocages et redessine la page si elle est ouverte. Idempotent.
function AchievementsPage.start()
	if hooked then
		return
	end
	hooked = true
	RewardController.onAchievementUnlocked(function(unlock)
		rememberUnlock(unlock)
		if PageManager.current() == AchievementsPage.id then
			PageManager.refresh()
		end
	end)
end

return AchievementsPage
