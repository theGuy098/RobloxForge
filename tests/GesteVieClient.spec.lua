--!nocheck
-- Le VRAI GesteVieController dans un faux Roblox (tools/interface/faux_roblox) : un seul outil à la main, et chaque
-- façon de quitter un geste (fin, coup, chute, marche, siège, mort) rend le corps et l'outil comme avant.
-- Lune seulement : le faux monde lit les sources sur le disque.
if game ~= nil then
	return function() end
end

local Faux = (require :: any)("../tools/interface/faux_roblox")

local function monter()
	local w = Faux.monde({
		width = 640,
		height = 360,
		insets = { left = 0, right = 0, top = 36, bottom = 0 },
		touch = true,
		langue = "fr",
	})
	local m = { w = w, corps = w.character, etat = "Running" }
	local features = w.module("src/shared/data/ServerConfig.lua").features
	features.gestesVie = true
	features.recolte = true
	features.peche = true
	w.humanoid.RigType = w.env.Enum.HumanoidRigType.R15
	w.humanoid.HipHeight = 2
	w.humanoid:FindFirstChildOfClass("Animator").EvaluationThrottled = false
	w.humanoid.GetState = function()
		return w.env.Enum.HumanoidStateType[m.etat]
	end
	m.geste = w.module("src/client/controllers/GesteVieController.lua")
	m.anim = w.module("src/client/controllers/combat/AnimPlayer.lua")
	-- Outils montrés par ce client : un dossier « Held_ » chacun.
	function m.tenus()
		local n = 0
		for _, item in (w.env.workspace.CurrentCamera or w.env.workspace):GetChildren() do
			if string.sub(item.Name, 1, 5) == "Held_" then
				n += 1
			end
		end
		return n
	end
	-- L'outil que les services soudent à la main, fabriqué par le vrai GatherBuilder.
	function m.outilServeur(nom)
		local outil = w.module("src/shared/logic/GatherBuilder.lua").buildTool(nom)
		outil.Parent = m.corps
		return outil
	end
	function m.demarrer()
		w.fait(function()
			m.geste.start()
		end)
		w.avance(0.2)
	end
	-- Rien ne reste : ni scène, ni objet, ni pose.
	function m.libre(quoi)
		assert(#w.errors == 0, w.errors[1])
		assert(m.geste.actuel() == nil, quoi .. " : le geste continue")
		assert(m.tenus() == 0, quoi .. " : un outil reste")
		assert(m.anim.current(m.corps) == nil, quoi .. " : la pose reste")
	end
	return m
end

local function visible(outil)
	return outil.PrimaryPart.Transparency < 1
end

return function()
	describe("Gestes de la vie : sur le personnage", function()
		it("sans démarrage, rien ne bouge", function()
			local m = monter()
			expect(m.geste.jouer("miner")).to.equal(false)
			m.libre("éteint")
		end)

		it("récolte : un seul outil, celui du serveur revient, la durée est remplie", function()
			local m = monter()
			m.demarrer()
			local outil = m.outilServeur("pioche")
			expect(m.geste.jouer("miner", { duree = 2.2 })).to.equal(true)
			m.w.avance(0.1)
			expect(m.tenus()).to.equal(1)
			expect(visible(outil)).to.equal(false)
			m.w.avance(1.7)
			expect(m.geste.actuel()).to.equal("miner")
			m.w.avance(1.5)
			m.libre("fin")
			expect(visible(outil)).to.equal(true)
		end)

		it("coup, chute, marche, siège et mort rendent tout", function()
			local coupures = {
				coup = function(m)
					m.w.humanoid.Health = 60
					m.w.fire(m.w.humanoid, "HealthChanged", 60)
				end,
				chute = function(m)
					m.etat = "Freefall"
				end,
				marche = function(m)
					m.w.humanoid.MoveDirection = m.w.env.Vector3.new(0, 0, -1)
				end,
				siege = function(m)
					m.w.humanoid.Sit = true
				end,
				mort = function(m)
					m.w.humanoid.Health = 0
					m.etat = "Dead"
				end,
				annule = function(m)
					m.geste.finir()
				end,
			}
			for nom, couper in coupures do
				local m = monter()
				m.demarrer()
				local outil = m.outilServeur("hache")
				assert(m.geste.jouer("couper"), nom)
				m.w.avance(0.8)
				assert(not visible(outil) and m.tenus() == 1, nom .. " : outil")
				couper(m)
				m.w.avance(1)
				m.libre(nom)
				assert(visible(outil), nom .. " : l'outil du serveur reste caché")
			end
		end)

		it("pêche : le lancer devient l'attente, avec une seule canne", function()
			local m = monter()
			m.demarrer()
			local canne = m.outilServeur("canne")
			m.geste.jouer("pecher_lancer")
			m.w.avance(1)
			expect(m.geste.actuel()).to.equal("pecher_lancer")
			m.w.avance(1)
			expect(m.geste.actuel()).to.equal("pecher_attendre")
			expect(m.tenus()).to.equal(1)
			expect(visible(canne)).to.equal(false)
			m.geste.jouer("pecher_ferrer")
			m.w.avance(1)
			expect(m.geste.actuel()).to.equal("pecher_tirer")
			-- Le serveur retire sa canne à la prise, pendant que la scène joue encore.
			canne:Destroy()
			m.geste.jouer("pecher_prise")
			m.w.avance(3.2)
			m.libre("prise")
		end)

		it("pêche : le vrai écran fait suivre le corps, et le fermer le libère", function()
			local m = monter()
			local w = m.w
			m.demarrer()
			local recolte = w.module("src/client/controllers/RecolteController.lua")
			w.fait(function()
				recolte.start()
				recolte.openFishing()
			end)
			w.avance(0.2)
			local function etat(phase, geste)
				w.envoie("PecheEtat", { phase = phase, tension = 0.4, fatigue = 0.8 })
				w.avance(0.1)
				assert(m.geste.actuel() == geste, `{phase} : {m.geste.actuel()}`)
			end
			etat("attente", "pecher_lancer")
			w.avance(1.7)
			etat("touche", "pecher_attendre")
			etat("combat", "pecher_ferrer")
			w.avance(0.8)
			etat("combat", "pecher_tirer")
			etat("casse", nil)
			w.avance(0.5)
			m.libre("ligne cassée")
			etat("attente", "pecher_lancer")
			w.fait(function()
				for _, item in w.playerGui:FindFirstChild("Recolte"):GetDescendants() do
					if item:IsA("TextButton") and item.Text == "x" then
						w.fire(item, "Activated")
					end
				end
			end)
			w.avance(0.5)
			m.libre("fermeture")
		end)
	end)

	describe("Gestes de la vie : assis", function()
		it("sur un siège, seul le haut du corps joue ; debout, ce geste s'arrête", function()
			local AnimVie = (require :: any)("../src/shared/logic/AnimVie")
			local clip = AnimVie.clipAssis("cuisine_manger")
			for _, def in { clip.entree, clip.boucle, clip.sortie, clip.courte } do
				for _, key in def.keyposes do
					expect(key.joints.RightHip).to.equal(nil)
					expect(key.joints.RightShoulder ~= nil).to.equal(true)
				end
			end
			local m = monter()
			m.demarrer()
			m.w.humanoid.Sit = true
			expect(m.geste.jouer("miner")).to.equal(false)
			m.libre("miner assis")
		end)
	end)
end
