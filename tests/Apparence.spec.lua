--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
-- Apparence.lua est dans shared/logic/monstres : le Loader ne descend pas d'un niveau.
local Apparence = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("logic")
			:WaitForChild("monstres")
			:WaitForChild("Apparence")
		else "../src/shared/logic/monstres/Apparence"
)
local Bestiary = Loader.load("data", "Bestiary")

-- Surfaces réelles (art/export/monstres.json, champ area sinon tris) sous Lune. Dans Studio, le
-- fichier n'est pas disponible : chaque rôle compte pour une surface égale. Le rapport Lune
-- (tools/lune/rapport_apparence) reste la vérification de référence.
local monstres = nil
if game == nil then
	local fs = (require :: any)("@lune/fs")
	local serde = (require :: any)("@lune/serde")
	monstres = serde.decode("json", fs.readFile("art/export/monstres.json"))
end

local function surfacesDe(model: string, fiche)
	local surfaces = {}
	if monstres == nil then
		for role in fiche.roles do
			surfaces[role] = 1
		end
		return surfaces
	end
	local entree = monstres[model]
	if entree == nil then
		return nil
	end
	for role, part in entree.parts do
		surfaces[role] = part.area or part.tris
	end
	return surfaces
end

local function everyCreature(callback)
	for _, zone in Bestiary.zones do
		for _, species in zone.species do
			callback(species, zone)
		end
		for _, boss in zone.bosses do
			callback(boss, zone)
		end
	end
end

return function()
	describe("présence", function()
		it("chaque espèce et chaque boss a une apparence", function()
			local manquantes = {}
			everyCreature(function(species)
				if Apparence.get(species.id) == nil then
					table.insert(manquantes, species.id)
				end
			end)
			expect(table.concat(manquantes, ", ")).to.equal("")
		end)

		it("chaque apparence correspond à un modèle de monstres.json", function()
			local absentes = {}
			everyCreature(function(species)
				if monstres ~= nil and monstres[species.model] == nil then
					table.insert(absentes, species.model)
				end
			end)
			expect(table.concat(absentes, ", ")).to.equal("")
		end)
	end)

	describe("règles de lisibilité", function()
		it(
			"chaque espèce et chaque boss respecte les règles de couleur, de matériau et de contraste",
			function()
				local erreurs = {}
				everyCreature(function(species, zone)
					local fiche = Apparence.get(species.id)
					local surfaces = surfacesDe(species.model, fiche)
					local solRgb = Apparence.sols[zone.region]
					if fiche == nil or surfaces == nil or solRgb == nil then
						table.insert(erreurs, species.id .. " : données incomplètes")
						return
					end
					for _, message in Apparence.verifier(species.id, fiche, surfaces, solRgb) do
						table.insert(erreurs, message)
					end
				end)
				expect(table.concat(erreurs, " | ")).to.equal("")
			end
		)

		it("deux espèces d'une même région se distinguent (teinte ou luminance)", function()
			local erreurs = {}
			for _, zone in Bestiary.zones do
				local membres = {}
				local function ajouter(species)
					local fiche = Apparence.get(species.id)
					if fiche ~= nil and fiche.roles[fiche.dominante] ~= nil then
						table.insert(membres, {
							id = species.id,
							rgb = fiche.roles[fiche.dominante].rgb,
							silhouette = species.silhouette,
						})
					end
				end
				for _, species in zone.species do
					ajouter(species)
				end
				for _, boss in zone.bosses do
					ajouter(boss)
				end
				for _, message in Apparence.verifierRegion(zone.region, membres) do
					table.insert(erreurs, message)
				end
			end
			expect(table.concat(erreurs, " | ")).to.equal("")
		end)
	end)

	describe("distinction par silhouette", function()
		it("échoue encore quand deux espèces de même silhouette se confondent", function()
			local erreurs = Apparence.verifierRegion("zone", {
				{ id = "a", rgb = { 200, 60, 60 }, silhouette = "bete" },
				{ id = "b", rgb = { 205, 70, 62 }, silhouette = "bete" },
			})
			expect(#erreurs).to.equal(1)
		end)

		it("ne compare pas deux silhouettes différentes de même couleur", function()
			local erreurs = Apparence.verifierRegion("zone", {
				{ id = "a", rgb = { 200, 60, 60 }, silhouette = "bete" },
				{ id = "b", rgb = { 200, 60, 60 }, silhouette = "golem" },
			})
			expect(#erreurs).to.equal(0)
		end)

		it("sans silhouette renseignée, compare toutes les paires", function()
			local erreurs = Apparence.verifierRegion("zone", {
				{ id = "a", rgb = { 200, 60, 60 } },
				{ id = "b", rgb = { 200, 60, 60 } },
			})
			expect(#erreurs).to.equal(1)
		end)

		it("laisse passer deux espèces de même silhouette bien distinctes", function()
			local erreurs = Apparence.verifierRegion("zone", {
				{ id = "a", rgb = { 200, 60, 60 }, silhouette = "bete" },
				{ id = "b", rgb = { 60, 60, 200 }, silhouette = "bete" },
			})
			expect(#erreurs).to.equal(0)
		end)
	end)

	describe("fonctions pures", function()
		it("la luminance du blanc vaut 1 et celle du noir 0", function()
			expect(Apparence.luminance({ 255, 255, 255 })).to.be.near(1, 1e-9)
			expect(Apparence.luminance({ 0, 0, 0 })).to.be.near(0, 1e-9)
		end)

		it("la teinte suit le rouge, le vert puis le bleu", function()
			local rouge = Apparence.hsv({ 255, 0, 0 })
			local vert = Apparence.hsv({ 0, 255, 0 })
			local bleu = Apparence.hsv({ 0, 0, 255 })
			expect(rouge).to.be.near(0, 1e-9)
			expect(vert).to.be.near(120, 1e-9)
			expect(bleu).to.be.near(240, 1e-9)
		end)

		it("l'écart de teinte prend le plus court chemin sur le cercle", function()
			local ecart = Apparence.ecarts({ 255, 0, 0 }, { 255, 0, 40 })
			expect(ecart).to.be.lessThan(30)
			local oppose = Apparence.ecarts({ 255, 0, 0 }, { 0, 255, 255 })
			expect(oppose).to.be.near(180, 1e-6)
		end)

		it("verifier signale une dominante trop sombre", function()
			local fiche = {
				dominante = "corps",
				secondaire = "second",
				accent = "second",
				roles = {
					corps = { rgb = { 20, 16, 18 }, materiau = "Leather" },
					second = { rgb = { 200, 120, 60 }, materiau = "Fabric" },
				},
			}
			local erreurs = Apparence.verifier(
				"test",
				fiche,
				{ corps = 1, second = 1 },
				{ 40, 120, 40 }
			)
			expect(#erreurs > 0).to.equal(true)
		end)

		it("verifier accepte une fiche lisible", function()
			local fiche = {
				dominante = "corps",
				secondaire = "second",
				accent = "detail",
				roles = {
					corps = { rgb = { 200, 120, 60 }, materiau = "Fabric" },
					second = { rgb = { 230, 220, 200 }, materiau = "Leather" },
					detail = { rgb = { 60, 30, 120 }, materiau = "Leather" },
				},
			}
			local erreurs = Apparence.verifier(
				"test",
				fiche,
				{ corps = 6, second = 3, detail = 1 },
				{ 40, 120, 40 }
			)
			expect(table.concat(erreurs, " | ")).to.equal("")
		end)
	end)
end
