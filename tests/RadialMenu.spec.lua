--!nocheck
-- Menu en rond : rien ne se touche, tout reste à l'écran, la sélection est stable, l'ouverture ne se trompe jamais.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local RadialMenu = Loader.load("logic", "RadialMenu")

-- Largeur, hauteur, encoche à gauche et à droite, barre du haut, barre du bas.
local SCREENS = {
	{ "PC 1080p", 1920, 1080, 0, 0, 58, 0 },
	{ "PC large", 2560, 1080, 0, 0, 58, 0 },
	{ "portable", 1366, 768, 0, 0, 58, 0 },
	{ "tablette", 1180, 820, 0, 0, 36, 20 },
	{ "téléphone à encoche", 844, 390, 47, 47, 36, 21 },
	{ "téléphone", 667, 375, 0, 0, 36, 0 },
	{ "petit téléphone", 568, 320, 0, 0, 36, 0 },
}

local function screen(row)
	return {
		width = row[2],
		height = row[3],
		insets = { left = row[4], right = row[5], top = row[6], bottom = row[7] },
	}
end

local function inside(rect, safe): boolean
	return rect.x >= safe.x - 1e-6
		and rect.y >= safe.y - 1e-6
		and rect.x + rect.w <= safe.x + safe.w + 1e-6
		and rect.y + rect.h <= safe.y + safe.h + 1e-6
end

local function overlap(a, b): boolean
	return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

-- Appelle `check(layout, screen, nom)` pour chaque écran, chaque nombre d'entrées et plusieurs positions de la main.
local function everywhere(check)
	for _, row in SCREENS do
		local s = screen(row)
		for count = 1, 12 do
			for _, at in { { 0.5, 0.5 }, { 0, 0 }, { 1, 1 }, { 0.42, 0.55 }, { 1, 0 }, { -2, 4 } } do
				local layout = RadialMenu.layout(count, s, at[1] * s.width, at[2] * s.height)
				check(layout, s, `{row[1]}, {count} entrées, main en {at[1]} ; {at[2]}`)
			end
		end
	end
end

