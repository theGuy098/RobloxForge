--!nocheck
-- Gestes d'ouverture et émotes : durée, articulations, version courte, interruptions, objet qui devient la page.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local GestureTimeline = Loader.load("logic", "GestureTimeline")
local GestureData = Loader.load("data", "GestureData")
local EmoteData = Loader.load("data", "EmoteData")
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

local function compile(source)
	return GestureTimeline.compile({
		id = source.id,
		duration = source.duration,
		keys = source.keys,
	})
end

local function context(changes)
	local base = { now = 100, inCombat = false, reduced = false, moving = false, free = true }
	for key, value in changes or {} do
		base[key] = value
	end
	return base
end

-- Appelle `check(source, def, rapport)` pour chaque geste et chaque émote.
local function everyOne(check)
	for _, list in { GestureData.gestures, EmoteData.emotes } do
		for id, source in list do
			local def, report = compile(source)
			check(source, def, report, id)
		end
	end
end

return function()
	describe("Gestes : données", function()
		it(
			"chaque geste est une animation valide, complète, et son identifiant est juste",
			function()
				everyOne(function(source, def, _, id)
					expect(source.id).to.equal(id)
					expect(table.concat(AnimDef.validate(def), " | ")).to.equal("")
					for _, key in def.keyposes do
						for _, name in Rig.order do
							assert(key.joints[name], id .. " : articulation absente " .. name)
						end
					end
					expect(math.abs(def.keyposes[#def.keyposes].t - source.duration) < 1e-6).to.equal(
						true
					)
				end)
			end
		)

		it("mains et pieds atteignent leur cible", function()
			everyOne(function(_, _, report, id)
				assert(report.hand < 0.16, `{id} : main à {report.hand}`)
				assert(report.foot < 0.08, `{id} : pied à {report.foot}`)
			end)
		end)

		it("respecte 0,9 seconde, et la page n'arrive qu'une fois l'objet ouvert", function()
			for id, gesture in GestureData.gestures do
				assert(gesture.duration <= GestureTimeline.LONG_MAX, id)
				assert(gesture.reveal < gesture.duration, id)
				local object = GestureData.objects[gesture.object]
				assert(object, id .. " : objet inconnu")
				if id ~= "menu" then
					assert(object.open[2] <= gesture.reveal + 0.12, id .. " : page avant l'objet")
				end
			end
			for page, id in GestureData.byPage do
				assert(GestureData.gestures[id], page)
			end
		end)

		it("a une anticipation : le corps bouge avant que la main arrive", function()
			for id, gesture in GestureData.gestures do
				assert(#gesture.keys >= 4, id .. " : trop peu de poses")
				assert(gesture.keys[2].t <= gesture.duration * 0.25, id .. " : départ trop lent")
			end
		end)

		it("aucune articulation ne saute d'une image à l'autre", function()
			everyOne(function(source, def, _, id)
				local before = nil
				for frame = 0, math.floor(source.duration * 60) do
					local pose = AnimDef.sample(def, frame / 60)
					if before then
						for name, values in pose do
							for axis = 1, 3 do
								local change = math.abs(values[axis] - before[name][axis])
								assert(
									change < 60,
									`{id} : {name} tourne de {change} degrés en une image`
								)
							end
						end
					end
					before = {}
					for name, values in pose do
						before[name] = { values[1], values[2], values[3] }
					end
				end
			end)
		end)

		it("les genoux et les coudes ne plient jamais à l'envers", function()
			everyOne(function(_, def, _, id)
				for _, key in def.keyposes do
					for _, side in { "Right", "Left" } do
						assert(key.joints[side .. "Elbow"].rot[1] >= -1, id .. " : coude")
						assert(key.joints[side .. "Knee"].rot[1] <= 1, id .. " : genou")
					end
				end
			end)
		end)

		it("aucun pied ne passe sous le sol", function()
			everyOne(function(source, def, _, id)
				for step = 0, 40 do
					local frames = Ik.solve(AnimDef.sample(def, source.duration * step / 40))
					for _, side in { "Right", "Left" } do
						local y = frames[side .. "Foot"].pos.y
						assert(y > Rig.floorY - 0.12, `{id} : pied sous le sol ({y})`)
					end
				end
			end)
		end)

		it("les couleurs des objets existent, les pièces sont fines ou petites", function()
			for _, list in { GestureData.objects, EmoteData.objects } do
				for id, object in list do
					assert(#object.parts >= 4, id .. " : objet trop pauvre")
					for _, piece in object.parts do
						assert(Palette.object[piece.color], id .. " : couleur " .. piece.color)
						if piece.openColor then
							assert(Palette.object[piece.openColor], id .. " : " .. piece.openColor)
						end
					end
				end
			end
		end)

		it("la roue contient chaque émote une seule fois, avec ses textes", function()
			local Interfaces = shared("data/textes/Interfaces")
			local seen = {}
			for _, id in EmoteData.order do
				assert(EmoteData.emotes[id], id)
				assert(not seen[id], id)
				seen[id] = true
			end
			for id, emote in EmoteData.emotes do
				assert(seen[id], id .. " absente de la roue")
				assert(Interfaces.fr[emote.textKey] and Interfaces.en[emote.textKey], id)
			end
			for _, phrase in EmoteData.phrases do
				assert(Interfaces.fr[phrase.textKey] and Interfaces.en[phrase.textKey], phrase.id)
				assert(phrase.emote == nil or EmoteData.emotes[phrase.emote], phrase.id)
				assert(
					EmoteData.emotes[phrase.id] == nil,
					phrase.id .. " : même nom qu'une émote"
				)
			end
		end)
	end)

	describe("Gestes : objets tenus", function()
		it("l'objet suit la main sans jamais sauter", function()
			for id, gesture in GestureData.gestures do
				local def = compile(gesture)
				local object = GestureData.objects[gesture.object]
				expect(
					#GestureTimeline.place(
						object,
						Ik.solve(AnimDef.sample(def, 0)),
						object.appear - 1
					)
				).to.equal(0)
				local before = nil
				for frame = math.ceil(object.appear * 60), math.floor(gesture.duration * 60) do
					local t = frame / 60
					local placed =
						GestureTimeline.place(object, Ik.solve(AnimDef.sample(def, t)), t)
					expect(#placed).to.equal(#object.parts)
					for index, piece in placed do
						assert(piece.size.x > 0 and piece.size.y > 0 and piece.size.z > 0, id)
						if before then
							local step = vector.magnitude(piece.pos - before[index].pos)
							assert(step < 1.1, `{id} : pièce {index} saute de {step} à {t}`)
						end
					end
					before = placed
				end
			end
		end)

		it("chaque objet offre une surface qui devient la page", function()
			for id, gesture in GestureData.gestures do
				if id ~= "menu" then
					local def = compile(gesture)
					local object = GestureData.objects[gesture.object]
					local frames = Ik.solve(AnimDef.sample(def, gesture.reveal))
					local corners = GestureTimeline.screenCorners(
						object,
						GestureTimeline.place(object, frames, gesture.reveal)
					)
					assert(#corners >= 4, id .. " : aucune surface")
				end
			end
		end)

		it("la page couvre exactement l'objet, et le ratio reste borné", function()
			local at = GestureTimeline.cover(
				{ w = 800, h = 600 },
				{ x = 100, y = 50, w = 80, h = 90 },
				0,
				0
			)
			expect(at.x).to.equal(140)
			expect(at.y).to.equal(95)
			expect(math.abs(at.scale - 0.15) < 1e-9).to.equal(true)
			local huge = GestureTimeline.cover(
				{ w = 0, h = 0 },
				{ x = 0, y = 0, w = 9e9, h = 1 },
				10,
				10
			)
			expect(huge.scale).to.equal(1)
			local tiny = GestureTimeline.cover(
				{ w = 800, h = 600 },
				{ x = 0, y = 0, w = 0, h = 0 },
				0,
				0
			)
			expect(tiny.scale).to.equal(GestureTimeline.MIN_SCALE)
		end)

		it("un objet derrière la caméra ou hors de l'écran ne sert pas de départ", function()
			local function p(x, y, z)
				return { x = x, y = y, z = z }
			end
			expect(GestureTimeline.bounds({ p(1, 1, 5), p(2, 2, -1) }, 100, 100)).to.equal(nil)
			expect(GestureTimeline.bounds({ p(-50, 1, 5), p(-20, 2, 5) }, 100, 100)).to.equal(nil)
			expect(GestureTimeline.bounds({}, 100, 100)).to.equal(nil)
			local rect = GestureTimeline.bounds({ p(10, 20, 5), p(40, 80, 5) }, 100, 100)
			expect(rect.w).to.equal(30)
			expect(rect.h).to.equal(60)
		end)
	end)

	describe("Gestes : version courte ou longue", function()
		it("longue en paix, courte en combat, en marche et en mouvements réduits", function()
			expect(GestureTimeline.choose(true, context(), {})).to.equal("long")
			expect(GestureTimeline.choose(true, context({ inCombat = true }), {})).to.equal("short")
			expect(GestureTimeline.choose(true, context({ reduced = true }), {})).to.equal("short")
			expect(GestureTimeline.choose(true, context({ moving = true }), {})).to.equal("short")
			expect(GestureTimeline.choose(true, context({ free = false }), {})).to.equal("none")
			expect(GestureTimeline.choose(false, context(), {})).to.equal("none")
		end)

		it("courte dès la troisième ouverture rapprochée, longue après une pause", function()
			local history = {}
			local got = {}
			for i = 1, 4 do
				local now = i * 5
				table.insert(got, GestureTimeline.choose(true, context({ now = now }), history))
				history = GestureTimeline.record(history, now)
			end
			expect(table.concat(got, " ")).to.equal("long long short short")
			expect(GestureTimeline.choose(true, context({ now = 200 }), history)).to.equal("long")
			expect(#GestureTimeline.recent(history, 200)).to.equal(0)
		end)

		it("dure 0,2 seconde en court, et rien du tout sans geste", function()
			local gesture = GestureData.gestures.map
			local short = GestureTimeline.begin(gesture, "short", 10)
			expect(math.abs(short.doneAt - 10.2) < 1e-6).to.equal(true)
			expect(short.revealAt < short.doneAt).to.equal(true)
			local none = GestureTimeline.begin(gesture, "none", 10)
			local reveal, done = GestureTimeline.step(none, 10)
			expect(reveal and done).to.equal(true)
		end)
	end)

	describe("Gestes : déroulé et interruptions", function()
		local gesture = GestureData.gestures.inventory

		it("affiche la page une seule fois, puis finit une seule fois", function()
			local run = GestureTimeline.begin(gesture, "long", 0)
			local reveals, ends = 0, 0
			for frame = 0, 120 do
				local reveal, done = GestureTimeline.step(run, frame / 60)
				reveals += if reveal then 1 else 0
				ends += if done then 1 else 0
			end
			expect(reveals).to.equal(1)
			expect(ends).to.equal(1)
		end)

		it("une touche ou un pas ouvre tout de suite, sans seconde ouverture", function()
			for _, reason in { "input", "move", "combat" } do
				local run = GestureTimeline.begin(gesture, "long", 0)
				expect(GestureTimeline.interrupt(run, reason)).to.equal("reveal")
				expect(GestureTimeline.interrupt(run, reason)).to.equal("ignore")
				local reveal = GestureTimeline.step(run, 5)
				expect(reveal).to.equal(false)
			end
		end)

		it("un coup range tout ; la page ne s'ouvre plus", function()
			local run = GestureTimeline.begin(gesture, "long", 0)
			expect(GestureTimeline.interrupt(run, "hit")).to.equal("abort")
			local reveal, done = GestureTimeline.step(run, 5)
			expect(reveal or done).to.equal(false)
			local open = GestureTimeline.begin(gesture, "long", 0)
			GestureTimeline.step(open, 5)
			expect(GestureTimeline.interrupt(open, "hit")).to.equal("close")
		end)

		it("ouverte en plein combat, un coup ne la ferme pas ; la mort, si", function()
			local run = GestureTimeline.begin(gesture, "short", 0, true)
			GestureTimeline.step(run, 5)
			expect(GestureTimeline.interrupt(run, "hit")).to.equal("ignore")
			expect(GestureTimeline.interrupt(run, "death")).to.equal("close")
		end)

		it("distingue une attaque d'un soin, d'une égratignure et d'une vie illisible", function()
			expect(GestureTimeline.isHit(100, 90, 100)).to.equal(true)
			expect(GestureTimeline.isHit(100, 99.5, 100)).to.equal(false)
			expect(GestureTimeline.isHit(50, 80, 100)).to.equal(false)
			expect(GestureTimeline.isHit(100, 50, 0)).to.equal(false)
			expect(GestureTimeline.isHit(0 / 0, 50, 100)).to.equal(false)
		end)

		it(
			"mille ouvertures interrompues au hasard : jamais deux pages, jamais une page après un coup",
			function()
				local seed = 77
				local function random()
					seed = seed * 16807 % 2147483647
					return seed / 2147483647
				end
				local reasons = { "input", "move", "combat", "hit", "death" }
				for _ = 1, 1000 do
					local braced = random() < 0.3
					local version = if random() < 0.5 then "long" else "short"
					local run = GestureTimeline.begin(gesture, version, 0, braced)
					local opened, dead = 0, false
					for frame = 0, 70 do
						local reveal = GestureTimeline.step(run, frame / 60)
						if reveal then
							assert(not dead, "donnée attendue absente ou fausse")
							opened += 1
						end
						if random() < 0.03 then
							local outcome =
								GestureTimeline.interrupt(run, reasons[math.ceil(random() * 5)])
							if outcome == "reveal" then
								assert(not dead, "donnée attendue absente ou fausse")
								opened += 1
							elseif outcome == "abort" then
								expect(opened).to.equal(0)
								dead = true
							elseif outcome == "close" then
								dead = true
							end
						end
					end
					expect(opened <= 1).to.equal(true)
					expect(opened == 1 or dead).to.equal(true)
				end
			end
		)
	end)

	describe("Gestes : rangement, tenue, boucle", function()
		it("le rangement part de la dernière pose et finit au repos", function()
			for _, gesture in GestureData.gestures do
				local def = compile(gesture)
				local back = GestureTimeline.reverse(def, GestureTimeline.PUT_AWAY)
				expect(table.concat(AnimDef.validate(back), " | ")).to.equal("")
				local first, last = AnimDef.sample(back, 0), AnimDef.sample(def, def.duration)
				local ending = AnimDef.sample(back, back.duration)
				local rest = AnimDef.sample(def, 0)
				for name, values in first do
					for axis = 1, 3 do
						expect(math.abs(values[axis] - last[name][axis]) < 1e-6).to.equal(true)
						expect(math.abs(ending[name][axis] - rest[name][axis]) < 1e-6).to.equal(
							true
						)
					end
				end
			end
		end)

		it("un geste interrompu au milieu se range depuis ce milieu", function()
			local def = compile(GestureData.gestures.map)
			local back = GestureTimeline.reverse(def, 0.2, 0.46)
			local first, middle = AnimDef.sample(back, 0), AnimDef.sample(def, 0.46)
			expect(math.abs(first.RightElbow[1] - middle.RightElbow[1]) < 1e-6).to.equal(true)
			local nothing = GestureTimeline.reverse(def, 0.2, 0)
			expect(#nothing.keyposes).to.equal(1)
		end)

		it("la respiration et les boucles d'émotes se referment sans à-coup", function()
			for _, gesture in GestureData.gestures do
				local hold = GestureTimeline.breathe(compile(gesture))
				expect(table.concat(AnimDef.validate(hold), " | ")).to.equal("")
			end
			for id, emote in EmoteData.emotes do
				if emote.loopFrom then
					local enter, loop = GestureTimeline.split(compile(emote), emote.loopFrom)
					expect(table.concat(AnimDef.validate(enter), " | ")).to.equal("")
					expect(table.concat(AnimDef.validate(loop), " | ")).to.equal("")
					local a, b = loop.keyposes[1], loop.keyposes[#loop.keyposes]
					expect(a.t).to.equal(0)
					assert(math.abs(b.t - loop.duration) < 1e-6, id)
					for name, joint in a.joints do
						expect(joint.rot[1]).to.equal(b.joints[name].rot[1])
					end
				end
			end
		end)
	end)

	describe("Gestes : icônes des émotes", function()
		it("chaque silhouette tient dans son carré", function()
			for id, emote in EmoteData.emotes do
				local shapes = GestureTimeline.figure(compile(emote), emote.peak, 24)
				expect(shapes[1][1]).to.equal("d")
				for _, shape in shapes do
					for i = 2, if shape[1] == "l" then #shape else 3 do
						assert(shape[i] >= 0 and shape[i] <= 24, id)
					end
				end
			end
		end)
	end)

	describe("Gestes : message aux autres joueurs", function()
		it("n'accepte que des gestes connus, à une cadence humaine", function()
			local known = EmoteData.emotes
			expect(GestureTimeline.canRelay("salut", known, 10, nil)).to.equal(true)
			expect(GestureTimeline.canRelay("salut", known, 10.1, 10)).to.equal(false)
			expect(GestureTimeline.canRelay("salut", known, 10.5, 10)).to.equal(true)
			for _, bad in { "inconnu", "", 12, true, {} } do
				expect((GestureTimeline.canRelay(bad, known, 10, nil))).to.equal(false)
			end
			expect((GestureTimeline.canRelay(nil, known, 10, nil))).to.equal(false)
		end)
	end)
end
