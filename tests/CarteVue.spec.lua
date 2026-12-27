--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local CarteVue = Loader.load("logic", "CarteVue")
local HudLayout = Loader.load("logic", "HudLayout")
local CarteNoms = Loader.load("data", "carte/CarteNoms")
local CarteImages = Loader.load("data", "carte/CarteImages")
local LieuxVisite = Loader.load("data", "carte/LieuxVisite")
local Textes = Loader.load("data", "textes/Carte")

return function()
	local function pres(a, b, tolerance)
		expect(math.abs(a - b) <= tolerance).to.equal(true)
	end

	describe("vue de la grande carte", function()
		local vue = { x = -250, z = 7150, echelle = 2, w = 420, h = 290 }

		it("passe du monde à l'écran et retour", function()
			local px, py = CarteVue.versEcran(vue, -100, 7450)
			expect(px).to.equal(285)
			expect(py).to.equal(295)
			local x, z = CarteVue.versMonde(vue, px, py)
			expect(x).to.equal(-100)
			expect(z).to.equal(7450)
		end)

		it("garde le même lieu sous le doigt pendant le zoom", function()
			local x, z = CarteVue.versMonde(vue, 60, 200)
			local pres_ = CarteVue.zoomer(vue, 2.5, 60, 200)
			local x2, z2 = CarteVue.versMonde(pres_, 60, 200)
			pres(x, x2, 1e-6)
			pres(z, z2, 1e-6)
			expect(pres_.echelle).to.equal(0.8)
		end)

		it("borne le zoom et le déplacement", function()
			expect(CarteVue.zoomer(vue, 1000, 0, 0).echelle).to.equal(CarteVue.PROCHE)
			expect(CarteVue.zoomer(vue, 1e-9, 0, 0).echelle).to.equal(CarteVue.large(420, 290))
			-- Le bord de l'écran s'arrête au bord du continent (420 pixels à 2 studs : 420 studs de part et d'autre).
			expect(CarteVue.glisser(vue, -1e9, 0).x).to.equal(CarteVue.ETENDUE - 420)
		end)

		it("s'ouvre sur les lieux autour du joueur, tous visibles", function()
			local voisins = CarteVue.voisins(LieuxVisite, -250, 7150, 5000)
			expect(#voisins >= 5 and #voisins < #LieuxVisite).to.equal(true)
			local cadree = CarteVue.cadrer(voisins, 420, 290, 70)
			for _, lieu in voisins do
				local px, py = CarteVue.versEcran(cadree, lieu.x, lieu.z)
				expect(px >= 69 and px <= 351 and py >= 69 and py <= 221).to.equal(true)
			end
		end)

		it("garde le lieu le plus proche quand aucun n'est à portée", function()
			local seul = CarteVue.voisins(LieuxVisite, -30000, 1000, 100)
			expect(#seul).to.equal(1)
			expect(seul[1].id).to.equal("mareval")
			expect(#CarteVue.voisins({}, 0, 0, 100)).to.equal(0)
		end)

		it("place les étiquettes sans qu'aucune n'en touche une autre", function()
			local demandes = {}
			for i = 1, 40 do
				table.insert(demandes, {
					id = "e" .. i,
					x = (i * 37) % 420,
					y = (i * 53) % 290,
					w = 90,
					h = 44,
					priorite = i,
				})
			end
			local garde = { x0 = 360, y0 = 130, x1 = 410, y1 = 280 }
			local places = CarteVue.disposer(demandes, { garde }, 420, 290, 8)
			local liste = { garde }
			for _, rect in places do
				table.insert(liste, rect)
			end
			expect(#liste > 5).to.equal(true)
			for i = 1, #liste do
				for j = i + 1, #liste do
					expect(HudLayout.overlaps(liste[i], liste[j])).to.equal(false)
				end
			end
		end)
	end)

	describe("minicarte", function()
		local tuiles = {
			{ id = "monde", image = "", x0 = -33000, z0 = -33000, cote = 66000, pixels = 1024 },
			{ id = "val", image = "", x0 = -3200, z0 = 4600, cote = 4096, pixels = 1024 },
			{ id = "village", image = "", x0 = -764, z0 = 6580, cote = 1024, pixels = 1024 },
		}

		it("choisit l'image la plus fine qui contient tout le rond", function()
			expect(CarteVue.tuilePour(tuiles, -250, 7150, 170).id).to.equal("village")
			-- À 100 studs du bord de l'image du village, le rond en sortirait.
			expect(CarteVue.tuilePour(tuiles, -664, 7150, 170).id).to.equal("val")
			expect(CarteVue.tuilePour(tuiles, -1000, -1000, 170).id).to.equal("monde")
		end)

		it("met le joueur au milieu, à moins d'un stud, dans toutes les vraies images", function()
			for _, tuile in CarteImages.tuiles do
				for _, lieu in LieuxVisite do
					local rayon = 170
					local u, v, large = CarteVue.fenetre(tuile, lieu.x, lieu.z, rayon)
					-- Le milieu de la fenêtre, ramené dans le monde, est le joueur.
					local parPixel = tuile.cote / tuile.pixels
					pres(tuile.x0 + (u + large / 2) * parPixel, lieu.x, 1)
					pres(tuile.z0 + (v + large / 2) * parPixel, lieu.z, 1)
				end
			end
		end)

		it("place un point utile au bon endroit, tournée ou non", function()
			local px, py, dedans = CarteVue.surMinicarte(85, 0, 170, 52, 0, 10)
			expect(dedans).to.equal(true)
			pres(px, 26, 1e-6)
			pres(py, 0, 1e-6)
			-- Le joueur regarde l'est : la carte tourne d'un quart de tour, l'est passe en haut.
			local cap = CarteVue.cap(1, 0)
			pres(cap, 90, 1e-6)
			px, py = CarteVue.surMinicarte(85, 0, 170, 52, -cap, 10)
			pres(px, 0, 1e-6)
			pres(py, -26, 1e-6)
			px, py, dedans = CarteVue.surMinicarte(9000, 0, 170, 52, 0, 10)
			expect(dedans).to.equal(false)
			pres(px, 42, 1e-6)
		end)

		it("n'affiche jamais deux dessins l'un sur l'autre", function()
			local dessins = {
				{ x = 40, y = 0, voulu = true, garder = false },
				{ x = 30, y = 4, voulu = true, garder = false }, -- plus proche : c'est lui qui reste
				{ x = 3, y = 2, voulu = true, garder = false }, -- sous la flèche du joueur
				{ x = -30, y = 0, voulu = true, garder = false },
				{ x = -34, y = 6, voulu = true, garder = true }, -- le repère passe avant tout
				{ x = 0, y = -35, voulu = false, garder = false }, -- hors du rond
				{ x = 0, y = 35, voulu = true, garder = false },
			}
			local vus = CarteVue.eclaircir(dessins, 18, 13)
			for rang, attendu in { false, true, false, false, true, false, true } do
				expect(rang .. tostring(vus[rang])).to.equal(rang .. tostring(attendu))
			end
		end)

		it("ne recouvre que la grappe de combat, qui la remplace", function()
			for _, ecran in HudLayout.screens do
				for _, id in { "minicarte", "minicarte_nom" } do
					local rect = HudLayout.rect(ecran, HudLayout.get(id))
					for _, autre in
						{ "menu", "minimap", "zone_label", "guide", "status", "jump", "joystick" }
					do
						local voisin = HudLayout.rect(ecran, HudLayout.get(autre))
						expect(id .. "/" .. autre .. tostring(HudLayout.overlaps(rect, voisin))).to.equal(
							id .. "/" .. autre .. "false"
						)
					end
				end
			end
		end)
	end)

	describe("secret d'auteur", function()
		it("n'écrit aucun nom réservé", function()
			local interdits = {
				"sorel",
				"ysaline",
				"verin",
				"apais",
				"fosse",
				"silence",
				"cathedrale",
				"cathédrale",
				"primat",
				"arrêté",
				"coeur",
				"cœur",
				"sceau",
				"apprentie",
				"murmurant",
				"enclume fendue",
			}
			local function controle(texte)
				for _, mot in interdits do
					local trouve = string.find(string.lower(texte), mot, 1, true) ~= nil
					expect(texte .. " / " .. mot .. " " .. tostring(trouve)).to.equal(
						texte .. " / " .. mot .. " false"
					)
				end
			end
			for _, liste in { CarteNoms.regions, CarteNoms.villes, CarteNoms.points, LieuxVisite } do
				for _, lieu in liste do
					controle(lieu.id)
					controle(lieu.fr)
					controle(lieu.en)
				end
			end
			for _, tuile in CarteImages.tuiles do
				controle(tuile.id)
			end
		end)

		it("a les mêmes textes dans les deux langues", function()
			for cle in Textes.fr do
				expect(cle .. type(Textes.en[cle])).to.equal(cle .. "string")
			end
			for cle in Textes.en do
				expect(cle .. type(Textes.fr[cle])).to.equal(cle .. "string")
			end
		end)
	end)
end
