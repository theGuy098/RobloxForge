--!nocheck
-- Garde-fou sur les drapeaux de ServerConfig.features et sur les profils de démarrage, qui seuls les allument. Un
-- drapeau « risqué » n'a jamais été validé en Studio : le profil par défaut n'en allume que ceux listés ici.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ServerConfig = Loader.load("data", "ServerConfig")

-- Ce que la balade (profil par défaut) a le droit d'allumer : lumière, eau et réglages, rien d'autre.
local BALADE_FLAGS = {
	"dayNightWeather",
	"lightShafts",
	"water",
	"settingsScreen",
	"audioBalade",
	"footsteps",
	"terrainContinent",
	"horizon",
	"voyageLibre",
}

-- Drapeaux à false tant qu'ils ne sont pas validés en Studio (voir les commentaires de ServerConfig).
local RISKY_FLAGS = {
	"social",
	"rewards",
	"cinematics",
	"dialogue",
	"monetisation",
	"bossTelegraph",
	"settingsScreen",
	"loadingScreen",
	"audioMix",
	"training",
	"admin",
	"trade",
	"keyBindings",
	"death",
	"leaderboards",
	"monsterModels",
	"verrouillage",
	"statuts",
	"postesValDAube",
	"monstresVal",
	"combatsVal",
	"footsteps",
	"preload",
	"characterSheet",
	"mounts",
	"house",
	"lootTuning",
	"liveOps",
	"worldEvents",
	"atelier",
	"hazards",
	"worldState",
	"chantiers",
	"cityAttacks",
	"rifts",
	"story",
	"interfaceGestures",
	"emotes",
	"lightShafts",
	"water",
	"audioBalade",
	"dungeons",
	"terrainContinent",
	"horizon",
	"voyageLibre",
	"coffres",
	"passeurs",
	"bossEchelle",
	"guilde",
	"reputation",
	"amisPremieresHeures",
	"ouverture",
	"pvp",
	"crime",
	"prison",
	"mentor",
	"habitantsVal",
	"gestesVie",
	"sonsActions",
	"barresVivantes",
	"histoireSecours",
	"retoursCombat",
	"recolte",
	"peche",
	"cuisine",
	"fauneAmbiance",
	"pageUnique",
	"marqueAvantBras",
	"forgeGestes",
	"arbreMarque",
	"butinEnAttente",
	"mobilierServices",
	"animMonstres",
	"objets3D",
	"repairesRoute",
	"repairesSylve",
	"repairesCote",
	"reglagesSauves",
	"nomsAnglais",
	"chapitre4",
	"donjonsChapitres",
	"donjonsFin",
	"animMetiers",
	"animAttaques",
	"premiersPas",
	"animCompetences",
	"projetsGuilde",
	"courrier",
	"maitriseArmes",
	"villesLointaines",
	"reserveGravure",
	"chambre",
	"voyage",
	"animDeplacement",
	"eveil",
	"chefsOeuvre",
	"hospice",
	"chroniques",
	"marcheInfos",
	"lieuxVivants",
	"travauxVilles",
	"ressentiCombat",
	"bossDeMonde",
	"rythmeHistoire",
	"quetesRegions",
	"experienceMetiers",
	"fetesSaison",
	"decouvertes",
	"sonVivant",
	"confortLecture",
	"grandsRoles",
	"encheres",
	"travauxVal",
	"factionsVilles",
	"etageGuilde",
	"petitsObjets3d",
	"bossPhasesNouveaux",
	"ambianceRegions",
	"contratsRegions",
	"gardes",
	"pnjVivants",
	"presenceRecit",
	"quetesRares",
	"boutiquesLouees",
	"guildeJoueurs",
	"contratsJoueurs",
	"ecranMort",
	"pageCompetences",
	"pageBoss",
	"recolteRegions",
	"pecheRegions",
}

-- Drapeaux déjà considérés comme sûrs : ils peuvent être actifs.
-- dayNightWeather : actif depuis le 22 décembre 2026, après contrôle des images à 6, 7 h 30, 13, 18 h 30, 20 et
-- 23 h ; ne touche ni aux données des joueurs ni à l'économie. À remettre à false en cas de lenteur sur téléphone.
-- quests, tutorialHints, guide : actifs depuis le 22 décembre 2026. Le serveur seul valide et récompense ; le
-- tutoriel et le prologue sont déroulés par TutorielEtChapitre.spec, sans changement de version du profil.
local SAFE_FLAGS =
	{ "cliffWalls", "caveAmbience", "music", "dayNightWeather", "quests", "tutorialHints", "guide" }

