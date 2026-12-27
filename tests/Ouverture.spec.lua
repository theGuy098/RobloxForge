--!nocheck
-- L'ouverture, jouée seconde par seconde : durées, ordre, coupures, un à huit joueurs, version calme, textes, secret.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Ouverture = Loader.load("logic", "Ouverture")
local CameraPath = Loader.load("logic", "CameraPath")
local CarteRelief = Loader.load("logic", "CarteRelief")
local Data = Loader.load("data", "OuvertureData")
local Carte = Loader.load("data", "carte")
local AudioEventsData = Loader.load("data", "AudioEventsData")
local Textes
if game ~= nil then
	Textes = require(game:GetService("ReplicatedStorage").Shared.data.textes.Ouverture)
else
	Textes = require("../src/shared/data/textes/Ouverture")
end

local PAS = 1 / 30

-- Joueur simulé. `vitesse` : 1 joue au rythme prévu, plus grand : traîne ; `rien` : ne touche à rien.
local function jouer(options)
	local etat = Ouverture.nouveau(options.calme)
	local journal, ordre, heures = {}, {}, {}
	local horloge, plusLong = 0, 0
	local jusqua = options.jusqua or 1200
	while not etat.fini and horloge < jusqua do
		local temps = Ouverture.temps(etat)
		local but = temps and temps.but
		local pret = horloge > (options.charge or 0)
		local moment = temps ~= nil
			and etat.t >= (temps.duree - (temps.suite or 0)) * (options.part or 1)
		local agit = but ~= nil and not options.rien and moment
		local entree = {
			pret = pret,
			proche = function()
				return agit
			end,
			touche = agit,
			tient = but ~= nil
				and not options.rien
				and etat.t
					>= (temps.duree - (temps.suite or 0) - (but.secondes or 0)) * (options.part or 1),
			frappe = agit,
			choix = if but
					and but.genre == "choisir"
					and (agit or options.ruban)
				then "ami"
				else nil,
		}
		local dt = PAS
		if options.gel and math.floor(horloge) % 20 == 7 then
			dt = 4 -- téléphone qui se fige
		end
		for _, fait in Ouverture.avancer(etat, dt, entree) do
			table.insert(journal, { t = horloge, fait = fait })
			if fait.genre == "temps" then
				table.insert(ordre, fait.temps.id)
				heures[fait.temps.id] = etat.total
			end
		end
		horloge += PAS
		plusLong = math.max(plusLong, etat.t)
	end
	return { etat = etat, journal = journal, ordre = ordre, debut = heures, duree = etat.total }
end

