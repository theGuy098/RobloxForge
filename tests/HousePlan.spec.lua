--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local HouseData = Loader.load("data", "HouseData")
local HousePlan = Loader.load("logic", "HousePlan")
local MaterialData = Loader.load("data", "MaterialData")

-- Pose une liste de meubles dans l'ordre ; renvoie le plan final ou la première erreur.
local function placeAll(layout, list)
	local acc = layout
	for _, entry in list do
		local nextLayout, reason =
			HousePlan.place(acc, entry[1], { x = entry[2], z = entry[3] }, entry[4] or 0)
		if nextLayout == nil then
			return nil,
				string.format("%s en (%d,%d) : %s", entry[1], entry[2], entry[3], reason or "?")
		end
		acc = nextLayout
	end
	return acc, nil
end

local function contains(text, part)
	return string.find(text, part, 1, true) ~= nil
end

-- Scénario de 60 meubles dans la maison au niveau 3 (28 x 28 cellules). Positions explicites.
local function sixtyItems()
	local list = {
		{ "forge_etabli", 2, 8 },
		{ "forge_enclume", 2, 12 },
		{ "forge_enclume", 5, 12 },
		{ "forge_enclume", 8, 12 },
		{ "coffre", 20, 8 },
		{ "tonneau", 20, 12 },
		{ "tonneau", 21, 12 },
		{ "tonneau", 22, 12 },
		{ "tonneau", 23, 12 },
		{ "tonneau", 24, 12 },
		{ "lit", 2, 20 },
		{ "lit", 6, 20 },
	}
	for x = 2, 9 do
		table.insert(list, { "mannequin_armure", x, 16 })
	end
	for x = 2, 13 do
		table.insert(list, { "chaise", x, 24 })
	end
	for x = 2, 21 do
		table.insert(list, { "plante", x, 4 })
	end
	for x = 2, 9 do
		table.insert(list, { "trophee_monstre", x, 0 })
	end
	return list
end

