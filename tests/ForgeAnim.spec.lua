--!nocheck
-- Gestes de la forge : poses atteignables, articulations dans le bon sens, boucles sans saut, outils bien tenus.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Data = Loader.load("data", "ForgeGestesData")
local ForgeAnimData = Loader.load("data", "ForgeAnimData")
local GestureTimeline = Loader.load("logic", "GestureTimeline")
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

local function compile(geste)
	return GestureTimeline.compile({
		id = "forge." .. geste.id,
		duration = geste.duree,
		keys = geste.keys,
	})
end

local function chaque(f)
	for id, geste in ForgeAnimData.gestes do
		local def, report = compile(geste)
		f(id, geste, def, report)
	end
end

return function()
	describe("Gestes de la forge", function()
		it("un geste par étape, plus la lame levée", function()
			for _, etape in Data.etapes do
				assert(ForgeAnimData.gestes[etape], etape)
			end
			assert(ForgeAnimData.gestes.montrer, "montrer")
			chaque(function(id, geste, def)
				expect(geste.id).to.equal(id)
				expect(table.concat(AnimDef.validate(def), " | ")).to.equal("")
				for _, objet in geste.objets do
					assert(ForgeAnimData.objets[objet], id .. " : " .. objet)
				end
				local reste = geste.duree - (geste.boucle or 0)
				assert(
					geste.impact == nil or geste.impact < reste,
					id .. " : choc hors de la boucle"
				)
			end)
		end)

		it(
			"mains et pieds atteignent leur cible, rien ne plie à l'envers ni ne passe sous le sol",
			function()
				chaque(function(id, geste, def, report)
					assert(report.hand < 0.16, `{id} : main à {report.hand}`)
					assert(report.foot < 0.08, `{id} : pied à {report.foot}`)
					for _, key in def.keyposes do
						for _, side in { "Right", "Left" } do
							assert(key.joints[side .. "Elbow"].rot[1] >= -1, id .. " : coude")
							assert(key.joints[side .. "Knee"].rot[1] <= 1, id .. " : genou")
						end
					end
					for step = 0, 40 do
						local frames = Ik.solve(AnimDef.sample(def, geste.duree * step / 40))
						for _, side in { "Right", "Left" } do
							local y = frames[side .. "Foot"].pos.y
							assert(y > Rig.floorY - 0.12, `{id} : pied sous le sol ({y})`)
						end
					end
				end)
			end
		)

		it("aucune articulation ne saute, boucle comprise", function()
			chaque(function(id, geste, def)
				local before
				local function regarde(pose, t)
					for name, values in pose do
						for axis = 1, 3 do
							local change = math.abs(
								values[axis] - (if before then before[name][axis] else values[axis])
							)
							assert(change < 60, `{id} : {name} tourne de {change} degrés à {t}`)
						end
					end
					before = {}
					for name, values in pose do
						before[name] = { values[1], values[2], values[3] }
					end
				end
				for frame = 0, math.floor(geste.duree * 60) do
					regarde(AnimDef.sample(def, frame / 60), frame / 60)
				end
				if geste.boucle ~= nil then
					local _, loop = GestureTimeline.split(def, geste.boucle)
					before = nil
					regarde(AnimDef.sample(loop, loop.duration), loop.duration)
					regarde(AnimDef.sample(loop, 0), 0)
				end
			end)
		end)

		it("le marteau et la pierre touchent la lame à l'instant du choc", function()
			for _, cas in { { "frapper", "marteau", 4, 0.42 }, { "finir", "pierre", 1, 0.45 } } do
				local geste = ForgeAnimData.gestes[cas[1]]
				local def = compile(geste)
				local t = geste.boucle + geste.impact
				local frames = Ik.solve(AnimDef.sample(def, t))
				local outil = GestureTimeline.place(ForgeAnimData.objets[cas[2]], frames, t)[cas[3]]
				local ecart = math.huge
				-- Distance à l'axe de la lame (pièce 4 de la pince).
				local lame = GestureTimeline.place(ForgeAnimData.objets.pince, frames, t)[4]
				for step = -10, 10 do
					local point = lame.pos + lame.rot[3] * (lame.size.z / 2 * step / 10)
					ecart = math.min(ecart, vector.magnitude(point - outil.pos))
				end
				assert(ecart < cas[4], `{cas[1]} : l'outil passe à {ecart} de la lame`)
				-- La lame repose sur l'enclume, ni dans l'air ni dedans.
				local hauteur = lame.pos.y - Rig.floorY
				assert(hauteur > 2.3 and hauteur < 3.1, `{cas[1]} : lame à {hauteur} du sol`)
			end
		end)

		it("la lame plonge dans le seau, et en ressort", function()
			local geste = ForgeAnimData.gestes.tremper
			local def = compile(geste)
			local function pointe(t)
				local frames = Ik.solve(AnimDef.sample(def, t))
				local pieces = GestureTimeline.place(ForgeAnimData.objets.lame_plongee, frames, t)
				local seau = GestureTimeline.place(ForgeAnimData.objets.seau, frames, t)
				return pieces[5].pos, seau[4].pos
			end
			local haut, eau = pointe(0.8)
			assert(
				haut.y > eau.y + 0.2,
				`la lame trempe déjà avant le geste : {haut.y} contre {eau.y}`
			)
			local bas = pointe(geste.impact)
			assert(bas.y < eau.y, "la lame n'atteint pas l'eau")
			local dx, dz = bas.x - eau.x, bas.z - eau.z
			assert(math.sqrt(dx * dx + dz * dz) < 0.6, `à côté du seau : {dx}, {dz}`)
		end)

		it("les couleurs des outils existent ; la chaleur du métal va du gris au blanc", function()
			for id, objet in ForgeAnimData.objets do
				for _, piece in objet.parts do
					assert(Palette.object[piece.color], id .. " : " .. piece.color)
				end
			end
			local avant = -1
			for _, palier in Data.couleurs do
				assert(palier.t > avant, "paliers dans le désordre")
				avant = palier.t
			end
			for _, choix in { "sombre", "vif", "blanc" } do
				assert(Data.chaleurs[choix], choix)
			end
		end)

		it("budget de particules : loin sous les 150 vivantes d'un téléphone", function()
			local total = 0
			for _, bouffee in Data.particules do
				total += bouffee.nombre * math.ceil(bouffee.vie / bouffee.intervalle)
			end
			assert(total <= 60, `{total} particules au pire`)
		end)
	end)
end
