--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Itineraire = Loader.load("logic", "Itineraire")
local Trajet = Loader.load("logic", "Trajet")
local HudLayout = Loader.load("logic", "HudLayout")
local Routes = Loader.load("data", "carte/Routes")
local CarteNoms = Loader.load("data", "carte/CarteNoms")
local MountData = Loader.load("data", "MountData")
local Textes = Loader.load("data", "textes/Trajet")

local function ville(id)
	for _, v in CarteNoms.villes do
		if v.id == id then
			return v
		end
	end
end

local graphe

local function routes()
	graphe = graphe or Itineraire.graphe(Routes)
	return graphe
end

return function()
	describe("les routes", function()
		it("forment un seul réseau", function()
			local _, total = Itineraire.groupes(routes())
			expect(total).to.equal(1)
		end)

		it("mènent à chaque ville depuis le Val d'Aube, sans la ligne droite", function()
			local depart = ville("val_daube")
			for _, v in CarteNoms.villes do
				if v.id ~= "val_daube" then
					local c = Itineraire.chemin(routes(), depart, v)
					expect(v.id .. " " .. tostring(c.route)).to.equal(v.id .. " true")
					-- Le dernier pas, de la route à la ville, reste court.
					local avant = c.points[#c.points - 1]
					expect(Itineraire.distance(avant, v) < 300).to.equal(true)
					expect(c.longueur >= Itineraire.distance(depart, v)).to.equal(true)
				end
			end
		end)

		it("gardent la forme des tracés : jamais plus de quelques studs d'écart", function()
			for _, route in Routes do
				local brut = Itineraire.lire(route.points)
				local seul = Itineraire.graphe({ route })
				for k = 1, #brut, 7 do
					local proche = math.huge
					for i = 2, #seul.noeuds do
						proche = math.min(
							proche,
							Itineraire.ecart(brut[k], seul.noeuds[i - 1], seul.noeuds[i])
						)
					end
					if #seul.noeuds > 1 then
						expect(proche <= 6.5).to.equal(true)
					end
				end
			end
		end)

		it("va tout droit quand la route n'avance à rien", function()
			local c = Itineraire.chemin(routes(), { x = -235, z = 7135 }, { x = -200, z = 7150 })
			expect(c.route).to.equal(false)
			expect(#c.points).to.equal(2)
		end)
	end)

	describe("suivre un chemin", function()
		local points = { { x = 0, z = 0 }, { x = 100, z = 0 }, { x = 100, z = 100 } }

		it("passe au point suivant quand le précédent est atteint ou dépassé", function()
			expect(Itineraire.avancer(points, 2, { x = 20, z = 0 }, 14)).to.equal(2)
			expect(Itineraire.avancer(points, 2, { x = 92, z = 0 }, 14)).to.equal(3)
			expect(Itineraire.avancer(points, 2, { x = 101, z = 40 }, 14)).to.equal(3)
		end)

		it("pose les flèches le long du chemin, dans le sens de la marche", function()
			local devant = Itineraire.devant(points, 2, { x = 80, z = 0 }, 10, 5)
			expect(#devant).to.equal(5)
			expect(devant[1].x).to.equal(90)
			expect(devant[1].dx).to.equal(1)
			expect(devant[4].z).to.equal(20)
			expect(devant[4].dz).to.equal(1)
		end)

		it("s'arrête au bout du chemin", function()
			expect(#Itineraire.devant(points, 3, { x = 100, z = 95 }, 10, 5)).to.equal(0)
		end)

		it("annonce une durée plus courte à monture, sans galop sans fin", function()
			local mule = MountData.list[1]
			local studs = 10000
			local pied, selle = Itineraire.aPied(studs), Itineraire.aMonture(studs, mule)
			expect(pied).to.equal(625)
			expect(selle < pied).to.equal(true)
			expect(selle > studs / mule.maxSpeedStudsPerSecond).to.equal(true)
			expect(Itineraire.aMonture(240, mule)).to.equal(10)
		end)

		it("s'arrête au premier danger", function()
			local function etat(plus)
				local e = { enSelle = true, pilote = false, blesse = false, combat = false }
				e.immobile = 0
				for cle, valeur in plus do
					e[cle] = valeur
				end
				return Trajet.arret(e)
			end
			expect(etat({})).to.equal(nil)
			expect(etat({ blesse = true, pilote = true })).to.equal("blesse")
			expect(etat({ combat = true })).to.equal("combat")
			expect(etat({ monstre = 44 })).to.equal("monstre")
			expect(etat({ monstre = 80 })).to.equal(nil)
			expect(etat({ pilote = true })).to.equal("pilote")
			expect(etat({ enSelle = false })).to.equal("pied")
			expect(etat({ immobile = 5 })).to.equal("bloque")
		end)
	end)

	describe("fiche d'un lieu", function()
		local tout = { coffres = true, passeurs = true, crime = true, boutiquesLouees = true }

		it("donne le niveau de la région, les services allumés et la faction", function()
			local fiche = Trajet.fiche("hautepine", { hautepine = true }, tout)
			expect(fiche.niveauMin).to.equal(15)
			expect(fiche.niveauMax).to.equal(40)
			expect(table.find(fiche.services, "passeur") ~= nil).to.equal(true)
			expect(fiche.banniere).to.be.ok()
			expect(#Trajet.fiche("hautepine", { hautepine = true }, {}).services).to.equal(0)
		end)

		it("ne dit que le niveau d'un lieu pas encore découvert", function()
			local fiche = Trajet.fiche("port_de_mareval", {}, tout)
			expect(fiche.connue).to.equal(false)
			expect(#fiche.services).to.equal(0)
			expect(fiche.banniere).to.equal(nil)
			expect(fiche.niveauMin).to.equal(20)
		end)

		it("connaît le village de départ, et trouve la ville où l'on est", function()
			expect(Trajet.fiche("val_daube", {}, tout).connue).to.equal(true)
			expect(Trajet.villeEn(-250, 7150)).to.equal("val_daube")
			expect(Trajet.villeEn(20000, 0)).to.equal(nil)
			expect(Trajet.fiche("nulle_part", {}, tout)).to.equal(nil)
		end)
	end)

	describe("brouillard", function()
		local function couvert(rects, x, z)
			for _, r in rects do
				if x >= r.x0 and x < r.x1 and z >= r.z0 and z < r.z1 then
					return true
				end
			end
			return false
		end

		it("couvre ce qui n'est pas découvert et peu de cadres", function()
			local rects = Trajet.brouillard(Trajet.vus({}, {}))
			expect(couvert(rects, -250, 7150)).to.equal(false)
			expect(couvert(rects, -27450, 1000)).to.equal(true)
			expect(#rects <= 40).to.equal(true)
		end)

		it("s'ouvre autour des villes connues et sur le passage", function()
			local rects =
				Trajet.brouillard(Trajet.vus({ port_de_mareval = true }, { { x = 20000, z = 0 } }))
			expect(couvert(rects, -27450, 1000)).to.equal(false)
			expect(couvert(rects, 20000, 0)).to.equal(false)
		end)
	end)

	describe("écran", function()
		it("le panneau du trajet tient dans les trois écrans, hors de la minicarte", function()
			for _, screen in HudLayout.screens do
				local mine = HudLayout.rect(screen, HudLayout.get("voyage"))
				expect(mine.x1 <= screen.width).to.equal(true)
				for _, id in { "menu", "minimap", "joystick", "jump", "skillbar", "armorbar" } do
					local autre = HudLayout.rect(screen, HudLayout.get(id))
					expect(id .. " " .. tostring(HudLayout.overlaps(mine, autre))).to.equal(
						id .. " false"
					)
				end
			end
		end)

		it("a les mêmes textes en français et en anglais", function()
			for cle in Textes.fr do
				expect(cle .. " " .. tostring(Textes.en[cle] ~= nil)).to.equal(cle .. " true")
			end
			for cle in Textes.en do
				expect(cle .. " " .. tostring(Textes.fr[cle] ~= nil)).to.equal(cle .. " true")
			end
		end)
	end)
end
