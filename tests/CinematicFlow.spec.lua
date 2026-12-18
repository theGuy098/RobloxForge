--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local CinematicFlow = Loader.load("logic", "CinematicFlow")
local CinematicData = Loader.load("data", "CinematicData")

local TOWN = "ville_aureval"
local TOWN_B = "ville_cruxmont"
local BOSS = "boss_vieux_crabe_roi"
local UNKNOWN = "ville_inexistante"

return function()
	describe("décision serveur", function()
		it("accepte une ville jamais vue par un profil vierge", function()
			local ok, reason = CinematicFlow.decideServerPlay(TOWN, "", nil)
			expect(ok).to.equal(true)
			expect(reason).to.equal("accepté")
		end)

		it("refuse une ville déjà vue, avec la raison « déjà vue »", function()
			local ok, reason = CinematicFlow.decideServerPlay(TOWN, TOWN, nil)
			expect(ok).to.equal(false)
			expect(reason).to.equal("déjà vue")
		end)

		it(
			"rejoue une ville déjà vue quand le serveur demande explicitement un replay",
			function()
				local ok = CinematicFlow.decideServerPlay(TOWN, TOWN, { replay = true })
				expect(ok).to.equal(true)
			end
		)

		it("ne considère une ville vue que si son identifiant figure dans le texte", function()
			local ok = CinematicFlow.decideServerPlay(TOWN_B, TOWN, nil)
			expect(ok).to.equal(true)
		end)

		it("refuse un identifiant inconnu, sans erreur", function()
			local ok, reason = CinematicFlow.decideServerPlay(UNKNOWN, "", nil)
			expect(ok).to.equal(false)
			expect(reason).to.equal("identifiant inconnu")
		end)

		it("refuse un identifiant qui n'est pas une chaîne", function()
			local ok = CinematicFlow.decideServerPlay(42, "", nil)
			expect(ok).to.equal(false)
		end)

		it("refuse une ville pendant un combat", function()
			local ok, reason = CinematicFlow.decideServerPlay(TOWN, "", { inCombat = true })
			expect(ok).to.equal(false)
			expect(reason).to.equal("contexte de jeu défavorable")
		end)

		it("refuse une lecture en groupe sans accord, et l'accepte avec accord", function()
			local refused = CinematicFlow.decideServerPlay(TOWN, "", { groupSize = 3 })
			local accepted =
				CinematicFlow.decideServerPlay(TOWN, "", { groupSize = 3, groupAgreed = true })
			expect(refused).to.equal(false)
			expect(accepted).to.equal(true)
		end)

		it("joue un boss même si son identifiant figure déjà dans le profil", function()
			-- Un boss déjà présenté repasse en version courte côté client, il n'est jamais bloqué ici.
			local ok = CinematicFlow.decideServerPlay(BOSS, BOSS, nil)
			expect(ok).to.equal(true)
		end)

		it("donne la même décision pour les mêmes entrées", function()
			local first = CinematicFlow.decideServerPlay(TOWN, "", { inCombat = true })
			local second = CinematicFlow.decideServerPlay(TOWN, "", { inCombat = true })
			expect(first).to.equal(second)
		end)
	end)

	describe("marquage des cinématiques vues", function()
		it("ajoute l'identifiant au texte d'un profil vierge", function()
			expect(CinematicFlow.markSeenText("", TOWN)).to.equal(TOWN)
		end)

		it("est idempotent : marquer deux fois ne duplique pas l'identifiant", function()
			local once = CinematicFlow.markSeenText("", TOWN)
			local twice = CinematicFlow.markSeenText(once, TOWN)
			expect(twice).to.equal(TOWN)
		end)

		it("trie les identifiants dans le texte produit", function()
			local text = CinematicFlow.markSeenText(TOWN, TOWN_B)
			expect(text).to.equal(TOWN .. "," .. TOWN_B)
		end)

		it("refuse un identifiant inconnu (nil, le profil reste inchangé)", function()
			expect(CinematicFlow.markSeenText("", UNKNOWN)).to.equal(nil)
		end)

		it("traite un texte de profil non textuel comme vide", function()
			expect(CinematicFlow.markSeenText(12, TOWN)).to.equal(TOWN)
		end)

		it("abandonne les identifiants retirés des données en réécrivant le texte", function()
			local text = CinematicFlow.markSeenText("ville_disparue," .. TOWN, TOWN_B)
			expect(text).to.equal(TOWN .. "," .. TOWN_B)
		end)
	end)

	describe("saut et durée", function()
		it("autorise le saut de toutes les cinématiques livrées", function()
			for _, def in CinematicData.list do
				expect(CinematicFlow.skipAllowed(def.id)).to.equal(true)
			end
		end)

		it("refuse le saut d'un identifiant inconnu", function()
			expect(CinematicFlow.skipAllowed(UNKNOWN)).to.equal(false)
		end)

		it("plafonne toute lecture complète à la durée maximale des règles", function()
			for _, def in CinematicData.list do
				local seconds = CinematicFlow.playbackSeconds(def.id, false)
				expect(seconds <= CinematicData.rules.maxSeconds).to.equal(true)
			end
		end)

		it("plafonne la version à mouvement réduit à 3 secondes au plus", function()
			for _, def in CinematicData.list do
				local seconds = CinematicFlow.playbackSeconds(def.id, true)
				expect(seconds <= CinematicData.rules.reducedSeconds).to.equal(true)
				expect(seconds > 0).to.equal(true)
			end
		end)

		it("ne rallonge jamais une cinématique au-delà de sa durée propre", function()
			local seconds = CinematicFlow.playbackSeconds(TOWN, false)
			expect(seconds).to.equal(CinematicData.list[1].duration)
		end)

		it("renvoie nil pour une durée demandée sur un identifiant inconnu", function()
			expect(CinematicFlow.playbackSeconds(UNKNOWN, false)).to.equal(nil)
		end)
	end)

	describe("restitution de la caméra", function()
		it("demande une restitution si la caméra est restée Scriptable sans lecture", function()
			expect(CinematicFlow.needsCameraRestore("Scriptable", false)).to.equal(true)
		end)

		it("ne demande rien pendant une lecture en cours", function()
			expect(CinematicFlow.needsCameraRestore("Scriptable", true)).to.equal(false)
		end)

		it("ne demande rien si la caméra est déjà en mode normal", function()
			expect(CinematicFlow.needsCameraRestore("Custom", false)).to.equal(false)
		end)

		it("ne demande rien si le type de caméra est inconnu", function()
			expect(CinematicFlow.needsCameraRestore(nil, false)).to.equal(false)
		end)
	end)

	describe("contexte reçu", function()
		it("renvoie nil pour une valeur qui n'est pas une table", function()
			expect(CinematicFlow.parseContext(nil)).to.equal(nil)
			expect(CinematicFlow.parseContext("combat")).to.equal(nil)
		end)

		it("donne des valeurs sûres pour une table vide", function()
			local ctx = CinematicFlow.parseContext({})
			expect(ctx.inCombat).to.equal(false)
			expect(ctx.groupSize).to.equal(1)
			expect(ctx.groupAgreed).to.equal(false)
			expect(ctx.replay).to.equal(false)
		end)

		it("ne retient un booléen que s'il vaut exactement true", function()
			local ctx = CinematicFlow.parseContext({ inCombat = "oui", replay = 1 })
			expect(ctx.inCombat).to.equal(false)
			expect(ctx.replay).to.equal(false)
		end)

		it("borne la taille de groupe reçue", function()
			expect(CinematicFlow.parseContext({ groupSize = 0 }).groupSize).to.equal(1)
			expect(CinematicFlow.parseContext({ groupSize = 1e9 }).groupSize).to.equal(100)
			expect(CinematicFlow.parseContext({ groupSize = 2.7 }).groupSize).to.equal(2)
		end)

		it("ignore une taille de groupe NaN ou non numérique", function()
			expect(CinematicFlow.parseContext({ groupSize = 0 / 0 }).groupSize).to.equal(1)
			expect(CinematicFlow.parseContext({ groupSize = "3" }).groupSize).to.equal(1)
		end)
	end)
	-- Correctif W15 (M3) : une fin de lecture n'est acceptée que si une lecture a été envoyée.
	describe("lecture envoyée avant la fin signalée", function()
		it("refuse une fin qui n'a pas été précédée d'une lecture", function()
			expect(CinematicFlow.consumePending({}, TOWN)).to.equal(false)
		end)

		it("accepte la fin d'une lecture envoyée, une seule fois", function()
			local pending = {}
			CinematicFlow.markPending(pending, TOWN)
			expect(CinematicFlow.consumePending(pending, TOWN)).to.equal(true)
			expect(CinematicFlow.consumePending(pending, TOWN)).to.equal(false)
		end)

		it("ne met pas en attente un identifiant inconnu", function()
			local pending = {}
			CinematicFlow.markPending(pending, UNKNOWN)
			expect(pending[UNKNOWN]).to.equal(nil)
		end)

		it("suit chaque cinématique séparément", function()
			local pending = {}
			CinematicFlow.markPending(pending, TOWN)
			expect(CinematicFlow.consumePending(pending, TOWN_B)).to.equal(false)
			expect(CinematicFlow.consumePending(pending, TOWN)).to.equal(true)
		end)

		it("ne lève pas d'erreur sans table ou avec un identifiant non texte", function()
			expect(CinematicFlow.consumePending(nil, TOWN)).to.equal(false)
			expect(CinematicFlow.consumePending({}, 3)).to.equal(false)
		end)
	end)
end
