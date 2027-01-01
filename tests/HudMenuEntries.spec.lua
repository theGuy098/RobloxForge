--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local MenuEntries = Loader.load("logic", "MenuEntries")
local RadialMenu = Loader.load("logic", "RadialMenu")

-- Touches déjà prises par le HUD (Hud.lua, table MENU) et par le combat (CombatController : R, F, G, V, Q) ou
-- par l'armure (ArmorSkillBar : Z, X, Y). Une page optionnelle ne doit jamais en reprendre une.
local TOUCHES_RESERVEES =
	{ "I", "C", "K", "N", "F", "J", "M", "B", "T", "Q", "R", "G", "V", "Z", "X", "Y" }

local function contientTouche(liste, touche)
	for _, valeur in liste do
		if valeur == touche then
			return true
		end
	end
	return false
end

local function identifiants(entrees)
	local ids = {}
	for _, entree in entrees do
		table.insert(ids, entree.id)
	end
	return ids
end

return function()
	describe("MenuEntries : drapeaux absents ou invalides", function()
		it("ne renvoie aucune entrée si les drapeaux sont nil", function()
			expect(#MenuEntries.optional(nil)).to.equal(0)
		end)

		it("ne renvoie aucune entrée si les drapeaux ne sont pas une table", function()
			expect(#MenuEntries.optional("quests")).to.equal(0)
			expect(#MenuEntries.optional(42)).to.equal(0)
		end)

		it("ne renvoie aucune entrée si les deux drapeaux sont à false", function()
			local entrees = MenuEntries.optional({ quests = false, rewards = false })
			expect(#entrees).to.equal(0)
		end)

		it("ne renvoie aucune entrée si les drapeaux sont absents de la table", function()
			expect(#MenuEntries.optional({})).to.equal(0)
		end)

		it("traite une valeur non booléenne comme désactivée", function()
			-- Un 1 ou une chaîne « true » ne doivent pas activer une page non validée.
			expect(#MenuEntries.optional({ quests = 1, rewards = "true" })).to.equal(0)
			expect(MenuEntries.isEnabled({ quests = 1 }, "quests")).to.equal(false)
		end)
	end)

	describe("MenuEntries : activation de chaque drapeau", function()
		it("ajoute seulement la page Quêtes quand le drapeau quests est actif", function()
			local entrees = MenuEntries.optional({ quests = true, rewards = false })
			expect(#entrees).to.equal(1)
			expect(entrees[1].id).to.equal("quests")
			expect(entrees[1].key).to.equal("menu_quests")
			expect(entrees[1].shortcut).to.equal("L")
		end)

		it("ajoute seulement la page Succès quand le drapeau rewards est actif", function()
			local entrees = MenuEntries.optional({ quests = false, rewards = true })
			expect(#entrees).to.equal(1)
			expect(entrees[1].id).to.equal("achievements")
			expect(entrees[1].key).to.equal("menu_achievements")
			expect(entrees[1].shortcut).to.equal("U")
		end)

		it("ajoute les deux pages dans l'ordre Quêtes puis Succès", function()
			local entrees = MenuEntries.optional({ quests = true, rewards = true })
			expect(#entrees).to.equal(2)
			expect(entrees[1].id).to.equal("quests")
			expect(entrees[2].id).to.equal("achievements")
		end)

		it("ajoute seulement la fiche quand le drapeau characterSheet est actif", function()
			local entrees = MenuEntries.optional({ characterSheet = true })
			expect(#entrees).to.equal(1)
			expect(entrees[1].id).to.equal("characterSheet")
			expect(entrees[1].key).to.equal("menu_fiche")
			expect(entrees[1].shortcut).to.equal("P")
			expect(entrees[1].feature).to.equal("characterSheet")
		end)

		it(
			"ne met la fiche qu'après Quêtes et Succès quand les trois drapeaux sont actifs",
			function()
				local entrees =
					MenuEntries.optional({ quests = true, rewards = true, characterSheet = true })
				expect(#entrees).to.equal(3)
				expect(entrees[1].id).to.equal("quests")
				expect(entrees[2].id).to.equal("achievements")
				expect(entrees[3].id).to.equal("characterSheet")
			end
		)

		it("ne renvoie pas la fiche si characterSheet vaut autre chose que true", function()
			expect(#MenuEntries.optional({ characterSheet = false })).to.equal(0)
			expect(#MenuEntries.optional({ characterSheet = 1 })).to.equal(0)
			expect(#MenuEntries.optional({ characterSheet = "true" })).to.equal(0)
		end)

		it("ignore les autres drapeaux de ServerConfig", function()
			local entrees =
				MenuEntries.optional({ death = true, cinematics = true, dialogue = true })
			expect(#entrees).to.equal(0)
		end)

		it(
			"ouvre groupe, échange, liens et guilde chacun par son seul drapeau, sans touche",
			function()
				for feature, id in
					{
						social = "groupe",
						trade = "echange",
						reputation = "liens",
						guilde = "guilde",
					} :: any
				do
					local entrees = MenuEntries.optional({ [feature] = true })
					expect(#entrees).to.equal(1)
					expect(entrees[1].id).to.equal(id)
					expect(entrees[1].shortcut).to.equal("Unknown")
				end
			end
		)

		it("ouvre l'arbre de la marque par son seul drapeau, sans touche", function()
			local entrees = MenuEntries.optional({ arbreMarque = true })
			expect(#entrees).to.equal(1)
			expect(entrees[1].id).to.equal("arbre")
			expect(entrees[1].key).to.equal("arbre_titre")
			expect(entrees[1].shortcut).to.equal("Unknown")
			expect(#MenuEntries.optional({ arbreMarque = 1 })).to.equal(0)
		end)

		it("indique le drapeau de chaque entrée", function()
			local entrees = MenuEntries.optional({ quests = true, rewards = true })
			expect(entrees[1].feature).to.equal("quests")
			expect(entrees[2].feature).to.equal("rewards")
		end)
	end)

	describe("MenuEntries : cohérence des touches et des identifiants", function()
		it("n'utilise jamais une touche déjà prise par le HUD ou le combat", function()
			local entrees =
				MenuEntries.optional({ quests = true, rewards = true, characterSheet = true })
			expect(#entrees).to.equal(3)
			for _, entree in entrees do
				expect(contientTouche(TOUCHES_RESERVEES, entree.shortcut)).to.equal(false)
			end
		end)

		it("donne des touches différentes à chaque page", function()
			local entrees = MenuEntries.optional({ quests = true, rewards = true })
			expect(entrees[1].shortcut).to.never.equal(entrees[2].shortcut)
			local toutes =
				MenuEntries.optional({ quests = true, rewards = true, characterSheet = true })
			expect(toutes[1].shortcut).to.never.equal(toutes[3].shortcut)
			expect(toutes[2].shortcut).to.never.equal(toutes[3].shortcut)
		end)

		it("donne des identifiants uniques", function()
			local ids = identifiants(MenuEntries.optional({ quests = true, rewards = true }))
			expect(ids[1]).to.never.equal(ids[2])
		end)

		it("donne des clés de traduction qui commencent par menu_", function()
			local entrees = MenuEntries.optional({ quests = true, rewards = true })
			for _, entree in entrees do
				expect(string.sub(entree.key, 1, 5)).to.equal("menu_")
			end
		end)
	end)

	describe("MenuEntries : comportement pur", function()
		it("renvoie le même résultat pour les mêmes drapeaux (déterminisme)", function()
			local premier = MenuEntries.optional({ quests = true, rewards = false })
			local second = MenuEntries.optional({ quests = true, rewards = false })
			expect(#premier).to.equal(#second)
			expect(premier[1].id).to.equal(second[1].id)
			expect(premier[1].shortcut).to.equal(second[1].shortcut)
		end)

		it("ne laisse pas un appelant modifier les appels suivants", function()
			local premier = MenuEntries.optional({ quests = true })
			premier[1].shortcut = "Z"
			table.insert(premier, { id = "intrus" })
			local suivant = MenuEntries.optional({ quests = true })
			expect(#suivant).to.equal(1)
			expect(suivant[1].shortcut).to.equal("L")
		end)

		it("ne modifie pas le drapeau passé en paramètre", function()
			local drapeaux = { quests = true }
			MenuEntries.optional(drapeaux)
			expect(drapeaux.quests).to.equal(true)
			expect(drapeaux.rewards).to.equal(nil)
		end)

		it("isEnabled renvoie false pour un drapeau inconnu", function()
			expect(MenuEntries.isEnabled({ quests = true }, "inconnu")).to.equal(false)
		end)

		it("isEnabled renvoie true seulement si le drapeau vaut exactement true", function()
			expect(MenuEntries.isEnabled({ rewards = true }, "rewards")).to.equal(true)
			expect(MenuEntries.isEnabled({ rewards = false }, "rewards")).to.equal(false)
		end)
	end)

	describe("MenuEntries : ordre du menu en rond", function()
		it("range les entrées toujours au même endroit, quel que soit l'ordre reçu", function()
			local a = MenuEntries.wheel({ "map", "classes", "inventory", "character" })
			local b = MenuEntries.wheel({ "character", "inventory", "classes", "map" })
			expect(table.concat(a, " ")).to.equal("inventory character classes map")
			expect(table.concat(b, " ")).to.equal(table.concat(a, " "))
		end)

		it("garde une page inconnue à la fin, et jette les doublons", function()
			local ids = MenuEntries.wheel({ "nouveau", "map", "map", "nouveau", "inventory" })
			expect(table.concat(ids, " ")).to.equal("inventory map nouveau")
			expect(#MenuEntries.wheel({})).to.equal(0)
		end)

		it("ajoute les réglages avec leur drapeau, sans touche réservée", function()
			local entries = MenuEntries.optional({ settingsScreen = true })
			expect(#entries).to.equal(1)
			expect(entries[1].id).to.equal("settings")
			expect(contientTouche(TOUCHES_RESERVEES, entries[1].shortcut)).to.equal(false)
		end)
	end)

	describe("MenuEntries : tous les drapeaux allumés", function()
		local TOUT = {
			quests = true,
			rewards = true,
			characterSheet = true,
			social = true,
			trade = true,
			reputation = true,
			guilde = true,
			mentor = true,
			pvp = true,
			crime = true,
			settingsScreen = true,
			arbreMarque = true,
		}

		it("donne au combat, à la justice et aux serments une entrée sans touche", function()
			for feature, id in { mentor = "mentor", pvp = "pvp", crime = "crime" } :: any do
				local entrees = MenuEntries.optional({ [feature] = true })
				expect(#entrees).to.equal(1)
				expect(entrees[1].id).to.equal(id)
				expect(entrees[1].shortcut).to.equal("Unknown")
			end
		end)

		it(
			"ne fait jamais déborder la roue : les autres joueurs passent dans la seconde",
			function()
				-- Ce que Hud ajoute toujours, au plus (arsenal du créateur et page de test compris).
				local ids = {
					"inventory",
					"character",
					"destiny",
					"classes",
					"map",
					"emotes",
					"arsenal",
					"test",
				}
				for _, entree in MenuEntries.optional(TOUT) do
					table.insert(ids, entree.id)
				end
				local main, autres = MenuEntries.group(MenuEntries.wheel(ids))
				expect(#main <= RadialMenu.MAX_ITEMS).to.equal(true)
				expect(table.concat(autres, " ")).to.equal(
					"groupe echange liens guilde mentor pvp crime"
				)
				expect(table.concat(main, " ")).to.equal(
					"inventory character arbre destiny classes characterSheet quests map social achievements emotes settings arsenal test"
				)
				expect(#main + #autres - 1).to.equal(#ids)
			end
		)

		it("ne crée pas de seconde roue pour une seule entrée", function()
			local main, autres = MenuEntries.group({ "inventory", "groupe", "map" })
			expect(table.concat(main, " ")).to.equal("inventory groupe map")
			expect(#autres).to.equal(0)
		end)
	end)
end
