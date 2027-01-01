--!nocheck
-- Marque sur l'avant-bras et carte du sac : à qui est la caméra, dessins de la marque, poses et objets.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local GestureTimeline = Loader.load("logic", "GestureTimeline")
local GestureData = Loader.load("data", "GestureData")
local MarqueDessin = Loader.load("logic", "MarqueDessin")
local PossessionCamera = Loader.load("logic", "PossessionCamera")
local function shared(path)
	if game ~= nil then
		local node = game:GetService("ReplicatedStorage").Shared
		for _, name in string.split(path, "/") do
			node = node[name]
		end
		return (require :: any)(node)
	end
	return (require :: any)("../src/shared/" .. path)
end
local AnimDef = shared("logic/combat/AnimDef")
local Ik = shared("logic/combat/Ik")
local Rig = shared("data/combat/Rig")
local Palette = (require :: any)(
	if game ~= nil
		then (game :: any):GetService("StarterPlayer").StarterPlayerScripts.Client.ui.Palette
		else "../src/client/ui/Palette"
)

local function ctx(changes)
	local base = { cinematique = false, scriptable = false, chezNous = true, vivant = true }
	for key, value in changes or {} do
		base[key] = value
	end
	return base
end

-- Fausse caméra de Roblox, conduite par les règles comme le fait CameraGeste.
local function monde()
	local m = {
		p = PossessionCamera.creer(),
		sorte = "Custom",
		pos = 0, -- place de la caméra ; 0 : celle du joueur
		posee = nil,
		note = nil,
		cinematique = false,
		vivant = true,
		derniere = nil,
	}
	function m.appliquer(action)
		m.derniere = action
		if action == "prendre" then
			assert(m.sorte ~= "Scriptable" and not m.cinematique, "caméra prise à quelqu'un")
			m.note = { sorte = m.sorte, pos = m.pos }
			m.sorte, m.posee = "Scriptable", m.pos
		elseif action == "ecrire" then
			assert(not m.cinematique, "écrit pendant une cinématique")
			m.pos = m.note.pos + (100 - m.note.pos) * m.p.k
			m.posee = m.pos
		elseif action == "rendre" then
			m.pos, m.sorte = m.note.pos, m.note.sorte
			m.note, m.posee = nil, nil
		end
	end
	function m.image(now)
		m.appliquer(PossessionCamera.pas(m.p, now, {
			cinematique = m.cinematique,
			scriptable = m.sorte == "Scriptable",
			chezNous = m.posee == nil or m.pos == m.posee,
			vivant = m.vivant,
		}))
	end
	return m
end

local function compile(id)
	local geste = GestureData.marque.gestes[id]
	local def, report = GestureTimeline.compile({
		id = id,
		duration = geste.duration,
		keys = geste.keys,
	})
	return geste, def, report, GestureData.marque.objets[geste.object]
end