-- Liste exhaustive attendue. Un drapeau ajouté ou retiré dans ServerConfig fait échouer le test, ce qui force
-- à décider s'il est risqué et à le déclarer ici.
local EXPECTED_FLAGS = {
	"cliffWalls",
	"caveAmbience",
	"music",
	"dayNightWeather",
	"audioMix",
	"bossTelegraph",
	"settingsScreen",
	"loadingScreen",
	"dialogue",
	"monetisation",
	"quests",
	"rewards",
	"cinematics",
	"social",
	"training",
	"admin",
	"trade",
	"keyBindings",
	"death",
	"leaderboards",
	"monsterModels",
	"verrouillage",
	"statuts",
	"postesValDAube",
	"monstresVal",
	"combatsVal",
	"footsteps",
	"preload",
	"characterSheet",
	"mounts",
	"house",
	"lootTuning",
	"liveOps",
	"tutorialHints",
	"worldEvents",
	"atelier",
	"hazards",
	"worldState",
	"chantiers",
	"cityAttacks",
	"rifts",
	"story",
	"interfaceGestures",
	"emotes",
	"guide",
	"lightShafts",
	"water",
	"audioBalade",
	"dungeons",
	"terrainContinent",
	"horizon",
	"voyageLibre",
	"coffres",
	"passeurs",
	"bossEchelle",
	"guilde",
	"reputation",
	"amisPremieresHeures",
	"ouverture",
	"pvp",
	"crime",
	"prison",
	"mentor",
	"habitantsVal",
	"gestesVie",
	"sonsActions",
	"barresVivantes",
	"histoireSecours",
	"retoursCombat",
	"recolte",
	"peche",
	"cuisine",
	"fauneAmbiance",
	"pageUnique",
	"marqueAvantBras",
	"forgeGestes",
	"arbreMarque",
	"butinEnAttente",
	"mobilierServices",
	"animMonstres",
	"objets3D",
	"repairesRoute",
	"repairesSylve",
	"repairesCote",
	"reglagesSauves",
	"nomsAnglais",
	"chapitre4",
	"donjonsChapitres",
	"donjonsFin",
	"animMetiers",
	"animAttaques",
	"premiersPas",
	"animCompetences",
	"projetsGuilde",
	"courrier",
	"maitriseArmes",
	"villesLointaines",
	"reserveGravure",
	"chambre",
	"voyage",
	"animDeplacement",
	"eveil",
	"chefsOeuvre",
	"hospice",
	"chroniques",
	"marcheInfos",
	"lieuxVivants",
	"travauxVilles",
	"ressentiCombat",
	"bossDeMonde",
	"rythmeHistoire",
	"quetesRegions",
	"experienceMetiers",
	"fetesSaison",
	"decouvertes",
	"sonVivant",
	"confortLecture",
	"grandsRoles",
	"encheres",
	"travauxVal",
	"factionsVilles",
	"etageGuilde",
	"petitsObjets3d",
	"bossPhasesNouveaux",
	"ambianceRegions",
	"contratsRegions",
	"gardes",
	"pnjVivants",
	"presenceRecit",
	"quetesRares",
	"boutiquesLouees",
	"guildeJoueurs",
	"contratsJoueurs",
	"ecranMort",
	"pageCompetences",
	"pageBoss",
	"recolteRegions",
	"pecheRegions",
}

local function keysOf(map: { [string]: any }): { string }
	local keys = {}
	for key in map do
		table.insert(keys, key)
	end
	return keys
end

local function setOf(list: { string }): { [string]: boolean }
	local set = {}
	for _, value in list do
		set[value] = true
	end
	return set
end

