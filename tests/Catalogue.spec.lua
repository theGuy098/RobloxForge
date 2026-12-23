--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Bestiary = Loader.load("data", "Bestiary")
local Catalogue = Loader.load("data", "monstres/catalogue")
local WildlifeData = Loader.load("data", "WildlifeData")

local function ensembleDe(liste)
	local resultat = {}
	for _, valeur in liste do
		resultat[valeur] = true
	end
	return resultat
end

local MORPHOTYPES = ensembleDe({
	"Bipede",
	"BipedeBestial",
	"Quadrupede",
	"Hexapode",
	"Octopode",
	"Crustace",
	"Serpentiforme",
	"Amorphe",
	"Volant",
	"Flottant",
	"Massif",
})
local PORTEES = ensembleDe({ "Contact", "Melee", "Allonge", "Distance" })
local ANGLES = {
	Morsure = 70,
	Tete = 70,
	Griffe = 90,
	Pince = 80,
	ArmeTenue = 110,
	Queue = 120,
	Ecrasement = 100,
	Sort = 60,
	Tir = 60,
}
local CADENCES = ensembleDe({ "distance", "lente", "rapide", "normale" })

local function everyCreature(callback)
	for _, zone in Bestiary.zones do
		for _, species in zone.species do
			callback(species, zone, false)
		end
		for _, boss in zone.bosses do
			callback(boss, zone, true)
		end
	end
end

return function()
	describe("couverture", function()
		it("chaque espèce de la faune a une entrée au bon morphotype, à sa taille", function()
			for _, espece in WildlifeData.species do
				local def = Catalogue[espece.id]
				expect(def ~= nil).to.equal(true)
				-- Les oiseaux qui marchent (silhouette « volant », flying faux) ont le squelette Volant : Corps et Tete.
				expect(def.morphotype).to.equal(
					if espece.silhouette == "volant" or espece.flying
						then "Volant"
						else "Quadrupede"
				)
				expect(def.taille).to.equal(espece.size)
				expect(def.id).to.equal(espece.id)
				expect(def.animParams.vitesse > 0.5 and def.animParams.vitesse < 1.3).to.equal(true)
			end
		end)

		it("une entrée par espèce et par boss, et rien de plus", function()
			local count = 0
			for _ in Catalogue do
				count += 1
			end
			local expected = 0
			everyCreature(function()
				expected += 1
			end)
			-- 285 espèces normales + 12 boss du bestiaire actuel (le 66 d'origine datait de 6 zones de 5 espèces),
			-- plus la faune de WildlifeData, dont les entrées sont calculées (monstres/catalogue_faune).
			local faune = #WildlifeData.species
			expect(count).to.equal(297 + faune + 38) -- 38 créatures rares (creatures_rares)
			expect(count).to.equal(expected + faune + 38)
		end)

		it("chaque espèce et boss du Bestiary a une entrée", function()
			everyCreature(function(creature)
				expect(Catalogue[creature.id] ~= nil).to.equal(true)
			end)
		end)
	end)

	describe("identité", function()
		it("id et apparence reprennent l'identifiant de l'espèce", function()
			everyCreature(function(creature)
				local entry = Catalogue[creature.id]
				expect(entry.id).to.equal(creature.id)
				expect(entry.apparence).to.equal(creature.id)
			end)
		end)

		it("morphotype, portée, membre et cadence valides", function()
			everyCreature(function(creature)
				local entry = Catalogue[creature.id]
				expect(MORPHOTYPES[entry.morphotype] ~= nil).to.equal(true)
				expect(PORTEES[entry.m1.portee] ~= nil).to.equal(true)
				expect(ANGLES[entry.m1.membre] ~= nil).to.equal(true)
				expect(CADENCES[entry.m1.cadenceKey] ~= nil).to.equal(true)
			end)
		end)

		it("pas d'attaques personnalisées", function()
			everyCreature(function(creature)
				expect(Catalogue[creature.id].attaquesPerso).to.equal(nil)
			end)
		end)
	end)

	describe("valeurs", function()
		it("taille reprend la taille du Bestiary", function()
			everyCreature(function(creature)
				expect(Catalogue[creature.id].taille).to.equal(creature.size)
			end)
		end)

		it("vitesses dans les bornes, course de 12 pour les espèces et 8 pour les boss", function()
			everyCreature(function(creature, _, boss)
				local entry = Catalogue[creature.id]
				expect(entry.vitesseMarche >= 3 and entry.vitesseMarche <= 7).to.equal(true)
				expect(entry.vitesseCourse).to.equal(if boss then 8 else 12)
			end)
		end)

		it("animParams dans les bornes", function()
			everyCreature(function(creature)
				local params = Catalogue[creature.id].animParams
				expect(params.vitesse >= 0.85 and params.vitesse <= 1.15).to.equal(true)
				expect(params.amplitude >= 0.8 and params.amplitude <= 1.2).to.equal(true)
				expect(params.posture >= -0.15 and params.posture <= 0.15).to.equal(true)
			end)
		end)

		it("deux espèces d'un même morphotype n'ont jamais les mêmes animParams", function()
			local vus = {}
			everyCreature(function(creature)
				local entry = Catalogue[creature.id]
				local p = entry.animParams
				local cle = entry.morphotype
					.. "|"
					.. p.vitesse
					.. "|"
					.. p.amplitude
					.. "|"
					.. p.posture
				expect(vus[cle]).to.equal(nil)
				vus[cle] = true
			end)
		end)

		it("coups : 2 pour une espèce de moins de 3 studs, 1 sinon et pour les boss", function()
			everyCreature(function(creature, _, boss)
				local coups = Catalogue[creature.id].m1.coups
				if boss or creature.size >= 3 then
					expect(coups).to.equal(1)
				else
					expect(coups).to.equal(2)
				end
			end)
		end)

		it("charge : longueur de 8 à 20, préparation de 0.8 à 1.2", function()
			everyCreature(function(creature)
				local charge = Catalogue[creature.id].charge
				expect(charge.longueur >= 8 and charge.longueur <= 20).to.equal(true)
				expect(charge.preparation >= 0.8 and charge.preparation <= 1.2).to.equal(true)
			end)
		end)

		it(
			"cône : angle selon le membre, portée de 6 à 14, préparation de la charge",
			function()
				everyCreature(function(creature)
					local entry = Catalogue[creature.id]
					expect(entry.cone.angle).to.equal(ANGLES[entry.m1.membre])
					expect(entry.cone.portee >= 6 and entry.cone.portee <= 14).to.equal(true)
					expect(entry.cone.preparation).to.equal(entry.charge.preparation)
				end)
			end
		)
	end)
end
