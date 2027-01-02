--!nocheck
-- Petits travaux des villes (drapeau `travauxVilles`) : un par chapitre de 1 à 8, textes au serveur, et des
-- charrettes là où l'on revenait à pied très loin. Le récit entier reste finissable avec eux.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Joueur = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.JoueurComplet else "./support/JoueurComplet"
)
local TravauxVal = Loader.load("data", "histoire/TravauxVal")
local Villes = (require :: any)("../src/server/histoire/TravauxVilles")
local StoryFlow = Joueur.StoryFlow

local TOUT = {
	peche = true,
	cuisine = true,
	recolte = true,
	guilde = true,
	factionsVilles = true,
	dungeons = true,
	mounts = true,
	house = true,
	encheres = true,
	guildeJoueurs = true,
	contratsRegions = true,
}

local function assemble(features)
	return TravauxVal.inserer(Joueur.Recit, features, Villes.pour(features))
end

return function()
	local avec = assemble(TOUT)

	describe("TravauxVilles : les données", function()
		it("un travail par chapitre de 1 à 8, sans toucher au récit commun", function()
			local chapitres = {}
			for _, quest in avec.quests do
				if quest.travail then
					table.insert(chapitres, quest.chapter)
				end
			end
			expect(table.concat(chapitres, ",")).to.equal("c1,c2,c3,c4,c5,c6,c7,c8")
			expect(Joueur.Recit.byId.v_c1).to.never.be.ok()
			expect(table.concat(StoryFlow.validate(avec), "\n")).to.equal(
				table.concat(StoryFlow.validate(Joueur.Recit), "\n")
			)
		end)

		it("textes dans les deux langues, absents de shared/", function()
			local textes = TravauxVal.textes(Villes.pour(TOUT))
			for key, value in textes.fr do
				expect(textes.en[key]).to.be.ok()
				expect(value ~= "").to.equal(true)
				expect(Joueur.Recit.textes.fr[key]).to.never.be.ok()
			end
		end)

		it("le mot sur un système n'est dit que s'il est allumé", function()
			local function mot(features)
				return Villes.pour(features).scenes.v_c1_b.lines.mot
			end
			expect(mot({})).to.never.be.ok()
			expect(mot({ guilde = true })).to.be.ok()
			expect(Villes.scenes.v_c1_b.lines.mot).to.never.be.ok()
		end)

		it("chaque charrette vise un objectif écrit qui n'est pas un voyage", function()
			for key in Villes.trajets do
				local id, index = string.match(key, "^(.-)/(%d+)$")
				local objective = Joueur.Recit.byId[id].objectives[tonumber(index)]
				expect(objective).to.be.ok()
				expect(objective.type ~= "reach" and objective.type ~= "escort").to.equal(true)
			end
		end)
	end)

	describe("TravauxVilles : le récit entier", function()
		it("finissable dans les six mondes, avec et sans les métiers", function()
			for index = 1, 12 do
				local recit = if index > 9 then assemble({}) else avec
				local run = Joueur.play(
					Joueur.planOf(index, { recit = recit, restless = index % 2 == 0 }),
					expect
				)
				expect(run.paid.v_c1).to.equal(1)
				expect(run.paid.v_c8).to.equal(1)
			end
		end)

		it("qui a déjà dépassé un travail ne revient pas en arrière", function()
			local done = {}
			for _, quest in Joueur.Recit.quests do
				if quest.chapter == "c0" then
					done[quest.id] = true
				end
			end
			for _, id in { "c1_01", "c1_02", "c1_03" } do
				done[id] = true
			end
			expect(StoryFlow.load(avec, { done = done }).current).to.equal("v_c1")
			done.c1_04 = true
			expect(StoryFlow.load(avec, { done = done }).current).to.equal("c1_05")
		end)
	end)
end
