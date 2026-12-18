--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local MonsterModelLoader = Loader.load("logic", "MonsterModelLoader")
local MonsterModelIds = Loader.load("data", "MonsterModelIds").zones
local Bestiary = Loader.load("data", "Bestiary")

-- Identifiants de zone attendus : les 9 GLB envoyés (art/export/monstres_model_ids.json).
local ZONES_ATTENDUES = {
	"antique_couronne",
	"brume_noire",
	"cendres_vives",
	"champs_de_sel",
	"col_noir",
	"couronne_blanche",
	"rives",
	"sablerune",
	"sylve_grise",
}

-- Tous les monstres du Bestiaire (espèces et boss) : { id, region }.
local function monstresDuBestiaire()
	local liste = {}
	for _, zone in Bestiary.zones do
		for _, espece in zone.species do
			table.insert(liste, { id = espece.id, region = zone.region })
		end
		for _, boss in zone.bosses do
			table.insert(liste, { id = boss.id, region = zone.region })
		end
	end
	return liste
end

local function compte(liste)
	local n = 0
	for _ in liste do
		n += 1
	end
	return n
end

return function()
	describe("Chargement des modèles de monstres par zone", function()
		it("liste les 9 zones des GLB, triées", function()
			local zones = MonsterModelLoader.zones()
			expect(#zones).to.equal(#ZONES_ATTENDUES)
			for i, zone in ZONES_ATTENDUES do
				expect(zones[i]).to.equal(zone)
			end
		end)

		it(
			"donne à chaque zone le numéro d'asset de art/export/monstres_model_ids.json",
			function()
				expect(MonsterModelLoader.assetFor("rives")).to.equal(127009059202594)
				expect(MonsterModelLoader.assetFor("sylve_grise")).to.equal(90029064449054)
				for _, zone in MonsterModelLoader.zones() do
					local numero = MonsterModelLoader.assetFor(zone)
					expect(type(numero)).to.equal("number")
					expect(numero > 0).to.equal(true)
				end
			end
		)

		it("renvoie nil pour une zone sans GLB", function()
			expect(MonsterModelLoader.assetFor("zone_inconnue")).to.equal(nil)
			expect(MonsterModelLoader.expectedNames("zone_inconnue")).to.equal(nil)
		end)

		it("expectedNames donne les 33 nœuds de la zone rives, tous « Monstre_<id> »", function()
			local noms = MonsterModelLoader.expectedNames("rives")
			expect(#noms).to.equal(33)
			for _, nom in noms do
				expect(string.sub(nom, 1, 8)).to.equal("Monstre_")
			end
		end)

		it("expectedNames renvoie une copie : la modifier ne touche pas aux données", function()
			local noms = MonsterModelLoader.expectedNames("rives")
			noms[1] = "Monstre_effacé"
			expect(MonsterModelIds.rives.monsters[1] ~= "Monstre_effacé").to.equal(true)
		end)

		it("zoneOf trouve la zone d'une espèce et d'un boss du Bestiaire", function()
			expect(MonsterModelLoader.zoneOf("gelatin")).to.equal("rives")
			expect(MonsterModelLoader.zoneOf("vieux_crabe_roi")).to.equal("rives")
		end)

		it("zoneOf rend la zone de chaque monstre du Bestiaire", function()
			local liste = monstresDuBestiaire()
			expect(#liste).to.equal(297)
			for _, entree in liste do
				expect(MonsterModelLoader.zoneOf(entree.id)).to.equal(entree.region)
			end
		end)

		it("zoneOf ignore la casse et les espaces autour, et refuse l'inconnu", function()
			expect(MonsterModelLoader.zoneOf("  Gelatin ")).to.equal("rives")
			expect(MonsterModelLoader.zoneOf("monstre_gelatin")).to.equal("rives")
			expect(MonsterModelLoader.zoneOf("espece_inventee")).to.equal(nil)
			expect(MonsterModelLoader.zoneOf("")).to.equal(nil)
			expect(MonsterModelLoader.zoneOf("   ")).to.equal(nil)
		end)

		it(
			"findMonsterNode renvoie le nom attendu « Monstre_<id> » sans liste fournie",
			function()
				expect(MonsterModelLoader.findMonsterNode("rives", "gelatin")).to.equal(
					"Monstre_gelatin"
				)
				expect(MonsterModelLoader.findMonsterNode("rives", "Monstre_gelatin")).to.equal(
					"Monstre_gelatin"
				)
			end
		)

		it("findMonsterNode tolère le suffixe « .001 » ajouté par Studio", function()
			local presents = { "Monstre_gelatin.001", "Monstre_crabe_de_roche" }
			expect(MonsterModelLoader.findMonsterNode("rives", "gelatin", presents)).to.equal(
				"Monstre_gelatin.001"
			)
		end)

		it("findMonsterNode tolère le suffixe « _1 » ajouté par Blender", function()
			local presents = { "Monstre_gelatin_1" }
			expect(MonsterModelLoader.findMonsterNode("rives", "gelatin", presents)).to.equal(
				"Monstre_gelatin_1"
			)
		end)

		it("findMonsterNode ignore casse et espaces dans le nom présent", function()
			local presents = { "MONSTRE GELATIN" }
			expect(MonsterModelLoader.findMonsterNode("rives", "gelatin", presents)).to.equal(
				"MONSTRE GELATIN"
			)
		end)

		it(
			"findMonsterNode ne prend pas une pièce (« _corps ») pour le monstre entier",
			function()
				local presents = { "Monstre_gelatin_corps", "Monstre_gelatin_sombre" }
				expect(MonsterModelLoader.findMonsterNode("rives", "gelatin", presents)).to.equal(
					nil
				)
			end
		)

		it("findMonsterNode refuse un monstre d'une autre zone ou une zone inconnue", function()
			expect(MonsterModelLoader.findMonsterNode("sylve_grise", "gelatin")).to.equal(nil)
			expect(MonsterModelLoader.findMonsterNode("zone_inconnue", "gelatin")).to.equal(nil)
			expect(MonsterModelLoader.findMonsterNode("rives", "")).to.equal(nil)
		end)

		it("plan supprime les doublons et les zones sans GLB", function()
			local aCharger =
				MonsterModelLoader.plan({ "rives", "rives", "zone_inconnue", "sylve_grise" })
			expect(#aCharger).to.equal(2)
			expect(aCharger[1]).to.equal("rives")
			expect(aCharger[2]).to.equal("sylve_grise")
		end)

		it("plan charge d'abord les zones de plus bas niveau du Bestiaire", function()
			local aCharger = MonsterModelLoader.plan({ "sylve_grise", "antique_couronne", "rives" })
			expect(aCharger[1]).to.equal("rives")
			expect(aCharger[#aCharger]).to.equal("antique_couronne")
		end)

		it(
			"plan renvoie une liste vide sans zone valable, et ignore les valeurs non textuelles",
			function()
				expect(#MonsterModelLoader.plan({})).to.equal(0)
				expect(#MonsterModelLoader.plan({ "zone_inconnue" })).to.equal(0)
				local aCharger = MonsterModelLoader.plan({ 12, "rives" })
				expect(#aCharger).to.equal(1)
				expect(aCharger[1]).to.equal("rives")
			end
		)

		it("plan et findMonsterNode donnent toujours le même résultat", function()
			local premier = MonsterModelLoader.plan(MonsterModelLoader.zones())
			local second = MonsterModelLoader.plan(MonsterModelLoader.zones())
			expect(#premier).to.equal(#second)
			for i = 1, #premier do
				expect(premier[i]).to.equal(second[i])
			end
			expect(MonsterModelLoader.findMonsterNode("rives", "gelatin")).to.equal(
				MonsterModelLoader.findMonsterNode("rives", "gelatin")
			)
		end)

		it("validate ne trouve aucun problème sur les vraies données", function()
			local resultat = MonsterModelLoader.validate()
			expect(#resultat.problems).to.equal(0)
		end)

		it("validate accepte une liste de zones valable", function()
			local resultat = MonsterModelLoader.validate({ "rives", "sylve_grise" })
			expect(#resultat.problems).to.equal(0)
		end)

		it("validate signale une zone sans GLB", function()
			local resultat = MonsterModelLoader.validate({ "zone_inconnue" })
			expect(#resultat.problems).to.equal(1)
			expect(string.find(resultat.problems[1], "zone_inconnue", 1, true) ~= nil).to.equal(
				true
			)
		end)

		it("validate signale un monstre du Bestiaire absent de son GLB", function()
			local originaux = MonsterModelIds.rives.monsters
			local sansGelatin = {}
			for _, nom in originaux do
				if nom ~= "Monstre_gelatin" then
					table.insert(sansGelatin, nom)
				end
			end
			MonsterModelIds.rives.monsters = sansGelatin
			local resultat = MonsterModelLoader.validate({ "rives" })
			MonsterModelIds.rives.monsters = originaux
			expect(#resultat.problems).to.equal(1)
			expect(string.find(resultat.problems[1], "gelatin", 1, true) ~= nil).to.equal(true)
		end)

		it("validate signale un nœud du GLB qui n'est pas dans le Bestiaire", function()
			local originaux = MonsterModelIds.rives.monsters
			local avecInconnu = {}
			for _, nom in originaux do
				table.insert(avecInconnu, nom)
			end
			table.insert(avecInconnu, "Monstre_fantome_inconnu")
			MonsterModelIds.rives.monsters = avecInconnu
			local resultat = MonsterModelLoader.validate({ "rives" })
			MonsterModelIds.rives.monsters = originaux
			expect(#resultat.problems).to.equal(1)
			expect(string.find(resultat.problems[1], "fantome_inconnu", 1, true) ~= nil).to.equal(
				true
			)
		end)

		it("validate signale un numéro d'asset hors limites", function()
			local originial = MonsterModelIds.rives.assetId
			MonsterModelIds.rives.assetId = 0
			local resultat = MonsterModelLoader.validate({ "rives" })
			MonsterModelIds.rives.assetId = originial
			expect(#resultat.problems).to.equal(1)
			expect(string.find(resultat.problems[1], "hors limites", 1, true) ~= nil).to.equal(true)
		end)

		it("validate renvoie toujours une table problems, même vide", function()
			local resultat = MonsterModelLoader.validate({})
			expect(type(resultat.problems)).to.equal("table")
			expect(compte(resultat.problems)).to.equal(0)
		end)
	end)
end
