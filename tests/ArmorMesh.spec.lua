--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ArmorMeshPlan = Loader.load("logic", "ArmorMeshPlan")
local ArmorData = Loader.load("data", "ArmorData")

return function()
	describe("Maillages d'armure (planification)", function()
		it("lit le nom « <id>__<Os>__<rôle> »", function()
			local os, role, raison = ArmorMeshPlan.parseName(
				"armure_tissu_casque_01",
				"armure_tissu_casque_01__Head__main"
			)
			expect(os).to.equal("Head")
			expect(role).to.equal("main")
			expect(raison).to.equal(nil)
		end)

		it(
			"refuse un nom d'une autre pièce, un os inconnu, un rôle inconnu et un format incomplet",
			function()
				local id = "armure_tissu_casque_01"
				local os, role, raison =
					ArmorMeshPlan.parseName(id, "armure_tissu_casque_02__Head__main")
				expect(os).to.equal(nil)
				expect(role).to.equal(nil)
				expect(raison ~= nil).to.equal(true)
				expect(ArmorMeshPlan.parseName(id, id .. "__Hips__main")).to.equal(nil)
				expect(ArmorMeshPlan.parseName(id, id .. "__Head__shiny")).to.equal(nil)
				expect(ArmorMeshPlan.parseName(id, id .. "__Head")).to.equal(nil)
				expect(ArmorMeshPlan.parseName(id, id .. "__Head__main__x")).to.equal(nil)
			end
		)

		it("accepte les 15 os R15 et les 7 rôles", function()
			expect(#ArmorMeshPlan.os).to.equal(15)
			expect(#ArmorMeshPlan.roles).to.equal(7)
			local id = "armure_cuir_bottes_03"
			for _, os in ArmorMeshPlan.os do
				for _, role in ArmorMeshPlan.roles do
					local nomOs, nomRole =
						ArmorMeshPlan.parseName(id, id .. "__" .. os .. "__" .. role)
					expect(nomOs).to.equal(os)
					expect(nomRole).to.equal(role)
				end
			end
		end)

		it(
			"garde un MeshPart par (os, rôle) et signale les doublons et les noms étrangers",
			function()
				local id = "armure_plaque_plastron_07"
				local plan = ArmorMeshPlan.plan(id, {
					id .. "__UpperTorso__main",
					id .. "__UpperTorso__main",
					id .. "__LeftUpperArm__trim",
					"Bidule",
					id .. "__RightHand__gold",
				})
				expect(#plan.entrees).to.equal(3)
				expect(plan.entrees[1].bone).to.equal("UpperTorso")
				expect(plan.entrees[2].role).to.equal("trim")
				expect(plan.entrees[3].bone).to.equal("RightHand")
				expect(#plan.rejets).to.equal(2)
				expect(plan.rejets[1].name).to.equal(id .. "__UpperTorso__main")
			end
		)

		it("donne un plan vide sans MeshPart", function()
			local plan = ArmorMeshPlan.plan("armure_tissu_casque_01", {})
			expect(#plan.entrees).to.equal(0)
			expect(#plan.rejets).to.equal(0)
		end)

		it("accepte un MeshPart pour chacune des 108 pièces", function()
			for _, piece in ArmorData.pieces do
				local plan = ArmorMeshPlan.plan(piece.id, { piece.id .. "__LeftHand__cloth" })
				expect(#plan.entrees).to.equal(1)
				expect(plan.entrees[1].bone).to.equal("LeftHand")
			end
		end)

		it("utilise un facteur d'échelle positif, sinon 1", function()
			expect(ArmorMeshPlan.facteur(2)).to.equal(2)
			expect(ArmorMeshPlan.facteur(1)).to.equal(1)
			expect(ArmorMeshPlan.facteur(0)).to.equal(1)
			expect(ArmorMeshPlan.facteur(-3)).to.equal(1)
			expect(ArmorMeshPlan.facteur(math.huge)).to.equal(1)
			expect(ArmorMeshPlan.facteur(0 / 0)).to.equal(1)
		end)
	end)
end
