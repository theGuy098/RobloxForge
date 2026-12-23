--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local QuestViewModel = Loader.load("logic", "QuestViewModel")
local Strings = Loader.load("data", "Strings")
local StringsEn = Loader.load("data", "StringsEn")

-- Jeu de données minimal : deux quêtes de l'intrigue, une secondaire et une périodique.
local function entry(overrides)
	local base = {
		id = "q_base",
		source = "main",
		title = "Quête",
		level = 1,
		status = "available",
	}
	for key, value in overrides do
		base[key] = value
	end
	return base
end

local function ids(view)
	local out = {}
	for _, section in view.sections do
		for _, row in section.rows do
			table.insert(out, row.id)
		end
	end
	return out
end

local function sectionStatuses(view)
	local out = {}
	for _, section in view.sections do
		table.insert(out, section.status)
	end
	return out
end

-- Définitions de succès injectées (même forme que AchievementData).
local function def(overrides)
	local base = {
		id = "premier_sang",
		category = "combat",
		name = "Premier sang",
		description = "Vaincre des monstres.",
		hidden = false,
		tiers = {
			{ target = 10, tier = "bronze", ecus = 100 },
			{ target = 100, tier = "argent", ecus = 400 },
			{ target = 1000, tier = "or", ecus = 1500 },
		},
	}
	for key, value in overrides do
		base[key] = value
	end
	return base
end

-- Repères de formatage : écus et matériaux sans nom réel.
local function nameFromId(id)
	return "Nom de " .. id
end

-- Traducteur de test : renvoie la clé suivie de ses arguments, par exemple « clé[7] ». Permet de vérifier
-- quelle clé le viewmodel demande et avec quels nombres, sans dépendre des textes.
local function echo(key: string, ...: any): string
	local parts = {}
	for index = 1, select("#", ...) do
		table.insert(parts, tostring((select(index, ...))))
	end
	if #parts == 0 then
		return key
	end
	return key .. "[" .. table.concat(parts, ";") .. "]"
end

