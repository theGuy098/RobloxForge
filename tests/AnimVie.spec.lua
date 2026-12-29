--!nocheck
-- Gestes de la vie : articulations dans leurs limites, boucles et enchaînements sans saut, version courte partout.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local AnimVie = Loader.load("logic", "AnimVie")
local AnimVieData = Loader.load("data", "AnimVieData")
local CuisineData = Loader.load("data", "CuisineData")
local GatherRegions = Loader.load("data", "GatherRegions")
local GestureTimeline = Loader.load("logic", "GestureTimeline")
local NpcScheduleData = Loader.load("data", "NpcScheduleData")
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
local Base = shared("data/gestes/Base")
local Palette = (require :: any)(
	if game ~= nil
		then (game :: any):GetService("StarterPlayer").StarterPlayerScripts.Client.ui.Palette
		else "../src/client/ui/Palette"
)

local function chaque(f)
	for id, geste in AnimVieData.gestes do
		f(id, geste, AnimVie.clip(id))
	end
end

local function versions(clip)
	return {
		complet = clip.complet,
		entree = clip.entree,
		boucle = clip.boucle,
		sortie = clip.sortie,
		courte = clip.courte,
	}
end

-- Plus grand écart d'angle entre deux poses, articulation par articulation.
local function ecart(a, b)
	local pire, ou = 0, ""
	for nom, valeurs in a do
		for axe = 1, 3 do
			local d = math.abs(valeurs[axe] - b[nom][axe])
			if d > pire then
				pire, ou = d, nom
			end
		end
	end
	return pire, ou
end

-- Écart entre deux corps, mesuré sur les membres : 350 degrés et -10 degrés sont la même pose.
local function distance(a, b)
	local fa, fb = Ik.solve(a), Ik.solve(b)
	local pire = 0
	for nom, membre in fa do
		pire = math.max(pire, vector.magnitude(membre.pos - fb[nom].pos))
	end
	return pire
end

local function repos()
	local def = GestureTimeline.compile({ id = "r", duration = 1, keys = { { t = 0 } } })
	return AnimDef.sample(def, 0)
end