return function()
	describe("RadialMenu : placement", function()
		it("garde chaque entrée dans la zone sûre, avec 44 pixels au moins", function()
			everywhere(function(layout, s, name)
				local safe = RadialMenu.safeArea(s)
				for _, item in layout.items do
					assert(item.size >= 44, name .. " : cible trop petite " .. item.size)
					local box = {
						x = item.x - item.size / 2,
						y = item.y - item.size / 2,
						w = item.size,
						h = item.size,
					}
					assert(inside(box, safe), name .. " : entrée hors de l'écran")
				end
			end)
		end)

		it("ne superpose jamais deux entrées, et garde l'écart prévu", function()
			everywhere(function(layout, _, name)
				for i, a in layout.items do
					for j = i + 1, #layout.items do
						local b = layout.items[j]
						local gap = math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) - a.size
						assert(
							gap >= RadialMenu.GAP - 1e-6,
							`{name} : écart {gap} entre {i} et {j}`
						)
					end
				end
			end)
		end)

		it("place les noms sans rien couvrir, ou ne les met pas", function()
			everywhere(function(layout, s, name)
				if not layout.captions then
					return
				end
				local safe = RadialMenu.safeArea(s)
				for i, item in layout.items do
					assert(inside(item.caption, safe), name .. " : nom hors de l'écran")
					for j, other in layout.items do
						if i ~= j then
							assert(
								not overlap(item.caption, other.caption),
								name .. " : noms mêlés"
							)
							local box = {
								x = other.x - other.size / 2,
								y = other.y - other.size / 2,
								w = other.size,
								h = other.size,
							}
							assert(not overlap(item.caption, box), name .. " : nom sur une entrée")
						end
					end
				end
			end)
		end)

		it("montre les noms sur un ordinateur avec dix entrées", function()
			for i = 1, 3 do
				local s = screen(SCREENS[i])
				local layout = RadialMenu.layout(10, s, s.width / 2, s.height / 2)
				expect(layout.captions).to.equal(true)
				expect(layout.itemSize).to.equal(64)
			end
		end)

		it("laisse le menu sur la main quand il y a la place", function()
			local layout = RadialMenu.layout(8, screen(SCREENS[1]), 900, 560)
			expect(layout.x).to.equal(900)
			expect(layout.y).to.equal(560)
			expect(math.abs(layout.items[1].x - 900) < 1e-6).to.equal(true)
			expect(layout.items[1].y < 560).to.equal(true)
		end)

		it("laisse toujours la place d'un nom au centre", function()
			everywhere(function(layout, _, name)
				assert(layout.core >= 30, `{name} : centre de {layout.core} pixels`)
			end)
		end)

		it("passe à deux anneaux quand un seul ne tient plus", function()
			local layout = RadialMenu.layout(16, screen(SCREENS[7]), 200, 200)
			expect(#layout.items).to.equal(16)
			expect(#layout.radii).to.equal(2)
		end)

		it("supporte zéro, trop d'entrées et un écran nul", function()
			expect(#RadialMenu.layout(0, screen(SCREENS[1]), 0, 0).items).to.equal(0)
			expect(#RadialMenu.layout(400, screen(SCREENS[1]), 0, 0).items).to.equal(
				RadialMenu.MAX_ITEMS
			)
			local nothing =
				{ width = 0, height = 0, insets = { top = 0, bottom = 0, left = 0, right = 0 } }
			expect(#RadialMenu.layout(5, nothing, 0, 0).items).to.equal(5)
		end)
	end)

	describe("RadialMenu : barres du bas", function()
		it("sur ordinateur, la roue reste au-dessus de la réserve, noms compris", function()
			local base = screen({ "720p", 1280, 720, 0, 0, 58, 0 })
			local room = RadialMenu.reserveBelow(base, RadialMenu.DESKTOP_BAR_RESERVE)
			local limit = 720 - RadialMenu.DESKTOP_BAR_RESERVE
			for count = 1, RadialMenu.MAX_ITEMS do
				local layout = RadialMenu.layout(count, room, 600, 720)
				for _, item in layout.items do
					expect(item.y + item.size / 2 <= limit).to.equal(true)
					if item.caption then
						expect(item.caption.y + item.caption.h <= limit).to.equal(true)
					end
				end
			end
		end)

		it("ne serre jamais une petite fenêtre", function()
			local base = screen({ "bas", 800, 420, 0, 0, 58, 0 })
			local room = RadialMenu.reserveBelow(base, RadialMenu.DESKTOP_BAR_RESERVE)
			expect(room.insets.bottom).to.equal(0)
		end)
	end)

	describe("RadialMenu : sélection", function()
		it("vise l'entrée sous le pointeur, partout", function()
			everywhere(function(layout, _, name)
				for index, item in layout.items do
					assert(
						RadialMenu.pick(layout, item.x, item.y) == index,
						name .. " : entrée " .. index .. " ratée"
					)
					assert(RadialMenu.touchAt(layout, item.x, item.y) == index, name)
				end
				assert(RadialMenu.pick(layout, layout.x, layout.y) == nil, name .. " : centre")
			end)
		end)

		it("un geste vif et lointain choisit la bonne direction", function()
			local layout = RadialMenu.layout(8, screen(SCREENS[1]), 960, 540)
			for index, item in layout.items do
				local x = 960 + (item.x - 960) * 6
				local y = 540 + (item.y - 540) * 6
				expect(RadialMenu.pick(layout, x, y)).to.equal(index)
			end
		end)

		it(
			"un petit geste suffit quand la touche reste enfoncée, d'où que parte le pointeur",
			function()
				local layout = RadialMenu.layout(8, screen(SCREENS[1]), 700, 600)
				-- Départ au milieu de l'écran, loin du menu : 30 pixels vers la droite visent l'entrée de droite.
				expect(RadialMenu.aim(layout, 1400, 300, 1430, 300, true)).to.equal(3)
				expect(RadialMenu.aim(layout, 1400, 300, 1400, 270, true)).to.equal(1)
				expect(RadialMenu.aim(layout, 1400, 300, 1405, 303, true)).to.equal(nil)
				-- Pointeur posé sur une entrée : elle gagne toujours.
				local item = layout.items[6]
				expect(RadialMenu.aim(layout, item.x + 30, item.y, item.x, item.y, true)).to.equal(
					6
				)
				-- Touche relâchée : seule la position réelle compte.
				expect(RadialMenu.aim(layout, 1400, 300, 700, 300, false)).to.equal(1)
			end
		)

		it("distingue dedans et dehors", function()
			local layout = RadialMenu.layout(8, screen(SCREENS[1]), 960, 540)
			expect(RadialMenu.isOutside(layout, 960, 540)).to.equal(false)
			expect(RadialMenu.isOutside(layout, layout.items[3].x, layout.items[3].y)).to.equal(
				false
			)
			expect(RadialMenu.isOutside(layout, 10, 540)).to.equal(true)
		end)

		it("le stick choisit la direction, garde son choix au repos et ne tremble pas", function()
			local layout = RadialMenu.layout(8, screen(SCREENS[1]), 960, 540)
			expect(RadialMenu.pickStick(layout, 0, 1, nil)).to.equal(1)
			expect(RadialMenu.pickStick(layout, 1, 0, 1)).to.equal(3)
			expect(RadialMenu.pickStick(layout, 0, -1, nil)).to.equal(5)
			expect(RadialMenu.pickStick(layout, 0.1, 0.1, 5)).to.equal(5)
			expect(RadialMenu.pickStick(layout, 0.1, 0.1, nil)).to.equal(nil)
			-- Juste au-delà de la frontière entre 1 et 2 (22,5 degrés) : l'ancienne tient, puis cède.
			local function at(degrees, previous)
				local a = math.rad(degrees)
				return RadialMenu.pickStick(layout, math.sin(a), math.cos(a), previous)
			end
			expect(at(24, 1)).to.equal(1)
			expect(at(24, 2)).to.equal(2)
			expect(at(27, 1)).to.equal(2)
		end)

		it("les flèches font le tour", function()
			local layout = RadialMenu.layout(5, screen(SCREENS[1]), 960, 540)
			expect(RadialMenu.step(layout, nil, 1)).to.equal(1)
			expect(RadialMenu.step(layout, nil, -1)).to.equal(5)
			expect(RadialMenu.step(layout, 5, 1)).to.equal(1)
			expect(RadialMenu.step(layout, 1, -1)).to.equal(5)
			local empty = RadialMenu.layout(0, screen(SCREENS[1]), 960, 540)
			expect(RadialMenu.step(empty, nil, 1)).to.equal(nil)
			expect(RadialMenu.pick(empty, 0, 0)).to.equal(nil)
		end)
	end)

	describe("RadialMenu : ouverture", function()
		it("un appui bref laisse ouvert, même si la souris a bougé", function()
			local opened = RadialMenu.press(RadialMenu.closed(), 10)
			expect(opened.opened).to.equal(true)
			local moved = RadialMenu.select(opened.state, 4)
			local released = RadialMenu.release(moved, 10.1)
			expect(released.closed).to.equal(false)
			expect(released.activate).to.equal(nil)
			expect(released.state.open).to.equal(true)
			local confirmed = RadialMenu.confirm(released.state, 4)
			expect(confirmed.activate).to.equal(4)
			expect(confirmed.state.open).to.equal(false)
		end)

		it("un appui long choisit en relâchant, ou annule au centre", function()
			local opened = RadialMenu.press(RadialMenu.closed(), 10).state
			expect(RadialMenu.release(RadialMenu.select(opened, 2), 10.5).activate).to.equal(2)
			local cancelled = RadialMenu.release(opened, 10.5)
			expect(cancelled.activate).to.equal(nil)
			expect(cancelled.closed).to.equal(true)
		end)

		it("un doigt qui glisse vite choisit tout de suite", function()
			local opened = RadialMenu.press(RadialMenu.closed(), 10).state
			expect(RadialMenu.release(RadialMenu.select(opened, 3), 10.1, true).activate).to.equal(
				3
			)
			expect(RadialMenu.release(opened, 10.1, true).state.open).to.equal(true)
		end)

		it("une deuxième pression referme", function()
			local open =
				RadialMenu.release(RadialMenu.press(RadialMenu.closed(), 1).state, 1.1).state
			local again = RadialMenu.press(open, 2)
			expect(again.closed).to.equal(true)
			expect(again.state.open).to.equal(false)
		end)

		it("mille séquences au hasard : jamais une activation sans menu ouvert", function()
			local random = 12345
			local function roll(n)
				random = random * 16807 % 2147483647
				return random % n + 1
			end
			local state, now = RadialMenu.closed(), 0
			for _ = 1, 1000 do
				now += roll(40) / 100
				local before = state
				local what = roll(4)
				local out = nil
				if what == 1 then
					out = RadialMenu.press(state, now)
				elseif what == 2 then
					out = RadialMenu.release(state, now, roll(2) == 1)
				elseif what == 3 then
					out = RadialMenu.confirm(state, if roll(3) == 1 then nil else roll(8))
				else
					state = RadialMenu.select(state, roll(8))
				end
				if out ~= nil then
					if out.activate ~= nil then
						expect(before.open).to.equal(true)
						expect(out.state.open).to.equal(false)
						expect(out.closed).to.equal(true)
					end
					expect(out.opened and out.closed).to.equal(false)
					state = out.state
				end
			end
		end)

		it("les entrées sortent l'une après l'autre et finissent exactement en place", function()
			expect(RadialMenu.reveal(1, 0)).to.equal(0)
			for index = 1, 12 do
				expect(RadialMenu.reveal(index, 1)).to.equal(1)
				local previous = RadialMenu.reveal(index, 0.1)
				if index > 1 then
					expect(previous <= RadialMenu.reveal(index - 1, 0.1) + 1e-6).to.equal(true)
				end
			end
			-- Léger dépassement, jamais violent.
			local top = 0
			for step = 0, 40 do
				top = math.max(top, RadialMenu.reveal(1, step / 100))
			end
			expect(top > 1 and top < 1.12).to.equal(true)
			expect(RadialMenu.reveal(5, 0, true)).to.equal(1)
		end)
	end)
end