return function()
	local lecteur = CarteRelief.new(Carte)
	local lieux = Ouverture.lieux(function()
		return nil
	end, lecteur.height)

	describe("Ouverture : données", function()
		it("n'a aucun défaut d'écriture, sur le vrai relief", function()
			local problemes = Ouverture.problemes(lieux)
			assert(#problemes == 0, table.concat(problemes, "\n"))
		end)

		it("pose ses lieux au village, au sec, à portée de marche", function()
			for id, lieu in lieux do
				local _, eau = lecteur.sample(lieu.x, lieu.z)
				assert(eau == nil, id .. " est dans l'eau")
				local loin = math.sqrt((lieu.x + 250) ^ 2 + (lieu.z - 7150) ^ 2)
				assert(loin < 400, id .. " est trop loin : " .. loin)
			end
			-- Un bâtiment déplacé emporte ses points.
			local bouges = Ouverture.lieux(function(modele)
				return if modele == "forge_haldren" then { x = 100, z = 7000, lacet = 90 } else nil
			end, function()
				return 10
			end)
			expect(math.abs(bouges.devant_forge.x - 123) < 0.01).to.equal(true)
			expect(math.abs(bouges.devant_forge.z - 6991) < 0.01).to.equal(true)
			expect(bouges.devant_forge.y).to.equal(10)
		end)

		it("garde la caméra au-dessus du sol, sans saut hors coupure, calme comme vive", function()
			for _, temps in Data.temps do
				if temps.camera == nil then
					continue
				end
				for _, calme in { false, true } do
					local chemin = Ouverture.trajectoire(temps, lieux, calme, lecteur.height)
					expect(CameraPath.duration(chemin)).to.equal(temps.duree)
					local avant
					for t = 0, temps.duree, 0.1 do
						local image = CameraPath.sample(chemin, t)
						local sol = lecteur.height(image.pos.x, image.pos.z)
						assert(
							image.pos.y > sol + 1.5,
							`{temps.id} à {t} s : caméra à {image.pos.y - sol} du sol`
						)
						if calme and avant then
							local pas = math.abs(image.pos.x - avant.pos.x)
								+ math.abs(image.look.y - avant.look.y)
							-- Une image fixe, ou une vraie coupure : jamais un glissement.
							assert(
								pas < 1e-6 or pas > 1,
								`{temps.id} à {t} s : glisse en version calme`
							)
						end
						avant = image
					end
				end
			end
		end)

		it(
			"a tous ses textes, courts, dans les deux langues, et tous ses sons déclarés",
			function()
				local function lire(cle)
					assert(
						Textes.fr[cle] ~= nil and Textes.en[cle] ~= nil,
						"texte absent : " .. cle
					)
					assert(utf8.len(Textes.fr[cle]) <= 160 and utf8.len(Textes.en[cle]) <= 160, cle)
				end
				for _, temps in Data.temps do
					for _, repere in temps.reperes do
						if repere.texte then
							lire(repere.texte)
						end
						if repere.qui then
							lire(repere.qui)
						end
						if repere.son then
							expect(string.sub(repere.son, 1, 10)).to.equal("ouverture.")
						end
					end
				end
				for _, geste in Data.gestes do
					lire(geste.texte)
				end
				for _, ruban in Data.rubans do
					lire("ouv_ruban_" .. ruban)
				end
				expect(AudioEventsData.events["ouverture.craquement"]).to.be.ok()
			end
		)

		it("ne dévoile rien : ni nom interdit, ni auteur de la phrase dorée", function()
			local interdits = {
				"ysaline",
				"séverin",
				"severin",
				"apais",
				"sceau",
				"seal",
				"sorel",
				"primat",
				"voix",
				"voice",
				"cathédrale",
			}
			local function lire(valeur, chemin)
				if type(valeur) == "table" then
					for cle, contenu in valeur do
						lire(cle, chemin)
						lire(contenu, chemin .. "." .. tostring(cle))
					end
				elseif type(valeur) == "string" then
					local texte = string.lower(valeur)
					for _, mot in interdits do
						assert(
							string.find(texte, mot, 1, true) == nil,
							chemin .. " contient « " .. mot .. " »"
						)
					end
				end
			end
			lire(Data, "OuvertureData")
			lire(Textes, "textes")
		end)
	end)

	describe("Ouverture : déroulé", function()
		it("dure 4 minutes et demie au rythme prévu, chaque temps fort à son heure", function()
			local partie = jouer({})
			local prevu, cumul = {}, 0
			for _, temps in Data.temps do
				prevu[temps.id] = cumul
				cumul += temps.duree
			end
			expect(cumul).to.equal(Data.dureePrevue)
			expect(partie.etat.fini).to.equal(true)
			for index, temps in Data.temps do
				expect(partie.ordre[index]).to.equal(temps.id)
				local ecart = math.abs(partie.debut[temps.id] - prevu[temps.id])
				assert(
					ecart < 2.5,
					`{temps.id} : {partie.debut[temps.id]} au lieu de {prevu[temps.id]}`
				)
			end
			-- Heures du plan directeur (§4).
			for id, seconde in
				{
					fete = 10,
					lanterne = 40,
					ruban = 60,
					lacher = 80,
					fente = 105,
					pluie = 120,
					etal = 150,
					ombre = 170,
					arret = 185,
					paume = 200,
					frappe = 210,
					rejet = 220,
					compte = 230,
					titre = 245,
					matin = 255,
				}
			do
				expect(prevu[id]).to.equal(seconde)
			end
			expect(partie.etat.choix).to.equal("ami")
		end)

		it(
			"joue chaque repère une seule fois, dans l'ordre, même si le téléphone se fige",
			function()
				for _, options in { {}, { gel = true }, { part = 0 }, { part = 0.4 } } do
					local partie = jouer(options)
					expect(partie.etat.fini).to.equal(true)
					local joues, dernier = {}, {}
					for _, ligne in partie.journal do
						local repere = ligne.fait.repere
						if repere then
							assert(
								joues[repere] == nil,
								"repère joué deux fois dans " .. ligne.fait.temps.id
							)
							joues[repere] = true
							if not repere.apres and dernier[ligne.fait.temps] then
								-- Deux repères d'un même temps fort gardent leur ordre d'écriture à une image près.
								expect(repere.at >= dernier[ligne.fait.temps] - 0.26).to.equal(true)
							end
							dernier[ligne.fait.temps] = if repere.apres then nil else repere.at
						end
					end
					for _, temps in Data.temps do
						for _, repere in temps.reperes do
							local obligatoire = repere.heure ~= nil
								or repere.apres
								or (repere.effet ~= nil and repere.effet ~= "eclat_devant")
							if obligatoire and not repere.calme then
								assert(
									joues[repere],
									`{temps.id} : {repere.effet or repere.heure or repere.son} jamais joué`
								)
							end
						end
					end
				end
			end
		)

		it(
			"ne bloque jamais un joueur qui ne touche à rien, sauf pour choisir son ruban",
			function()
				local sansRuban = jouer({ rien = true, jusqua = 600 })
				expect(sansRuban.etat.fini).to.equal(false)
				expect(sansRuban.ordre[#sansRuban.ordre]).to.equal("ruban")
				local partie = jouer({ rien = true, ruban = true })
				expect(partie.etat.fini).to.equal(true)
				assert(partie.duree < 480, "trop long : " .. partie.duree)
				local aides = 0
				for _, ligne in partie.journal do
					aides += if ligne.fait.genre == "aide" then 1 else 0
				end
				expect(aides).to.equal(8)
			end
		)

		it("laisse le temps de vivre la scène même au joueur le plus rapide", function()
			local partie = jouer({ part = 0 })
			assert(partie.duree >= Data.serveur.finMin, "trop court : " .. partie.duree)
			expect(partie.duree < Data.dureePrevue).to.equal(true)
		end)

		it("garde l'écran couvert pendant le chargement, sans attendre sans fin", function()
			expect(math.abs(jouer({ charge = 16 }).debut.fete - 16) < 0.5).to.equal(true)
			local jamais = jouer({ charge = 1e9 })
			expect(math.abs(jamais.debut.fete - 25) < 0.5).to.equal(true)
			expect(jamais.etat.fini).to.equal(true)
		end)

		it("en version calme : même histoire, même durée, ni secousse ni éclair", function()
			local vive, calme = jouer({}), jouer({ calme = true })
			expect(math.abs(vive.duree - calme.duree) < 0.01).to.equal(true)
			expect(table.concat(calme.ordre)).to.equal(table.concat(vive.ordre))
			local textes = { 0, 0 }
			for index, partie in { vive, calme } do
				for _, ligne in partie.journal do
					local repere = ligne.fait.repere
					textes[index] += if repere and repere.texte then 1 else 0
					if index == 2 and repere then
						expect(repere.effet ~= "secousse" and repere.effet ~= "eclair_or").to.equal(
							true
						)
					end
				end
			end
			expect(textes[1]).to.equal(textes[2])
		end)

		it("reprend au début après une coupure à n'importe quelle seconde", function()
			for seconde = 0, 270 do
				local coupee = jouer({ jusqua = seconde })
				expect(coupee.etat.fini).to.equal(false)
				-- Rien ne survit à la coupure : l'état est neuf, le ruban n'était pas encore écrit.
				if seconde % 55 == 0 then
					local reprise = jouer({})
					expect(reprise.ordre[1]).to.equal("noir")
					expect(reprise.etat.fini).to.equal(true)
				end
			end
		end)

		it("ne se passe que si elle a déjà été vue", function()
			local etat = Ouverture.nouveau(false)
			Ouverture.avancer(etat, PAS, {})
			expect(#Ouverture.passer(etat, false)).to.equal(0)
			expect(etat.fini).to.equal(false)
			local faits = Ouverture.passer(etat, true)
			expect(faits[1].genre).to.equal("fin")
			expect(faits[1].passe).to.equal(true)
			expect(#Ouverture.avancer(etat, PAS, {})).to.equal(0)
		end)

		it("fait retomber un appui relâché", function()
			local etat = Ouverture.nouveau(false)
			while Ouverture.temps(etat) == nil or Ouverture.temps(etat).id ~= "etal" do
				Ouverture.avancer(etat, PAS, {
					pret = true,
					proche = function()
						return true
					end,
					touche = true,
					choix = "animal",
				})
			end
			for _ = 1, 30 do
				Ouverture.avancer(etat, PAS, { tient = true })
			end
			local haut = Ouverture.avancement(etat)
			for _ = 1, 10 do
				Ouverture.avancer(etat, PAS, {})
			end
			expect(haut > 0.4).to.equal(true)
			expect(Ouverture.avancement(etat) < haut).to.equal(true)
		end)

		it("compte les marqués dans les deux langues, et se tait quand il ne sait pas", function()
			local total, rang = Ouverture.compte(12408, "fr")
			expect(total).to.equal("12\u{00A0}408")
			expect(rang).to.equal("12\u{00A0}409e")
			total, rang = Ouverture.compte(12408, "en")
			expect(total).to.equal("12,408")
			expect(rang).to.equal("12,409th")
			for n, attendu in
				{ [20] = "21st", [21] = "22nd", [22] = "23rd", [110] = "111th", [111] = "112th" }
			do
				local _, texte = Ouverture.compte(n, "en")
				expect(texte).to.equal(attendu)
			end
			for _, inconnu in { false, 0, 1, 0 / 0, "12" } do
				expect((Ouverture.compte(inconnu, "fr"))).to.equal(nil)
			end
		end)
	end)

	describe("Ouverture : plusieurs joueurs", function()
		it("fait partir huit joueurs sans qu'ils se gênent", function()
			expect(#Data.departs).to.equal(8)
			for i, a in Data.departs do
				local h, eau = lecteur.sample(-250 + a[1], 7150 + a[2])
				expect(eau).to.equal(nil)
				assert(
					math.abs(h - lieux.arrivee.y) < 8,
					`départ {i} trop haut ou trop bas : {h - lieux.arrivee.y}`
				)
				for j = i + 1, #Data.departs do
					local b = Data.departs[j]
					local ecart = math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2)
					assert(ecart >= 5.5, `départs {i} et {j} à {ecart} studs`)
				end
			end
		end)

		it(
			"mène un à huit joueurs décalés, chacun à son rythme, sans rien partager",
			function()
				for joueurs = 1, 8 do
					local etats = {}
					for i = 1, joueurs do
						etats[i] =
							{ etat = Ouverture.nouveau(i % 3 == 0), entree = i * 3.7, fin = nil }
					end
					for image = 0, 700 * 10 do
						local horloge = image / 10
						for i, joueur in etats do
							if horloge >= joueur.entree and not joueur.etat.fini then
								local agit = joueur.etat.t > 4 + i
								Ouverture.avancer(joueur.etat, 0.1, {
									pret = true,
									proche = function()
										return agit
									end,
									touche = agit,
									tient = agit,
									frappe = agit,
									choix = if agit then Data.rubans[i % 4 + 1] else nil,
								})
								if joueur.etat.fini then
									joueur.fin = horloge
								end
							end
						end
					end
					for i, joueur in etats do
						expect(joueur.etat.fini).to.equal(true)
						expect(joueur.etat.choix).to.equal(Data.rubans[i % 4 + 1])
					end
				end
			end
		)
	end)
end