return function()
	describe("Gestes de la vie : données", function()
		it("la pose de repos est bien celle des autres gestes", function()
			local def = GestureTimeline.compile({
				id = "r",
				duration = 1,
				keys = { { t = 0 }, Base.repos(1) },
			})
			assert(
				distance(AnimDef.sample(def, 0), AnimDef.sample(def, 1)) < 0.12,
				"saut dans la boucle"
			)
		end)

		it("chaque geste est complet, atteint ses cibles, et chaque version est valide", function()
			chaque(function(id, geste, clip)
				expect(geste.id).to.equal(id)
				local _, rapport = GestureTimeline.compile({
					id = id,
					duration = geste.duree,
					keys = geste.keys,
				})
				assert(rapport.hand < 0.16, `{id} : main à {rapport.hand}`)
				assert(rapport.foot < 0.08, `{id} : pied à {rapport.foot}`)
				local fin = geste.keys[#geste.keys].t
				assert(math.abs(fin - geste.duree) < 1e-6, id .. " : durée")
				for nom, def in versions(clip) do
					local erreurs = table.concat(AnimDef.validate(def), " | ")
					assert(erreurs == "", `{id}.{nom} : {erreurs}`)
				end
				local tour = geste.duree - (geste.boucle or 0)
				for _, choc in { geste.impact or 0, unpack(geste.autres or {}) } do
					assert(choc >= 0 and choc < tour, id .. " : choc hors du tour")
				end
			end)
		end)

		it("les objets et les meubles existent, avec des couleurs connues", function()
			chaque(function(id, geste)
				for _, nom in geste.objets do
					assert(AnimVieData.objets[nom], id .. " : " .. nom)
				end
				for _, nom in geste.decor or {} do
					assert(AnimVieData.decor[nom], id .. " : " .. nom)
				end
			end)
			for id, objet in AnimVieData.objets do
				assert(#objet.parts >= 4 and #objet.parts <= 10, id .. " : pièces")
				for _, piece in objet.parts do
					assert(Palette.object[piece.color], id .. " : " .. piece.color)
				end
			end
		end)

		it(
			"chaque gisement, geste de cuisine, activité et phase de pêche mène à un geste",
			function()
				local genres = 0
				for _, region in GatherRegions.regions do
					for genre, regle in region.kinds do
						genres += 1
						assert(AnimVie.pourGisement(genre, regle.tool), genre)
					end
				end
				assert(genres > 0, "aucun genre de gisement lu")
				for id in CuisineData.gestures do
					assert(AnimVieData.parCuisine[id], id)
				end
				local activites = {}
				local function cherche(noeud)
					if type(noeud) ~= "table" then
						return
					end
					if type(noeud.activity) == "string" then
						activites[noeud.activity] = true
					end
					for _, valeur in noeud do
						cherche(valeur)
					end
				end
				cherche(NpcScheduleData)
				for activite in AnimVieData.parActivite do
					assert(activites[activite], activite .. " : activité inconnue")
				end
				for _, carte in
					{
						"parGisement",
						"parOutil",
						"parPeche",
						"parCuisine",
						"parMetier",
						"parActivite",
					}
				do
					for cle, id in AnimVieData[carte] do
						assert(AnimVieData.gestes[id], `{carte}.{cle} : {id}`)
					end
				end
				expect(AnimVie.pourHabitant("garde", "dormir")).to.equal("dormir")
				expect(AnimVie.pourHabitant("garde", nil)).to.equal("garder")
				expect(AnimVie.pourHabitant("scribe", "flaner")).to.equal(nil)
				expect(AnimVie.clip("inconnu")).to.equal(nil)
			end
		)
	end)

	describe("Gestes de la vie : le corps", function()
		it("aucune pose hors des limites, dans toutes les versions", function()
			chaque(function(id, _, clip)
				for nom, def in { complet = clip.complet, boucle = clip.boucle } do
					for pas = 0, 60 do
						local t = def.duration * pas / 60
						local erreurs = AnimVie.horsLimites(AnimDef.sample(def, t))
						assert(#erreurs == 0, `{id}.{nom} à {t} : {table.concat(erreurs, ", ")}`)
					end
				end
				-- Version courte : posée sur un corps au repos quand elle ne bouge que le haut.
				for pas = 0, 20 do
					local pose = repos()
					for nom, valeurs in AnimDef.sample(clip.courte, clip.courte.duration * pas / 20) do
						pose[nom] = valeurs
					end
					local erreurs = AnimVie.horsLimites(pose)
					assert(#erreurs == 0, `{id}.courte : {table.concat(erreurs, ", ")}`)
				end
			end)
		end)

		it("le contrôle des limites voit une pose impossible", function()
			local pose = repos()
			pose.RightElbow = { -40, 0, 0 }
			pose.LeftKnee = { 30, 0, 0 }
			pose.Neck = { 0, 120, 0 }
			expect(#AnimVie.horsLimites(repos())).to.equal(0)
			expect(#AnimVie.horsLimites(pose)).to.equal(3)
		end)

		it("ni les pieds ni les mains ne passent sous le sol", function()
			chaque(function(id, geste, clip)
				for pas = 0, 40 do
					local frames = Ik.solve(AnimDef.sample(clip.complet, geste.duree * pas / 40))
					for _, membre in
						{ "RightFoot", "LeftFoot", "RightHand", "LeftHand", "LowerTorso", "Head" }
					do
						local y = frames[membre].pos.y - Rig.floorY
						assert(y > -0.12, `{id} : {membre} à {y} du sol`)
					end
				end
			end)
		end)

		it(
			"rien ne saute d'une image à l'autre, rien ne fait un tour complet entre deux poses",
			function()
				chaque(function(id, _, clip)
					for nom, def in versions(clip) do
						local avant = nil
						for image = 0, math.floor(def.duration * 60) do
							local pose =
								AnimDef.sample(def, math.min(image / 60, def.duration - 1e-4))
							if avant then
								local d, ou = ecart(pose, avant)
								assert(
									d < 45,
									`{id}.{nom} : {ou} tourne de {d} degrés à {image / 60}`
								)
							end
							avant = {}
							for joint, valeurs in pose do
								avant[joint] = { valeurs[1], valeurs[2], valeurs[3] }
							end
						end
						for index = 2, #def.keyposes do
							for joint, but in def.keyposes[index].joints do
								local source = def.keyposes[index - 1].joints[joint]
								for axe = 1, 3 do
									local d = math.abs(but.rot[axe] - source.rot[axe])
									assert(
										d < 215,
										`{id}.{nom} : {joint} vrille de {d} vers {def.keyposes[index].t}`
									)
								end
							end
						end
					end
				end)
			end
		)
	end)

	describe("Gestes de la vie : enchaînements", function()
		it("une boucle finit exactement où elle commence", function()
			chaque(function(id, _, clip)
				local boucle = clip.boucle
				if boucle == nil then
					return
				end
				local premier, dernier = boucle.keyposes[1], boucle.keyposes[#boucle.keyposes]
				for joint, pose in premier.joints do
					for axe = 1, 3 do
						local d = math.abs(pose.rot[axe] - dernier.joints[joint].rot[axe])
						assert(d < 1e-6, `{id} : {joint} saute de {d} degrés au raccord`)
					end
				end
				-- Les données elles-mêmes se referment : split ne cache pas un mauvais raccord.
				local complet = clip.complet
				local d = distance(
					AnimDef.sample(complet, complet.duration - boucle.duration),
					AnimDef.sample(complet, complet.duration)
				)
				assert(d < 0.25, `{id} : la dernière pose est à {d} stud de la première`)
			end)
		end)

		it(
			"un geste joué une fois part du repos et y revient, ou passe la main au suivant",
			function()
				local debout = repos()
				chaque(function(id, geste, clip)
					local complet = clip.complet
					local debut, fin =
						AnimDef.sample(complet, 0), AnimDef.sample(complet, complet.duration)
					local d
					if geste.depuis then
						local avant = AnimVie.clip(geste.depuis).complet
						d = distance(debut, AnimDef.sample(avant, avant.duration))
						assert(d < 0.25, `{id} : part à {d} de la fin de {geste.depuis}`)
					elseif geste.boucle ~= 0 then
						assert(distance(debut, debout) < 0.02, id .. " : ne part pas du repos")
					end
					if geste.vers then
						local suite = AnimVie.clip(geste.vers)
						local cible = suite.boucle or suite.complet
						d = distance(fin, AnimDef.sample(cible, 0))
						assert(d < 0.25, `{id} : finit à {d} du début de {geste.vers}`)
					elseif geste.boucle == nil and not geste.tenu then
						d = distance(fin, debout)
						assert(d < 0.15, `{id} : finit à {d} du repos`)
					elseif geste.boucle ~= nil and geste.boucle > 0 then
						local sortie = clip.sortie
						assert(sortie.duration <= AnimVie.SORTIE_MAX + 1e-6, id)
						d = distance(AnimDef.sample(sortie, sortie.duration), debout)
						assert(d < 0.15, `{id} : la sortie finit à {d} du repos`)
					end
				end)
			end
		)

		it("anticipation : le corps se prépare avant le choc, et le choc va plus vite", function()
			for _, id in { "miner", "couper", "becher", "pecher_lancer", "reparer" } do
				local geste, clip = AnimVieData.gestes[id], AnimVie.clip(id)
				local def = clip.boucle or clip.complet
				local function main(t)
					return Ik.solve(AnimDef.sample(def, math.max(0, t))).RightHand.pos
				end
				local pic, avant = 0, 0
				for image = 1, math.floor(geste.impact * 60) do
					local t = image / 60
					local v = vector.magnitude(main(t) - main(t - 1 / 60)) * 60
					if geste.impact - t < 0.16 then
						pic = math.max(pic, v)
					elseif geste.impact - t > 0.2 then
						avant = math.max(avant, v)
					end
				end
				assert(pic > avant, `{id} : choc à {pic}, armé à {avant} studs par seconde`)
			end
		end)
	end)

	describe("Gestes de la vie : version courte", function()
		it(
			"existe pour chaque geste, atteint la pose en 0,2 s, et laisse les jambes libres",
			function()
				chaque(function(id, geste, clip)
					local courte = clip.courte
					assert(courte ~= nil, id)
					assert(
						courte.duration <= AnimVie.COURTE_ALLER + AnimVie.COURTE_RETOUR + 1e-6,
						`{id} : {courte.duration} s`
					)
					assert(courte.duration < clip.complet.duration, id)
					if geste.entier then
						assert(courte.keyposes[1].joints.RightHip, id .. " : corps entier attendu")
					else
						expect(courte.priority).to.equal("Movement")
						assert(courte.keyposes[1].joints.RightHip == nil, id .. " : jambes prises")
						assert(courte.keyposes[1].joints.Root == nil, id .. " : bassin pris")
					end
					expect(clip.impactCourt == nil).to.equal(geste.impact == nil)
					-- Le geste reste lisible : le corps bouge vraiment.
					local d = ecart(
						AnimDef.sample(courte, 0),
						AnimDef.sample(courte, AnimVie.COURTE_ALLER)
					)
					if geste.boucle ~= 0 then
						assert(d > 10, `{id} : version courte immobile ({d})`)
					end
				end)
			end
		)

		it("en combat, c'est toujours elle", function()
			local contexte =
				{ now = 1, inCombat = true, reduced = false, moving = false, free = true }
			expect(GestureTimeline.choose(true, contexte, {})).to.equal("short")
		end)

		it("le haut du corps seul se joue sur un vrai siège", function()
			local haut = AnimVie.haut(AnimVie.clip("cuisine_manger").boucle)
			expect(table.concat(AnimDef.validate(haut), " | ")).to.equal("")
			expect(haut.keyposes[1].joints.Root).to.equal(nil)
			expect(haut.looped).to.equal(true)
			assert(
				AnimVie.clip("cuisine_manger").boucle.keyposes[1].joints.Root,
				"original abîmé"
			)
		end)
	end)

	describe("Gestes de la vie : durée imposée par le serveur", function()
		it("des tours entiers remplissent la durée de chaque gisement", function()
			for _, region in GatherRegions.regions do
				for genre, regle in region.kinds do
					local id = AnimVie.pourGisement(genre, regle.tool)
					local plan = AnimVie.plan(id, regle.gesture.duration)
					assert(plan.tours >= 1 and plan.tours % 1 == 0, genre)
					local clip = AnimVie.clip(id)
					local total = plan.entree
						+ plan.tours * clip.boucle.duration / plan.vitesse
						+ plan.reste
					assert(
						math.abs(total - regle.gesture.duration) < 0.02,
						`{genre} : {total} au lieu de {regle.gesture.duration}`
					)
				end
			end
		end)

		it("refuse une durée absurde", function()
			expect(AnimVie.plan("miner", 0)).to.equal(nil)
			expect(AnimVie.plan("miner", -1)).to.equal(nil)
			expect(AnimVie.plan("miner", 0 / 0)).to.equal(nil)
			expect(AnimVie.plan("inconnu", 2)).to.equal(nil)
		end)
	end)

	describe("Gestes de la vie : l'outil", function()
		local function piece(id, objet, index, t)
			local frames = Ik.solve(AnimDef.sample(AnimVie.clip(id).complet, t))
			return GestureTimeline.place(AnimVieData.objets[objet], frames, t)[index].pos, frames
		end

		it("ne saute jamais d'une main à l'autre", function()
			chaque(function(id, geste, clip)
				for _, nom in geste.objets do
					local objet, avant = AnimVieData.objets[nom], nil
					for image = 0, math.floor(geste.duree * 60) do
						local t = image / 60
						local frames = Ik.solve(AnimDef.sample(clip.complet, t))
						local placees = GestureTimeline.place(objet, frames, t)
						for index, placee in placees do
							if avant and avant[index] then
								local pas = vector.magnitude(placee.pos - avant[index].pos)
								assert(pas < 1.9, `{id} : {nom} {index} saute de {pas} à {t}`)
							end
						end
						avant = placees
					end
				end
			end)
		end)

		it("le fer est devant le corps au moment du choc, à la bonne hauteur", function()
			-- { geste, objet, pièce, hauteur du sol min et max, distance devant min et max }
			for _, cas in
				{
					{ "miner", "pioche", 3, 1.6, 3.2, 2, 3.6 },
					{ "couper", "cognee", 4, 2, 3.6, 2, 3.6 },
					{ "becher", "beche", 4, -0.4, 1, 1.4, 3.6 },
					{ "reparer", "marteau_fin", 3, 2.6, 3.5, 1, 2.2 },
				}
			do
				local geste = AnimVieData.gestes[cas[1]]
				local p = piece(cas[1], cas[2], cas[3], geste.boucle + geste.impact)
				local y = p.y - Rig.floorY
				assert(y > cas[4] and y < cas[5], `{cas[1]} : fer à {y} du sol`)
				assert(-p.z > cas[6] and -p.z < cas[7], `{cas[1]} : fer à {-p.z} devant`)
			end
		end)

		it("la cuillère de table vient à la bouche", function()
			local geste = AnimVieData.gestes.cuisine_manger
			local p, frames = piece("cuisine_manger", "couvert", 3, geste.boucle + geste.impact)
			local tete = frames.Head
			local bouche = tete.pos - tete.rot[3] * 0.55 - tete.rot[2] * 0.25
			local d = vector.magnitude(p - bouche)
			assert(d < 0.45, `cuillère à {d} de la bouche`)
		end)
	end)
end
