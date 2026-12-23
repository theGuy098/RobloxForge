--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local TouchLayout = Loader.load("logic", "TouchLayout")

local NO_INSETS = { top = 0, bottom = 0, left = 0, right = 0 }
local TOPBAR_INSETS = { top = 36, bottom = 0, left = 0, right = 0 }

local function compute(width, height, options)
	options = options or {}
	return TouchLayout.compute(
		{ width = width, height = height, insets = options.insets or NO_INSETS },
		if options.skills ~= nil then options.skills else 3,
		if options.scale ~= nil then options.scale else 1,
		options.leftHanded == true
	)
end

local function find(list, id)
	for _, button in list do
		if button.id == id then
			return button
		end
	end
	return nil
end

-- Coordonnées absolues (écran) : gauche, haut, droite, bas.
local function bounds(button, width, height)
	local left = if button.anchorX == 1
		then width - button.offsetX - button.sizePx
		else button.offsetX
	local top = if button.anchorY == 1
		then height - button.offsetY - button.sizePx
		else button.offsetY
	return left, top, left + button.sizePx, top + button.sizePx
end

-- Premier défaut trouvé dans une disposition pour l'écran donné, ou "" si elle est correcte.
local function problemOf(list, width, height, insets, leftHanded)
	local reserve = if leftHanded then 0 else TouchLayout.JUMP_RESERVE
	local minX, minY = insets.left, insets.top
	local maxX, maxY = width - insets.right, height - insets.bottom - reserve
	local centers = {}
	for _, button in list do
		local left, top, right, bottom = bounds(button, width, height)
		if button.sizePx < TouchLayout.MIN_TARGET then
			return `{button.id} trop petit ({button.sizePx} px)`
		end
		if left < minX - 0.5 or top < minY - 0.5 or right > maxX + 0.5 or bottom > maxY + 0.5 then
			return `{button.id} hors de la zone sûre ({width}x{height})`
		end
		table.insert(centers, {
			id = button.id,
			x = (left + right) / 2,
			y = (top + bottom) / 2,
			r = button.sizePx / 2,
		})
	end
	for index, first in centers do
		for other = index + 1, #centers do
			local second = centers[other]
			local dx, dy = first.x - second.x, first.y - second.y
			-- Tolérance d'un demi-pixel : les décalages sont arrondis en pixels entiers.
			if math.sqrt(dx * dx + dy * dy) + 0.5 < first.r + second.r then
				return `{first.id} chevauche {second.id} ({width}x{height})`
			end
		end
	end
	return ""
end

-- Parcourt les résolutions paysage de 640x360 à 2560x1440 (ratio au moins 1,6).
local function sweep(callback)
	for width = 640, 2560, 160 do
		for height = 360, 1440, 60 do
			if height * 1.6 <= width then
				callback(width, height)
			end
		end
	end
end