return function()
	describe("HouseData (catalogue)", function()
		it("propose au moins 30 meubles", function()
			expect(#HouseData.items >= 30).to.equal(true)
		end)

		it("n'a aucun identifiant de meuble en double", function()
			local seen = {}
			for _, def in HouseData.items do
				expect(seen[def.id]).to.equal(nil)
				seen[def.id] = true
			end
		end)

		it("donne des dimensions entières positives et un placement connu", function()
			for _, def in HouseData.items do
				expect(def.w >= 1 and def.d >= 1).to.equal(true)
				expect(def.w == math.floor(def.w) and def.d == math.floor(def.d)).to.equal(true)
				expect(def.placement == "sol" or def.placement == "mur").to.equal(true)
			end
		end)

		it("ne référence que des catégories existantes", function()
			for _, def in HouseData.items do
				expect(HouseData.categories[def.category] ~= nil).to.equal(true)
			end
		end)

		it("utilise uniquement des matériaux réels et des écus entiers positifs", function()
			local known = {}
			for _, material in MaterialData.materials do
				known[material.id] = true
			end
			for _, def in HouseData.items do
				expect(def.cost.ecus > 0 and def.cost.ecus == math.floor(def.cost.ecus)).to.equal(
					true
				)
				for _, line in def.cost.materials do
					expect(known[line.id] == true).to.equal(true)
					expect(line.count >= 1).to.equal(true)
				end
			end
		end)

		it("fait totaliser aux limites de catégorie exactement MAX_ITEMS", function()
			local total = 0
			for _, category in HouseData.categories do
				total += category.limit
			end
			expect(total).to.equal(HouseData.MAX_ITEMS)
		end)

		it("donne trois niveaux de maison avec les capacités de coffre 60, 120 et 200", function()
			expect(#HouseData.tiers).to.equal(4)
			expect(HouseData.tiers[1].storage).to.equal(60)
			expect(HouseData.tiers[2].storage).to.equal(120)
			expect(HouseData.tiers[3].storage).to.equal(200)
			expect(HouseData.tiers[4].storage).to.equal(200)
		end)

		it("donne au plan de base une taille de 40 x 40 studs", function()
			expect(HouseData.tiers[1].width * HouseData.GRID).to.equal(40)
			expect(HouseData.tiers[1].depth * HouseData.GRID).to.equal(40)
		end)
	end)

	describe("HousePlan.place", function()
		it("pose un meuble au sol dans une pièce vide", function()
			local layout = HousePlan.empty(1)
			local nextLayout, reason = HousePlan.place(layout, "chaise", { x = 3, z = 3 }, 0)
			expect(reason).to.equal(nil)
			expect(#nextLayout.items).to.equal(1)
			expect(nextLayout.items[1].x).to.equal(3)
		end)

		it("ne modifie jamais le plan reçu", function()
			local layout = HousePlan.empty(1)
			HousePlan.place(layout, "chaise", { x = 3, z = 3 }, 0)
			expect(#layout.items).to.equal(0)
		end)

		it("refuse un identifiant de meuble inconnu", function()
			local nextLayout, reason =
				HousePlan.place(HousePlan.empty(1), "licorne", { x = 3, z = 3 }, 0)
			expect(nextLayout).to.equal(nil)
			expect(reason).to.equal("meuble inconnu")
		end)

		it("refuse une rotation hors de 0 à 3", function()
			expect(HousePlan.place(HousePlan.empty(1), "chaise", { x = 3, z = 3 }, 4)).to.equal(nil)
			expect(HousePlan.place(HousePlan.empty(1), "chaise", { x = 3, z = 3 }, -1)).to.equal(
				nil
			)
			expect(HousePlan.place(HousePlan.empty(1), "chaise", { x = 3, z = 3 }, 1.5)).to.equal(
				nil
			)
		end)

		it("refuse un emplacement hors de la pièce", function()
			local _, reason =
				HousePlan.place(HousePlan.empty(1), "lit_baldaquin", { x = 18, z = 0 }, 0)
			expect(reason).to.equal("hors de la pièce")
		end)

		it("refuse les coordonnées négatives, fractionnaires ou non finies", function()
			local layout = HousePlan.empty(1)
			expect(HousePlan.place(layout, "chaise", { x = -1, z = 3 }, 0)).to.equal(nil)
			expect(HousePlan.place(layout, "chaise", { x = 2.5, z = 3 }, 0)).to.equal(nil)
			expect(HousePlan.place(layout, "chaise", { x = 0 / 0, z = 3 }, 0)).to.equal(nil)
			expect(HousePlan.place(layout, "chaise", { x = math.huge, z = 3 }, 0)).to.equal(nil)
		end)

		it("refuse un chevauchement avec un meuble déjà posé", function()
			local layout = HousePlan.place(HousePlan.empty(1), "forge_etabli", { x = 2, z = 8 }, 0)
			local _, reason = HousePlan.place(layout, "chaise", { x = 3, z = 9 }, 0)
			expect(reason).to.equal("emplacement occupé")
		end)

		it("accepte un meuble juste à côté d'un autre sans chevauchement", function()
			local layout = HousePlan.place(HousePlan.empty(1), "forge_etabli", { x = 2, z = 8 }, 0)
			local nextLayout = HousePlan.place(layout, "chaise", { x = 2, z = 10 }, 0)
			expect(nextLayout ~= nil).to.equal(true)
		end)

		it("refuse de recouvrir le seuil de la porte", function()
			local _, reason = HousePlan.place(HousePlan.empty(1), "chaise", { x = 9, z = 19 }, 0)
			expect(reason).to.equal("bloque la porte")
		end)

		it("refuse de bloquer la cellule juste devant la porte", function()
			local _, reason = HousePlan.place(HousePlan.empty(1), "chaise", { x = 10, z = 18 }, 0)
			expect(reason).to.equal("bloque la porte")
		end)

		it("pose un meuble « mur » seulement contre un bord de la pièce", function()
			local _, reason =
				HousePlan.place(HousePlan.empty(1), "forge_fourneau", { x = 5, z = 5 }, 0)
			expect(contains(reason, "contre un mur")).to.equal(true)
			local nextLayout =
				HousePlan.place(HousePlan.empty(1), "forge_fourneau", { x = 0, z = 5 }, 0)
			expect(nextLayout ~= nil).to.equal(true)
		end)

		it("applique la rotation à l'empreinte d'un meuble", function()
			local w0, d0 = HousePlan.footprint("forge_etabli", 0)
			local w1, d1 = HousePlan.footprint("forge_etabli", 1)
			local w2, d2 = HousePlan.footprint("forge_etabli", 2)
			expect(w0 == 4 and d0 == 2).to.equal(true)
			expect(w1 == 2 and d1 == 4).to.equal(true)
			expect(w2 == 4 and d2 == 2).to.equal(true)
		end)

		it("compte l'empreinte tournée dans la détection des chevauchements", function()
			-- L'établi tourné d'un quart occupe x 2..3, z 8..11.
			local layout = HousePlan.place(HousePlan.empty(1), "forge_etabli", { x = 2, z = 8 }, 1)
			local _, reason = HousePlan.place(layout, "chaise", { x = 3, z = 11 }, 0)
			expect(reason).to.equal("emplacement occupé")
			expect(HousePlan.place(layout, "chaise", { x = 4, z = 11 }, 0) ~= nil).to.equal(true)
		end)

		it("refuse un meuble qui couperait la pièce et isolerait l'établi", function()
			local list = {
				{ "forge_etabli", 2, 3 },
				{ "banc", 0, 10 },
				{ "banc", 3, 10 },
				{ "banc", 6, 10 },
				{ "banc", 9, 10 },
				{ "banc", 12, 10 },
				{ "banc", 15, 10 },
				{ "chaise", 18, 10 },
			}
			local layout, err = placeAll(HousePlan.empty(1), list)
			expect(err).to.equal(nil)
			local _, reason = HousePlan.place(layout, "chaise", { x = 19, z = 10 }, 0)
			expect(contains(reason, "inaccessible")).to.equal(true)
		end)

		it("refuse un meuble de la catégorie dont la limite est atteinte", function()
			local layout, err = placeAll(HousePlan.empty(3), {
				{ "forge_etabli", 2, 2 },
				{ "forge_enclume", 2, 6 },
				{ "forge_enclume", 5, 6 },
				{ "forge_enclume", 8, 6 },
			})
			expect(err).to.equal(nil)
			local _, reason = HousePlan.place(layout, "atelier_tannerie", { x = 12, z = 6 }, 0)
			expect(contains(reason, "limite atteinte")).to.equal(true)
		end)

		it("refuse un 61e meuble : la maison est pleine", function()
			local layout, err = placeAll(HousePlan.empty(3), sixtyItems())
			expect(err).to.equal(nil)
			expect(#layout.items).to.equal(HouseData.MAX_ITEMS)
			local _, reason = HousePlan.place(layout, "chaise", { x = 2, z = 26 - 2 }, 0)
			expect(contains(reason, "maison pleine")).to.equal(true)
		end)
	end)

	describe("HousePlan.remove et HousePlan.move", function()
		it("retire un meuble et conserve le plan d'origine", function()
			local layout = placeAll(HousePlan.empty(1), { { "chaise", 3, 3 }, { "chaise", 6, 3 } })
			local reduced = HousePlan.remove(layout, 1)
			expect(#reduced.items).to.equal(1)
			expect(#layout.items).to.equal(2)
		end)

		it("refuse de retirer un indice inexistant", function()
			local layout = placeAll(HousePlan.empty(1), { { "chaise", 3, 3 } })
			local reduced, reason = HousePlan.remove(layout, 2)
			expect(reduced).to.equal(nil)
			expect(reason).to.equal("meuble introuvable")
		end)

		it("déplace un meuble vers un emplacement libre", function()
			local layout = placeAll(HousePlan.empty(1), { { "chaise", 3, 3 } })
			local moved = HousePlan.move(layout, 1, { x = 10, z = 10 }, 0)
			expect(moved.items[1].x).to.equal(10)
			expect(layout.items[1].x).to.equal(3)
		end)

		it("pouvoir rester sur place : déplacer vers son propre emplacement réussit", function()
			local layout = placeAll(HousePlan.empty(1), { { "chaise", 3, 3 } })
			expect(HousePlan.move(layout, 1, { x = 3, z = 3 }, 0) ~= nil).to.equal(true)
		end)

		it("refuse un déplacement vers un emplacement occupé sans toucher au plan", function()
			local layout = placeAll(HousePlan.empty(1), { { "chaise", 3, 3 }, { "chaise", 6, 3 } })
			local moved, reason = HousePlan.move(layout, 1, { x = 6, z = 3 }, 0)
			expect(moved).to.equal(nil)
			expect(reason).to.equal("emplacement occupé")
			expect(layout.items[1].x).to.equal(3)
		end)
	end)

	describe("HousePlan.validate et sérialisation", function()
		it("valide un plan vide", function()
			expect((HousePlan.validate(HousePlan.empty(2)))).to.equal(true)
		end)

		it("refuse un niveau de maison inconnu", function()
			expect(HousePlan.empty(9)).to.equal(nil)
		end)

		it("refuse un plan dont deux meubles se chevauchent", function()
			local bad = {
				tier = 1,
				items = {
					{ id = "chaise", x = 3, z = 3, rot = 0 },
					{ id = "chaise", x = 3, z = 3, rot = 0 },
				},
			}
			local ok, reason = HousePlan.validate(bad)
			expect(ok).to.equal(false)
			expect(contains(reason, "meuble 2")).to.equal(true)
		end)

		it("sérialise et relit un plan à l'identique", function()
			local layout = placeAll(
				HousePlan.empty(2),
				{ { "lit", 2, 2 }, { "table", 6, 6 }, { "coffre", 12, 12 } }
			)
			local text = HousePlan.encode(layout)
			local decoded, reason = HousePlan.decode(text)
			expect(reason).to.equal(nil)
			expect(HousePlan.encode(decoded)).to.equal(text)
		end)

		-- Positions du catalogue au moment où les maisons étaient sauvegardées par numéro. Ne jamais la changer.
		local ANCIEN_ORDRE = string.split(
			"forge_etabli forge_enclume forge_fourneau atelier_tannerie atelier_alchimie atelier_couture coffre "
				.. "coffre_grand armoire tonneau caisse rayonnage mannequin_armure etagere_armes ratelier "
				.. "porte_bouclier lit lit_baldaquin table chaise banc bibliotheque tapis tapis_fourrure lampe "
				.. "chandelier plante jardiniere vitrail horloge trophee_boss trophee_monstre blason",
			" "
		)

		local function ancienTexte(layout)
			local parts = { tostring(layout.tier) }
			for _, item in layout.items do
				local index = table.find(ANCIEN_ORDRE, item.id)
				table.insert(parts, string.format("%d,%d,%d,%d", index, item.x, item.z, item.rot))
			end
			return table.concat(parts, ";")
		end

		local function memePlan(a, b)
			expect(a.tier).to.equal(b.tier)
			expect(#a.items).to.equal(#b.items)
			for index, item in b.items do
				for _, field in { "id", "x", "z", "rot" } do
					expect(a.items[index][field]).to.equal(item[field])
				end
			end
		end

		-- Joue `scenario` avec un catalogue dans l'ordre inverse, puis le remet.
		local function catalogueRetourne(scenario)
			local items = HouseData.items
			local function retourne()
				for index = 1, math.floor(#items / 2) do
					items[index], items[#items - index + 1] =
						items[#items - index + 1], items[index]
				end
			end
			retourne()
			local ok, message = pcall(scenario)
			retourne()
			assert(ok, message)
		end

		it("sauvegarde l'identifiant du meuble, pas sa place au catalogue", function()
			local layout = placeAll(HousePlan.empty(1), { { "coffre", 2, 2 } })
			expect(HousePlan.encode(layout)).to.equal("1;coffre,2,2,0")
		end)

		it("relit l'ancien format sans rien perdre", function()
			local layout = placeAll(HousePlan.empty(3), sixtyItems())
			local decoded, reason = HousePlan.decode(ancienTexte(layout))
			expect(reason).to.equal(nil)
			memePlan(decoded, layout)
		end)

		it("relit chaque numéro de l'ancien format comme le même meuble", function()
			for index, id in ANCIEN_ORDRE do
				local decoded = HousePlan.decode(string.format("3;%d,0,0,0", index))
				expect(decoded ~= nil).to.equal(true)
				expect(decoded.items[1].id).to.equal(id)
			end
		end)

		it("relit la même maison quand le catalogue est réordonné", function()
			local layout = placeAll(HousePlan.empty(3), sixtyItems())
			local ancien, nouveau = ancienTexte(layout), HousePlan.encode(layout)
			catalogueRetourne(function()
				memePlan(HousePlan.decode(ancien), layout)
				memePlan(HousePlan.decode(nouveau), layout)
				expect(HousePlan.encode(layout)).to.equal(nouveau)
			end)
		end)

		it("refuse un identifiant ou un numéro inconnu", function()
			expect(HousePlan.decode("1;trone,2,2,0")).to.equal(nil)
			expect(HousePlan.decode("1;0,2,2,0")).to.equal(nil)
			expect(HousePlan.decode("1;34,2,2,0")).to.equal(nil)
		end)

		it("tient la maison pleine des plus longs identifiants sous la borne du profil", function()
			local longest = 0
			for _, def in HouseData.items do
				longest = math.max(longest, #def.id)
				expect(string.match(def.id, "^%a[%w_]*$") ~= nil).to.equal(true)
			end
			-- « ;identifiant,27,27,3 » : huit caractères en plus de l'identifiant et le « ; ».
			expect(1 + HouseData.MAX_ITEMS * (longest + 9) <= 2048).to.equal(true)
		end)

		it("refuse un texte illisible ou falsifié", function()
			expect(HousePlan.decode("") ~= nil).to.equal(false)
			expect(HousePlan.decode("abc") ~= nil).to.equal(false)
			expect(HousePlan.decode("1;999,0,0,0") ~= nil).to.equal(false)
			expect(HousePlan.decode("1;0,0,0,0") ~= nil).to.equal(false)
			expect(HousePlan.decode("9;1,1,1,0") ~= nil).to.equal(false)
		end)

		it("refuse à la lecture un meuble qui recouvre le seuil", function()
			-- Index 1 = établi (4 x 2) en (8, 19) : recouvre les colonnes de porte 9 et 10 sur le seuil.
			local decoded = HousePlan.decode("1;1,8,19,0")
			expect(decoded).to.equal(nil)
		end)

		it("tient un plan de 60 meubles sous 2 Ko et le relit sans perte", function()
			local layout, err = placeAll(HousePlan.empty(3), sixtyItems())
			expect(err).to.equal(nil)
			local text = HousePlan.encode(layout)
			expect(#text < 2048).to.equal(true)
			local decoded = HousePlan.decode(text)
			expect(decoded ~= nil).to.equal(true)
			expect(#decoded.items).to.equal(60)
			expect(HousePlan.encode(decoded)).to.equal(text)
		end)

		it("produit toujours le même plan pour la même suite d'opérations", function()
			local first = HousePlan.encode(placeAll(HousePlan.empty(3), sixtyItems()))
			local second = HousePlan.encode(placeAll(HousePlan.empty(3), sixtyItems()))
			expect(first).to.equal(second)
		end)
	end)
end
