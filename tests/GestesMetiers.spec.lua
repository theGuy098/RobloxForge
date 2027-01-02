--!nocheck
-- Gestes de métier (drapeau animMetiers) : bon geste pour chaque chose, bruit à l'instant du choc et une seule fois,
-- conversation suivie, chute jugée à la vitesse. Le contrôle des poses est dans AnimVie.spec (toutes les familles).
-- Lune seulement : le vrai contrôleur tourne dans un faux Roblox.
if game ~= nil then
	return function() end
end

local Faux = (require :: any)("../tools/interface/faux_roblox")
local GesteMetier = (require :: any)("../src/shared/logic/GesteMetier")
local AnimVieData = (require :: any)("../src/shared/data/AnimVieData")
local AnimVie = (require :: any)("../src/shared/logic/AnimVie")
local ConsumableData = (require :: any)("../src/shared/data/ConsumableData")
local AudioEventsData = (require :: any)("../src/shared/data/AudioEventsData")
local Ik = (require :: any)("../src/shared/logic/combat/Ik")
local AnimDef = (require :: any)("../src/shared/logic/combat/AnimDef")

local function monter()
	local w = Faux.monde({
		width = 640,
		height = 360,
		insets = { left = 0, right = 0, top = 36, bottom = 0 },
		touch = true,
		langue = "fr",
	})
	local m = { w = w, etat = "Running", sons = {} }
	local features = w.module("src/shared/data/ServerConfig.lua").features
	for _, nom in { "gestesVie", "animMetiers", "recolte", "peche" } do
		features[nom] = true
	end
	w.humanoid.RigType = w.env.Enum.HumanoidRigType.R15
	w.humanoid.HipHeight = 2
	w.humanoid:FindFirstChildOfClass("Animator").EvaluationThrottled = false
	w.humanoid.GetState = function()
		return w.env.Enum.HumanoidStateType[m.etat]
	end
	local sfx = w.module("src/client/controllers/SfxController.lua")
	sfx.action = function(nom)
		table.insert(m.sons, nom)
		return true
	end
	sfx.confier = function(filtre)
		m.filtre = filtre
	end
	m.geste = w.module("src/client/controllers/GesteVieController.lua")
	m.metiers = w.module("src/client/controllers/GestesMetiers.lua")
	w.fait(function()
		m.geste.start()
		m.metiers.start()
	end)
	w.avance(0.2)
	function m.sac(consommables, matieres, ecus)
		w.envoie("CraftingChanged", {
			consumables = consommables,
			materials = { { id = "herbe", count = matieres or 5 } },
			ecus = ecus or 100,
		})
		w.avance(0.05)
	end
	return m
end