return function()
	describe("QuestViewModel.menu", function()
		local list = {
			entry({ id = "m1", source = "main", status = "done", level = 1 }),
			entry({ id = "m2", source = "main", status = "active", level = 2 }),
			entry({ id = "m3", source = "main", status = "locked", level = 4 }),
			entry({ id = "m4", source = "main", status = "locked", level = 7 }),
			entry({ id = "m5", source = "main", status = "locked", level = 10 }),
			entry({ id = "s1", source = "side", status = "available", level = 1 }),
			entry({ id = "s2", source = "side", status = "active", level = 3 }),
			entry({ id = "s3", source = "side", status = "active", level = 2 }),
		}
		local function order(rows)
			local out = {}
			for _, row in rows do
				table.insert(out, row.id)
			end
			return table.concat(out, ",")
		end

		it("sépare principales et secondaires, compte celles à faire", function()
			local view = QuestViewModel.menu(list, "m2", echo)
			expect(view.main.open).to.equal(1)
			expect(view.side.open).to.equal(3)
			expect(view.trackedSource).to.equal("main")
			-- Deux prochaines quêtes verrouillées au plus, les terminées à la fin.
			expect(order(view.main.rows)).to.equal("m2,m3,m4,m1")
		end)
		it("met la quête suivie en tête de sa liste", function()
			local view = QuestViewModel.menu(list, "s2", echo)
			expect(view.trackedSource).to.equal("side")
			expect(order(view.side.rows)).to.equal("s2,s3,s1")
			expect(view.side.rows[1].tracked).to.equal(true)
			expect(view.main.rows[1].tracked).to.equal(false)
		end)
		it("supporte une liste absente ou abîmée", function()
			expect(#QuestViewModel.menu(nil, nil, echo).main.rows).to.equal(0)
			expect(#QuestViewModel.menu({ 1, { id = "x" } }, nil, echo).side.rows).to.equal(0)
		end)
	end)

	describe("QuestViewModel.journal", function()
		it("renvoie une vue vide, sans erreur, pour une liste absente", function()
			local view = QuestViewModel.journal(nil, nil)
			expect(view.empty).to.equal(true)
			expect(view.invalid).to.equal(false)
			expect(view.total).to.equal(0)
			expect(#view.sections).to.equal(0)
		end)

		it("renvoie une vue vide pour une liste vide", function()
			local view = QuestViewModel.journal({}, nil)
			expect(view.empty).to.equal(true)
			expect(#view.sections).to.equal(0)
		end)

		it("marque la vue invalide quand un enregistrement est incohérent", function()
			local view = QuestViewModel.journal({ entry({ status = "inconnu" }) }, nil)
			expect(view.invalid).to.equal(true)
			expect(view.empty).to.equal(true)
		end)

		it(
			"groupe les quêtes par statut dans l'ordre En cours, Disponibles, Verrouillées, Terminées",
			function()
				local view = QuestViewModel.journal({
					entry({ id = "a", status = "done" }),
					entry({ id = "b", status = "locked", level = 5 }),
					entry({ id = "c", status = "available" }),
					entry({ id = "d", status = "active" }),
				}, nil)
				expect(table.concat(sectionStatuses(view), ",")).to.equal(
					"active,available,locked,done"
				)
			end
		)

		it("omet les sections vides", function()
			local view = QuestViewModel.journal({ entry({ id = "a", status = "active" }) }, nil)
			expect(#view.sections).to.equal(1)
			expect(view.sections[1].title).to.equal("En cours")
		end)

		it("place la quête suivie en tête de sa section", function()
			local view = QuestViewModel.journal({
				entry({ id = "a", status = "available", level = 1 }),
				entry({ id = "b", status = "available", level = 2 }),
			}, "b")
			expect(view.sections[1].rows[1].id).to.equal("b")
			expect(view.sections[1].rows[1].tracked).to.equal(true)
			expect(view.sections[1].rows[2].tracked).to.equal(false)
		end)

		it("ignore un identifiant suivi inconnu sans erreur", function()
			local view =
				QuestViewModel.journal({ entry({ id = "a", status = "active" }) }, "fantome")
			expect(view.invalid).to.equal(false)
			expect(view.sections[1].rows[1].tracked).to.equal(false)
		end)

		it("calcule l'avancement en pourcentage à partir du compteur", function()
			local view = QuestViewModel.journal({
				entry({ id = "a", status = "active", count = 2, required = 6, label = "Tuer" }),
			}, nil)
			expect(view.sections[1].rows[1].percent).to.equal(33)
		end)

		it("donne 100 % à une quête terminée", function()
			local view = QuestViewModel.journal({ entry({ id = "a", status = "done" }) }, nil)
			expect(view.sections[1].rows[1].percent).to.equal(100)
		end)

		it("ne donne pas de pourcentage quand l'avancement n'est pas mesurable", function()
			local view = QuestViewModel.journal({ entry({ id = "a", status = "active" }) }, nil)
			expect(view.sections[1].rows[1].percent).to.equal(nil)
		end)

		it("borne l'avancement entre 0 et 100 %", function()
			local view = QuestViewModel.journal({
				entry({ id = "a", status = "active", count = 99, required = 6, label = "X" }),
			}, nil)
			expect(view.sections[1].rows[1].percent).to.equal(100)
		end)

		it("formate la ligne d'objectif avec le compteur", function()
			local view = QuestViewModel.journal({
				entry({
					id = "a",
					status = "active",
					count = 1,
					required = 3,
					label = "Récolter du bois",
				}),
			}, nil)
			expect(view.sections[1].rows[1].objective).to.equal("Récolter du bois (1/3)")
		end)

		it("n'autorise pas le suivi d'une quête verrouillée ou terminée", function()
			local view = QuestViewModel.journal({
				entry({ id = "a", status = "locked", level = 4 }),
				entry({ id = "b", status = "done" }),
				entry({ id = "c", status = "available" }),
			}, nil)
			local byId = {}
			for _, section in view.sections do
				for _, row in section.rows do
					byId[row.id] = row
				end
			end
			expect(byId.a.trackable).to.equal(false)
			expect(byId.b.trackable).to.equal(false)
			expect(byId.c.trackable).to.equal(true)
		end)

		it("affiche le niveau requis pour une quête verrouillée", function()
			local view =
				QuestViewModel.journal({ entry({ id = "a", status = "locked", level = 7 }) }, nil)
			expect(view.sections[1].rows[1].statusLabel).to.equal("Niveau 7 requis")
		end)

		it("libelle la source : intrigue, secondaire, périodique", function()
			local view = QuestViewModel.journal({
				entry({ id = "a", source = "side", status = "available" }),
				entry({ id = "b", source = "periodic", status = "available", period = "daily" }),
				entry({ id = "c", source = "main", status = "available" }),
			}, nil)
			local labels = {}
			for _, row in view.sections[1].rows do
				labels[row.id] = row.sourceLabel
			end
			expect(labels.a).to.equal("Secondaire")
			expect(labels.b).to.equal("Périodique")
			expect(labels.c).to.equal("Intrigue")
		end)

		it("est déterministe : deux appels identiques donnent le même ordre", function()
			local input = {
				entry({ id = "z", status = "available", level = 2 }),
				entry({ id = "a", status = "available", level = 2 }),
				entry({ id = "m", status = "available", level = 1 }),
			}
			expect(table.concat(ids(QuestViewModel.journal(input, nil)), ",")).to.equal(
				table.concat(ids(QuestViewModel.journal(input, nil)), ",")
			)
		end)
	end)

	describe("QuestViewModel.entriesFromState", function()
		it("renvoie une liste vide pour un état absent", function()
			expect(#QuestViewModel.entriesFromState(nil)).to.equal(0)
		end)

		it("utilise la liste complète du serveur quand elle est fournie", function()
			local journal = { entry({ id = "a", status = "active" }) }
			local entries = QuestViewModel.entriesFromState({ journal = journal })
			expect(entries[1].id).to.equal("a")
		end)

		it(
			"fabrique une seule entrée active à partir de la quête principale en cours",
			function()
				local entries = QuestViewModel.entriesFromState({
					quest = {
						questId = "q1",
						title = "Le port",
						index = 2,
						total = 5,
						label = "Parler",
						count = 1,
						required = 2,
					},
				})
				expect(#entries).to.equal(1)
				expect(entries[1].id).to.equal("q1")
				expect(entries[1].status).to.equal("active")
				expect(entries[1].source).to.equal("main")
				expect(entries[1].required).to.equal(2)
			end
		)

		it("ne fabrique aucune entrée sans identifiant de quête", function()
			expect(#QuestViewModel.entriesFromState({ quest = { title = "Sans id" } })).to.equal(0)
		end)
	end)

	describe("QuestViewModel.tutorial", function()
		it("reste invisible quand le tutoriel est absent", function()
			expect(QuestViewModel.tutorial(nil).visible).to.equal(false)
		end)

		it("reste invisible une fois le tutoriel terminé ou passé", function()
			expect(QuestViewModel.tutorial({ tutorial = { finished = true } }).visible).to.equal(
				false
			)
			expect(QuestViewModel.tutorial({ tutorial = { skipped = true } }).visible).to.equal(
				false
			)
		end)

		it("donne le titre de l'étape en cours et l'indice", function()
			local tutorial = QuestViewModel.tutorial({
				tutorial = { step = { title = "Marcher" }, hint = "Utilisez Z", canSkipStep = true },
			})
			expect(tutorial.visible).to.equal(true)
			expect(tutorial.stepTitle).to.equal("Marcher")
			expect(tutorial.hint).to.equal("Utilisez Z")
			expect(tutorial.canSkipStep).to.equal(true)
		end)
	end)

	describe("QuestViewModel.achievements", function()
		it("renvoie une vue vide pour des définitions absentes", function()
			local view = QuestViewModel.achievements(nil, nil)
			expect(view.total).to.equal(0)
			expect(#view.sections).to.equal(0)
		end)

		it("compte les succès et les succès terminés", function()
			local view = QuestViewModel.achievements({
				def({ id = "a" }),
				def({ id = "b" }),
			}, { highestTier = { a = "or" } })
			expect(view.total).to.equal(2)
			expect(view.unlocked).to.equal(1)
			expect(view.completed).to.equal(1)
		end)

		it("masque un succès caché non commencé et compte les restants", function()
			local view = QuestViewModel.achievements({
				def({ id = "secret", hidden = true }),
				def({ id = "visible" }),
			}, nil)
			expect(view.hiddenRemaining).to.equal(1)
			expect(#view.sections[1].rows).to.equal(1)
			expect(view.sections[1].rows[1].id).to.equal("visible")
		end)

		it("montre un succès caché une fois commencé", function()
			local view = QuestViewModel.achievements({ def({ id = "secret", hidden = true }) }, {
				highestTier = { secret = "bronze" },
			})
			expect(view.hiddenRemaining).to.equal(0)
			expect(#view.sections[1].rows).to.equal(1)
		end)

		it("libelle le palier atteint et le palier suivant", function()
			local view = QuestViewModel.achievements(
				{ def({ id = "a" }) },
				{ highestTier = { a = "bronze" } }
			)
			local row = view.sections[1].rows[1]
			expect(row.tierLabel).to.equal("Bronze")
			expect(row.tiersUnlocked).to.equal(1)
			expect(row.nextTarget).to.equal(100)
		end)

		it("indique « Aucun palier » sans déblocage", function()
			local view = QuestViewModel.achievements({ def({ id = "a" }) }, nil)
			local row = view.sections[1].rows[1]
			expect(row.tierLabel).to.equal("Aucun palier")
			expect(row.tiersUnlocked).to.equal(0)
			expect(row.nextTarget).to.equal(10)
		end)

		it("ignore un nom de palier inconnu sans rien déduire", function()
			local view = QuestViewModel.achievements(
				{ def({ id = "a" }) },
				{ highestTier = { a = "platine" } }
			)
			expect(view.sections[1].rows[1].tiersUnlocked).to.equal(0)
		end)

		it(
			"calcule le pourcentage vers le dernier palier quand la progression est connue",
			function()
				local view = QuestViewModel.achievements(
					{ def({ id = "a" }) },
					{ current = { a = 250 } }
				)
				local row = view.sections[1].rows[1]
				expect(row.percent).to.equal(25)
				expect(row.progressText).to.equal("250 / 1000")
				-- 250 atteint les cibles 10 et 100 : deux paliers franchis, le troisième (1000) reste à faire.
				expect(row.tiersUnlocked).to.equal(2)
				expect(row.nextTarget).to.equal(1000)
			end
		)

		it("ne donne pas de pourcentage sans progression connue", function()
			local view = QuestViewModel.achievements(
				{ def({ id = "a" }) },
				{ highestTier = { a = "argent" } }
			)
			expect(view.sections[1].rows[1].percent).to.equal(nil)
			expect(view.sections[1].rows[1].progressText).to.equal("Palier 2 sur 3")
		end)

		it("retient le plus avancé entre palier reçu et progression connue", function()
			local view = QuestViewModel.achievements({ def({ id = "a" }) }, {
				highestTier = { a = "bronze" },
				current = { a = 150 },
			})
			expect(view.sections[1].rows[1].tiersUnlocked).to.equal(2)
		end)

		it("groupe les succès par catégorie en gardant l'ordre des données", function()
			local view = QuestViewModel.achievements({
				def({ id = "a", category = "social" }),
				def({ id = "b", category = "combat" }),
				def({ id = "c", category = "social" }),
			}, nil)
			expect(#view.sections).to.equal(2)
			expect(view.sections[1].category).to.equal("social")
			expect(view.sections[1].label).to.equal("Social")
			expect(view.sections[1].total).to.equal(2)
			expect(view.sections[2].label).to.equal("Combat")
		end)

		it("marque un succès terminé quand tous ses paliers sont atteints", function()
			local view = QuestViewModel.achievements(
				{ def({ id = "a" }) },
				{ highestTier = { a = "or" } }
			)
			local row = view.sections[1].rows[1]
			expect(row.completed).to.equal(true)
			expect(row.nextTarget).to.equal(nil)
			expect(row.tierLabel).to.equal("Or")
		end)
	end)

	describe("QuestViewModel.formatDuration", function()
		it("formate les heures et les minutes", function()
			expect(QuestViewModel.formatDuration(5 * 3600 + 12 * 60 + 40)).to.equal("5 h 12 min")
		end)

		it("formate les minutes seules sous une heure", function()
			expect(QuestViewModel.formatDuration(42 * 60)).to.equal("42 min")
		end)

		it("dit « moins d'une minute » sous 60 secondes", function()
			expect(QuestViewModel.formatDuration(59)).to.equal("moins d'une minute")
			expect(QuestViewModel.formatDuration(0)).to.equal("moins d'une minute")
		end)

		it("traite une valeur négative ou invalide comme zéro", function()
			expect(QuestViewModel.formatDuration(-30)).to.equal("moins d'une minute")
			expect(QuestViewModel.formatDuration(0 / 0)).to.equal("moins d'une minute")
		end)
	end)

	describe("QuestViewModel.daily", function()
		it("renvoie nil pour un état absent ou mal formé", function()
			expect(QuestViewModel.daily(nil)).to.equal(nil)
			expect(QuestViewModel.daily({ claimable = "oui", streak = 1, secondsUntilNext = 0 })).to.equal(
				nil
			)
			expect(QuestViewModel.daily({ claimable = true, streak = -1, secondsUntilNext = 0 })).to.equal(
				nil
			)
		end)

		it("ne propose pas la réclamation sans aperçu de récompense du serveur", function()
			local view =
				QuestViewModel.daily({ claimable = true, streak = 1, secondsUntilNext = 0 })
			expect(view.canClaim).to.equal(false)
			expect(#view.rewardLines).to.equal(0)
		end)

		it("affiche les écus et les matériaux de l'aperçu serveur", function()
			local view = QuestViewModel.daily({
				claimable = true,
				streak = 3,
				secondsUntilNext = 0,
				reward = { ecus = 150, materials = { bois_chene = 3 } },
			}, nameFromId)
			expect(view.canClaim).to.equal(true)
			expect(view.ecus).to.equal(150)
			expect(view.rewardLines[1]).to.equal("+150 écus")
			expect(view.rewardLines[2]).to.equal("+3 Nom de bois_chene")
		end)

		it("garde l'identifiant de matériau si le nom n'est pas disponible", function()
			local view = QuestViewModel.daily({
				claimable = true,
				streak = 1,
				secondsUntilNext = 0,
				reward = { ecus = 100, materials = { bois_chene = 2 } },
			}, function()
				error("nom indisponible")
			end)
			expect(view.rewardLines[2]).to.equal("+2 bois_chene")
		end)

		it("donne le compte à rebours quand la récompense n'est pas disponible", function()
			local view = QuestViewModel.daily({
				claimable = false,
				streak = 4,
				secondsUntilNext = 7200,
				reward = nil,
			})
			expect(view.canClaim).to.equal(false)
			expect(view.countdownText).to.equal("Prochaine récompense dans 2 h 0 min")
		end)

		it("n'affiche pas de compte à rebours quand la récompense est disponible", function()
			local view = QuestViewModel.daily({
				claimable = true,
				streak = 2,
				secondsUntilNext = 0,
				reward = { ecus = 100, materials = {} },
			})
			expect(view.countdownText).to.equal(nil)
		end)

		it("accorde le singulier à une série d'un jour", function()
			local view =
				QuestViewModel.daily({ claimable = false, streak = 1, secondsUntilNext = 60 })
			expect(view.streakText).to.equal("Série : 1 jour")
		end)

		it("accorde le pluriel à une série de plusieurs jours", function()
			local view =
				QuestViewModel.daily({ claimable = false, streak = 5, secondsUntilNext = 60 })
			expect(view.streakText).to.equal("Série : 5 jours")
		end)

		it("ignore un matériau à quantité invalide", function()
			local view = QuestViewModel.daily({
				claimable = true,
				streak = 1,
				secondsUntilNext = 0,
				reward = { ecus = 100, materials = { bois_chene = 0 / 0, planche = 2 } },
			}, nameFromId)
			expect(#view.rewardLines).to.equal(2)
			expect(view.rewardLines[2]).to.equal("+2 Nom de planche")
		end)

		it("est déterministe : même état, même vue", function()
			local state = {
				claimable = true,
				streak = 2,
				secondsUntilNext = 0,
				reward = { ecus = 200, materials = { b = 1, a = 2 } },
			}
			local first = QuestViewModel.daily(state, nameFromId)
			local second = QuestViewModel.daily(state, nameFromId)
			expect(first.rewardLines[2]).to.equal(second.rewardLines[2])
			expect(first.rewardLines[2]).to.equal("+2 Nom de a")
		end)
	end)

	describe("traduction par clés", function()
		beforeEach(function()
			Strings.setLanguage("fr")
		end)

		it("le journal demande chaque titre de section par sa clé, dans l'ordre", function()
			local view = QuestViewModel.journal({
				entry({ id = "a", status = "active" }),
				entry({ id = "b", status = "available" }),
				entry({ id = "c", status = "locked", level = 4 }),
				entry({ id = "d", status = "done" }),
			}, nil, echo)
			local titles = {}
			for _, section in view.sections do
				table.insert(titles, section.title)
			end
			expect(table.concat(titles, "|")).to.equal(
				"ui_quetes_vm_section_active|ui_quetes_vm_section_available|ui_quetes_vm_section_locked|ui_quetes_vm_section_done"
			)
		end)

		it("une quête verrouillée reçoit son niveau requis en argument de clé", function()
			local view = QuestViewModel.journal(
				{ entry({ id = "a", status = "locked", level = 7 }) },
				nil,
				echo
			)
			expect(view.sections[1].rows[1].statusLabel).to.equal(
				"ui_quetes_vm_status_locked_level[7]"
			)
		end)

		it("les étiquettes de source et de statut passent par des clés", function()
			local view = QuestViewModel.journal({
				entry({ id = "a", source = "main", status = "active" }),
				entry({ id = "b", source = "side", status = "available" }),
				entry({ id = "c", source = "periodic", status = "done", period = "daily" }),
			}, nil, echo)
			local labels = {}
			for _, section in view.sections do
				for _, row in section.rows do
					table.insert(labels, row.id .. "=" .. row.sourceLabel .. "/" .. row.statusLabel)
				end
			end
			expect(table.concat(labels, ",")).to.equal(
				"a=ui_quetes_vm_source_main/ui_quetes_vm_status_active,"
					.. "b=ui_quetes_vm_source_side/ui_quetes_vm_status_available,"
					.. "c=ui_quetes_vm_source_periodic/ui_quetes_vm_status_done"
			)
		end)

		it("catégorie, palier et progression des succès passent par des clés", function()
			local view = QuestViewModel.achievements(
				{ def({ id = "a" }) },
				{ highestTier = { a = "argent" } },
				echo
			)
			local row = view.sections[1].rows[1]
			expect(view.sections[1].label).to.equal("ui_quetes_vm_categorie_combat")
			expect(row.tierLabel).to.equal("ui_quetes_vm_palier_argent")
			expect(row.progressText).to.equal("ui_quetes_vm_palier_sur[2;3]")
		end)

		it("sans palier obtenu, le libellé de palier est la clé « aucun palier »", function()
			local view = QuestViewModel.achievements({ def({ id = "a" }) }, nil, echo)
			expect(view.sections[1].rows[1].tierLabel).to.equal("ui_quetes_vm_palier_aucun")
			expect(view.sections[1].rows[1].progressText).to.equal("ui_quetes_vm_palier_sur[0;3]")
		end)

		it("un palier de nom inconnu s'affiche tel que le contenu le donne", function()
			local view = QuestViewModel.achievements({
				def({ id = "a", tiers = { { target = 5, tier = "diamant", ecus = 1 } } }),
			}, { highestTier = { a = "diamant" } }, echo)
			expect(view.sections[1].rows[1].tierLabel).to.equal("diamant")
		end)

		it("la durée passe par des clés, avec ses heures et minutes en argument", function()
			expect(QuestViewModel.formatDuration(5 * 3600 + 12 * 60, echo)).to.equal(
				"ui_quetes_vm_duree_heures_minutes[5;12]"
			)
			expect(QuestViewModel.formatDuration(42 * 60, echo)).to.equal(
				"ui_quetes_vm_duree_minutes[42]"
			)
			expect(QuestViewModel.formatDuration(30, echo)).to.equal(
				"ui_quetes_vm_duree_moins_minute"
			)
		end)

		it("la récompense quotidienne passe par des clés avec ses montants", function()
			local view = QuestViewModel.daily({
				claimable = true,
				streak = 1,
				secondsUntilNext = 0,
				reward = { ecus = 150, materials = { planche = 2 } },
			}, nameFromId, echo)
			expect(view.streakText).to.equal("ui_quetes_vm_serie_un_jour")
			expect(view.rewardLines[1]).to.equal("ui_quetes_vm_ecus[150]")
			expect(view.rewardLines[2]).to.equal("ui_quetes_vm_materiau[2;Nom de planche]")
		end)

		it("le délai avant la récompense suivante imbrique la durée traduite", function()
			local view = QuestViewModel.daily(
				{ claimable = false, streak = 5, secondsUntilNext = 7200 },
				nil,
				echo
			)
			expect(view.streakText).to.equal("ui_quetes_vm_serie_jours[5]")
			expect(view.countdownText).to.equal(
				"ui_quetes_vm_prochaine_recompense[ui_quetes_vm_duree_heures_minutes[2;0]]"
			)
		end)

		it("sans traducteur explicite, les textes suivent la langue choisie", function()
			Strings.setLanguage("en")
			local view =
				QuestViewModel.daily({ claimable = false, streak = 5, secondsUntilNext = 7200 })
			expect(view.streakText).to.equal("Streak: 5 days")
			expect(view.countdownText).to.equal("Next reward in 2 h 0 min")
		end)

		it("en anglais, sections, niveau requis, catégorie et paliers sont traduits", function()
			Strings.setLanguage("en")
			local journal =
				QuestViewModel.journal({ entry({ id = "a", status = "locked", level = 7 }) }, nil)
			expect(journal.sections[1].title).to.equal("Locked")
			expect(journal.sections[1].rows[1].statusLabel).to.equal("Level 7 required")

			local achievements = QuestViewModel.achievements(
				{ def({ id = "a" }) },
				{ highestTier = { a = "or" } }
			)
			local row = achievements.sections[1].rows[1]
			expect(achievements.sections[1].label).to.equal("Combat")
			expect(row.tierLabel).to.equal("Gold")
			expect(row.progressText).to.equal("Tier 3 of 3")
		end)

		it("chaque clé produite existe en français et en anglais", function()
			-- Un viewmodel qui appelle une clé absente des deux tables afficherait la clé brute au joueur.
			local seen: { [string]: boolean } = {}
			local function collect(key: string): string
				seen[key] = true
				return key
			end

			local categories = {
				"combat",
				"exploration",
				"artisanat",
				"recolte",
				"social",
				"histoire",
				"collection",
			}
			local defs = {}
			for _, category in categories do
				table.insert(defs, def({ id = category, category = category }))
			end
			table.insert(defs, def({ id = "secret", category = "social", hidden = true }))
			QuestViewModel.achievements(defs, {
				highestTier = { combat = "bronze", exploration = "argent", artisanat = "or" },
				current = { recolte = 3 },
			}, collect)

			local entries = {
				entry({ id = "a", source = "main", status = "active" }),
				entry({ id = "b", source = "side", status = "available" }),
				entry({
					id = "c",
					source = "periodic",
					status = "locked",
					level = 3,
					period = "weekly",
				}),
				entry({ id = "d", source = "main", status = "done" }),
			}
			local journalView = QuestViewModel.journal(entries, nil, collect)
			-- Sans ce contrôle, un journal rejeté donnerait un balayage vide qui passerait à tort.
			expect(journalView.invalid).to.equal(false)

			QuestViewModel.daily({
				claimable = true,
				streak = 1,
				secondsUntilNext = 0,
				reward = { ecus = 100, materials = { planche = 1 } },
			}, nameFromId, collect)
			QuestViewModel.daily(
				{ claimable = false, streak = 3, secondsUntilNext = 90 },
				nil,
				collect
			)
			QuestViewModel.daily(
				{ claimable = false, streak = 1, secondsUntilNext = 7200 },
				nil,
				collect
			)

			local count = 0
			for key in seen do
				count += 1
				expect(Strings.has(key)).to.equal(true)
				expect(StringsEn[key] ~= nil).to.equal(true)
			end
			-- Garde-fou : le balayage a bien couvert les sections, catégories, paliers, durées et récompenses.
			expect(count >= 25).to.equal(true)
		end)
	end)
end