return function()
	local features = ServerConfig.features

	describe("valeurs des drapeaux", function()
		it("la configuration expose une table features", function()
			expect(type(features)).to.equal("table")
		end)

		it("chaque drapeau est un booléen", function()
			for _, value in features do
				expect(type(value) == "boolean").to.equal(true)
			end
		end)

		it("chaque nom de drapeau est en camelCase", function()
			for name in features do
				expect(string.match(name, "^%l%w*$")).to.be.ok()
			end
		end)
	end)

	describe("liste explicite des drapeaux", function()
		it("ne contient aucun drapeau inconnu", function()
			local expected = setOf(EXPECTED_FLAGS)
			for name in features do
				expect(expected[name]).to.equal(true)
			end
		end)

		it("ne manque aucun drapeau attendu", function()
			-- Test de présence : un drapeau à false est présent, seul nil signale un oubli.
			for _, name in EXPECTED_FLAGS do
				expect(features[name]).to.never.equal(nil)
			end
		end)

		it("compte exactement les drapeaux attendus", function()
			expect(#keysOf(features)).to.equal(#EXPECTED_FLAGS)
		end)

		it("sépare chaque drapeau en risqué ou sûr, sans doublon ni oubli", function()
			local risky = setOf(RISKY_FLAGS)
			local safe = setOf(SAFE_FLAGS)
			expect(#RISKY_FLAGS + #SAFE_FLAGS).to.equal(#EXPECTED_FLAGS)
			for _, name in EXPECTED_FLAGS do
				expect(risky[name] or safe[name]).to.equal(true)
				expect(risky[name] and safe[name]).to.never.equal(true)
			end
		end)
	end)

	describe("garde-fou des drapeaux risqués", function()
		it("chaque drapeau risqué est à false, sauf ceux de la balade", function()
			local balade = setOf(BALADE_FLAGS)
			for _, name in RISKY_FLAGS do
				expect(features[name]).to.equal(balade[name] == true)
			end
		end)

		it("aucun drapeau risqué n'est absent de ServerConfig", function()
			for _, name in RISKY_FLAGS do
				expect(features[name]).to.never.equal(nil)
			end
		end)

		it("la liste des drapeaux risqués ne contient pas de doublon", function()
			expect(#keysOf(setOf(RISKY_FLAGS))).to.equal(#RISKY_FLAGS)
		end)

		it("les drapeaux sûrs ont une valeur booléenne explicite", function()
			for _, name in SAFE_FLAGS do
				expect(type(features[name])).to.equal("boolean")
			end
		end)
	end)

	describe("profils de démarrage", function()
		it("la balade est le profil par défaut, et n'allume que ses drapeaux", function()
			expect(ServerConfig.profile).to.equal("balade")
			local balade = setOf(BALADE_FLAGS)
			for name, value in features do
				expect(value).to.equal(balade[name] == true)
			end
		end)

		it("chaque profil ne cite que des drapeaux connus, sans doublon", function()
			for _, profile in ServerConfig.profiles do
				local seen = setOf(profile.features)
				expect(#keysOf(seen)).to.equal(#profile.features)
				for name in seen do
					expect(features[name]).to.never.equal(nil)
				end
				expect(#keysOf(setOf(profile.services))).to.equal(#profile.services)
				expect(#keysOf(setOf(profile.controllers))).to.equal(#profile.controllers)
			end
		end)

		it("seul le profil « ancien » charge l'ancien monde", function()
			for name, profile in ServerConfig.profiles do
				expect(profile.oldWorld).to.equal(name == "ancien")
			end
		end)

		it(
			"la balade n'a ni sauvegarde, ni combat, ni histoire, ni progression affichée",
			function()
				local balade = ServerConfig.profiles.balade
				local names = setOf(balade.services)
				for _, name in balade.controllers do
					names[name] = true
				end
				for _, name in
					{
						"ProgressionService",
						"CombatActionService",
						"NpcService",
						"State",
						"Hud",
						"StatusBar",
						"CombatController",
						"CombatHud",
					}
				do
					expect(names[name]).to.equal(nil)
				end
			end
		)

		it("val_daube allume ce que l'histoire exige", function()
			local flags = setOf(ServerConfig.profiles.val_daube.features)
			expect(flags.story and flags.quests and flags.dialogue).to.equal(true)
		end)

		it("tranche allume tout val_daube, et écrit dans une sauvegarde à part", function()
			local flags = setOf(ServerConfig.profiles.tranche.features)
			for _, name in ServerConfig.profiles.val_daube.features do
				expect(flags[name]).to.equal(true)
			end
			expect(ServerConfig.profiles.tranche.storeName).to.be.ok()
			expect(ServerConfig.profiles.tranche.storeName).to.never.equal(ServerConfig.storeName)
		end)
	end)
end
