--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Telegraph = Loader.load("logic", "Telegraph")

local function disque(rayon: number)
	return { kind = "circle", x = 0, z = 0, radius = rayon }
end

local function attaque(kind: string, windup: number, shapes: { any })
	return { kind = kind, windup = windup, shapes = shapes }
end

return function()
	describe("minWindup", function()
		it("impose 0,6 s pour une attaque légère au clavier", function()
			expect(Telegraph.minWindup("leger", false)).to.equal(0.6)
		end)

		it("impose 0,9 s pour une attaque lourde au clavier", function()
			expect(Telegraph.minWindup("lourd", false)).to.equal(0.9)
		end)

		it("ajoute 0,25 s sur écran tactile", function()
			expect(Telegraph.minWindup("leger", true)).to.be.near(0.85, 1e-9)
			expect(Telegraph.minWindup("lourd", true)).to.be.near(1.15, 1e-9)
		end)

		it("lève une erreur pour une catégorie inconnue", function()
			expect(function()
				Telegraph.minWindup("moyen", false)
			end).to.throw("catégorie")
		end)
	end)

	describe("contains : cercle", function()
		local shape = { kind = "circle", x = 2, z = -1, radius = 5 }

		it("contient le centre", function()
			expect(Telegraph.contains(shape, { x = 2, z = -1 })).to.equal(true)
		end)

		it("inclut un point exactement sur le bord", function()
			expect(Telegraph.contains(shape, { x = 7, z = -1 })).to.equal(true)
		end)

		it("exclut un point juste au-delà du bord", function()
			expect(Telegraph.contains(shape, { x = 7.01, z = -1 })).to.equal(false)
		end)

		it("ignore la hauteur : seul le plan XZ compte", function()
			local point = { x = 2, z = -1, y = 100 }
			expect(Telegraph.contains(shape, point)).to.equal(true)
		end)
	end)

	describe("contains : anneau", function()
		local ring = { kind = "ring", x = 0, z = 0, inner = 6, outer = 29 }

		it("exclut le centre, zone du corps du boss", function()
			expect(Telegraph.contains(ring, { x = 0, z = 0 })).to.equal(false)
		end)

		it("inclut le bord intérieur", function()
			expect(Telegraph.contains(ring, { x = 6, z = 0 })).to.equal(true)
		end)

		it("exclut juste sous le bord intérieur", function()
			expect(Telegraph.contains(ring, { x = 5.99, z = 0 })).to.equal(false)
		end)

		it("inclut le bord extérieur et exclut ce qui le dépasse", function()
			expect(Telegraph.contains(ring, { x = 0, z = 29 })).to.equal(true)
			expect(Telegraph.contains(ring, { x = 0, z = 29.01 })).to.equal(false)
		end)
	end)

	describe("contains : cône", function()
		-- Cône de 90° vers +z, portée 10 : demi-ouverture de 45°.
		local cone = { kind = "cone", x = 0, z = 0, dirX = 0, dirZ = 1, radius = 10, angle = 90 }

		it("inclut le sommet", function()
			expect(Telegraph.contains(cone, { x = 0, z = 0 })).to.equal(true)
		end)

		it("inclut un point devant, dans l'axe", function()
			expect(Telegraph.contains(cone, { x = 0, z = 10 })).to.equal(true)
		end)

		it("exclut un point derrière le sommet", function()
			expect(Telegraph.contains(cone, { x = 0, z = -1 })).to.equal(false)
		end)

		it("inclut un point exactement à 45 degrés", function()
			expect(Telegraph.contains(cone, { x = 5, z = 5 })).to.equal(true)
		end)

		it("exclut un point juste au-delà de 45 degrés", function()
			expect(Telegraph.contains(cone, { x = 5.2, z = 5 })).to.equal(false)
		end)

		it("exclut un point devant mais hors portée", function()
			expect(Telegraph.contains(cone, { x = 0, z = 10.5 })).to.equal(false)
		end)

		it("accepte une direction non normalisée", function()
			local long =
				{ kind = "cone", x = 0, z = 0, dirX = 0, dirZ = 7, radius = 10, angle = 90 }
			expect(Telegraph.contains(long, { x = 0, z = 9 })).to.equal(true)
		end)

		it("un cône de 360 degrés est un disque", function()
			local full =
				{ kind = "cone", x = 0, z = 0, dirX = 1, dirZ = 0, radius = 4, angle = 360 }
			expect(Telegraph.contains(full, { x = -3, z = 0 })).to.equal(true)
			expect(Telegraph.contains(full, { x = 0, z = -4.5 })).to.equal(false)
		end)
	end)

	describe("contains : ligne", function()
		-- Bande de 4 de large, 10 de long, vers +x.
		local line = { kind = "line", x = 0, z = 0, dirX = 1, dirZ = 0, length = 10, width = 4 }

		it("inclut le point de départ", function()
			expect(Telegraph.contains(line, { x = 0, z = 0 })).to.equal(true)
		end)

		it("inclut le bout exact de la ligne", function()
			expect(Telegraph.contains(line, { x = 10, z = 0 })).to.equal(true)
		end)

		it("exclut juste au-delà du bout", function()
			expect(Telegraph.contains(line, { x = 10.01, z = 0 })).to.equal(false)
		end)

		it("inclut le bord latéral et exclut ce qui le dépasse", function()
			expect(Telegraph.contains(line, { x = 5, z = 2 })).to.equal(true)
			expect(Telegraph.contains(line, { x = 5, z = -2.01 })).to.equal(false)
		end)

		it("exclut un point situé derrière le départ", function()
			expect(Telegraph.contains(line, { x = -0.5, z = 0 })).to.equal(false)
		end)
	end)

	describe("make", function()
		it("construit une zone avec sa forme, sa durée et son instant de début", function()
			local telegraph = Telegraph.make("circle", { x = 1, z = 2, radius = 3 }, 1.2, {
				startedAt = 10,
			})
			expect(telegraph.shape.kind).to.equal("circle")
			expect(telegraph.shape.radius).to.equal(3)
			expect(telegraph.windup).to.equal(1.2)
			expect(telegraph.startedAt).to.equal(10)
		end)

		it("ne modifie pas la table de paramètres fournie", function()
			local params = { x = 0, z = 0, radius = 3 }
			Telegraph.make("circle", params, 1)
			expect(params.kind).never.to.equal("circle")
		end)

		it("lève une erreur sur une durée nulle ou négative", function()
			expect(function()
				Telegraph.make("circle", { x = 0, z = 0, radius = 3 }, 0)
			end).to.throw("durée")
		end)

		it("lève une erreur sur une forme invalide", function()
			expect(function()
				Telegraph.make("circle", { x = 0, z = 0, radius = -1 }, 1)
			end).to.throw("rayon")
		end)

		it("lève une erreur sur un niveau de danger inconnu", function()
			expect(function()
				Telegraph.make("circle", { x = 0, z = 0, radius = 3 }, 1, { danger = "bleu" })
			end).to.throw("danger")
		end)
	end)

	describe("danger, couleur et motif", function()
		local params = { x = 0, z = 0, radius = 3 }

		it("utilise le motif plein pour le danger rouge", function()
			local telegraph = Telegraph.make("circle", params, 1, { danger = "rouge" })
			expect(telegraph.pattern).to.equal("solid")
		end)

		it("utilise des motifs distincts pour chaque niveau de danger", function()
			local jaune = Telegraph.make("circle", params, 1, { danger = "jaune" })
			local orange = Telegraph.make("circle", params, 1, { danger = "orange" })
			local rouge = Telegraph.make("circle", params, 1, { danger = "rouge" })
			expect(jaune.pattern).never.to.equal(orange.pattern)
			expect(orange.pattern).never.to.equal(rouge.pattern)
			expect(jaune.pattern).never.to.equal(rouge.pattern)
		end)

		it("donne des couleurs différentes à chaque niveau", function()
			local jaune = Telegraph.make("circle", params, 1, { danger = "jaune" })
			local rouge = Telegraph.make("circle", params, 1, { danger = "rouge" })
			expect(jaune.color[1]).never.to.equal(rouge.color[1])
		end)

		it("prend le niveau orange par défaut", function()
			expect(Telegraph.make("circle", params, 1).danger).to.equal("orange")
		end)
	end)

	describe("progress", function()
		local telegraph = Telegraph.make(
			"circle",
			{ x = 0, z = 0, radius = 3 },
			2,
			{ startedAt = 5 }
		)

		it("vaut 0 au début de l'annonce", function()
			expect(Telegraph.progress(telegraph, 5)).to.equal(0)
		end)

		it("vaut 0,5 à mi-chemin", function()
			expect(Telegraph.progress(telegraph, 6)).to.equal(0.5)
		end)

		it("vaut 1 à la fin exacte de l'annonce", function()
			expect(Telegraph.progress(telegraph, 7)).to.equal(1)
		end)

		it("reste borné avant le début et après la fin", function()
			expect(Telegraph.progress(telegraph, 0)).to.equal(0)
			expect(Telegraph.progress(telegraph, 100)).to.equal(1)
		end)

		it("ne renvoie pas de valeur fausse pour un temps non fini", function()
			expect(Telegraph.progress(telegraph, 0 / 0)).to.equal(0)
		end)
	end)

	describe("validate", function()
		local cercle = disque(10)

		it("accepte une attaque lourde à 1,2 s, sur clavier comme sur tactile", function()
			local def = attaque("lourd", 1.2, { cercle })
			expect(#Telegraph.validate(def, false)).to.equal(0)
			expect(#Telegraph.validate(def, true)).to.equal(0)
		end)

		it("signale une attaque lourde à 0,9 s sur tactile", function()
			local problems = Telegraph.validate(attaque("lourd", 0.9, { cercle }), true)
			expect(#problems).to.equal(1)
			expect(problems[1]).to.be.a("string")
		end)

		it("accepte une attaque lourde à 0,9 s au clavier", function()
			expect(#Telegraph.validate(attaque("lourd", 0.9, { cercle }), false)).to.equal(0)
		end)

		it("signale une attaque légère sous 0,6 s", function()
			expect(#Telegraph.validate(attaque("leger", 0.55, { cercle }), false)).to.equal(1)
		end)

		it("accepte une attaque légère à exactement 0,6 s au clavier", function()
			expect(#Telegraph.validate(attaque("leger", 0.6, { cercle }), false)).to.equal(0)
		end)

		it("signale une catégorie inconnue", function()
			expect(#Telegraph.validate(attaque("moyen", 2, { cercle }), false) > 0).to.equal(true)
		end)

		it("signale une attaque sans forme", function()
			expect(#Telegraph.validate(attaque("lourd", 1.2, {}), false)).to.equal(1)
		end)

		it("signale une forme invalide dans la liste", function()
			local bad = { kind = "line", x = 0, z = 0, dirX = 0, dirZ = 0, length = 4, width = 2 }
			local problems = Telegraph.validate(attaque("lourd", 1.2, { cercle, bad }), false)
			expect(#problems).to.equal(1)
		end)

		it("signale une durée absente ou non positive", function()
			expect(#Telegraph.validate(attaque("lourd", 0, { cercle }), false) > 0).to.equal(true)
		end)
	end)

	describe("shapeProblems", function()
		it("signale un genre de forme inconnu", function()
			expect(#Telegraph.shapeProblems({ kind = "carre", x = 0, z = 0 } :: any)).to.equal(1)
		end)

		it("signale un anneau dont l'extérieur n'est pas plus grand que l'intérieur", function()
			local problems =
				Telegraph.shapeProblems({ kind = "ring", x = 0, z = 0, inner = 8, outer = 8 })
			expect(#problems).to.equal(1)
		end)

		it("signale un cône d'ouverture nulle", function()
			local problems = Telegraph.shapeProblems({
				kind = "cone",
				x = 0,
				z = 0,
				dirX = 0,
				dirZ = 1,
				radius = 5,
				angle = 0,
			})
			expect(#problems).to.equal(1)
		end)

		it("signale un décalage négatif", function()
			local problems =
				Telegraph.shapeProblems({ kind = "circle", x = 0, z = 0, radius = 2, delay = -1 })
			expect(#problems).to.equal(1)
		end)

		it("ne signale rien pour une forme correcte", function()
			expect(#Telegraph.shapeProblems({ kind = "circle", x = 0, z = 0, radius = 2 })).to.equal(
				0
			)
		end)
	end)
end
