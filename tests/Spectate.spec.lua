--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Spectate = Loader.load("logic", "Spectate")

local function ids(list)
	local out = {}
	for _, candidate in list do
		table.insert(out, candidate.id)
	end
	return out
end

local function optionIds(options)
	local out = {}
	for _, option in options do
		table.insert(out, option.id)
	end
	return out
end

local function optionNamed(options, id)
	for _, option in options do
		if option.id == id then
			return option
		end
	end
	return nil
end

local DEAD = { id = "mort" }

return function()
	describe("Spectate : candidats", function()
		it("ne propose jamais le mort à lui-même", function()
			local list = Spectate.candidates(
				DEAD,
				{ { id = "mort", alive = true, distance = 1 } },
				{}
			)
			expect(#list).to.equal(0)
		end)
		it("met le groupe avant les alliés proches", function()
			local list = Spectate.candidates(
				DEAD,
				{ { id = "allie", alive = true, distance = 5 } },
				{ { id = "membre", alive = true, distance = 900 } }
			)
			expect(list[1].id).to.equal("membre")
			expect(list[1].source).to.equal("groupe")
			expect(list[2].source).to.equal("allie")
		end)
		it("garde un membre du groupe même très loin", function()
			local list = Spectate.candidates(
				DEAD,
				{},
				{ { id = "loin", alive = true, distance = 5000 } }
			)
			expect(ids(list)[1]).to.equal("loin")
		end)
		it("exclut les membres du groupe qui sont morts", function()
			local list = Spectate.candidates(
				DEAD,
				{},
				{ { id = "tombe", alive = false, distance = 3 } }
			)
			expect(#list).to.equal(0)
		end)
		it("exclut les alliés au-delà de la portée", function()
			local list = Spectate.candidates(
				DEAD,
				{ { id = "trop_loin", alive = true, distance = Spectate.RANGE + 1 } },
				{}
			)
			expect(#list).to.equal(0)
		end)
		it("accepte un allié exactement à la portée", function()
			local list = Spectate.candidates(
				DEAD,
				{ { id = "limite", alive = true, distance = Spectate.RANGE } },
				{}
			)
			expect(list[1].id).to.equal("limite")
		end)
		it("exclut un allié sans distance connue", function()
			local list = Spectate.candidates(DEAD, { { id = "sans_position", alive = true } }, {})
			expect(#list).to.equal(0)
		end)
		it("exclut un allié mort ou sans état", function()
			local list = Spectate.candidates(DEAD, {
				{ id = "mort_aussi", alive = false, distance = 1 },
				{ id = "inconnu", distance = 1 },
			}, {})
			expect(#list).to.equal(0)
		end)
		it("n'écrit jamais deux fois le même joueur", function()
			local list = Spectate.candidates(
				DEAD,
				{ { id = "double", alive = true, distance = 4 } },
				{ { id = "double", alive = true, distance = 4 } }
			)
			expect(#list).to.equal(1)
			expect(list[1].source).to.equal("groupe")
		end)
		it("trie les alliés par distance croissante", function()
			local list = Spectate.candidates(DEAD, {
				{ id = "c", alive = true, distance = 90 },
				{ id = "a", alive = true, distance = 10 },
				{ id = "b", alive = true, distance = 50 },
			}, {})
			expect(table.concat(ids(list), ",")).to.equal("a,b,c")
		end)
		it("départage les distances égales par identifiant", function()
			local list = Spectate.candidates(DEAD, {
				{ id = "zoe", alive = true, distance = 20 },
				{ id = "ana", alive = true, distance = 20 },
			}, {})
			expect(table.concat(ids(list), ",")).to.equal("ana,zoe")
		end)
		it("donne le même ordre à chaque appel", function()
			local allies = {
				{ id = "x", alive = true, distance = 3 },
				{ id = "y", alive = true, distance = 2 },
			}
			local first = ids(Spectate.candidates(DEAD, allies, {}))
			local second = ids(Spectate.candidates(DEAD, allies, {}))
			expect(table.concat(first, ",")).to.equal(table.concat(second, ","))
		end)
	end)

	describe("Spectate : parcours", function()
		local list = {
			{ id = "a", source = "groupe" },
			{ id = "b", source = "allie" },
			{ id = "c", source = "allie" },
		}
		it("passe au joueur suivant", function()
			expect(Spectate.next(list, "a")).to.equal("b")
		end)
		it("boucle du dernier vers le premier", function()
			expect(Spectate.next(list, "c")).to.equal("a")
		end)
		it("passe au joueur précédent", function()
			expect(Spectate.prev(list, "c")).to.equal("b")
		end)
		it("boucle du premier vers le dernier", function()
			expect(Spectate.prev(list, "a")).to.equal("c")
		end)
		it("prend le premier joueur pour le suivant sans position", function()
			expect(Spectate.next(list, nil)).to.equal("a")
		end)
		it("prend le dernier joueur pour le précédent sans position", function()
			expect(Spectate.prev(list, nil)).to.equal("c")
		end)
		it("reprend au début si le joueur courant a disparu", function()
			expect(Spectate.next(list, "disparu")).to.equal("a")
			expect(Spectate.prev(list, "disparu")).to.equal("c")
		end)
		it("ne renvoie rien quand la liste est vide", function()
			expect(Spectate.next({}, nil)).to.equal(nil)
			expect(Spectate.prev({}, "a")).to.equal(nil)
		end)
		it("reste sur le seul joueur quand il n'y en a qu'un", function()
			expect(Spectate.next({ { id = "seul" } }, "seul")).to.equal("seul")
			expect(Spectate.prev({ { id = "seul" } }, "seul")).to.equal("seul")
		end)
	end)

	describe("Spectate : options de relance", function()
		it("propose toujours la ville", function()
			local options = Spectate.respawnOptions({})
			expect(optionNamed(options, "ville") ~= nil).to.equal(true)
		end)
		it("n'ajoute le point de repos que s'il existe", function()
			expect(optionNamed(Spectate.respawnOptions({}), "repos")).to.equal(nil)
			expect(optionNamed(Spectate.respawnOptions({ restPoint = "" }), "repos")).to.equal(nil)
			expect(optionNamed(Spectate.respawnOptions({ restPoint = "Col" }), "repos") ~= nil).to.equal(
				true
			)
		end)
		it("décompte le délai du point de repos depuis la mort", function()
			local options = Spectate.respawnOptions({ restPoint = "Col", secondsDead = 2 })
			expect(optionNamed(options, "repos").delaySeconds).to.equal(Spectate.REST_DELAY - 2)
		end)
		it("ne donne jamais un délai négatif", function()
			local options = Spectate.respawnOptions({ restPoint = "Col", secondsDead = 500 })
			for _, option in options do
				expect(option.delaySeconds >= 0).to.equal(true)
			end
		end)
		it("borne le délai à la durée maximale du minuteur", function()
			local options = Spectate.respawnOptions({ secondsDead = -40 })
			expect(optionNamed(options, "ville").delaySeconds).to.equal(Spectate.TOWN_DELAY)
			expect(optionNamed(options, "ville").delaySeconds <= Spectate.MAX_TIMER).to.equal(true)
		end)
		it("n'offre la relance sur place qu'après 20 s de mort", function()
			local before =
				Spectate.respawnOptions({ boss = true, groupAlive = true, secondsDead = 19 })
			local after =
				Spectate.respawnOptions({ boss = true, groupAlive = true, secondsDead = 20 })
			expect(optionNamed(before, "sur_place")).to.equal(nil)
			expect(optionNamed(after, "sur_place") ~= nil).to.equal(true)
		end)
		it("exige un boss et un groupe vivant pour la relance sur place", function()
			local noBoss =
				Spectate.respawnOptions({ boss = false, groupAlive = true, secondsDead = 30 })
			local noGroup =
				Spectate.respawnOptions({ boss = true, groupAlive = false, secondsDead = 30 })
			expect(optionNamed(noBoss, "sur_place")).to.equal(nil)
			expect(optionNamed(noGroup, "sur_place")).to.equal(nil)
		end)
		it("donne une relance sur place immédiate", function()
			local options =
				Spectate.respawnOptions({ boss = true, groupAlive = true, secondsDead = 25 })
			expect(optionNamed(options, "sur_place").delaySeconds).to.equal(0)
		end)
		it("range les options de la plus rapide à la plus lente", function()
			local options = Spectate.respawnOptions({
				restPoint = "Col",
				boss = true,
				groupAlive = true,
				secondsDead = 30,
			})
			expect(table.concat(optionIds(options), ",")).to.equal("repos,ville,sur_place")
		end)
		it("donne les mêmes options pour le même contexte", function()
			local context = { restPoint = "Col", secondsDead = 7 }
			local first = optionIds(Spectate.respawnOptions(context))
			local second = optionIds(Spectate.respawnOptions(context))
			expect(table.concat(first, ",")).to.equal(table.concat(second, ","))
		end)
		it("traite une durée de mort invalide comme nulle", function()
			local options = Spectate.respawnOptions({ secondsDead = 0 / 0 })
			expect(optionNamed(options, "ville").delaySeconds).to.equal(Spectate.TOWN_DELAY)
		end)
	end)
end
