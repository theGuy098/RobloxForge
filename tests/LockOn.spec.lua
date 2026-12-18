--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local LockOn = Loader.load("logic", "LockOn")

-- Repère : le regard par défaut est -Z (comme Roblox) ; la droite est +X.
local ORIGIN = { x = 0, z = 0 }
local FORWARD = { x = 0, z = -1 }

local function foe(id: string, x: number, z: number, overrides: { [string]: any }?)
	local candidate = {
		id = id,
		x = x,
		z = z,
		hostile = true,
		alive = true,
		visible = true,
		boss = false,
		occludedSeconds = 0,
	}
	for key, value in overrides or {} do
		candidate[key] = value
	end
	return candidate
end

-- Point situé à `distance` studs du lanceur, à `degrees` du regard (positif = droite).
local function atAngle(degrees: number, distance: number)
	local radians = math.rad(degrees)
	return distance * math.sin(radians), -distance * math.cos(radians)
end

return function()
	describe("choix de la cible", function()
		it("retient l'ennemi vivant, visible et dans l'axe", function()
			local candidates = { foe("a", 0, -20) }
			expect(LockOn.pick(ORIGIN, FORWARD, candidates)).to.equal("a")
		end)

		it("ignore une cible morte", function()
			local candidates = { foe("mort", 0, -10, { alive = false }), foe("vivant", 0, -30) }
			expect(LockOn.pick(ORIGIN, FORWARD, candidates)).to.equal("vivant")
		end)

		it("ignore les alliés et les neutres", function()
			local candidates = { foe("allie", 0, -10, { hostile = false }) }
			expect(LockOn.pick(ORIGIN, FORWARD, candidates)).to.equal(nil)
		end)

		it("ignore une cible hors ligne de vue", function()
			local candidates = { foe("cache", 0, -10, { visible = false }), foe("vu", 0, -40) }
			expect(LockOn.pick(ORIGIN, FORWARD, candidates)).to.equal("vu")
		end)

		it("ignore une cible au-delà de la portée de 60 studs", function()
			expect(LockOn.pick(ORIGIN, FORWARD, { foe("loin", 0, -61) })).to.equal(nil)
			expect(LockOn.pick(ORIGIN, FORWARD, { foe("limite", 0, -60) })).to.equal("limite")
		end)

		it("ignore une cible hors du cône de 70° (±35°)", function()
			local x, z = atAngle(50, 20)
			expect(LockOn.pick(ORIGIN, FORWARD, { foe("cote", x, z) })).to.equal(nil)
		end)

		it("accepte une cible juste dans le cône (34°)", function()
			local x, z = atAngle(34, 20)
			expect(LockOn.pick(ORIGIN, FORWARD, { foe("bord", x, z) })).to.equal("bord")
		end)

		it("élargit le cône à ±90° quand il passe à 180°", function()
			local x, z = atAngle(85, 20)
			local candidates = { foe("cote", x, z) }
			expect(LockOn.pick(ORIGIN, FORWARD, candidates)).to.equal(nil)
			expect(LockOn.pick(ORIGIN, FORWARD, candidates, { coneDegrees = 180 })).to.equal("cote")
			-- Une cible derrière le joueur reste hors cône, même à 180°.
			expect(LockOn.pick(ORIGIN, FORWARD, { foe("dos", 0, 20) }, { coneDegrees = 180 })).to.equal(
				nil
			)
		end)

		it("donne la priorité à un boss à portée sur un ennemi plus proche", function()
			local candidates = {
				foe("gobelin", 0, -5),
				foe("boss", 0, -55, { boss = true }),
			}
			expect(LockOn.pick(ORIGIN, FORWARD, candidates)).to.equal("boss")
		end)

		it("ne retient pas un boss hors portée", function()
			local candidates = {
				foe("gobelin", 0, -15),
				foe("boss", 0, -70, { boss = true }),
			}
			expect(LockOn.pick(ORIGIN, FORWARD, candidates)).to.equal("gobelin")
		end)

		it("préfère l'ennemi aligné sur le regard à même distance", function()
			local x, z = atAngle(22, 20)
			local candidates = { foe("decale", x, z), foe("axe", 0, -20) }
			expect(LockOn.pick(ORIGIN, FORWARD, candidates)).to.equal("axe")
		end)

		it("préfère l'ennemi le plus proche à même alignement", function()
			local candidates = { foe("loin", 0, -40), foe("proche", 0, -10) }
			expect(LockOn.pick(ORIGIN, FORWARD, candidates)).to.equal("proche")
		end)

		it("départage une égalité par l'ordre de la liste", function()
			local candidates = { foe("premier", 0, -20), foe("second", 0, -20) }
			expect(LockOn.pick(ORIGIN, FORWARD, candidates)).to.equal("premier")
		end)

		it("renvoie nil sans candidat ni regard valide", function()
			expect(LockOn.pick(ORIGIN, FORWARD, {})).to.equal(nil)
			expect(LockOn.pick(ORIGIN, { x = 0, z = 0 }, { foe("a", 0, -20) })).to.equal(nil)
			expect(LockOn.pick(ORIGIN, { x = 0 / 0, z = -1 }, { foe("a", 0, -20) })).to.equal(nil)
		end)

		it("accepte une cible exactement sur le lanceur", function()
			expect(LockOn.pick(ORIGIN, FORWARD, { foe("collee", 0, 0) })).to.equal("collee")
		end)

		it("garde la cible actuelle pour un gain marginal (hystérésis)", function()
			-- Score de « a » : 0,75 ; score de « b » : 0,79 (gain de 5 %, sous le seuil de 25 %).
			local candidates = { foe("a", 0, -30), foe("b", 0, -25) }
			expect(LockOn.pick(ORIGIN, FORWARD, candidates, nil, "a")).to.equal("a")
		end)

		it("change de cible quand le gain dépasse 25 %", function()
			local candidates = { foe("a", 0, -50), foe("b", 0, -5) }
			expect(LockOn.pick(ORIGIN, FORWARD, candidates, nil, "a")).to.equal("b")
		end)

		it("abandonne la cible actuelle si elle n'est plus éligible", function()
			local candidates = { foe("a", 0, -30, { alive = false }), foe("b", 0, -25) }
			expect(LockOn.pick(ORIGIN, FORWARD, candidates, nil, "a")).to.equal("b")
		end)

		it("un boss passe devant la cible actuelle quel que soit le seuil", function()
			local candidates = { foe("a", 0, -5), foe("boss", 0, -50, { boss = true }) }
			expect(LockOn.pick(ORIGIN, FORWARD, candidates, nil, "a")).to.equal("boss")
		end)

		it("est déterministe sur des appels répétés", function()
			local candidates = { foe("a", 0, -20), foe("b", 8, -22), foe("c", -6, -30) }
			local first = LockOn.pick(ORIGIN, FORWARD, candidates)
			for _ = 1, 50 do
				expect(LockOn.pick(ORIGIN, FORWARD, candidates)).to.equal(first)
			end
		end)

		it("respecte une portée personnalisée", function()
			local candidates = { foe("a", 0, -40) }
			expect(LockOn.pick(ORIGIN, FORWARD, candidates, { range = 30 })).to.equal(nil)
		end)

		it("rejette une configuration absurde", function()
			expect(function()
				LockOn.pick(ORIGIN, FORWARD, {}, { range = 0 })
			end).to.throw("portée")
			expect(function()
				LockOn.pick(ORIGIN, FORWARD, {}, { coneDegrees = 200 })
			end).to.throw("cône")
			expect(function()
				LockOn.pick(ORIGIN, FORWARD, {}, { switchFactor = 0.5 })
			end).to.throw("hystérésis")
		end)
	end)

	describe("basculement entre cibles", function()
		local left = foe("gauche", -20, -20)
		local centre = foe("centre", 0, -20)
		local right = foe("droite", 20, -20)
		local line = { left, centre, right }

		it("passe à la cible de droite par angle", function()
			expect(LockOn.cycle(ORIGIN, FORWARD, "centre", line, "right")).to.equal("droite")
		end)

		it("passe à la cible de gauche par angle", function()
			expect(LockOn.cycle(ORIGIN, FORWARD, "centre", line, "left")).to.equal("gauche")
		end)

		it("revient à l'autre extrémité en bout de liste", function()
			expect(LockOn.cycle(ORIGIN, FORWARD, "droite", line, "right")).to.equal("gauche")
			expect(LockOn.cycle(ORIGIN, FORWARD, "gauche", line, "left")).to.equal("droite")
		end)

		it("part du regard quand aucune cible n'est verrouillée", function()
			expect(LockOn.cycle(ORIGIN, FORWARD, nil, line, "right")).to.equal("droite")
			expect(LockOn.cycle(ORIGIN, FORWARD, nil, line, "left")).to.equal("gauche")
		end)

		it("ignore les cibles mortes, alliées ou masquées", function()
			local candidates = {
				left,
				foe("mort", 10, -20, { alive = false }),
				foe("allie", 12, -20, { hostile = false }),
				foe("cache", 14, -20, { visible = false }),
				centre,
			}
			-- Le « mort », l'« allié » et le « caché » (à 26° à 35° à droite) sont sautés : on revient à gauche.
			expect(LockOn.cycle(ORIGIN, FORWARD, "centre", candidates, "right")).to.equal("gauche")
		end)

		it("bascule aussi vers une cible hors cône de vision", function()
			local behind = foe("arriere", -40, 20)
			local candidates = { centre, behind }
			expect(LockOn.cycle(ORIGIN, FORWARD, "centre", candidates, "left")).to.equal("arriere")
		end)

		it("renvoie la cible inchangée pour une direction inconnue", function()
			expect(LockOn.cycle(ORIGIN, FORWARD, "centre", line, "haut")).to.equal("centre")
		end)

		it("renvoie la cible actuelle quand elle est seule", function()
			expect(LockOn.cycle(ORIGIN, FORWARD, "centre", { centre }, "right")).to.equal("centre")
		end)

		it("renvoie nil sans candidat à basculer", function()
			expect(LockOn.cycle(ORIGIN, FORWARD, nil, {}, "right")).to.equal(nil)
		end)
	end)

	describe("relâchement de la cible", function()
		it("ne lâche pas une cible vivante, ennemie et visible à portée", function()
			local release = LockOn.shouldRelease(ORIGIN, foe("a", 0, -20))
			expect(release).to.equal(false)
		end)

		it("lâche une cible absente", function()
			local release, reason = LockOn.shouldRelease(ORIGIN, nil)
			expect(release).to.equal(true)
			expect(reason).to.equal("no_target")
		end)

		it("lâche une cible morte", function()
			local release, reason =
				LockOn.shouldRelease(ORIGIN, foe("a", 0, -20, { alive = false }))
			expect(release).to.equal(true)
			expect(reason).to.equal("dead")
		end)

		it("lâche une cible devenue alliée", function()
			local release, reason =
				LockOn.shouldRelease(ORIGIN, foe("a", 0, -20, { hostile = false }))
			expect(release).to.equal(true)
			expect(reason).to.equal("not_hostile")
		end)

		it("lâche une cible à plus de 90 studs et garde celle qui est à 90 pile", function()
			local far, reasonFar = LockOn.shouldRelease(ORIGIN, foe("a", 0, -91))
			expect(far).to.equal(true)
			expect(reasonFar).to.equal("too_far")
			expect(LockOn.shouldRelease(ORIGIN, foe("a", 0, -90))).to.equal(false)
		end)

		it("lâche une cible masquée plus de 1,5 s", function()
			local target = foe("a", 0, -20, { visible = false, occludedSeconds = 1.6 })
			local release, reason = LockOn.shouldRelease(ORIGIN, target)
			expect(release).to.equal(true)
			expect(reason).to.equal("occluded")
		end)

		it("tolère un obstacle passager de 1,5 s ou moins", function()
			local target = foe("a", 0, -20, { visible = false, occludedSeconds = 1.5 })
			expect(LockOn.shouldRelease(ORIGIN, target)).to.equal(false)
		end)

		it("respecte une tolérance d'obstacle personnalisée", function()
			local target = foe("a", 0, -20, { visible = false, occludedSeconds = 0.8 })
			expect(LockOn.shouldRelease(ORIGIN, target, { occlusionGraceSeconds = 0.5 })).to.equal(
				true
			)
		end)
	end)

	describe("assistance de visée mobile", function()
		it("ne corrige rien sans cible", function()
			expect(LockOn.assistAim(ORIGIN, FORWARD, nil, 1)).to.equal(0)
		end)

		it("ne corrige jamais plus de 15°, même à pleine force", function()
			-- Cible à 80° à droite : l'écart brut serait de 80°, la correction est bornée.
			local x, z = atAngle(80, 20)
			local correction = LockOn.assistAim(ORIGIN, FORWARD, foe("a", x, z), 1)
			expect(correction).to.be.near(15, 1e-6)
		end)

		it(
			"ne vise jamais parfaitement : corrige la moitié de l'écart à pleine force",
			function()
				local x, z = atAngle(10, 20)
				local correction = LockOn.assistAim(ORIGIN, FORWARD, foe("a", x, z), 1)
				expect(correction).to.be.near(5, 1e-6)
			end
		)

		it("ne corrige rien à force nulle", function()
			local x, z = atAngle(10, 20)
			expect(LockOn.assistAim(ORIGIN, FORWARD, foe("a", x, z), 0)).to.equal(0)
		end)

		it("tourne à gauche pour une cible à gauche (correction négative)", function()
			local x, z = atAngle(-10, 20)
			local correction = LockOn.assistAim(ORIGIN, FORWARD, foe("a", x, z), 1)
			expect(correction).to.be.near(-5, 1e-6)
		end)

		it("borne la force entre 0 et 1", function()
			local x, z = atAngle(10, 20)
			local target = foe("a", x, z)
			expect(LockOn.assistAim(ORIGIN, FORWARD, target, 5)).to.equal(
				LockOn.assistAim(ORIGIN, FORWARD, target, 1)
			)
			expect(LockOn.assistAim(ORIGIN, FORWARD, target, -3)).to.equal(0)
			expect(LockOn.assistAim(ORIGIN, FORWARD, target, 0 / 0)).to.equal(0)
		end)

		it("ne corrige rien pour une cible exactement sur le joueur", function()
			expect(LockOn.assistAim(ORIGIN, FORWARD, foe("a", 0, 0), 1)).to.equal(0)
		end)

		it("respecte un plafond personnalisé", function()
			local x, z = atAngle(80, 20)
			local correction = LockOn.assistAim(ORIGIN, FORWARD, foe("a", x, z), 1, {
				assistMaxDegrees = 5,
			})
			expect(correction).to.be.near(5, 1e-6)
		end)

		it("donne une correction nulle pour un regard nul", function()
			local x, z = atAngle(10, 20)
			expect(LockOn.assistAim(ORIGIN, { x = 0, z = 0 }, foe("a", x, z), 1)).to.equal(0)
		end)
	end)
end
