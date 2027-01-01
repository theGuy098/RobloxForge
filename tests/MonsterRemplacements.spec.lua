--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Bestiary = Loader.load("data", "Bestiary")
local Remplacements = Loader.load("data", "monstres/remplacements")

-- Boss refaits à part : jamais remplacés par la fiche d'un autre monstre. `souvenir_du_premier_forgeron`,
-- `contremaitre_de_fer`, `statue_veilleuse`, `wyrm_de_la_faille` et `meunier_fendu` ont maintenant un modèle fait exprès.
local BOSS_GARDES = {}
local BOSS_FAITS_EXPRES = {
	souvenir_du_premier_forgeron = "forgeron_spectral",
	contremaitre_de_fer = "contremaitre_pilon",
	statue_veilleuse = "statue_lanciere",
	wyrm_de_la_faille = "wyrm_faille",
	meunier_fendu = "meunier_moulin",
}

local function especes()
	local connues = {}
	for _, zone in Bestiary.zones do
		for _, espece in zone.species do
			connues[espece.id] = true
		end
		for _, boss in zone.bosses do
			connues[boss.id] = true
		end
	end
	return connues
end

return function()
	describe("Remplacements des anciens monstres", function()
		it("ne cite que des espèces du bestiaire", function()
			local connues = especes()
			for ancien in Remplacements.modeles do
				expect(connues[ancien]).to.equal(true)
			end
		end)

		it("ne donne jamais à un nouveau modèle le nom d'une ancienne espèce", function()
			local connues = especes()
			for _, nouveau in Remplacements.modeles do
				expect(connues[nouveau]).to.equal(nil)
			end
		end)

		it("ne liste en ajout que des modèles qui ne remplacent personne, sans doublon", function()
			local utilises, vus = {}, {}
			for _, nouveau in Remplacements.modeles do
				utilises[nouveau] = true
			end
			for _, ajout in Remplacements.ajouts do
				expect(utilises[ajout]).to.equal(nil)
				expect(vus[ajout]).to.equal(nil)
				vus[ajout] = true
			end
		end)

		it("ne déclare prêt qu'un modèle prévu", function()
			local prevus = {}
			for _, nouveau in Remplacements.modeles do
				prevus[nouveau] = true
			end
			for _, ajout in Remplacements.ajouts do
				prevus[ajout] = true
			end
			for id in Remplacements.prets do
				expect(prevus[id]).to.equal(true)
			end
		end)

		it("laisse en place les boss de l'histoire", function()
			for _, id in BOSS_GARDES do
				expect(Remplacements.modeles[id]).to.equal(nil)
			end
			for id, modele in BOSS_FAITS_EXPRES do
				expect(Remplacements.modeles[id]).to.equal(modele)
			end
		end)
	end)
end
