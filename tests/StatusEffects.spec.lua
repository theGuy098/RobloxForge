--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local StatusEffects = Loader.load("logic", "StatusEffects")
local StatusData = Loader.load("data", "StatusData")

-- Temps restant d'un statut actif, ou nil s'il n'est pas actif.
local function remainingOf(container: any, statusId: string, now: number): number?
	for _, listed in container:list(now) do
		if listed.id == statusId then
			return listed.remaining
		end
	end
	return nil
end

local function countOf(events: { any }, statusId: string): number
	local count = 0
	for _, event in events do
		if event.statusId == statusId then
			count += 1
		end
	end
	return count
end

return function()
	describe("StatusData", function()
		it("chaque statut a un identifiant unique et une durée positive", function()
			local seen: { [string]: boolean } = {}
			for _, def in StatusData.list do
				expect(seen[def.id] == nil).to.equal(true)
				seen[def.id] = true
				expect(def.duration > 0).to.equal(true)
			end
		end)
		it(
			"les statuts couvrent brûlure, gel, poison, saignement, étourdissement, ralentissement, silence, protection et régénération",
			function()
				local wanted = {
					"brulure",
					"gel",
					"poison",
					"saignement",
					"etourdissement",
					"ralentissement",
					"silence",
					"protection",
					"regeneration",
				}
				for _, id in wanted do
					expect(StatusEffects.definition(id) ~= nil).to.equal(true)
				end
			end
		)
		it(
			"chaque politique d'empilement est connue et chaque tick a un intervalle positif",
			function()
				for _, def in StatusData.list do
					local policy = def.stacking.policy
					expect(policy == "refresh" or policy == "stack" or policy == "ignore").to.equal(
						true
					)
					expect(def.stacking.max >= 1).to.equal(true)
					if def.tick ~= nil then
						expect(def.tick.interval > 0).to.equal(true)
					end
				end
			end
		)
	end)

	describe("StatusEffects", function()
		describe("application", function()
			it("applique un statut connu et le liste comme actif", function()
				local c = StatusEffects.new()
				local ok, reason = c:apply("brulure", 1, 0)
				expect(ok).to.equal(true)
				expect(reason).to.equal(nil)
				expect(remainingOf(c, "brulure", 0)).to.equal(6)
			end)
			it("refuse un statut inconnu sans modifier l'état", function()
				local c = StatusEffects.new()
				local ok, reason = c:apply("inconnu", 1, 0)
				expect(ok).to.equal(false)
				expect(reason).to.equal("unknown_status")
				expect(#c:list(0)).to.equal(0)
			end)
			it("refuse une entrée invalide (temps non fini, identifiant absent)", function()
				local c = StatusEffects.new()
				local ok, reason = c:apply("brulure", 1, 0 / 0)
				expect(ok).to.equal(false)
				expect(reason).to.equal("invalid_input")
				local ok2, reason2 = c:apply(nil, 1, 0)
				expect(ok2).to.equal(false)
				expect(reason2).to.equal("invalid_input")
			end)
			it("un jet de chance raté ne pose aucun statut", function()
				local c = StatusEffects.new()
				local ok, reason = c:apply("poison", 1, 0, { lands = false })
				expect(ok).to.equal(false)
				expect(reason).to.equal("missed")
				expect(#c:list(0)).to.equal(0)
			end)
			it("un boss est immunisé au gel", function()
				local c = StatusEffects.new()
				local ok, reason = c:apply("gel", 1, 0, { boss = true })
				expect(ok).to.equal(false)
				expect(reason).to.equal("boss_immune")
				expect(c:apply("gel", 1, 0, { boss = false })).to.equal(true)
			end)
			it("la durée d'un étourdissement sur un boss est divisée par deux", function()
				local c = StatusEffects.new()
				c:apply("etourdissement", 1, 0, { boss = true })
				expect(remainingOf(c, "etourdissement", 0)).to.equal(1)
			end)
		end)

		describe("résistances", function()
			it("réduit la durée d'un statut nocif selon la résistance de son type", function()
				local c = StatusEffects.new({ feu = 0.5 })
				c:apply("brulure", 1, 0)
				expect(remainingOf(c, "brulure", 0)).to.be.near(3, 1e-9)
			end)
			it("plafonne la résistance à 75 %", function()
				local c = StatusEffects.new({ feu = 2 })
				c:apply("brulure", 1, 0)
				expect(remainingOf(c, "brulure", 0)).to.be.near(1.5, 1e-9)
			end)
			it("ignore une résistance négative", function()
				local c = StatusEffects.new({ feu = -1 })
				c:apply("brulure", 1, 0)
				expect(remainingOf(c, "brulure", 0)).to.equal(6)
			end)
			it("ignore les résistances aux bénéfiques", function()
				local c = StatusEffects.new({ soutien = 0.75 })
				c:apply("protection", 1, 0)
				expect(remainingOf(c, "protection", 0)).to.equal(10)
			end)
		end)

		describe("empilement", function()
			it("la politique stack ajoute une charge par application, jusqu'au maximum", function()
				local c = StatusEffects.new()
				c:apply("saignement", 1, 0)
				c:apply("saignement", 1, 0)
				c:apply("saignement", 1, 0)
				local listed = c:list(0)
				expect(#listed).to.equal(1)
				expect(listed[1].stacks).to.equal(3)
			end)
			it("ne dépasse jamais le nombre maximal de charges", function()
				local c = StatusEffects.new()
				for _ = 1, 7 do
					c:apply("saignement", 1, 0)
				end
				expect(c:list(0)[1].stacks).to.equal(5)
			end)
			it("la politique refresh repart la durée sans cumuler", function()
				local c = StatusEffects.new()
				c:apply("poison", 1, 0)
				c:apply("poison", 1, 5)
				expect(remainingOf(c, "poison", 5)).to.equal(10)
				expect(c:list(5)[1].stacks).to.equal(1)
			end)
			it(
				"la politique ignore refuse une ré-application tant que le statut est actif",
				function()
					local c = StatusEffects.new()
					c:apply("etourdissement", 1, 0)
					local ok, reason = c:apply("etourdissement", 1, 1)
					expect(ok).to.equal(false)
					expect(reason).to.equal("already_active")
					expect(remainingOf(c, "etourdissement", 1)).to.equal(1)
				end
			)
			it(
				"la politique ignore accepte une nouvelle application une fois le statut expiré",
				function()
					local c = StatusEffects.new()
					c:apply("etourdissement", 1, 0)
					-- Deuxième étourdissement de la chaîne : il dure la moitié, même après expiration.
					local ok = c:apply("etourdissement", 1, 2.5)
					expect(ok).to.equal(true)
					expect(remainingOf(c, "etourdissement", 2.5)).to.equal(1)
				end
			)
		end)

		describe("étourdissements successifs", function()
			it("la durée des étourdissements successifs suit 100 %, 50 % puis 25 %", function()
				local c = StatusEffects.new()
				expect(c:apply("etourdissement", 1, 0)).to.equal(true)
				expect(remainingOf(c, "etourdissement", 0)).to.equal(2)
				expect(c:apply("etourdissement", 1, 2.5)).to.equal(true)
				expect(remainingOf(c, "etourdissement", 2.5)).to.equal(1)
				expect(c:apply("etourdissement", 1, 5)).to.equal(true)
				expect(remainingOf(c, "etourdissement", 5)).to.equal(0.5)
			end)
			it(
				"après le troisième étourdissement réduit, la cible est immunisée 8 s",
				function()
					local c = StatusEffects.new()
					c:apply("etourdissement", 1, 0)
					c:apply("etourdissement", 1, 2.5)
					c:apply("etourdissement", 1, 5)
					local ok, reason = c:apply("etourdissement", 1, 7)
					expect(ok).to.equal(false)
					expect(reason).to.equal("immune_dr")
					local ok2, reason2 = c:apply("etourdissement", 1, 13)
					expect(ok2).to.equal(false)
					expect(reason2).to.equal("immune_dr")
				end
			)
			it(
				"après l'immunité la réduction reste, et un long calme remet la chaîne à 100 %",
				function()
					local c = StatusEffects.new()
					c:apply("etourdissement", 1, 0)
					c:apply("etourdissement", 1, 2.5)
					c:apply("etourdissement", 1, 5)
					-- Fin de l'immunité (13,5 s) : l'étourdissement suivant reste au quart de sa durée.
					expect(c:apply("etourdissement", 1, 14)).to.equal(true)
					expect(remainingOf(c, "etourdissement", 14)).to.equal(0.5)
					-- Plus de 15 s sans étourdissement : la chaîne est oubliée.
					expect(c:apply("etourdissement", 1, 40)).to.equal(true)
					expect(remainingOf(c, "etourdissement", 40)).to.equal(2)
				end
			)
			it("un étourdissement raté ne fait pas avancer la chaîne", function()
				local c = StatusEffects.new()
				c:apply("etourdissement", 1, 0)
				c:apply("etourdissement", 1, 1, { lands = false })
				expect(c:apply("etourdissement", 1, 2.5)).to.equal(true)
				expect(remainingOf(c, "etourdissement", 2.5)).to.equal(1)
			end)
			it("les autres statuts ne subissent pas les rendements décroissants", function()
				local c = StatusEffects.new()
				c:apply("silence", 1, 0)
				c:apply("silence", 1, 4.5)
				expect(remainingOf(c, "silence", 4.5)).to.equal(4)
			end)
		end)

		describe("ticks périodiques", function()
			it(
				"le poison inflige sa valeur plate chaque seconde, sans toucher à la fraction",
				function()
					local c = StatusEffects.new()
					c:apply("poison", 1, 0)
					local events = c:tick(3.5)
					expect(#events).to.equal(3)
					expect(events[1].flat).to.equal(2)
					expect(events[1].fraction).to.equal(0)
					expect(events[1].kind).to.equal("degats")
				end
			)
			it("la brûlure scale avec ses charges en fraction de vie maximum", function()
				local c = StatusEffects.new()
				c:apply("brulure", 1, 0)
				c:apply("brulure", 1, 0)
				local events = c:tick(1)
				expect(#events).to.equal(1)
				expect(events[1].fraction).to.be.near(0.03, 1e-9)
			end)
			it("un statut expiré a eu tous ses ticks puis disparaît", function()
				local c = StatusEffects.new()
				c:apply("poison", 1, 0)
				local events = c:tick(10)
				expect(#events).to.equal(10)
				expect(#c:list(10)).to.equal(0)
				expect(#c.items).to.equal(0)
			end)
			it("rappeler tick avec le même temps ne rejoue aucun tick", function()
				local c = StatusEffects.new()
				c:apply("poison", 1, 0)
				expect(#c:tick(3)).to.equal(3)
				expect(#c:tick(3)).to.equal(0)
			end)
			it("la régénération produit des soins, pas des dégâts", function()
				local c = StatusEffects.new()
				c:apply("regeneration", 1, 0)
				local events = c:tick(1)
				expect(#events).to.equal(1)
				expect(events[1].kind).to.equal("soin")
				expect(events[1].fraction).to.be.near(0.02, 1e-9)
			end)
			it("un temps non fini ne produit aucun événement", function()
				local c = StatusEffects.new()
				c:apply("poison", 1, 0)
				expect(#c:tick(math.huge)).to.equal(0)
				expect(#c:tick(0 / 0)).to.equal(0)
			end)
			it("chaque événement garde la source qui a posé le statut", function()
				local c = StatusEffects.new()
				c:apply("saignement", "monstre_a", 0)
				local events = c:tick(1)
				expect(events[1].source).to.equal("monstre_a")
				expect(countOf(events, "saignement")).to.equal(1)
			end)
		end)

		describe("modificateurs", function()
			it("le ralentissement réduit la vitesse de moitié", function()
				local c = StatusEffects.new()
				c:apply("ralentissement", 1, 0)
				local m = c:modifiers(1)
				expect(m.speedMul).to.equal(0.5)
				expect(m.canMove).to.equal(true)
			end)
			it("l'étourdissement coupe vitesse, déplacement et lancer", function()
				local c = StatusEffects.new()
				c:apply("etourdissement", 1, 0)
				local m = c:modifiers(1)
				expect(m.speedMul).to.equal(0)
				expect(m.canMove).to.equal(false)
				expect(m.canCast).to.equal(false)
			end)
			it("le silence interdit seulement de lancer des compétences", function()
				local c = StatusEffects.new()
				c:apply("silence", 1, 0)
				local m = c:modifiers(1)
				expect(m.canCast).to.equal(false)
				expect(m.canMove).to.equal(true)
				expect(m.speedMul).to.equal(1)
			end)
			it("le gel ralentit d'abord à moitié puis immobilise", function()
				local c = StatusEffects.new()
				c:apply("gel", 1, 0)
				local early = c:modifiers(1)
				expect(early.speedMul).to.equal(0.5)
				expect(early.canMove).to.equal(true)
				local late = c:modifiers(2.5)
				expect(late.speedMul).to.equal(0)
				expect(late.canMove).to.equal(false)
			end)
			it("la protection réduit les dégâts reçus de 20 %", function()
				local c = StatusEffects.new()
				c:apply("protection", 1, 0)
				expect(c:modifiers(1).damageTakenMul).to.be.near(0.8, 1e-9)
			end)
			it("un ralentissement expiré n'a plus d'effet sur la vitesse", function()
				local c = StatusEffects.new()
				c:apply("ralentissement", 1, 0)
				expect(c:modifiers(4).speedMul).to.equal(1)
				expect(c:modifiers(4).canCast).to.equal(true)
			end)
		end)

		describe("nettoyage", function()
			it("retire par défaut les nocifs dissipables et garde le reste", function()
				local c = StatusEffects.new()
				c:apply("brulure", 1, 0)
				c:apply("protection", 1, 0)
				c:apply("etourdissement", 1, 0)
				local removed = c:cleanse()
				expect(#removed).to.equal(1)
				expect(removed[1]).to.equal("brulure")
				expect(remainingOf(c, "protection", 0)).to.equal(10)
				expect(remainingOf(c, "etourdissement", 0)).to.equal(2)
			end)
			it("accepte un identifiant ou une catégorie comme filtre", function()
				local c = StatusEffects.new()
				c:apply("brulure", 1, 0)
				c:apply("poison", 1, 0)
				c:apply("protection", 1, 0)
				expect(c:cleanse("poison")[1]).to.equal("poison")
				expect(#c:cleanse("bénéfique")).to.equal(1)
				expect(remainingOf(c, "brulure", 0)).to.equal(6)
			end)
			it("accepte un prédicat sur la définition", function()
				local c = StatusEffects.new()
				c:apply("brulure", 1, 0)
				c:apply("poison", 1, 0)
				local removed = c:cleanse(function(def)
					return def.school == "feu"
				end)
				expect(#removed).to.equal(1)
				expect(removed[1]).to.equal("brulure")
			end)
			it("ignore les statuts expirés quand l'instant est fourni", function()
				local c = StatusEffects.new()
				c:apply("brulure", 1, 0)
				expect(#c:cleanse(nil, 10)).to.equal(0)
			end)
			it("ne retire jamais un statut non dissipable, même sur demande explicite", function()
				local c = StatusEffects.new()
				c:apply("etourdissement", 1, 0)
				expect(#c:cleanse("etourdissement")).to.equal(0)
			end)
		end)

		describe("liste pour l'interface", function()
			it("donne le temps restant et l'ordre d'application", function()
				local c = StatusEffects.new()
				c:apply("poison", 1, 0)
				c:apply("silence", 1, 3)
				local listed = c:list(4)
				expect(#listed).to.equal(2)
				expect(listed[1].id).to.equal("poison")
				expect(listed[1].remaining).to.equal(6)
				expect(listed[2].id).to.equal("silence")
				expect(listed[2].remaining).to.equal(3)
			end)
			it("ne liste pas les statuts expirés", function()
				local c = StatusEffects.new()
				c:apply("gel", 1, 0)
				expect(#c:list(4)).to.equal(0)
			end)
		end)

		describe("déterminisme", function()
			it(
				"deux conteneurs nourris de la même suite donnent les mêmes événements",
				function()
					local function play()
						local c = StatusEffects.new({ feu = 0.25 })
						local log = {}
						c:apply("brulure", "a", 0)
						c:apply("saignement", "b", 0.5)
						c:apply("etourdissement", "c", 1)
						for _, event in c:tick(6) do
							table.insert(
								log,
								event.statusId .. ":" .. event.fraction .. ":" .. event.flat
							)
						end
						table.insert(log, tostring(c:modifiers(6).speedMul))
						return table.concat(log, "|")
					end
					expect(play()).to.equal(play())
				end
			)
		end)
	end)
end
