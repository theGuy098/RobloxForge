--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local MonsterModelLoader = Loader.load("logic", "MonsterModelLoader")
local MonsterModelIds = Loader.load("data", "MonsterModelIds")
local Bestiary = Loader.load("data", "Bestiary")

-- Les 9 fichiers découpés de quadrupedes.glb et le nombre d'espèces que chacun contient
-- (art/export/rigs/quadrupedes_split/manifest.json : 85 espèces au total).
local ESPECES_PAR_FICHIER = {
	["quadrupedes_01.glb"] = 8,
	["quadrupedes_02.glb"] = 9,
	["quadrupedes_03.glb"] = 9,
	["quadrupedes_04.glb"] = 10,
	["quadrupedes_05.glb"] = 10,
	["quadrupedes_06.glb"] = 10,
	["quadrupedes_07.glb"] = 11,
	["quadrupedes_08.glb"] = 11,
	["quadrupedes_09.glb"] = 7,
}
local NOMBRE_ESPECES = 85
-- Au-delà de 2^53, un numéro d'asset ne tient plus dans un nombre Lua exact.
local LIMITE_ASSET = 2 ^ 53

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

local function estEntierPositif(valeur: any): boolean
	return type(valeur) == "number"
		and valeur > 0
		and valeur < LIMITE_ASSET
		and valeur == math.floor(valeur)
end