return function()
	describe("Caméra des gestes : possession", function()
		it("attend, part, arrive aux yeux, revient et rend exactement la caméra", function()
			local m = monde()
			PossessionCamera.demander(m.p, 0, 0.03, 0.33)
			m.image(0.01)
			expect(m.sorte).to.equal("Custom")
			m.image(0.03)
			expect(m.sorte).to.equal("Scriptable")
			local avant = 0
			for i = 1, 40 do
				m.image(0.03 + i / 60)
				expect(m.p.k >= avant).to.equal(true)
				avant = m.p.k
			end
			expect(m.p.k).to.equal(1)
			PossessionCamera.relacher(m.p, 1)
			m.image(1.1)
			expect(m.p.k > 0 and m.p.k < 1).to.equal(true)
			m.image(1 + PossessionCamera.RETOUR)
			expect(m.derniere).to.equal("rendre")
			expect(m.sorte).to.equal("Custom")
			expect(m.pos).to.equal(0)
			expect(m.p.phase).to.equal("libre")
		end)

		it("un coup rend la caméra dans la même image, à l'aller comme au retour", function()
			for _, retour in { false, true } do
				local m = monde()
				PossessionCamera.demander(m.p, 0, 0, 0.3)
				m.image(0)
				m.image(0.2)
				if retour then
					PossessionCamera.relacher(m.p, 0.2)
					m.image(0.25)
				end
				m.appliquer(PossessionCamera.couper(m.p))
				expect(m.sorte).to.equal("Custom")
				expect(m.pos).to.equal(0)
				expect(PossessionCamera.couper(m.p)).to.equal("rien")
			end
		end)

		it(
			"rouverte pendant le retour : repart d'où elle est, et rend la première caméra",
			function()
				local m = monde()
				m.pos = 7
				PossessionCamera.demander(m.p, 0, 0, 0.3)
				m.image(0)
				m.image(0.4)
				PossessionCamera.relacher(m.p, 0.5)
				m.image(0.6)
				local k = m.p.k
				PossessionCamera.demander(m.p, 0.6, 0.3, 0.3)
				m.image(0.6)
				expect(math.abs(m.p.k - k) < 1e-6).to.equal(true)
				m.image(1)
				expect(m.p.k).to.equal(1)
				m.appliquer(PossessionCamera.couper(m.p))
				expect(m.pos).to.equal(7)
			end
		)

		it("mort et réapparition : la caméra est rendue", function()
			local m = monde()
			PossessionCamera.demander(m.p, 0, 0, 0.3)
			m.image(0)
			m.image(0.2)
			m.vivant = false
			m.image(0.21)
			expect(m.derniere).to.equal("rendre")
			expect(m.sorte).to.equal("Custom")
		end)

		it("ne prend jamais la caméra d'une autre scène", function()
			for _, changes in { { cinematique = true }, { scriptable = true }, { vivant = false } } do
				local p = PossessionCamera.creer()
				PossessionCamera.demander(p, 0, 0, 0.3)
				expect(PossessionCamera.pas(p, 0, ctx(changes))).to.equal("rien")
				expect(p.phase).to.equal("libre")
			end
		end)

		it("cède à une cinématique, puis débloque la caméra fixe qu'elle lui rend", function()
			local m = monde()
			PossessionCamera.demander(m.p, 0, 0, 0.3)
			m.image(0)
			m.image(0.2)
			local trouvee = { sorte = m.sorte, pos = m.pos }
			m.cinematique, m.pos = true, 500
			m.image(0.22)
			expect(m.derniere).to.equal("ceder")
			-- Rien ne bouge tant qu'elle dure, même si le joueur est frappé ou ferme le menu.
			m.appliquer(PossessionCamera.couper(m.p))
			PossessionCamera.relacher(m.p, 0.3)
			m.image(1)
			expect(m.pos).to.equal(500)
			-- Fin : elle remet ce qu'elle avait trouvé, notre caméra Scriptable.
			m.cinematique, m.sorte, m.pos = false, trouvee.sorte, trouvee.pos
			m.image(2)
			expect(m.sorte).to.equal("Custom")
			expect(m.pos).to.equal(0)
		end)

		it("s'efface si un autre script remet la caméra du jeu", function()
			local m = monde()
			PossessionCamera.demander(m.p, 0, 0, 0.3)
			m.image(0)
			m.sorte = "Custom"
			m.image(0.1)
			expect(m.derniere).to.equal("ceder")
			expect(m.p.phase).to.equal("libre")
		end)

		it("deux mille suites au hasard : la caméra finit toujours rendue", function()
			local seed = 4242
			local function random()
				seed = seed * 16807 % 2147483647
				return seed / 2147483647
			end
			for _ = 1, 2000 do
				local m = monde()
				local trouvee = nil
				local now = 0
				for _ = 1, 80 do
					now += 1 / 60
					local r = random()
					if r < 0.08 then
						PossessionCamera.demander(m.p, now, random() * 0.1, 0.33)
					elseif r < 0.12 then
						PossessionCamera.relacher(m.p, now)
					elseif r < 0.15 then
						m.appliquer(PossessionCamera.couper(m.p))
					elseif r < 0.17 then
						m.vivant = not m.vivant
					elseif r < 0.2 and not m.cinematique then
						m.cinematique = true
						trouvee = { sorte = m.sorte, pos = m.pos }
						m.sorte, m.pos = "Scriptable", 500
					elseif r < 0.26 and m.cinematique then
						m.cinematique = false
						m.sorte, m.pos = trouvee.sorte, trouvee.pos
					end
					m.image(now)
				end
				if m.cinematique then
					m.cinematique = false
					m.sorte, m.pos = trouvee.sorte, trouvee.pos
				end
				PossessionCamera.relacher(m.p, now)
				for _ = 1, 30 do
					now += 1 / 60
					m.image(now)
				end
				expect(m.sorte).to.equal("Custom")
				expect(m.pos).to.equal(0)
				expect(m.p.phase).to.equal("libre")
			end
		end)

		it("la cible tombe sous le milieu de l'écran, la vue de face est refusée", function()
			local vue = GestureData.marque.gestes.menu.camera
			local cible = vector.create(-0.4, 0, -1.2)
			local oeil, regard = PossessionCamera.cadrer(
				vector.create(0, 1, 0),
				vector.create(0, 0, -1),
				vector.create(0, 1, 0),
				cible,
				1,
				vue,
				1
			)
			local x, y = PossessionCamera.projeter(cible, oeil, regard, 70, 800, 400)
			expect(math.abs(x - 400) < 1).to.equal(true)
			expect(y > 200 and y < 280).to.equal(true)
			expect((PossessionCamera.projeter(oeil - regard, oeil, regard, 70, 800, 400))).to.equal(
				nil
			)
			local avant = vector.create(0, 0, -1)
			expect(PossessionCamera.accessible(avant, avant)).to.equal(true)
			expect(PossessionCamera.accessible(vector.create(0, 0, 1), avant)).to.equal(false)
		end)
	end)

	describe("Marque : six dessins", function()
		it("change aux niveaux 1, 20, 60, 100, 150 et 200", function()
			local attendu = {
				{ 1, 1 },
				{ 19, 1 },
				{ 20, 2 },
				{ 59, 2 },
				{ 60, 3 },
				{ 100, 4 },
				{ 149, 4 },
				{ 150, 5 },
				{ 199, 5 },
				{ 200, 6 },
				{ 900, 6 },
				{ 0, 1 },
				{ 0 / 0, 1 },
			}
			for _, cas in attendu do
				expect(MarqueDessin.palier(cas[1])).to.equal(cas[2])
			end
			expect(MarqueDessin.palier(nil)).to.equal(1)
		end)

		it(
			"chaque dessin garde le précédent, monte vers le coude et tient sur le bras",
			function()
				for _, bras in { vector.create(0.35, 1.1, 0.4), vector.create(1, 1.2, 1) } do
					local nombre, haut = 0, 0
					for palier = 1, 6 do
						local pieces = MarqueDessin.pieces(palier, bras)
						local sommet = 0
						for _, piece in pieces do
							sommet = math.max(sommet, piece.v)
							assert(math.abs(piece.pos.x) < bras.x / 2, "trait hors du bras")
							assert(math.abs(piece.pos.y) < bras.y / 2, "trait hors du bras")
							assert(
								piece.taille.y > 0 and piece.taille.y < bras.y,
								"trait trop long"
							)
						end
						assert(#pieces > nombre, "dessin identique au précédent")
						assert(sommet >= haut, "le dessin redescend")
						nombre, haut = #pieces, sommet
					end
					assert(nombre <= 36, "trop de pièces pour un téléphone")
					assert(haut > 0.85, "le dernier dessin n'atteint pas le coude")
				end
			end
		)

		it("s'allume du poignet au coude", function()
			expect(MarqueDessin.eclat(0, 0)).to.equal(0)
			expect(MarqueDessin.eclat(1, 1)).to.equal(1)
			expect(MarqueDessin.eclat(0, 0.4) > MarqueDessin.eclat(1, 0.4)).to.equal(true)
		end)
	end)

	describe("Marque et carte du sac : gestes", function()
		it("animations valides, mains à leur place, 0,55 s et 0,9 s", function()
			for id in GestureData.marque.gestes do
				local geste, def, report, objet = compile(id)
				expect(geste.id).to.equal(id)
				expect(table.concat(AnimDef.validate(def), " | ")).to.equal("")
				assert(report.hand < 0.16 and report.foot < 0.08, id)
				assert(geste.reveal < geste.duration and geste.camera.fin <= geste.reveal, id)
				assert(objet, id)
				for _, piece in objet.parts do
					assert(Palette.object[piece.color], id .. " : " .. piece.color)
				end
			end
			expect(GestureData.marque.gestes.menu.duration).to.equal(0.55)
			expect(GestureData.marque.gestes.map.duration <= GestureTimeline.LONG_MAX).to.equal(
				true
			)
		end)

		it("rien ne saute : articulations, objet tenu ; coudes et pieds justes", function()
			for id in GestureData.marque.gestes do
				local geste, def, _, objet = compile(id)
				local avant, pieces = nil, nil
				for i = 0, math.floor(geste.duration * 60) do
					local t = i / 60
					local pose = AnimDef.sample(def, t)
					local bones = Ik.solve(pose)
					for nom, r in pose do
						for axe = 1, 3 do
							if avant then
								local d = math.abs(r[axe] - avant[nom][axe])
								assert(d < 60, `{id} : {nom} tourne de {d} à {t}`)
							end
						end
					end
					assert(pose.LeftElbow[1] >= -1 and pose.RightElbow[1] >= -1, id)
					assert(bones.LeftFoot.pos.y > Rig.floorY - 0.12, id)
					avant = {}
					for nom, r in pose do
						avant[nom] = { r[1], r[2], r[3] }
					end
					local places = GestureTimeline.place(objet, bones, t)
					if pieces and #pieces > 0 then
						for index, p in places do
							local d = vector.magnitude(p.pos - pieces[index].pos)
							assert(d < 1.1, `{id} : pièce {index} saute de {d} à {t}`)
						end
					end
					pieces = places
				end
			end
		end)

		it("la face marquée de l'avant-bras regarde les yeux à la fin du geste", function()
			local geste, def = compile("menu")
			local bones = Ik.solve(AnimDef.sample(def, geste.duration))
			local bras = bones.LeftLowerArm
			local oeil = PossessionCamera.cadrer(
				bones.Head.pos,
				vector.create(0, 0, -1),
				vector.create(0, 1, 0),
				bras.pos,
				1,
				geste.camera,
				1
			)
			local vers = vector.normalize(oeil - bras.pos)
			assert(vector.dot(bras.rot[3] * -1, vers) > 0.6, "la marque ne se voit pas")
		end)

		it(
			"le rouleau est dans le dos, puis fermé, puis ouvert devant : il devient la page",
			function()
				local geste, def, _, objet = compile("map")
				local function feuille(t)
					return GestureTimeline.place(objet, Ik.solve(AnimDef.sample(def, t)), t)[1]
				end
				assert(feuille(0.2).pos.z > 0.4, "le rouleau n'est pas dans le sac")
				assert(feuille(0.2).size.x < 0.1, "le rouleau est déjà ouvert")
				local ouverte = feuille(geste.reveal)
				assert(ouverte.pos.z < -0.6 and ouverte.size.x > 1.5, "la carte n'est pas ouverte")
				local corners = GestureTimeline.screenCorners(
					objet,
					GestureTimeline.place(
						objet,
						Ik.solve(AnimDef.sample(def, geste.reveal)),
						geste.reveal
					)
				)
				expect(#corners).to.equal(4)
			end
		)

		it("sans installation, les gestes d'aujourd'hui sont inchangés", function()
			expect(GestureData.gestures.menu.duration).to.equal(0.34)
			expect(GestureData.gestures.menu.object).to.equal("mark")
			expect(GestureData.gestures.map.object).to.equal("scroll")
			expect(GestureData.gestures.map.camera).to.equal(nil)
		end)
	end)
end
