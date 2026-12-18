--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DiagnosticFormat = Loader.load("logic", "DiagnosticFormat")

-- Point de toucher : même forme que Vector2 (champs X et Y).
local function point(x: number, y: number)
	return { X = x, Y = y }
end

return function()
	describe("DiagnosticFormat : lignes", function()
		it("écrit le niveau et l'âge relatif avant le message", function()
			local text =
				DiagnosticFormat.line({ level = "E", message = "boom", time = 88 }, 60, 100)
			expect(text).to.equal("[E] 12 s boom")
		end)

		it("associe chaque niveau à son étiquette, en acceptant les noms Roblox", function()
			expect(DiagnosticFormat.line({ level = "W", message = "a" }, 60)).to.equal("[W] a")
			expect(DiagnosticFormat.line({ level = "Info", message = "a" }, 60)).to.equal("[I] a")
			expect(DiagnosticFormat.line({ level = "Error", message = "a" }, 60)).to.equal("[E] a")
		end)

		it("ramène un niveau inconnu ou absent à l'information", function()
			expect(DiagnosticFormat.normalizeLevel("bizarre")).to.equal("I")
			expect(DiagnosticFormat.normalizeLevel(nil)).to.equal("I")
			expect(DiagnosticFormat.line({ message = "x" }, 60)).to.equal("[I] x")
		end)

		it("tronque le message par caractères et ajoute « … »", function()
			local text = DiagnosticFormat.line({ level = "E", message = "abcdefghijkl" }, 10)
			expect(text).to.equal("[E] abcde…")
			expect(utf8.len(text)).to.equal(10)
		end)

		it("ne coupe pas un caractère accentué en deux", function()
			local text = DiagnosticFormat.line({ level = "I", message = "élément très long" }, 9)
			local length = utf8.len(text) or 0
			expect(length <= 9).to.equal(true)
			expect(string.sub(text, -3)).to.equal("…")
		end)

		it("ne dépasse jamais la longueur demandée, même pour une limite minuscule", function()
			for limit = 1, 12 do
				local text = DiagnosticFormat.line(
					{ level = "E", message = "message assez long", time = 0, count = 9 },
					limit,
					500
				)
				expect((utf8.len(text) :: number) <= limit).to.equal(true)
			end
		end)

		it("ajoute le compteur quand l'erreur s'est répétée", function()
			expect(DiagnosticFormat.line({ level = "E", message = "x", count = 14 }, 60)).to.equal(
				"[E] x ×14"
			)
		end)

		it("remplace les retours à la ligne pour rester sur une seule ligne", function()
			expect(DiagnosticFormat.line({ level = "E", message = "ligne 1\nligne 2" }, 60)).to.equal(
				"[E] ligne 1 / ligne 2"
			)
		end)

		it("affiche un message vide ou non textuel sans erreur", function()
			expect(DiagnosticFormat.line({ level = "E", message = "" }, 60)).to.equal(
				"[E] <message vide>"
			)
			expect(DiagnosticFormat.line({ level = "E", message = { 1 } }, 60)).to.equal(
				"[E] <message non textuel>"
			)
			expect(DiagnosticFormat.line({ level = "E", message = nil }, 60)).to.equal(
				"[E] <message non textuel>"
			)
		end)

		it("ne lève jamais d'erreur sur une entrée nil ou d'un autre type", function()
			expect(DiagnosticFormat.line(nil, 40)).to.equal("[I] <message non textuel>")
			expect(DiagnosticFormat.line("texte", 40)).to.equal("[I] <message non textuel>")
			expect(DiagnosticFormat.line(42, nil)).to.equal("[I] <message non textuel>")
		end)

		it(
			"donne un âge en minutes puis en heures, et « 0 s » pour une horloge qui recule",
			function()
				expect(DiagnosticFormat.age(0, 180)).to.equal("3 min")
				expect(DiagnosticFormat.age(0, 7200)).to.equal("2 h")
				expect(DiagnosticFormat.age(50, 40)).to.equal("0 s")
				expect(DiagnosticFormat.age(nil, 40)).to.never.be.ok()
			end
		)

		it("fournit une couleur logique distincte par niveau, sous forme de copie", function()
			local error = DiagnosticFormat.levelStyle("E")
			local warning = DiagnosticFormat.levelStyle("W")
			expect(error.key).to.equal("error")
			expect(warning.key).to.equal("warning")
			expect(error.rgb[1]).to.be.greaterThan(error.rgb[3])
			error.rgb[1] = 0
			expect(DiagnosticFormat.levelStyle("E").rgb[1]).to.equal(240)
		end)
	end)

	describe("DiagnosticFormat : en-tête", function()
		it("formate les cinq champs séparés par des points médians", function()
			local header = DiagnosticFormat.header({
				fps = 31.4,
				memoryMb = 412.2,
				quality = "bas",
				zone = "Aureval",
				position = { x = 120.4, y = 4, z = -310.2 },
			})
			expect(header).to.equal("31 fps · 412 Mo · bas · Aureval · 120,4,-310")
		end)

		it("remplace chaque champ absent ou invalide par « ? »", function()
			expect(DiagnosticFormat.header(nil)).to.equal("? fps · ? Mo · ? · ? · ?")
			expect(DiagnosticFormat.header({ fps = -1, memoryMb = 0 / 0 })).to.equal(
				"? fps · ? Mo · ? · ? · ?"
			)
		end)

		it("tronque une zone trop longue", function()
			local header = DiagnosticFormat.header({ zone = string.rep("Z", 60) })
			-- La zone est le quatrième champ : entre « · » et la position (« ? » ici).
			local zone = string.match(header, " · ([^·]+) · %?$") or ""
			expect((utf8.len(zone) or 0) <= 24).to.equal(true)
			expect(utf8.len(zone) ~= nil and (utf8.len(zone) or 0) > 0).to.equal(true)
		end)
	end)

	describe("DiagnosticFormat : regroupement et sélection", function()
		it("regroupe les messages identiques en additionnant leurs compteurs", function()
			local merged = DiagnosticFormat.dedupe({
				{ level = "E", message = "fuite", count = 3, time = 10 },
				{ level = "W", message = "autre", time = 11 },
				{ level = "E", message = "fuite", count = 2, time = 20 },
			})
			expect(#merged).to.equal(2)
			expect(merged[1].message).to.equal("fuite")
			expect(merged[1].count).to.equal(5)
			expect(merged[1].time).to.equal(20)
		end)

		it("sépare un avertissement et une erreur de même texte", function()
			local merged = DiagnosticFormat.dedupe({
				{ level = "E", message = "même" },
				{ level = "W", message = "même" },
			})
			expect(#merged).to.equal(2)
		end)

		it("ne modifie pas les entrées d'origine lors du regroupement", function()
			local original = { level = "E", message = "x", count = 1 }
			DiagnosticFormat.dedupe({ original, { level = "E", message = "x", count = 4 } })
			expect(original.count).to.equal(1)
		end)

		it("garde l'ordre de la première apparition", function()
			local merged = DiagnosticFormat.dedupe({
				{ level = "E", message = "b" },
				{ level = "E", message = "a" },
				{ level = "E", message = "b" },
			})
			expect(merged[1].message).to.equal("b")
			expect(merged[2].message).to.equal("a")
		end)

		it("renvoie les n dernières entrées dans leur ordre", function()
			local entries =
				{ { message = "1" }, { message = "2" }, { message = "3" }, { message = "4" } }
			local last = DiagnosticFormat.lastN(entries, 2)
			expect(#last).to.equal(2)
			expect(last[1].message).to.equal("3")
			expect(last[2].message).to.equal("4")
		end)

		it("gère les bornes de lastN et les entrées vides ou invalides", function()
			expect(#DiagnosticFormat.lastN({ { message = "a" } }, 0)).to.equal(0)
			expect(#DiagnosticFormat.lastN({ { message = "a" } }, 50)).to.equal(1)
			expect(#DiagnosticFormat.lastN(nil, 3)).to.equal(0)
			expect(#DiagnosticFormat.lastN({ "texte", { message = "ok" } }, 3)).to.equal(1)
			expect(#DiagnosticFormat.dedupe(nil)).to.equal(0)
		end)
	end)

	describe("DiagnosticFormat : geste de bascule", function()
		it("renvoie vrai après quatre appuis rapprochés dans le coin", function()
			local state = { taps = {} }
			local toggled = false
			state, toggled = DiagnosticFormat.toggleGesture(state, point(10, 10), 0)
			expect(toggled).to.equal(false)
			state, toggled = DiagnosticFormat.toggleGesture(state, point(20, 20), 0.4)
			state, toggled = DiagnosticFormat.toggleGesture(state, point(30, 30), 0.8)
			expect(toggled).to.equal(false)
			state, toggled = DiagnosticFormat.toggleGesture(state, point(40, 40), 1.2)
			expect(toggled).to.equal(true)
			expect(#state.taps).to.equal(0)
		end)

		it("ne compte pas des appuis étalés sur plus de deux secondes", function()
			local state = { taps = {} }
			local toggled = false
			state, toggled = DiagnosticFormat.toggleGesture(state, point(5, 5), 0)
			state, toggled = DiagnosticFormat.toggleGesture(state, point(5, 5), 1)
			state, toggled = DiagnosticFormat.toggleGesture(state, point(5, 5), 2.5)
			state, toggled = DiagnosticFormat.toggleGesture(state, point(5, 5), 3.5)
			expect(toggled).to.equal(false)
		end)

		it("ignore les appuis hors du coin 80 × 80 px", function()
			local state = { taps = {} }
			local toggled = false
			for index = 1, 6 do
				state, toggled =
					DiagnosticFormat.toggleGesture(state, point(80, 10 + index), index * 0.1)
			end
			expect(toggled).to.equal(false)
			expect(#state.taps).to.equal(0)
		end)

		it(
			"accepte exactement le bord intérieur du coin, et refuse les coordonnées négatives",
			function()
				local state, toggled =
					DiagnosticFormat.toggleGesture({ taps = {} }, point(79.9, 79.9), 0)
				expect(#state.taps).to.equal(1)
				expect(toggled).to.equal(false)
				state, toggled =
					DiagnosticFormat.toggleGesture({ taps = { 0, 0.1, 0.2 } }, point(-1, 5), 0.3)
				expect(#state.taps).to.equal(0)
				expect(toggled).to.equal(false)
			end
		)

		it("un appui hors du coin remet le compte à zéro", function()
			local state = { taps = {} }
			local toggled = false
			state, toggled = DiagnosticFormat.toggleGesture(state, point(5, 5), 0)
			state, toggled = DiagnosticFormat.toggleGesture(state, point(5, 5), 0.2)
			state, toggled = DiagnosticFormat.toggleGesture(state, point(300, 300), 0.4)
			state, toggled = DiagnosticFormat.toggleGesture(state, point(5, 5), 0.6)
			state, toggled = DiagnosticFormat.toggleGesture(state, point(5, 5), 0.8)
			expect(toggled).to.equal(false)
		end)

		it("accepte un nombre d'appuis personnalisé, par exemple cinq à la souris", function()
			local state = { taps = {} }
			local toggled = false
			for index = 1, 4 do
				state, toggled = DiagnosticFormat.toggleGesture(
					state,
					point(1, 1),
					index * 0.1,
					DiagnosticFormat.MOUSE_CLICKS
				)
			end
			expect(toggled).to.equal(false)
			state, toggled = DiagnosticFormat.toggleGesture(
				state,
				point(1, 1),
				0.5,
				DiagnosticFormat.MOUSE_CLICKS
			)
			expect(toggled).to.equal(true)
		end)

		it("ne lève jamais d'erreur sur des entrées invalides", function()
			local state, toggled = DiagnosticFormat.toggleGesture(nil, nil, nil)
			expect(toggled).to.equal(false)
			expect(#state.taps).to.equal(0)
			state, toggled = DiagnosticFormat.toggleGesture("texte", 42, 1)
			expect(toggled).to.equal(false)
			state, toggled = DiagnosticFormat.toggleGesture({ taps = { "x", 0 } }, point(1, 1), 0.1)
			expect(toggled).to.equal(false)
			expect(#state.taps).to.equal(2)
		end)

		it("est déterministe : mêmes entrées, même résultat", function()
			local first, firstToggled =
				DiagnosticFormat.toggleGesture({ taps = { 0.1 } }, point(2, 2), 0.3)
			local second, secondToggled =
				DiagnosticFormat.toggleGesture({ taps = { 0.1 } }, point(2, 2), 0.3)
			expect(firstToggled).to.equal(secondToggled)
			expect(#first.taps).to.equal(#second.taps)
		end)
	end)
end