return function()
	describe("Résolution des espèces quadrupèdes découpées", function()
		it("liste les 85 espèces, triées et sans doublon", function()
			local especes = MonsterModelLoader.quadrupedSpecies()
			expect(#especes).to.equal(NOMBRE_ESPECES)
			for i = 2, #especes do
				expect(especes[i - 1] < especes[i]).to.equal(true)
			end
		end)

		it("résout chaque espèce du manifeste vers son fichier et son nœud racine", function()
			for _, espece in MonsterModelLoader.quadrupedSpecies() do
				local modele = MonsterModelLoader.quadrupedFor(espece)
				expect(modele ~= nil).to.equal(true)
				if modele ~= nil then
					expect(modele.noeud).to.equal("Monstre_" .. espece)
					expect(ESPECES_PAR_FICHIER[modele.fichier] ~= nil).to.equal(true)
					expect(estEntierPositif(modele.assetId)).to.equal(true)
				end
			end
		end)

		it("compte les espèces par fichier comme le manifeste découpé", function()
			local compte: { [string]: number } = {}
			for _, espece in MonsterModelLoader.quadrupedSpecies() do
				local modele = MonsterModelLoader.quadrupedFor(espece)
				if modele ~= nil then
					compte[modele.fichier] = (compte[modele.fichier] or 0) + 1
				end
			end
			for fichier, attendu in ESPECES_PAR_FICHIER do
				expect(compte[fichier]).to.equal(attendu)
			end
		end)

		it("donne le numéro d'asset du bon fichier pour deux espèces de référence", function()
			local limier = MonsterModelLoader.quadrupedFor("limier_de_marbre")
			expect(limier).to.be.ok()
			expect(limier.assetId).to.equal(109214055492039)
			expect(limier.fichier).to.equal("quadrupedes_01.glb")
			expect(limier.noeud).to.equal("Monstre_limier_de_marbre")

			local bouquetin = MonsterModelLoader.quadrupedFor("bouquetin_ferreux")
			expect(bouquetin).to.be.ok()
			expect(bouquetin.assetId).to.equal(100342412082453)
			expect(bouquetin.fichier).to.equal("quadrupedes_09.glb")
		end)

		it("accepte l'identifiant avec le préfixe Monstre_ et en toute casse", function()
			local simple = MonsterModelLoader.quadrupedFor("limier_de_marbre")
			local prefixe = MonsterModelLoader.quadrupedFor("Monstre_limier_de_marbre")
			local casse = MonsterModelLoader.quadrupedFor("  LIMIER_de_marbre ")
			expect(prefixe).to.be.ok()
			expect(prefixe.assetId).to.equal(simple.assetId)
			expect(casse).to.be.ok()
			expect(casse.noeud).to.equal("Monstre_limier_de_marbre")
		end)

		it("renvoie nil sans erreur pour un identifiant inconnu ou vide", function()
			expect(MonsterModelLoader.quadrupedFor("espece_inventee")).to.equal(nil)
			expect(MonsterModelLoader.quadrupedFor("Monstre_espece_inventee")).to.equal(nil)
			expect(MonsterModelLoader.quadrupedFor("")).to.equal(nil)
			expect(MonsterModelLoader.quadrupedFor("   ")).to.equal(nil)
		end)

		it("renvoie nil pour un monstre d'une autre famille (non quadrupède)", function()
			-- « gelatin » est un monstre de la zone rives, qui n'a pas de fichier découpé.
			expect(MonsterModelLoader.quadrupedFor("gelatin")).to.equal(nil)
			expect(MonsterModelLoader.quadrupedFor("Monstre_gelatin")).to.equal(nil)
		end)

		it("quadrupedFor renvoie une copie : la modifier ne touche pas aux données", function()
			local modele = MonsterModelLoader.quadrupedFor("limier_de_marbre")
			modele.assetId = 1
			expect(MonsterModelIds.quadrupedes.limier_de_marbre.assetId).to.equal(109214055492039)
		end)

		it("est déterministe : deux appels donnent le même résultat", function()
			local premiere = MonsterModelLoader.quadrupedSpecies()
			local seconde = MonsterModelLoader.quadrupedSpecies()
			expect(#premiere).to.equal(#seconde)
			for i = 1, #premiere do
				expect(premiere[i]).to.equal(seconde[i])
			end
			local a = MonsterModelLoader.quadrupedFor("yack_moussu")
			local b = MonsterModelLoader.quadrupedFor("yack_moussu")
			expect(a.assetId).to.equal(b.assetId)
			expect(a.noeud).to.equal(b.noeud)
		end)
	end)

	describe("Cohérence des identifiants de modèles", function()
		it(
			"chaque numéro d'asset (zone ou quadrupède) est un entier strictement positif",
			function()
				for _, zone in MonsterModelLoader.zones() do
					expect(estEntierPositif(MonsterModelLoader.assetFor(zone))).to.equal(true)
				end
				for _, espece in MonsterModelLoader.quadrupedSpecies() do
					expect(estEntierPositif(MonsterModelLoader.quadrupedFor(espece).assetId)).to.equal(
						true
					)
				end
			end
		)

		it("aucun numéro d'asset de zone n'est dupliqué", function()
			local vus: { [number]: string } = {}
			for _, zone in MonsterModelLoader.zones() do
				local numero = MonsterModelLoader.assetFor(zone)
				expect(vus[numero]).to.equal(nil)
				vus[numero] = zone
			end
		end)

		it(
			"aucun identifiant de monstre non quadrupède n'est dupliqué dans le Bestiaire",
			function()
				local quadrupedes = {}
				for _, espece in MonsterModelLoader.quadrupedSpecies() do
					quadrupedes[espece] = true
				end
				local vus: { [string]: boolean } = {}
				local nonQuadrupedes = 0
				for _, entree in monstresDuBestiaire() do
					local cle = string.lower(entree.id)
					if quadrupedes[cle] == nil then
						nonQuadrupedes += 1
						expect(vus[cle]).to.equal(nil)
						vus[cle] = true
					end
				end
				expect(nonQuadrupedes).to.equal(297 - NOMBRE_ESPECES)
			end
		)

		it("chaque espèce quadrupède est un monstre du Bestiaire", function()
			for _, espece in MonsterModelLoader.quadrupedSpecies() do
				expect(MonsterModelLoader.zoneOf(espece) ~= nil).to.equal(true)
			end
		end)

		it(
			"validate signale une espèce quadrupède dont le numéro d'asset est hors limites",
			function()
				local entree = MonsterModelIds.quadrupedes.limier_de_marbre
				local original = entree.assetId
				entree.assetId = 0
				local resultat = MonsterModelLoader.validate()
				entree.assetId = original
				expect(#resultat.problems).to.equal(1)
				expect(string.find(resultat.problems[1], "limier_de_marbre", 1, true) ~= nil).to.equal(
					true
				)
			end
		)

		it(
			"validate signale un nœud racine qui ne porte pas l'identifiant de l'espèce",
			function()
				local entree = MonsterModelIds.quadrupedes.limier_de_marbre
				local original = entree.noeud
				entree.noeud = "Monstre_autre"
				local resultat = MonsterModelLoader.validate()
				entree.noeud = original
				expect(#resultat.problems).to.equal(1)
				expect(string.find(resultat.problems[1], "Monstre_autre", 1, true) ~= nil).to.equal(
					true
				)
			end
		)

		it("validate ne signale rien pour les espèces quadrupèdes réelles", function()
			expect(#MonsterModelLoader.validate().problems).to.equal(0)
		end)
	end)
end
