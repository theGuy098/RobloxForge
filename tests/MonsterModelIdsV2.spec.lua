--!nocheck
-- Monstres v2 (agent « bestiaire ») : cohérence des lots générés (src/shared/data/MonsterModelIdsV2.lua) avec le Bestiaire,
-- le catalogue (morphotype) et le contrat des modèles (docs/monstres/contrat_modeles.md).
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Ids = Loader.load("data", "MonsterModelIdsV2")
local Bestiary = Loader.load("data", "Bestiary")
local Catalogue = Loader.load("data", "monstres/catalogue")

local MAX_OCTETS = 15 * 1024 * 1024 -- un GLB groupé : 15 Mo au plus (consigne du pilote)
local MAX_PIECES = 40 -- contrat §5 : au plus 40 MeshParts
local MAX_TRIS = 3500 -- budget demandé : 1 500 à 3 500 triangles
local MAX_TRIS_BOSS = 5000
local MIN_TRIS = 1300
local TOLERANCE_HAUTEUR = 0.15 -- contrat §2 : hauteur = size du bestiaire à 15 % près
local PREMIERS = {
	"rat_des_cales",
	"mouette_charognarde",
	"naufrage_errant",
	"heron_de_sel",
	"mulot_meunier",
	"epouvantail_cendre",
	"vieux_crabe_roi",
	"meunier_fendu",
}

-- espèce du Bestiaire par id : { entree, region, boss }
local function bestiaire()
	local liste = {}
	for _, zone in Bestiary.zones do
		for _, espece in zone.species do
			liste[espece.id] = { entree = espece, region = zone.region, boss = false }
		end
		for _, boss in zone.bosses do
			liste[boss.id] = { entree = boss, region = zone.region, boss = true }
		end
	end
	return liste
end

local function compte(t)
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

return function()
	describe("Monstres v2 : lots et espèces", function()
		it("contient les huit premières espèces demandées", function()
			for _, id in PREMIERS do
				expect(Ids.especes[id] ~= nil).to.equal(true)
			end
		end)

		it(
			"range chaque espèce dans un lot qui la liste, et chaque espèce listée existe",
			function()
				local vues = 0
				for nom, lot in Ids.lots do
					for _, id in lot.especes do
						expect(Ids.especes[id] ~= nil).to.equal(true)
						expect(Ids.especes[id].lot).to.equal(nom)
						vues += 1
					end
				end
				expect(vues).to.equal(compte(Ids.especes))
			end
		)

		it(
			"ne contient que des monstres du Bestiaire, dans leur région, avec la taille du Bestiaire",
			function()
				local reference = bestiaire()
				for id, e in Ids.especes do
					local ref = reference[id]
					expect(ref ~= nil).to.equal(true)
					expect(e.region).to.equal(ref.region)
					expect(e.tailleBestiaire).to.equal(ref.entree.size)
					expect(e.boss).to.equal(ref.boss)
				end
			end
		)

		it("respecte la hauteur du Bestiaire à 15 % près", function()
			for _, e in Ids.especes do
				local ecart = math.abs(e.hauteur - e.tailleBestiaire) / e.tailleBestiaire
				expect(ecart <= TOLERANCE_HAUTEUR).to.equal(true)
			end
		end)

		it("respecte le budget : triangles, nombre de pièces", function()
			for _, e in Ids.especes do
				local limite = if e.boss then MAX_TRIS_BOSS else MAX_TRIS
				expect(e.triangles <= limite).to.equal(true)
				expect(e.triangles >= MIN_TRIS).to.equal(true)
				expect(e.pieces <= MAX_PIECES).to.equal(true)
			end
		end)

		it(
			"tient le budget mobile des lots 3 et suivants : 30 pièces, 3 000 triangles (hors boss)",
			function()
				for id, e in Ids.especes do
					if Ids.lotDe(id) ~= "lot_01" and Ids.lotDe(id) ~= "lot_02" then
						expect(e.pieces <= 30).to.equal(true)
						if not e.boss then
							expect(e.triangles <= 3000).to.equal(true)
						end
					end
				end
			end
		)

		it("garde le morphotype du catalogue (les poses en dépendent)", function()
			for id, e in Ids.especes do
				expect(Catalogue[id] ~= nil).to.equal(true)
				expect(e.morphotype).to.equal(Catalogue[id].morphotype)
			end
		end)

		it("limite chaque GLB à 15 Mo", function()
			for _, lot in Ids.lots do
				expect(lot.octets > 0).to.equal(true)
				expect(lot.octets <= MAX_OCTETS).to.equal(true)
			end
		end)
	end)

	describe("Monstres v2 : numéros d'asset", function()
		it("assetDe vaut nil tant que le lot n'est pas envoyé, et le numéro ensuite", function()
			for id in Ids.especes do
				local lot = Ids.lots[Ids.lotDe(id)]
				local numero = Ids.assetDe(id)
				if lot.assetId == 0 then
					expect(numero).to.equal(nil)
				else
					expect(numero).to.equal(lot.assetId)
				end
			end
		end)

		it("refuse les espèces inconnues", function()
			expect(Ids.lotDe("espece_inventee")).to.equal(nil)
			expect(Ids.assetDe("espece_inventee")).to.equal(nil)
		end)

		it("lotsEnAttente liste, triés, exactement les lots sans numéro", function()
			local attendus = {}
			for nom, lot in Ids.lots do
				if lot.assetId == 0 then
					table.insert(attendus, nom)
				end
			end
			table.sort(attendus)
			local liste = Ids.lotsEnAttente()
			expect(#liste).to.equal(#attendus)
			for i, nom in attendus do
				expect(liste[i]).to.equal(nom)
			end
		end)

		it("nomme le dossier de sauvegarde des anciens gabarits", function()
			expect(Ids.dossierAnciens).to.equal("MonsterVisualsAnciens")
		end)
	end)
end
