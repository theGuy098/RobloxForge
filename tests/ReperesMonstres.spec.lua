--!nocheck
-- Placement des repaires du Val d'Aube : positions valides sur 500 graines, sur le relief réel et les vrais troncs.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local CarteRelief = Loader.load("logic", "CarteRelief")
local Carte = Loader.load("data", "carte")
local Plan = Loader.load("logic", "PlanVegetation")
local ReperesMonstres = Loader.load("logic", "ReperesMonstres")
local Data = Loader.load("data", "ReperesMonstresData")

local GRAINES = 500
local TRONC = 1.5 -- rayon d'un tronc (studs)
local CASE = 40 -- côté de la grille de recherche des troncs (studs)

local reader = CarteRelief.new(Carte)
local region = Data.regions.val_d_aube

-- Les vrais arbres du Val d'Aube (même zone et même graine que tools/studio/planter_zone.luau).
local ZONE = {
	x0 = -2248,
	x1 = 1744,
	z0 = 5160,
	z1 = 9144,
	graine = 4107,
	village = { x = -250, z = 7150, r = 900 },
	place = { { -250, 7118 }, { -214, 7168 }, { -296, 7176 }, { -262, 7212 } },
	bois = { x = 420, z = 8250, r = 260 },
	routes = {},
	forets = { { x = -1300, z = 5750, r = 640 }, { x = 450, z = 8400, r = 560 } },
	reserves = { { x = -100, z = 7450, r = 230 }, { x = -1580, z = 5450, r = 160 } },
}
local function sol(x, z)
	local h, eau, _, pente, _, axe, demi, voie = reader.sample(x, z)
	if eau then
		return h, "eau"
	elseif voie and axe < demi then
		return h, "route"
	elseif pente > 0.9 then
		return h, "roche"
	end
	return h, "pre"
end
local troncs = {}
for _, p in Plan.plan(ZONE, sol) do
	local k = math.floor(p.x / CASE) * 100000 + math.floor(p.z / CASE)
	troncs[k] = troncs[k] or {}
	table.insert(troncs[k], p)
end
local function obstacle(x, z, r)
	local cx, cz = math.floor(x / CASE), math.floor(z / CASE)
	for dx = -1, 1 do
		for dz = -1, 1 do
			for _, p in troncs[(cx + dx) * 100000 + (cz + dz)] or {} do
				if (p.x - x) ^ 2 + (p.z - z) ^ 2 < (r + TRONC) ^ 2 then
					return true
				end
			end
		end
	end
	return false
end

-- Un seul calcul par graine pour tous les tests.
local memo = {}
local function placer(graine)
	local r = memo[graine]
	if r == nil then
		local repaires, rapport = ReperesMonstres.placer(region, reader, obstacle, graine)
		r = { repaires, rapport }
		memo[graine] = r
	end
	return r[1], r[2]
end

local function distance(ax, az, bx, bz)
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

