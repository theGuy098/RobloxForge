--!nocheck
-- La scène conduite chez le joueur (logic/OuvertureScene), face au VRAI suivi serveur (OuvertureSession) : toute la
-- séquence, puis chaque sortie anticipée. Partout : la main est rendue une fois, et le serveur libère le joueur.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Scene = Loader.load("logic", "OuvertureScene")
local Session = Loader.load("logic", "OuvertureSession")
local Data = Loader.load("data", "OuvertureData")

local PAS = 0.2

-- Un faux client et son serveur. options : rejouee, muet (le serveur ne répond pas), vue, panne (nom d'une fonction
-- de l'hôte), panneEffet (nom d'un effet), inerte (le joueur ne touche à rien), sansRuban.
local function monter(options)
	local m = { temps = {}, envois = {}, restitutions = 0, avertissements = {}, profil = {} }
	local horloge = 0
	local session = Session.nouvelle(0, 1, options.rejouee)
	local attente = {}
	local scene

	local function panne(nom)
		if options.panne == nom then
			error("panne " .. nom, 0)
		end
	end
	local hote = {}
	function hote.envoyer(message, valeur)
		table.insert(m.envois, message .. (if valeur then ":" .. valeur else ""))
		if options.muet and message == "pret" then
			return
		end
		if options.vue then
			table.insert(attente, { vue = true })
			return
		end
		local effets, refus = Session.recevoir(session, message, valeur, horloge)
		assert(refus == nil, `{message} refusé : {refus}`)
		for _, effet in effets do
			if effet.genre == "partir" then
				table.insert(attente, { rejouee = session.rejouee })
			elseif effet.genre == "terminer" and not session.rejouee then
				m.profil.ruban = session.ruban
			elseif effet.genre == "liberer" then
				m.libre = true
			end
		end
	end
	function hote.avertir(message)
		table.insert(m.avertissements, message)
	end
	function hote.calme()
		return false
	end
	function hote.ouvrir()
		panne("ouvrir")
	end
	local ici = nil
	function hote.entree()
		panne("entree")
		local temps = ici
		local agit = not options.inerte
			and temps ~= nil
			and temps.but ~= nil
			and scene.etat.t >= temps.duree - (temps.suite or 0)
		return {
			pret = true,
			proche = function()
				return agit
			end,
			touche = agit,
			frappe = agit,
			tient = not options.inerte
				and temps ~= nil
				and temps.but ~= nil
				and temps.but.genre == "tenir",
		}
	end
	function hote.rubans(ids, choisir)
		panne("rubans")
		if not options.sansRuban then
			choisir(ids[2])
		end
	end
	function hote.image()
		panne("image")
	end
	function hote.temps(temps)
		ici = temps
		table.insert(m.temps, temps.id)
	end
	function hote.repere(repere)
		if options.panneEffet == "*" or (repere.effet and repere.effet == options.panneEffet) then
			error("effet cassé", 0)
		end
	end
	function hote.reussi() end
	function hote.restaurer()
		m.restitutions += 1
		panne("restaurer")
	end

	scene = Scene.nouvelle(hote)
	m.scene, m.session = scene, session
	-- Avance jusqu'à la fin de la scène, ou jusqu'à `jusqua` secondes, ou jusqu'au temps fort `a`.
	function m.jouer(jusqua, a)
		scene.demarrer()
		local limite = horloge + (jusqua or 1500)
		while
			scene.phase ~= "finie"
			and horloge < limite
			and (a == nil or m.temps[#m.temps] ~= a)
		do
			local recu = table.remove(attente, 1)
			if recu then
				scene.recevoir(recu)
			end
			scene.avancer(PAS)
			horloge += PAS
		end
		m.duree = horloge
		return m
	end
	return m
end

local function envois(m)
	return table.concat(m.envois, " ")
end

return function()
	local function rendu(m, issue)
		expect(m.scene.phase).to.equal("finie")
		expect(m.scene.issue).to.equal(issue)
		expect(m.restitutions).to.equal(1)
	end

	describe("OuvertureScene : toute la séquence", function()
		it(
			"déroule les seize temps forts, écrit le ruban et rend la main une seule fois",
			function()
				local m = monter({}).jouer()
				rendu(m, "fin")
				expect(#m.temps).to.equal(#Data.temps)
				for index, temps in Data.temps do
					expect(m.temps[index]).to.equal(temps.id)
				end
				expect(envois(m)).to.equal("pret ruban:ami rejoindre:devant_forge fin")
				expect(m.profil.ruban).to.equal("ami")
				expect(m.libre).to.equal(true)
				expect(m.session.phase).to.equal("finie")
				m.scene.avancer(PAS)
				m.scene.abandonner("trop tard")
				expect(m.restitutions).to.equal(1)
			end
		)

		it("amène le joueur qui ne touche à rien, et finit quand même", function()
			local m = monter({ inerte = true }).jouer()
			rendu(m, "fin")
			expect(envois(m)).to.equal(
				"pret rejoindre:devant_forge ruban:ami rejoindre:etal rejoindre:devant_forge fin"
			)
		end)
	end)

	describe("OuvertureScene : sorties anticipées", function()
		it("passer : seulement une scène rejouée, sans rien écrire", function()
			local m = monter({}).jouer(20)
			m.scene.passer()
			expect(m.scene.phase).to.equal("jeu")
			m = monter({ rejouee = true }).jouer(20)
			m.scene.passer()
			rendu(m, "passe")
			expect(m.session.phase).to.equal("finie")
			expect(m.libre).to.equal(true)
			expect(m.profil.ruban).to.equal(nil)
		end)

		it("déjà vue : rien ne s'ouvre, rien à rendre", function()
			local m = monter({ vue = true }).jouer(20)
			expect(m.scene.phase).to.equal("finie")
			expect(m.scene.issue).to.equal("vue")
			expect(m.restitutions).to.equal(0)
		end)

		it("serveur muet : redemande, puis abandonne et se fait libérer", function()
			local m = monter({ muet = true }).jouer()
			expect(m.scene.issue).to.equal("le serveur ne répond pas")
			expect(m.restitutions).to.equal(0)
			expect(#m.envois).to.equal(Data.serveur.relances + 2)
			expect(m.envois[#m.envois]).to.equal("echec")
			expect(m.libre).to.equal(true)
		end)

		it("étape essentielle en panne : abandon, main rendue, joueur libéré", function()
			for _, nom in { "ouvrir", "entree", "rubans", "image" } do
				local m = monter({ panne = nom }).jouer()
				expect(m.scene.phase).to.equal("finie")
				expect(string.find(m.scene.issue, "panne " .. nom, 1, true) ~= nil).to.equal(true)
				expect(m.restitutions).to.equal(1)
				expect(m.envois[#m.envois]).to.equal("echec")
				expect(m.libre).to.equal(true)
				expect(m.profil.ruban).to.equal(nil)
			end
		end)

		it("un effet en panne : la scène continue jusqu'au bout", function()
			local m = monter({ panneEffet = "chute" }).jouer()
			rendu(m, "fin")
			expect(#m.avertissements).to.equal(1)
		end)

		it("trop d'effets en panne : abandon", function()
			local m = monter({ panneEffet = "*" }).jouer()
			rendu(m, "trop d'effets en panne")
			expect(m.libre).to.equal(true)
		end)

		it("ruban jamais choisi : abandon après la durée maximale", function()
			local m = monter({ sansRuban = true }).jouer()
			rendu(m, "scène trop longue")
			expect(math.abs(m.duree - Data.client.dureeMax) < 2).to.equal(true)
			expect(m.libre).to.equal(true)
		end)

		it("arrêt demandé en plein film, même si la restitution échoue", function()
			local m = monter({ panne = "restaurer" }).jouer(nil, "fente")
			m.scene.abandonner("arrêt")
			rendu(m, "arrêt")
			expect(m.libre).to.equal(true)
		end)

		it(
			"après un abandon, ignore une réponse en retard mais accepte une scène rejouée",
			function()
				local m = monter({}).jouer(20)
				m.scene.abandonner("arrêt")
				m.scene.recevoir({ rejouee = false })
				expect(m.scene.phase).to.equal("finie")
				m.scene.recevoir({ rejouee = true })
				expect(m.scene.phase).to.equal("jeu")
			end
		)

		it("version calme : se change pendant le noir seulement", function()
			local m = monter({}).jouer(3)
			expect(m.scene.basculerCalme()).to.equal(true)
			expect(m.scene.etat.calme).to.equal(true)
			m.jouer(30)
			expect(m.scene.basculerCalme()).to.equal(nil)
			m.jouer()
			rendu(m, "fin")
		end)
	end)
end
