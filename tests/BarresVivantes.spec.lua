--!nocheck
-- Barres vivantes : arcs de boss, coupe de la courbe, états, visibilité, choix des 12 cibles, animation.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Barres = Loader.load("logic", "BarresVivantes")
local BossPhaseData = Loader.load("data", "BossPhaseData")

local Point = {}
Point.__index = Point
local function point(x, z)
	return setmetatable({ x = x, z = z }, Point)
end
function Point:Lerp(other, t)
	return point(self.x + (other.x - self.x) * t, self.z + (other.z - self.z) * t)
end

local function bezier(p0, p1, p2, p3, t)
	local a, b, c = p0:Lerp(p1, t), p1:Lerp(p2, t), p2:Lerp(p3, t)
	return a:Lerp(b, t):Lerp(b:Lerp(c, t), t)
end

local function ecart(a, b)
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

local function courbe()
	local p = {}
	for i, q in Barres.arc(5) do
		p[i] = point(q.x, q.z)
	end
	return p[1], p[2], p[3], p[4]
end

local function cible(changes)
	local base = { genre = "monstre", distance = 20, vie = 1 }
	for key, value in changes do
		base[key] = value
	end
	return base
end

return function()
	describe("BarresVivantes", function()
		it("lit le nombre d'arcs dans les phases des boss", function()
			for _, id in BossPhaseData.order do
				local seuils = Barres.seuils(BossPhaseData.bosses[id].phases)
				expect(#seuils).to.equal(#BossPhaseData.bosses[id].phases)
			end
			expect(#Barres.seuils(nil)).to.equal(1)
			expect(#Barres.seuils(nil, true)).to.equal(2)
		end)

		it("coupe la vie en arcs sans changer le total", function()
			local seuils = { 1, 0.66, 0.33 }
			local a = Barres.arcs(seuils, 1)
			expect(a.index).to.equal(1)
			expect(a.restants).to.equal(2)
			expect(a.rempli).to.equal(1)
			local seuil = Barres.arcs(seuils, 0.66)
			expect(seuil.index).to.equal(2)
			expect(seuil.rempli).to.equal(1)
			local fin = Barres.arcs(seuils, 0.165)
			expect(fin.index).to.equal(3)
			expect(fin.restants).to.equal(0)
			expect(math.abs(fin.rempli - 0.5) < 1e-9).to.equal(true)
			expect(Barres.arcs(seuils, 0).rempli).to.equal(0)
			-- Boss qui se rendort avant zéro : le dernier arc se vide à ce plancher.
			expect(Barres.arcs(seuils, 0.04, 0.04).rempli).to.equal(0)
			expect(Barres.arcs(seuils, 0.33, 0.04).rempli).to.equal(1)
		end)

		it("l'arc est un arc de cercle de 60 degrés à gauche, vers la caméra", function()
			local p0, p1, p2, p3 = courbe()
			for i = 0, 10 do
				local q = bezier(p0, p1, p2, p3, i / 10)
				expect(math.abs(math.sqrt(q.x ^ 2 + q.z ^ 2) - 5) < 0.01).to.equal(true)
				expect(q.x < 0 and q.z >= 0).to.equal(true)
			end
		end)

		it("la courbe coupée suit l'arc complet, à toute part", function()
			local p0, p1, p2, p3 = courbe()
			for _, r in { 0.05, 0.37, 0.8, 1 } do
				local q0, q1, q2, q3 = Barres.couper(p0, p1, p2, p3, r)
				for i = 0, 10 do
					local t = i / 10
					local d = ecart(bezier(q0, q1, q2, q3, t), bezier(p0, p1, p2, p3, t * r))
					expect(d < 1e-9).to.equal(true)
				end
			end
		end)

		it("un éclat est un morceau exact de l'arc", function()
			local p0, p1, p2, p3 = courbe()
			local q0, q1, q2, q3 = Barres.morceau(p0, p1, p2, p3, 0.4, 0.6)
			for i = 0, 10 do
				local t = i / 10
				local attendu = bezier(p0, p1, p2, p3, 0.4 + 0.2 * t)
				expect(ecart(bezier(q0, q1, q2, q3, t), attendu) < 1e-9).to.equal(true)
			end
		end)

		it("donne un signe en plus de la couleur", function()
			expect(Barres.etat(1).signe).to.equal("lisse")
			expect(Barres.etat(0.6).signe).to.equal("cran")
			expect(Barres.etat(0.3).signe).to.equal("cran")
			expect(Barres.etat(0.29).signe).to.equal("felure")
		end)

		it("borne la taille selon la largeur du monstre", function()
			expect(Barres.echelle(1)).to.equal(0.8)
			expect(Barres.echelle(8)).to.equal(2)
			expect(Barres.echelle(100)).to.equal(6)
		end)

		it("montre un monstre proche, blessé ou visé, et le lâche à 60", function()
			expect(Barres.visible(cible({ distance = 34 }))).to.equal(true)
			expect(Barres.visible(cible({ distance = 45 }))).to.equal(false)
			expect(Barres.visible(cible({ distance = 45, affiche = true }))).to.equal(true)
			expect(Barres.visible(cible({ distance = 45, vie = 0.5 }))).to.equal(true)
			expect(Barres.visible(cible({ distance = 45, vise = true }))).to.equal(true)
			expect(Barres.visible(cible({ distance = 61, vie = 0.5 }))).to.equal(false)
			expect(Barres.visible(cible({ vie = 0 }))).to.equal(false)
			expect(Barres.visible(cible({ passif = true }))).to.equal(false)
		end)

		it("suit les règles du boss, de soi et des autres joueurs", function()
			local boss = { genre = "boss", distance = 140, vie = 0.9 }
			expect(Barres.visible(boss)).to.equal(true)
			expect(Barres.visible({ genre = "boss", distance = 90, vie = 1 })).to.equal(false)
			expect(Barres.visible({ genre = "boss", distance = 90, vie = 1, enCombat = true })).to.equal(
				true
			)
			boss.distance = 151
			expect(Barres.visible(boss)).to.equal(false)
			expect(Barres.visible(cible({ genre = "soi" }))).to.equal(false)
			expect(Barres.visible(cible({ genre = "soi", energie = 0.4 }))).to.equal(true)
			expect(Barres.visible(cible({ genre = "soi", enCombat = true }))).to.equal(true)
			expect(Barres.visible(cible({ genre = "allie" }))).to.equal(false)
			expect(Barres.visible(cible({ genre = "allie", vie = 0.8 }))).to.equal(true)
			expect(Barres.visible(cible({ genre = "joueur", vie = 0.8 }))).to.equal(false)
			expect(Barres.visible(cible({ genre = "joueur", enCombat = true }))).to.equal(true)
		end)

		it("garde les 12 plus proches, les autres en points", function()
			local liste = {}
			for i = 20, 1, -1 do
				table.insert(liste, { distance = i })
			end
			local rubans, points = Barres.choisir(liste)
			expect(#rubans).to.equal(12)
			expect(#points).to.equal(8)
			expect(rubans[1].distance).to.equal(1)
			expect(rubans[12].distance).to.equal(12)
			expect(liste[1].distance).to.equal(20)
		end)

		it("fait tomber vite, laisse une trace, puis la vide", function()
			local j = Barres.jauge(1)
			expect(Barres.suivre(j, 0.5, 0.04)).to.equal(true)
			expect(j.montre > 0.5).to.equal(true)
			Barres.suivre(j, 0.5, 0.05)
			expect(j.montre).to.equal(0.5)
			expect(j.trace > 0.9).to.equal(true)
			Barres.suivre(j, 0.5, 0.5)
			expect(j.trace).to.equal(0.5)
		end)

		it("monte doucement au soin", function()
			local j = Barres.jauge(0.2)
			expect(Barres.suivre(j, 0.8, 0.15)).to.equal(false)
			expect(math.abs(j.montre - 0.5) < 1e-9).to.equal(true)
			Barres.suivre(j, 0.8, 0.2)
			expect(j.montre).to.equal(0.8)
			expect(j.trace).to.equal(0.8)
		end)
	end)
end