return function()
	describe("ReperesMonstres", function()
		it(
			"couvre tous les niveaux de 1 à 20, au moins deux espèces par niveau sauf aux bouts",
			function()
				local par = {}
				for _, id in region.especes do
					local e = Data.especes[id]
					for n = e.niveaux[1], e.niveaux[2] do
						par[n] = (par[n] or 0) + 1
					end
				end
				for n = 1, 20 do
					expect(par[n] ~= nil).to.equal(true)
				end
				for n = 2, 18 do
					expect(par[n] >= 2).to.equal(true)
				end
			end
		)

		it("pose 8 espèces, avec des niveaux dans leur plage, sur 500 graines", function()
			local manque = 0
			for graine = 1, GRAINES do
				local repaires, rapport = placer(graine)
				for _, id in region.especes do
					if rapport.parEspece[id] < 2 then
						manque += 1
					end
				end
				-- Plus de neuf repaires sur dix posés.
				expect(rapport.poses >= rapport.voulus * 0.9).to.equal(true)
				for _, r in repaires do
					local e = Data.especes[r.espece]
					expect(r.niveau >= e.niveaux[1] and r.niveau <= e.niveaux[2]).to.equal(true)
				end
			end
			expect(manque).to.equal(0)
		end)

		it(
			"ne pose jamais dans l'eau, un tronc, une pente raide, le village ni près de l'arrivée (500 graines)",
			function()
				for graine = 1, GRAINES do
					local repaires = placer(graine)
					for _, r in repaires do
						for _, m in r.membres do
							local h, eau, _, pente = reader.sample(m.x, m.z)
							if eau ~= nil then
								error(`graine {graine} {r.id} dans l'eau`)
							end
							if pente > Data.penteMax * 1.4 then
								error(`graine {graine} {r.id} pente {pente}`)
							end
							if obstacle(m.x, m.z, Data.degagement) then
								error(`graine {graine} {r.id} contre un tronc`)
							end
							for _, v in region.villages do
								if distance(m.x, m.z, v.x, v.z) < v.r then
									error(`graine {graine} {r.id} dans le village`)
								end
							end
							for _, a in region.arrivees do
								if distance(m.x, m.z, a.x, a.z) < 150 then
									error(`graine {graine} {r.id} près de l'arrivée`)
								end
							end
							expect(math.abs(h - m.y) < 0.01).to.equal(true)
						end
						for _, t in r.traces do
							local _, eau = reader.sample(t.x, t.z)
							expect(eau).to.equal(nil)
						end
					end
				end
			end
		)

		it("rend les mêmes repaires pour la même graine, d'autres pour une autre", function()
			local a = placer(12)
			local b = placer(12)
			local c = placer(13)
			expect(#a).to.equal(#b)
			expect(a[#a].x).to.equal(b[#b].x)
			expect(a[1].x ~= c[1].x or a[1].z ~= c[1].z).to.equal(true)
		end)

		it("guide les débutants : le niveau moyen monte avec la distance au village", function()
			local somme, nombre = { 0, 0, 0 }, { 0, 0, 0 }
			for graine = 1, 60 do
				for _, r in placer(graine) do
					local d = distance(r.x, r.z, region.centre.x, region.centre.z)
					local bande = if d < 800 then 1 elseif d < 1300 then 2 else 3
					somme[bande] += r.niveau
					nombre[bande] += 1
				end
			end
			local m1, m2, m3 = somme[1] / nombre[1], somme[2] / nombre[2], somme[3] / nombre[3]
			expect(m1 < m2).to.equal(true)
			expect(m2 < m3).to.equal(true)
			expect(m1 <= 4).to.equal(true) -- près du village : niveaux 1 à 4
		end)

		it("pose des traces à voir avant le repaire, de plusieurs genres", function()
			local genres, avec = {}, 0
			local repaires = placer(5)
			for _, r in repaires do
				if #r.traces > 0 then
					avec += 1
				end
				for _, t in r.traces do
					genres[t.genre] = true
				end
			end
			expect(avec >= #repaires * 0.9).to.equal(true)
			for _, g in { "empreintes", "griffures", "os", "paille", "plumes", "bave" } do
				expect(genres[g]).to.equal(true)
			end
		end)

		it("sépare les repaires d'au moins la distance voulue", function()
			local repaires = placer(9)
			for i = 1, #repaires do
				for j = i + 1, #repaires do
					expect(
						distance(repaires[i].x, repaires[i].z, repaires[j].x, repaires[j].z)
							>= region.separation
					).to.equal(true)
				end
			end
		end)

		it("décide des heures d'activité, minuit compris", function()
			expect(ReperesMonstres.heureActive({ { 20, 6 } }, 23)).to.equal(true)
			expect(ReperesMonstres.heureActive({ { 20, 6 } }, 3)).to.equal(true)
			expect(ReperesMonstres.heureActive({ { 20, 6 } }, 12)).to.equal(false)
			expect(ReperesMonstres.heureActive({ { 6, 20 } }, 12)).to.equal(true)
			expect(ReperesMonstres.heureActive({ { 0, 24 } }, 12)).to.equal(true)
		end)
	end)
end