return function()
	describe("isTouchPrimary", function()
		it("active l'interface tactile sur un écran tactile sans clavier", function()
			expect(TouchLayout.isTouchPrimary(true, false, false)).to.equal(true)
		end)

		it("reste désactivée sans écran tactile", function()
			expect(TouchLayout.isTouchPrimary(false, false, true)).to.equal(false)
		end)

		it("reste désactivée quand un clavier est présent", function()
			expect(TouchLayout.isTouchPrimary(true, true, false)).to.equal(false)
		end)

		it("reste désactivée sur un PC sans écran tactile", function()
			expect(TouchLayout.isTouchPrimary(false, true, true)).to.equal(false)
		end)

		it("ignore la souris (tablette avec trackpad reste tactile)", function()
			expect(TouchLayout.isTouchPrimary(true, false, true)).to.equal(true)
		end)

		it("renvoie toujours un booléen", function()
			expect(TouchLayout.isTouchPrimary(true, false, false)).to.be.a("boolean")
		end)
	end)

	describe("compute : contenu", function()
		it(
			"contient le gros bouton d'attaque, l'esquive, trois compétences, l'interaction et le menu",
			function()
				local list = compute(1280, 720)
				expect(#list).to.equal(7)
				expect(find(list, "attack") ~= nil).to.equal(true)
				expect(find(list, "dodge") ~= nil).to.equal(true)
				expect(find(list, "skill1") ~= nil).to.equal(true)
				expect(find(list, "skill2") ~= nil).to.equal(true)
				expect(find(list, "skill3") ~= nil).to.equal(true)
				expect(find(list, "interact") ~= nil).to.equal(true)
				expect(find(list, "menu") ~= nil).to.equal(true)
			end
		)

		it("associe chaque identifiant à son type", function()
			local list = compute(1280, 720)
			expect(find(list, "attack").kind).to.equal("attack")
			expect(find(list, "dodge").kind).to.equal("dodge")
			expect(find(list, "skill2").kind).to.equal("skill")
			expect(find(list, "interact").kind).to.equal("interact")
			expect(find(list, "menu").kind).to.equal("menu")
		end)

		it(
			"sans compétence, n'affiche que l'attaque, l'esquive, l'interaction et le menu",
			function()
				local list = compute(1280, 720, { skills = 0 })
				expect(#list).to.equal(4)
				expect(find(list, "skill1")).to.equal(nil)
			end
		)

		it("borne le nombre de compétences à MAX_SKILLS", function()
			local list = compute(1280, 720, { skills = 9 })
			expect(#list).to.equal(4 + TouchLayout.MAX_SKILLS)
			expect(find(list, "skill4")).to.equal(nil)
		end)

		it("traite un nombre de compétences négatif ou absent comme zéro", function()
			expect(#compute(1280, 720, { skills = -4 })).to.equal(4)
			expect(#compute(1280, 720, { skills = 0 / 0 })).to.equal(4)
		end)

		it("donne des identifiants uniques", function()
			local seen = {}
			local duplicate = false
			for _, button in compute(1600, 900) do
				if seen[button.id] then
					duplicate = true
				end
				seen[button.id] = true
			end
			expect(duplicate).to.equal(false)
		end)

		it("place le gros bouton d'attaque en tête de liste", function()
			expect(compute(1280, 720)[1].id).to.equal("attack")
		end)
	end)

	describe("compute : tailles", function()
		it("donne au gros bouton une taille entre 64 et 88 px sur un grand écran", function()
			local attack = find(compute(1280, 720), "attack")
			expect(attack.sizePx).to.be.greaterThan(63)
			expect(attack.sizePx).to.be.lessThan(89)
		end)

		it("fait grossir le gros bouton avec la préférence d'échelle", function()
			local small = find(compute(1280, 400, { scale = 0.8 }), "attack").sizePx
			local normal = find(compute(1280, 400, { scale = 1 }), "attack").sizePx
			local large = find(compute(1280, 400, { scale = 1.4 }), "attack").sizePx
			expect(small <= normal).to.equal(true)
			expect(normal <= large).to.equal(true)
			expect(small < large).to.equal(true)
		end)

		it("borne la préférence d'échelle hors plage", function()
			local high = find(compute(1280, 400, { scale = 9 }), "attack").sizePx
			local capped =
				find(compute(1280, 400, { scale = TouchLayout.SCALE_MAX }), "attack").sizePx
			expect(high).to.equal(capped)
		end)

		it("ne descend jamais sous la cible minimale de 44 px", function()
			sweep(function(width, height)
				for _, button in compute(width, height, { insets = TOPBAR_INSETS }) do
					if button.sizePx < TouchLayout.MIN_TARGET then
						error(`{button.id} sous 44 px en {width}x{height}`, 0)
					end
				end
			end)
		end)

		it("garde le gros bouton le plus grand de la disposition", function()
			local list = compute(1280, 720)
			local attack = find(list, "attack").sizePx
			for _, button in list do
				expect(button.sizePx <= attack).to.equal(true)
			end
		end)
	end)

	describe("compute : zone sûre et absence de chevauchement", function()
		it("reste dans l'écran et dans la zone sûre de 640x360 à 2560x1440", function()
			sweep(function(width, height)
				local list = compute(width, height, { insets = TOPBAR_INSETS })
				expect(#list).to.be.greaterThan(0)
				local message = problemOf(list, width, height, TOPBAR_INSETS, false)
				expect(message).to.equal("")
			end)
		end)

		it("ne chevauche aucun bouton de 640x360 à 2560x1440", function()
			sweep(function(width, height)
				local list = compute(width, height, { insets = NO_INSETS })
				expect(problemOf(list, width, height, NO_INSETS, false)).to.equal("")
			end)
		end)

		it("garde les boutons gauchers dans la zone sûre sur toute la plage", function()
			sweep(function(width, height)
				local list = compute(width, height, { insets = TOPBAR_INSETS, leftHanded = true })
				expect(#list).to.be.greaterThan(0)
				expect(problemOf(list, width, height, TOPBAR_INSETS, true)).to.equal("")
			end)
		end)

		it("tient la disposition de 640x360 sans rien perdre", function()
			local list = compute(640, 360, { insets = TOPBAR_INSETS })
			expect(#list).to.equal(7)
			expect(problemOf(list, 640, 360, TOPBAR_INSETS, false)).to.equal("")
		end)

		it("place le pouce droit au-dessus de la réserve du saut", function()
			local list = compute(1280, 720)
			local _, _, _, bottom = bounds(find(list, "attack"), 1280, 720)
			expect(bottom <= 720 - TouchLayout.JUMP_RESERVE).to.equal(true)
		end)

		it("n'applique pas la réserve du saut au mode gaucher", function()
			local list = compute(1280, 720, { leftHanded = true })
			local _, _, _, bottom = bounds(find(list, "attack"), 1280, 720)
			expect(bottom).to.equal(720 - 24)
		end)

		it("respecte le haut de l'écran (barre Roblox) pour le menu", function()
			local menu = find(compute(1280, 720, { insets = TOPBAR_INSETS }), "menu")
			local _, top = bounds(menu, 1280, 720)
			expect(top >= 36).to.equal(true)
		end)

		it("renvoie une liste vide pour une zone absente ou nulle", function()
			expect(#compute(0, 720)).to.equal(0)
			expect(#compute(1280, 0)).to.equal(0)
			expect(#compute(-10, 720)).to.equal(0)
			expect(#compute(0 / 0, 720)).to.equal(0)
		end)

		it("renvoie une liste vide quand les marges mangent toute la zone", function()
			local huge = { top = 400, bottom = 0, left = 0, right = 0 }
			expect(#compute(640, 360, { insets = huge })).to.equal(0)
		end)
	end)

	describe("compute : gaucher et déterminisme", function()
		it("ancre le pouce à droite pour un joueur droitier", function()
			expect(find(compute(1280, 720), "attack").anchorX).to.equal(1)
		end)

		it("ancre le pouce à gauche pour un joueur gaucher", function()
			expect(find(compute(1280, 720, { leftHanded = true }), "attack").anchorX).to.equal(0)
		end)

		it("miroite horizontalement chaque bouton en mode gaucher", function()
			local width = 1280
			local right = compute(width, 720)
			local left = compute(width, 720, { leftHanded = true })
			expect(#left).to.equal(#right)
			for _, button in right do
				local mirror = find(left, button.id)
				expect(mirror ~= nil).to.equal(true)
				local _, _, rightEdge = bounds(button, width, 720)
				local leftEdge = bounds(mirror, width, 720)
				-- Le bord droit devient le bord gauche : la distance au bord du pouce est conservée.
				expect(math.abs((width - rightEdge) - leftEdge) <= 1).to.equal(true)
				expect(mirror.sizePx).to.equal(button.sizePx)
			end
		end)

		it("produit toujours le même résultat pour les mêmes entrées", function()
			local first = compute(1600, 900, { scale = 1.2, insets = TOPBAR_INSETS })
			local second = compute(1600, 900, { scale = 1.2, insets = TOPBAR_INSETS })
			expect(#first).to.equal(#second)
			for index, button in first do
				expect(second[index].id).to.equal(button.id)
				expect(second[index].offsetX).to.equal(button.offsetX)
				expect(second[index].offsetY).to.equal(button.offsetY)
				expect(second[index].sizePx).to.equal(button.sizePx)
			end
		end)

		it("ne modifie pas la zone passée en paramètre", function()
			local insets = { top = 36, bottom = 0, left = 0, right = 0 }
			compute(1280, 720, { insets = insets })
			expect(insets.top).to.equal(36)
			expect(insets.bottom).to.equal(0)
		end)
	end)

	describe("TouchLayout : la marque du menu", function()
		it("reste sous la barre du haut, dans la zone sûre, loin des boutons de combat", function()
			for _, size in { { 568, 320 }, { 667, 375 }, { 844, 390 }, { 1180, 820 } } do
				for _, leftHanded in { false, true } do
					local screen = {
						width = size[1],
						height = size[2],
						insets = { top = 36, bottom = 0, left = 47, right = 47 },
					}
					local mark = TouchLayout.mark(screen, leftHanded)
					expect(mark.size >= TouchLayout.MIN_TARGET).to.equal(true)
					expect(mark.y - mark.size / 2 >= 36).to.equal(true)
					expect(mark.x - mark.size / 2 >= 47).to.equal(true)
					expect(mark.x + mark.size / 2 <= size[1] - 47).to.equal(true)
					for _, button in TouchLayout.compute(screen, 3, 1, leftHanded) do
						if button.kind ~= "menu" then
							local x = button.offsetX + button.sizePx / 2
							if button.anchorX == 1 then
								x = size[1] - x
							end
							local y = size[2] - button.offsetY - button.sizePx / 2
							local gap = math.sqrt((x - mark.x) ^ 2 + (y - mark.y) ^ 2)
							expect(gap > (button.sizePx + mark.size) / 2).to.equal(true)
						end
					end
				end
			end
		end)
	end)
end
