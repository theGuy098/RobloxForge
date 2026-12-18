--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local MonsterModelLoader = Loader.load("logic", "MonsterModelLoader")

-- Espèces de référence : « gelatin » est une espèce de la zone rives, sans fichier découpé ;
-- « cerf_des_tombes » et « fennec_de_glace » partagent le fichier quadrupedes_01.glb (asset 109214055492039).
local ESPECE_ZONE = "gelatin"
local ESPECE_QUAD = "cerf_des_tombes"
local ESPECE_QUAD_2 = "fennec_de_glace"
local ASSET_FICHIER_1 = 109214055492039

return function()
	describe("Clés et demandes de modèles de monstres", function()
		it("cleZone renvoie la clé d'une zone avec GLB, nil sinon", function()
			expect(MonsterModelLoader.cleZone("rives")).to.equal("zone:rives")
			expect(MonsterModelLoader.cleZone("zone_inconnue")).to.equal(nil)
		end)

		it(
			"cleFichier garde les chiffres exacts d'un numéro d'asset, sans notation scientifique",
			function()
				expect(MonsterModelLoader.cleFichier(ASSET_FICHIER_1)).to.equal(
					"fichier:109214055492039"
				)
				expect(MonsterModelLoader.cleFichier(77823517278881)).to.equal(
					"fichier:77823517278881"
				)
			end
		)

		it("cleFichier distingue deux fichiers aux numéros voisins", function()
			expect(
				MonsterModelLoader.cleFichier(77823517278881)
					~= MonsterModelLoader.cleFichier(77823517278882)
			).to.equal(true)
		end)

		it("un joueur dans une zone demande le GLB de cette zone", function()
			local demandes = MonsterModelLoader.demandes({ zones = { rives = 2 }, especes = {} })
			expect(#demandes).to.equal(1)
			expect(demandes[1].cle).to.equal("zone:rives")
			expect(demandes[1].joueurs).to.equal(2)
			expect(demandes[1].genre).to.equal("zone")
			expect(demandes[1].ref).to.equal("rives")
		end)

		it("un monstre non quadrupède demande le GLB de sa zone", function()
			expect(MonsterModelLoader.quadrupedFor(ESPECE_ZONE)).to.equal(nil)
			local demandes =
				MonsterModelLoader.demandes({ zones = {}, especes = { [ESPECE_ZONE] = 1 } })
			expect(demandes[1].cle).to.equal("zone:rives")
			expect(demandes[1].genre).to.equal("zone")
		end)

		it(
			"un quadrupède demande le fichier découpé qui le contient, pas le GLB de zone",
			function()
				local demandes =
					MonsterModelLoader.demandes({ zones = {}, especes = { [ESPECE_QUAD] = 1 } })
				expect(#demandes).to.equal(1)
				expect(demandes[1].cle).to.equal(
					"fichier:" .. string.format("%.0f", ASSET_FICHIER_1)
				)
				expect(demandes[1].genre).to.equal("fichier")
				expect(demandes[1].ref).to.equal(ASSET_FICHIER_1)
			end
		)

		it(
			"deux espèces d'un même fichier additionnent leurs joueurs sur une seule demande",
			function()
				local demandes = MonsterModelLoader.demandes({
					zones = {},
					especes = { [ESPECE_QUAD] = 1, [ESPECE_QUAD_2] = 2 },
				})
				expect(#demandes).to.equal(1)
				expect(demandes[1].joueurs).to.equal(3)
			end
		)

		it(
			"zone et monstre de la même zone donnent deux clés distinctes quand le monstre est quadrupède",
			function()
				local demandes = MonsterModelLoader.demandes({
					zones = { rives = 1 },
					especes = { [ESPECE_QUAD] = 1 },
				})
				expect(#demandes).to.equal(2)
			end
		)

		it("un nombre non positif, NaN ou infini ne produit aucune demande", function()
			local demandes = MonsterModelLoader.demandes({
				zones = { rives = 0, champs_de_sel = -3, col_noir = 0 / 0 },
				especes = { [ESPECE_ZONE] = math.huge },
			})
			expect(#demandes).to.equal(0)
		end)

		it("une zone ou un monstre inconnu est ignoré", function()
			local demandes = MonsterModelLoader.demandes({
				zones = { zone_inventee = 2 },
				especes = { espece_inventee = 2 },
			})
			expect(#demandes).to.equal(0)
		end)

		it("renvoie la liste triée par clé, quel que soit l'ordre d'insertion", function()
			local demandes = MonsterModelLoader.demandes({
				zones = { sylve_grise = 1, antique_couronne = 1, brume_noire = 1 },
				especes = {},
			})
			expect(demandes[1].cle).to.equal("zone:antique_couronne")
			expect(demandes[2].cle).to.equal("zone:brume_noire")
			expect(demandes[3].cle).to.equal("zone:sylve_grise")
		end)

		it("ne modifie pas l'activité reçue", function()
			local activite = { zones = { rives = 1 }, especes = { [ESPECE_QUAD] = 1 } }
			MonsterModelLoader.demandes(activite)
			expect(activite.zones.rives).to.equal(1)
			expect(activite.especes[ESPECE_QUAD]).to.equal(1)
		end)
	end)
end