return function()
	describe("Gestes de métier : choix", function()
		it("chaque consommable du jeu a son geste", function()
			local vus = {}
			for _, def in ConsumableData.consumables do
				local geste = GesteMetier.pourConsommable(def.id)
				assert(AnimVieData.gestes[geste], def.id)
				vus[geste] = true
			end
			assert(
				vus.boire_potion and vus.manger_pain and vus.manger_plat,
				"un geste ne sert jamais"
			)
			expect(GesteMetier.pourConsommable("elixir_vital")).to.equal("boire_potion")
		end)

		it("un saut ordinaire ne fait rien, une grande chute met un genou à terre", function()
			expect(GesteMetier.pourChute(53)).to.equal(nil)
			expect(GesteMetier.pourChute(80)).to.equal("reception")
			expect(GesteMetier.pourChute(150)).to.equal("relever_chute")
		end)

		it("chaque bruit confié existe", function()
			for nom in GesteMetier.sonsConfies do
				assert(AudioEventsData.events[nom], nom)
			end
			assert(AudioEventsData.events["repas.manger"], "bruit de repas absent")
		end)
	end)

	describe("Gestes de métier : le geste dit ce qu'il fait", function()
		it("au choc, la main est à la bouche, au sol ou levée", function()
			local function corps(id)
				return Ik.solve(
					AnimDef.sample(AnimVie.clip(id).complet, AnimVieData.gestes[id].impact)
				)
			end
			for _, id in { "boire_potion", "manger_pain", "manger_plat" } do
				local c = corps(id)
				local d = vector.magnitude(c.RightHand.pos - c.Head.pos)
				assert(d < 1.5, `{id} : main à {d} de la tête`)
			end
			local chute = corps("relever_chute")
			assert(chute.RightHand.pos.y - chute.RightFoot.pos.y < 0.6, "main loin du sol")
			local salut = corps("saluer_pnj")
			assert(salut.RightHand.pos.y > salut.UpperTorso.pos.y + 0.4, "salut trop bas")
		end)
	end)

	describe("Gestes de métier : dans le jeu", function()
		it("boire : la gorgée s'entend à la bouche, une seule fois", function()
			local m = monter()
			m.sac({ { id = "potion_soin", count = 2 } })
			expect(m.geste.actuel()).to.equal(nil)
			m.sac({ { id = "potion_soin", count = 1 } })
			expect(m.geste.actuel()).to.equal("boire_potion")
			expect(#m.sons).to.equal(0)
			expect(m.filtre("objet.boire")).to.equal(true)
			expect(m.filtre("ui.achat")).to.equal(false)
			m.w.avance(0.6)
			expect(table.concat(m.sons, " ")).to.equal("objet.boire")
			m.w.avance(1.5)
			expect(m.geste.actuel()).to.equal(nil)
			expect(#m.sons).to.equal(1)
		end)

		it("mélanger, manger, acheter : trois choses différentes", function()
			local m = monter()
			m.sac({})
			m.sac({ { id = "potion_soin", count = 1 } }, 3)
			expect(m.geste.actuel()).to.equal("melanger")
			m.w.avance(3)
			m.sac({ { id = "potion_soin", count = 1 }, { id = "pain_cuit", count = 1 } }, 3, 80)
			expect(m.geste.actuel()).to.equal(nil)
			m.sac({ { id = "potion_soin", count = 1 } }, 3, 80)
			expect(m.geste.actuel()).to.equal("manger_pain")
		end)

		it(
			"planche, lingot, tissu, cuir : chacun son geste ; récolter ou vendre n'en fait pas",
			function()
				local function etat(m, matieres, ecus)
					m.w.envoie(
						"CraftingChanged",
						{ consumables = {}, materials = matieres, ecus = ecus or 10 }
					)
					m.w.avance(0.05)
				end
				for sortie, geste in
					{
						planche_cendre = "raboter",
						lingot_fer = "couler",
						tissu_lin = "tisser",
						cuir_tanne = "tanner",
					}
				do
					local m = monter()
					etat(m, { { id = "brut", count = 4 } })
					etat(m, { { id = "brut", count = 5 } })
					expect(m.geste.actuel()).to.equal(nil)
					etat(m, { { id = "brut", count = 3 }, { id = sortie, count = 1 } })
					expect(m.geste.actuel()).to.equal(geste)
					expect(#m.sons).to.equal(0)
					m.w.avance(1)
					assert(#m.sons >= 1, sortie .. " : muet")
					m.w.avance(2.5)
					etat(m, { { id = "brut", count = 3 } }, 60)
					expect(m.geste.actuel()).to.equal(nil)
					assert(#m.w.errors == 0, m.w.errors[1])
				end
			end
		)

		it("corps occupé : pas de geste, mais le bruit part tout de suite", function()
			local m = monter()
			m.sac({ { id = "potion_soin", count = 2 } })
			m.etat = "Swimming"
			m.sac({ { id = "potion_soin", count = 1 } })
			expect(m.geste.actuel()).to.equal(nil)
			expect(table.concat(m.sons, " ")).to.equal("objet.boire")
		end)

		it("miner : un bruit par coup, jamais avant que le fer touche", function()
			local m = monter()
			m.w.fait(function()
				m.metiers.sonner("miner", "recolte.miner", { tours = 2 })
			end)
			m.w.avance(0.9)
			expect(#m.sons).to.equal(0)
			m.w.avance(0.4)
			expect(#m.sons).to.equal(1)
			m.w.avance(2)
			expect(#m.sons).to.equal(2)
		end)

		it("pêche : le lancer siffle au fouet, la ligne casse et déséquilibre", function()
			local m = monter()
			local recolte = m.w.module("src/client/controllers/RecolteController.lua")
			m.w.fait(function()
				recolte.start()
				recolte.openFishing()
			end)
			m.w.avance(0.2)
			m.w.envoie("PecheEtat", { phase = "attente" })
			m.w.avance(0.5)
			expect(#m.sons).to.equal(0)
			m.w.avance(0.6)
			expect(table.concat(m.sons, " ")).to.equal("recolte.lancer_ligne")
			m.w.envoie("PecheEtat", { phase = "combat", tension = 1, fatigue = 1 })
			m.w.avance(0.9)
			m.w.envoie("PecheEtat", { phase = "casse" })
			m.w.avance(0.3)
			expect(m.geste.actuel()).to.equal("pecher_casse")
			expect(m.sons[2]).to.equal("recolte.casse")
			m.w.avance(2)
			expect(m.geste.actuel()).to.equal(nil)
			assert(#m.w.errors == 0, m.w.errors[1])
		end)

		it("parler : salut, écoute, réponse, puis le corps est rendu", function()
			local m = monter()
			local function noeud(texte)
				m.w.envoie("DialogueNode", {
					ok = true,
					npcId = "test",
					speaker = "Test",
					text = texte,
					options = { { index = 1, text = "Oui", exit = false } },
				})
				m.w.avance(0.05)
			end
			m.w.fait(function()
				m.w.module("src/client/controllers/DialogueController.lua").start()
			end)
			noeud("Bonjour.")
			expect(m.geste.actuel()).to.equal("saluer_pnj")
			m.w.avance(1.6)
			expect(m.geste.actuel()).to.equal("ecouter")
			noeud("Et alors ?")
			expect(m.geste.actuel()).to.equal("repondre")
			m.w.avance(1.8)
			expect(m.geste.actuel()).to.equal("ecouter")
			m.w.envoie("DialogueNode", { ok = true, ended = true })
			m.w.avance(0.6)
			expect(m.geste.actuel()).to.equal(nil)
			assert(#m.w.errors == 0, m.w.errors[1])
		end)

		it("chute : jugée à la vitesse, jamais en courant", function()
			for _, cas in
				{
					{ 60, 0, nil },
					{ 90, 0, "reception" },
					{ 140, 0, "relever_chute" },
					{ 140, 1, nil },
				}
			do
				local m = monter()
				local E = m.w.env.Enum.HumanoidStateType
				local root = m.w.character:FindFirstChild("HumanoidRootPart")
				m.etat = "Freefall"
				m.w.fire(m.w.humanoid, "StateChanged", E.Running, E.Freefall)
				root.AssemblyLinearVelocity = m.w.env.Vector3.new(0, -cas[1], 0)
				m.w.avance(0.1)
				root.AssemblyLinearVelocity = m.w.env.Vector3.new(0, 0, 0)
				m.w.humanoid.MoveDirection = m.w.env.Vector3.new(0, 0, -cas[2])
				m.etat = "Landed"
				m.w.fire(m.w.humanoid, "StateChanged", E.Freefall, E.Landed)
				m.w.avance(0.05)
				assert(#m.w.errors == 0, m.w.errors[1])
				expect(m.geste.actuel()).to.equal(cas[3])
			end
		end)
	end)
end
