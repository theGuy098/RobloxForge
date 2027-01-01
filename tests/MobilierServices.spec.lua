--!nocheck
-- Meubles des services : recopie fidèle du manifeste, un meuble par repère, tourné vers sa ville, comptoir à droite
-- du coffre, passage de 4 studs, rien dans les bâtiments des plans.
local Loader = (require :: any)("./support/Loader")

return function()
	if game ~= nil then
		return
	end
	local fs = (require :: any)("@lune/fs")
	local serde = (require :: any)("@lune/serde")
	local function json(path)
		return serde.decode("json", fs.readFile(path))
	end

	local Data = Loader.load("data", "MobilierServicesData")
	local Logic = Loader.load("logic", "MobilierServices")
	local Services = Loader.load("data", "ServicesVilleData")
	local ServicesVille = Loader.load("logic", "ServicesVille")
	local CarteNoms = (require :: any)("../src/shared/data/carte/CarteNoms")

	local TOUS = { coffres = true, passeurs = true, crime = true, prison = true, guilde = true }

	-- Les repères tels que les services les posent : un stud au-dessus du sol, le guichet du marché à côté du coffre.
	local function reperes()
		local liste, coffres = {}, {}
		for _, r in ServicesVille.reperes(Services, TOUS) do
			table.insert(liste, { tag = r.tag, nom = r.nom, x = r.x, y = r.y + 1, z = r.z })
		end
		for id, ville in Services.villes do
			local at = ville.coffre
			local m = Services.marche
			coffres[id] = at
			table.insert(
				liste,
				{ tag = m.tag, nom = id, x = at[1] + m.dx, y = at[2] + 1, z = at[3] + m.dz }
			)
		end
		return liste, coffres
	end

	local function plan()
		local liste, coffres = reperes()
		return Logic.plan(Data, liste, CarteNoms.villes, coffres), liste
	end

	local function parSorte(poses, sorte, ville)
		for _, pose in poses do
			if pose.sorte == sorte and pose.ville == ville then
				return pose
			end
		end
		return nil
	end

	local function emprise(pose)
		return Logic.coins(Data.modeles[pose.modele].emplace, pose.x, pose.z, pose.lacet)
	end

	describe("Meubles des services", function()
		it("recopie le manifeste en axes Roblox", function()
			local manifeste = json("art/export/carte/mobilier_services/manifeste.json")
			local vus = 0
			for _, m in manifeste.modeles do
				local fiche = Data.modeles[m.nom]
				if fiche then
					vus += 1
					local a, b = m.emprise.min, m.emprise.max
					local attendu = { a[1], b[1], -b[2], -a[2] }
					for i, v in attendu do
						expect(math.abs(fiche.emplace[i] - v) < 0.01).to.equal(true)
					end
					expect(#fiche.boites).to.equal(#m.collisions)
					for i, c in m.collisions do
						local boite = fiche.boites[i]
						local voulu = {
							c.centre[1],
							c.centre[3],
							-c.centre[2],
							c.taille[1],
							c.taille[3],
							c.taille[2],
							c.rot_z,
						}
						for j, v in voulu do
							expect(math.abs(boite[j] - v) < 0.01).to.equal(true)
						end
					end
					expect(#(fiche.lumieres or {})).to.equal(#(m.lumieres or {}))
					for _, teinte in { "chaud", "froid" } do
						for piece, couleur in m.teintes[teinte] do
							for i = 1, 3 do
								expect(fiche.teintes[teinte][piece][i]).to.equal(couleur[i])
							end
						end
					end
				end
			end
			local total = 0
			for _ in Data.modeles do
				total += 1
			end
			expect(vus).to.equal(total)
		end)

		it("suit les étiquettes des repères de service", function()
			local modeles = {}
			for _, service in Data.services do
				expect(Data.modeles[service.modele]).to.be.ok()
				modeles[service.sorte] = service.tag
			end
			for sorte, def in Services.sortes do
				expect(modeles[sorte]).to.equal(def.tag)
			end
			expect(modeles.marche).to.equal(Services.marche.tag)
		end)

		it("donne un meuble à chaque repère, un stud plus bas", function()
			local poses, liste = plan()
			expect(#poses).to.equal(#liste)
			for _, pose in poses do
				local repere = liste[pose.repere]
				expect(pose.y).to.equal(repere.y - 1)
				if pose.sorte ~= "marche" then
					expect(pose.x).to.equal(repere.x)
					expect(pose.z).to.equal(repere.z)
				end
			end
		end)

		it("tourne l'avant vers la ville et la teinte selon la région", function()
			local poses = plan()
			for _, ville in CarteNoms.villes do
				local coffre = parSorte(poses, "coffre", ville.id)
				expect(coffre).to.be.ok()
				local ax, az = Logic.monde(coffre.x, coffre.z, coffre.lacet, 0, 5)
				local avant = (ax - ville.x) ^ 2 + (az - ville.z) ^ 2
				expect(avant < (coffre.x - ville.x) ^ 2 + (coffre.z - ville.z) ^ 2).to.equal(true)
			end
			expect(parSorte(poses, "coffre", "selvent").teinte).to.equal("chaud")
			expect(parSorte(poses, "coffre", "hautepine").teinte).to.equal("froid")
			expect(parSorte(poses, "coffre", "val_daube").teinte).to.equal("base")
			expect(parSorte(poses, "tableau", nil).teinte).to.equal("base")
		end)

		it("range le comptoir à droite du coffre, à dix studs au moins", function()
			local poses = plan()
			for _, ville in CarteNoms.villes do
				local coffre = parSorte(poses, "coffre", ville.id)
				local marche = parSorte(poses, "marche", ville.id)
				local c, s = math.cos(coffre.lacet), math.sin(coffre.lacet)
				local dx, dz = marche.x - coffre.x, marche.z - coffre.z
				local droite, devant = dx * c - dz * s, dx * s + dz * c
				expect(math.abs(devant) < 0.01).to.equal(true)
				expect(droite >= Data.ecartMarche).to.equal(true)
				expect(droite < 16).to.equal(true)
				expect(marche.lacet).to.equal(coffre.lacet)
			end
		end)

		it("laisse le passage entre tous les meubles", function()
			local poses = plan()
			for i = 1, #poses do
				for j = i + 1, #poses do
					local a, b = poses[i], poses[j]
					if (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2 < 60 ^ 2 then
						local d = Logic.distance(emprise(a), emprise(b))
						assert(
							d >= Data.passage,
							`{a.sorte} {a.ville} contre {b.sorte} {b.ville} : {d}`
						)
					end
				end
			end
		end)

		it("mesure la distance entre deux encombrements", function()
			local carre = { -1, 1, -1, 1 }
			local a = Logic.coins(carre, 0, 0, 0)
			expect(Logic.distance(a, Logic.coins(carre, 1, 0, 0))).to.equal(0)
			expect(math.abs(Logic.distance(a, Logic.coins(carre, 7, 0, 0)) - 5) < 1e-6).to.equal(
				true
			)
			local croix = Logic.coins({ -5, 5, -0.5, 0.5 }, 0, 0, math.pi / 2)
			expect(Logic.distance(Logic.coins({ -5, 5, -0.5, 0.5 }, 0, 0, 0), croix)).to.equal(0)
		end)

		it("ne pose pas d'enclume dans la forge du Val d'Aube", function()
			local liste = {
				{ tag = "Forge", nom = "a", x = -30, y = 70, z = 7008 },
				{ tag = "Forge", nom = "b", x = -2950, y = 75, z = 5050 },
			}
			local poses = Logic.plan(Data, liste, CarteNoms.villes, {})
			expect(#poses).to.equal(1)
			expect(poses[1].ville).to.equal("brechemoulin")
		end)

		it("reste hors des bâtiments des plans", function()
			local fautes = {}
			for _, pose in plan() do
				local id = pose.ville
				local chemin = id and `docs/plans_villes/{id}/plan.json`
				if chemin and id ~= "feuillancre" and fs.isFile(chemin) then
					local fichier = json(chemin)
					for _, lot in fichier.lots do
						local modele = fichier.modeles_a_faire[lot.nom]
						if modele then
							local a = math.rad(lot.lacet)
							local l, p = modele.largeur, modele.profondeur
							local bati = {}
							for _, c in { { -l, -p }, { l, -p }, { l, p }, { -l, p } } do
								local u, v = c[1] / 2, c[2] / 2
								table.insert(bati, {
									x = lot.x + u * math.cos(a) + v * math.sin(a),
									z = lot.z - u * math.sin(a) + v * math.cos(a),
								})
							end
							if Logic.distance(emprise(pose), bati) == 0 then
								table.insert(fautes, `{id} {pose.sorte} dans {lot.nom}`)
							end
						end
					end
				end
			end
			assert(#fautes == 0, table.concat(fautes, " ; "))
		end)
	end)
end
