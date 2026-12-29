--!nocheck
-- Terrain écrit autour des joueurs : quels morceaux, dans quel ordre, et des voxels qui se raccordent.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local CarteRelief = Loader.load("logic", "CarteRelief")
local CarteSols = Loader.load("logic", "CarteSols")
local Carte = Loader.load("data", "carte")
local Data = Loader.load("data", "TerrainContinentData")
local File = Loader.load("logic", "TerrainContinentFile")
local Morceau = Loader.load("logic", "TerrainContinentMorceau")

return function()
	local reader = CarteRelief.new(Carte)
	local outils = {
		lecteur = reader,
		sols = CarteSols,
		matieres = setmetatable({}, {
			__index = function(_, nom)
				return nom
			end,
		}),
		air = "Air",
		voxel = Data.voxel,
		epaisseur = Data.epaisseur,
		vides = {},
	}
	local function batir(rect, vides)
		outils.vides = vides or {}
		local chantier = Morceau.ouvrir(outils, rect)
		local fini = false
		while not fini do
			fini = Morceau.avancer(chantier)
		end
		return chantier.resultat
	end
	-- Surface d'une colonne, relue dans les voxels : dernière case pleine, plus sa part.
	local function surface(r, a, b)
		for y = r.hauteur, 1, -1 do
			local plein = r.solides[a][y][b]
			if plein > 0 then
				return r.y0 + (y - 1 + plein) * 4
			end
		end
		return nil
	end

	describe("TerrainContinent", function()
		it("n'écrit jamais dans une zone sculptée, au voxel près", function()
			local file = File.new(Data)
			for _, zone in Data.sculptees do
				for _, x in { zone.x0 - 64, zone.x0 + 64, zone.x1 - 64, zone.x1 + 64 } do
					for _, z in { zone.z0 - 64, zone.z0 + 64, zone.z1 - 64, zone.z1 + 64 } do
						local i, k = File.indices(file, x, z)
						local aire = 0
						for _, r in File.parties(Data, i, k) do
							expect(r.x0 < r.x1 and r.z0 < r.z1).to.equal(true)
							expect(r.x0 % 4 == 0 and r.z1 % 4 == 0).to.equal(true)
							for _, autre in Data.sculptees do
								local dedans = r.x0 < autre.x1
									and r.x1 > autre.x0
									and r.z0 < autre.z1
									and r.z1 > autre.z0
								expect(dedans).to.equal(false)
							end
							aire += (r.x1 - r.x0) * (r.z1 - r.z0)
						end
						expect(aire <= Data.morceau ^ 2).to.equal(true)
					end
				end
			end
			-- Au cœur du Val d'Aube, rien n'est jamais demandé.
			local demandes = File.classer(file, { { x = -1000, z = 5000, vx = 0, vz = 0 } }, {}, 0)
			expect(#demandes).to.equal(0)
		end)

		it("laisse intact un sol posé par quelqu'un d'autre, même sans déclaration", function()
			local morceau = { { x0 = 0, x1 = 128, z0 = 0, z1 = 128 } }
			local vide, seul = File.libres(morceau, 16, function()
				return false
			end)
			expect(seul).to.equal(true)
			expect(vide).to.equal(morceau)
			expect(#File.libres(morceau, 16, function()
				return true
			end)).to.equal(0)
			-- Une ville s'arrête à x = 48 : seul le reste est à nous, sans recouvrement ni trou.
			local reste, tout = File.libres(morceau, 16, function(x)
				return x < 48
			end)
			expect(tout).to.equal(false)
			local aire = 0
			for _, r in reste do
				expect(r.x0 >= 48).to.equal(true)
				aire += (r.x1 - r.x0) * (r.z1 - r.z0)
			end
			expect(aire).to.equal(80 * 128)
		end)

		it("prépare une arrivée à l'autre bout du monde avant tout le reste", function()
			local file = File.new(Data)
			local depart, arrivee = { x = -27450, z = 1000 }, { x = 24700, z = -8250 }
			local joueur = { x = depart.x, z = depart.z, vx = 35, vz = 0 }
			local interet = { x = arrivee.x, z = arrivee.z, rayon = Data.passeurRayon }
			expect(File.pret(file, arrivee.x, arrivee.z, Data.passeurRayon)).to.equal(false)
			local ecrits = 0
			while not File.pret(file, arrivee.x, arrivee.z, Data.passeurRayon) do
				local d = File.classer(file, { joueur }, { interet }, 0)[1]
				-- Rien d'autre ne passe avant l'arrivée, et chaque écriture la rapproche.
				expect(
					math.abs(d.i * 128 - arrivee.x) < 600 and math.abs(d.k * 128 - arrivee.z) < 600
				).to.equal(true)
				File.poser(file, d.i, d.k, 0)
				ecrits += 1
				expect(ecrits <= 49).to.equal(true)
			end
			expect(File.pret(file, arrivee.x, arrivee.z, Data.passeurRayon)).to.equal(true)
			-- Tant que l'arrivée est attendue, elle ne peut pas être retirée.
			local partis = File.perimes(file, { joueur }, { interet }, Data.oubli * 3)
			expect(#partis).to.equal(0)
		end)

		it("garde un sol devant 1 à 10 cavaliers, au budget du service", function()
			local COUT = 0.035 -- secondes par morceau, large : la mesure de Studio est plus basse
			for _, nombre in { 1, 2, 5, 10 } do
				local file = File.new(Data)
				local joueurs = {}
				for j = 1, nombre do
					local angle = j / nombre * 2 * math.pi
					table.insert(joueurs, {
						x = math.cos(angle) * 17000,
						z = math.sin(angle) * 17000 - 3000,
						vx = -math.sin(angle) * 35,
						vz = math.cos(angle) * 35,
					})
				end
				local travail, manques = 0, 0
				for passage = 1, 240 do -- deux minutes, un passage par demi-seconde
					local t = passage * Data.replanifier
					local liste = File.classer(file, joueurs, {}, t)
					File.ajuster(file, #liste * COUT / (Data.budget * 60))
					travail += Data.budget * 60 * Data.replanifier
					for _, d in liste do
						if travail < COUT then
							break
						end
						travail -= COUT
						File.poser(file, d.i, d.k, t)
					end
					travail = math.min(travail, COUT)
					for _, joueur in joueurs do
						if t > 15 and not File.pret(file, joueur.x, joueur.z, Data.surete) then
							manques += 1
						end
						joueur.x += joueur.vx * Data.replanifier
						joueur.z += joueur.vz * Data.replanifier
					end
				end
				if manques > 0 then
					error(`{nombre} joueurs : {manques} fois sans sol à {Data.surete} studs`)
				end
			end
		end)

		it("écrit le sol nécessaire au cavalier avant tout paysage lointain", function()
			local file = File.new(Data)
			local x, z, v = 10000, -10000, Data.vitesseMonture
			local cavalier = { x = x, z = z, vx = v, vz = 0 }
			local voyage = { x = 0, z = -20000, rayon = 200 }
			local rang = 0 -- 1 voyage, 2 sol nécessaire, 3 lointain
			for _, d in File.classer(file, { cavalier }, { voyage }, 0) do
				local suivant = if d.k * 128 < -19000 then 1 elseif File.pressant(d) then 2 else 3
				expect(suivant >= rang).to.equal(true)
				rang = suivant
				if suivant < 3 then
					File.poser(file, d.i, d.k, 0)
				end
			end
			expect(rang).to.equal(3)
			-- Sans le lointain, le carré de sûreté est déjà complet, et le reste pendant toute la prévision.
			for t = 0, Data.prevision do
				expect(File.pret(file, x + v * t, z, Data.surete)).to.equal(true)
			end
			-- Une vitesse truquée ne rend pas pressant plus de sol qu'un galop.
			local truque = { x = x, z = z + 6400, vx = 1e5, vz = 0 }
			local presses = 0
			for _, d in File.classer(file, { truque }, {}, 0) do
				presses += if File.pressant(d) then 1 else 0
			end
			expect(presses > 0 and presses <= 25).to.equal(true)
		end)

		it("ne demande rien dans Port-de-Mareval, déjà posée", function()
			local file = File.new(Data)
			local x0, x1, z0, z1 = -29696, -25600, -1024, 2944
			local bords = { { x0, z0 }, { x1, z1 }, { (x0 + x1) / 2, (z0 + z1) / 2 } }
			for _, p in bords do
				for _, d in File.classer(file, { { x = p[1], z = p[2], vx = 0, vz = 0 } }, {}, 0) do
					for _, r in File.parties(Data, d.i, d.k) do
						local dedans = r.x0 < x1 and r.x1 > x0 and r.z0 < z1 and r.z1 > z0
						expect(dedans).to.equal(false)
					end
				end
			end
			expect(File.pret(file, -27462, 1111, Data.passeurRayon)).to.equal(true)
		end)

		it("respecte les couloirs déjà écrits le long des routes", function()
			local reglages = table.clone(Data)
			reglages.couloirs = "80,80,82;81,80,80"
			local file = File.new(reglages)
			expect(File.dispense(file, 80, 81)).to.equal(true)
			expect(File.dispense(file, 81, 81)).to.equal(false)
			for _, d in
				File.classer(file, { { x = 80 * 128, z = 81 * 128, vx = 0, vz = 0 } }, {}, 0)
			do
				expect(d.i == 80 and d.k >= 80 and d.k <= 82).to.equal(false)
			end
		end)

		it("sert le voyage d'abord, puis le sol devant le cavalier", function()
			local file = File.new(Data)
			local cavalier = { x = 10000, z = -10000, vx = 35, vz = 0 }
			local liste = File.classer(
				file,
				{ cavalier },
				{ { x = 0, z = -20000, rayon = 200 } },
				0
			)
			expect(liste[1].k * 128 < -19000).to.equal(true)
			local devant, derriere = 0, 0
			for _, d in liste do
				local dx = (d.i + 0.5) * 128 - cavalier.x
				if d.cout > 0 then
					devant = math.max(devant, dx)
					derriere = math.max(derriere, -dx)
				end
			end
			expect(devant > derriere + 200).to.equal(true)
		end)

		it("ne retire un morceau que loin de tous et oublié", function()
			local file = File.new(Data)
			File.poser(file, 0, -100, 0)
			File.poser(file, 100, -100, 0)
			local pres = { { x = 64, z = -100 * 128, vx = 0, vz = 0 } }
			expect(#File.perimes(file, pres, {}, Data.oubli - 1)).to.equal(0)
			local partis = File.perimes(file, pres, {}, Data.oubli + 1)
			expect(#partis).to.equal(1)
			expect(partis[1].i).to.equal(100)
			File.oter(file, 100, -100)
			expect(file.nombre).to.equal(1)
		end)

		it("refuse les positions impossibles sans jamais boucler", function()
			local file = File.new(Data)
			local nan, inf = 0 / 0, math.huge
			local clock = os.clock()
			for _, v in { nan, inf, -inf, 1e9, -1e9, 1e308 } do
				for _, p in { { v, 0 }, { 0, v }, { v, v } } do
					expect(File.plausible(Data, p[1], p[2])).to.equal(false)
					expect(File.pret(file, p[1], p[2], 8)).to.equal(false)
					expect(#File.classer(file, { { x = p[1], z = p[2], vx = 0, vz = 0 } }, {}, 0)).to.equal(
						0
					)
					local voyage = { { x = p[1], z = p[2], rayon = 320 } }
					expect(#File.classer(file, {}, voyage, 0)).to.equal(0)
				end
				-- Position honnête, vitesse ou rayon truqués.
				local truque = { { x = 10000, z = -10000, vx = v, vz = nan } }
				expect(#File.classer(file, truque, {}, 0) < 400).to.equal(true)
				File.pret(file, 10000, -10000, v)
				expect(#File.classer(file, {}, { { x = 10000, z = 0, rayon = v } }, 0) < 1200).to.equal(
					true
				)
			end
			expect(os.clock() - clock < 0.5).to.equal(true)
		end)

		it(
			"borne le travail quand des joueurs sautent d'un bord à l'autre à chaque passage",
			function()
				local file = File.new(Data)
				local pire, seul = 0, 0
				for passage = 1, 60 do
					local joueurs = {}
					for j = 1, 50 do
						local signe = if (passage + j) % 2 == 0 then 1 else -1
						table.insert(joueurs, {
							x = signe * (Data.bord - j * 137),
							z = -signe * (j * 1301 % Data.bord),
							vx = signe * 1e5,
							vz = 0,
						})
					end
					-- Le service classe un joueur à la fois, dans le budget de l'image : c'est ce pas qui doit être court.
					local clock = os.clock()
					File.classer(
						file,
						{ joueurs[passage % 50 + 1] },
						{},
						passage * Data.replanifier
					)
					seul += os.clock() - clock
					local liste = File.classer(file, joueurs, {}, passage * Data.replanifier)
					clock = os.clock()
					File.ajuster(file, #liste * 0.03 / (Data.budget * 60))
					-- Le service écrit au plus ce que son budget permet : le saut n'en ajoute pas.
					for rang = 1, math.min(8, #liste) do
						File.poser(file, liste[rang].i, liste[rang].k, passage * Data.replanifier)
					end
					File.perimes(file, joueurs, {}, passage * Data.replanifier)
					pire = math.max(pire, os.clock() - clock)
					expect(#liste <= 6000).to.equal(true)
				end
				expect(file.nombre <= 60 * 8).to.equal(true)
				expect(seul / 60 < Data.budget / 2).to.equal(true)
				expect(pire < Data.budget).to.equal(true)
			end
		)

		it("raccorde deux morceaux voisins à la même surface que la carte", function()
			local x0, z0 = -1024, -7040
			local a = batir({ x0 = x0, x1 = x0 + 128, z0 = z0, z1 = z0 + 128 })
			local b = batir({ x0 = x0 + 128, x1 = x0 + 256, z0 = z0, z1 = z0 + 128 })
			for ligne = 1, 32, 5 do
				local z = z0 + (ligne - 0.5) * 4
				local ya = surface(a, 32, ligne)
				local yb = surface(b, 1, ligne)
				local ha = reader.height(x0 + 126, z)
				local hb = reader.height(x0 + 130, z)
				-- Une case : la surface dessinée passe à deux studs près par l'occupation.
				expect(math.abs(ya - ha) <= 4).to.equal(true)
				expect(math.abs(yb - hb) <= 4).to.equal(true)
			end
			-- Tableaux complets et aux bonnes dimensions : WriteVoxelChannels refuse le reste.
			expect(#a.solides).to.equal(a.largeur)
			expect(#a.solides[1]).to.equal(a.hauteur)
			expect(#a.solides[1][1]).to.equal(a.profondeur)
			expect(#a.matieres[32][a.hauteur]).to.equal(a.profondeur)
		end)

		it("remplit la mer d'eau, sans trou", function()
			local r = batir({ x0 = 31744, x1 = 31872, z0 = 0, z1 = 128 })
			for a = 1, 32, 8 do
				for b = 1, 32, 8 do
					local eau = false
					for y = 1, r.hauteur do
						eau = eau or r.liquides[a][y][b] > 0
					end
					expect(eau).to.equal(true)
				end
			end
		end)

		it("creuse une grotte en gardant son plancher", function()
			local x, z = -1000, -7000
			local h = reader.height(x, z)
			local r = batir({ x0 = -1024, x1 = -896, z0 = -7040, z1 = -6912 }, {
				{ type = "sphere", x = x, y = h - 60, z = z, r = 20 },
			})
			local a, b = math.floor((x + 1024) / 4) + 1, math.floor((z + 7040) / 4) + 1
			local centre = math.floor((h - 60 - r.y0) / 4) + 1
			expect(r.solides[a][centre][b]).to.equal(0)
			expect(r.solides[a][centre - 7][b]).to.equal(1)
			expect(r.solides[a][centre + 8][b]).to.equal(1)
		end)
	end)

	describe("TerrainContinent : voyages et places partagées", function()
		it("ne donne qu'une place à un joueur qui enchaîne les voyages", function()
			local arrivees = {}
			for essai = 1, 100 do
				expect(File.reserver(arrivees, "a", essai * 500, 0, 320, 20, 3)).to.be.ok()
			end
			expect(#arrivees).to.equal(1)
			expect(arrivees[1].x).to.equal(50000)
			expect(File.reserver(arrivees, "b", 0, 0, 320, 20, 3)).to.be.ok()
			expect(File.reserver(arrivees, "c", 0, 0, 320, 20, 3)).to.be.ok()
			expect(File.reserver(arrivees, "d", 0, 0, 320, 20, 3)).never.to.be.ok()
			expect(#arrivees).to.equal(3)
		end)

		it("rend la place dès l'abandon, sans toucher à celles des autres", function()
			local arrivees = {}
			File.reserver(arrivees, "a", 0, 0, 320, 20, 2)
			File.reserver(arrivees, "b", 0, 0, 320, 20, 2)
			File.liberer(arrivees, "a")
			File.liberer(arrivees, "inconnu")
			expect(#arrivees).to.equal(1)
			expect(arrivees[1].qui).to.equal("b")
			expect(File.reserver(arrivees, "c", 0, 0, 320, 20, 2)).to.be.ok()
		end)

		it("garde un morceau sur deux au joueur présent qui manque de sol", function()
			local voyage, presse = { i = 0, k = 0, cout = -2 }, { i = 1, k = 0, cout = -1 }
			local lointain = { i = 2, k = 0, cout = 300 }
			local dernier, pris = false, 0
			for _ = 1, 10 do
				dernier = File.tourVoyage(voyage, presse, dernier)
				pris += if dernier then 1 else 0
			end
			expect(pris).to.equal(5)
			-- Le paysage lointain, lui, attend le voyageur.
			expect(File.tourVoyage(voyage, lointain, true)).to.equal(true)
			expect(File.tourVoyage(voyage, nil, true)).to.equal(true)
			expect(File.tourVoyage(nil, lointain, false)).to.equal(false)
		end)
	end)
end
