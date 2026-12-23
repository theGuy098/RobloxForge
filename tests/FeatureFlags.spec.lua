--!nocheck
-- Garde-fou sur les drapeaux de ServerConfig.features. Un drapeau « risqué » n'a jamais été validé en Studio :
-- il doit rester à false par défaut. Activer un tel drapeau doit modifier ce test volontairement, après essai.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ServerConfig = Loader.load("data", "ServerConfig")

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
		it("chaque drapeau risqué est à false", function()
			for _, name in RISKY_FLAGS do
				expect(features[name]).to.equal(false)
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

		it("aucun drapeau n'est actif sans figurer dans la liste sûre", function()
			local safe = setOf(SAFE_FLAGS)
			for name, value in features do
				if value == true then
					expect(safe[name]).to.equal(true)
				end
			end
		end)
	end)
end
