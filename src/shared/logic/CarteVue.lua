--!strict
-- Calculs de la carte vue de haut (grande carte et minicarte) : passage du monde à l'écran, zoom, choix de l'image,
-- place des étiquettes. Logique pure, sans service Roblox. Repère du monde : x vers l'est, z vers le sud, en studs ;
-- à l'écran, le nord est en haut.

local CarteVue = {}

-- Fenêtre sur le monde : point au centre, studs par pixel, taille en pixels.
export type Vue = { x: number, z: number, echelle: number, w: number, h: number }

-- Image carrée du monde : angle nord-ouest et côté en studs. `pixels` : côté de l'image.
export type Tuile = {
	id: string,
	image: string,
	x0: number,
	z0: number,
	cote: number,
	pixels: number,
}

export type Rect = { x0: number, y0: number, x1: number, y1: number }

export type Point = { x: number, z: number }

export type Etiquette = {
	id: string,
	-- Point du monde, en pixels de la vue.
	x: number,
	y: number,
	w: number,
	h: number,
	priorite: number, -- la plus petite passe d'abord
	centree: boolean?, -- posée sur le point (nom de région), au lieu d'être à côté
}

-- Demi-côté du continent (studs), comme `etendue` de data/carte.
CarteVue.ETENDUE = 33000
-- Zoom le plus fort (studs par pixel) : au-delà, l'image devient floue.
CarteVue.PROCHE = 0.5
-- Écart entre une étiquette et son point (px).
local ECART_POINT = 12

function CarteVue.versEcran(vue: Vue, x: number, z: number): (number, number)
	return vue.w / 2 + (x - vue.x) / vue.echelle, vue.h / 2 + (z - vue.z) / vue.echelle
end

function CarteVue.versMonde(vue: Vue, px: number, py: number): (number, number)
	return vue.x + (px - vue.w / 2) * vue.echelle, vue.z + (py - vue.h / 2) * vue.echelle
end

-- Studs par pixel quand le continent entier tient dans la vue.
function CarteVue.large(w: number, h: number): number
	return 2 * CarteVue.ETENDUE / math.max(1, math.min(w, h))
end

-- Vue corrigée : zoom dans ses limites, et jamais de vide au-delà du continent tant que l'écran peut être rempli.
function CarteVue.borner(vue: Vue): Vue
	local echelle = math.clamp(vue.echelle, CarteVue.PROCHE, CarteVue.large(vue.w, vue.h))
	local libreX = math.max(0, CarteVue.ETENDUE - vue.w * echelle / 2)
	local libreZ = math.max(0, CarteVue.ETENDUE - vue.h * echelle / 2)
	return {
		x = math.clamp(vue.x, -libreX, libreX),
		z = math.clamp(vue.z, -libreZ, libreZ),
		echelle = echelle,
		w = vue.w,
		h = vue.h,
	}
end

-- Le doigt entraîne la carte de (dx, dy) pixels.
function CarteVue.glisser(vue: Vue, dx: number, dy: number): Vue
	local autre = table.clone(vue)
	autre.x -= dx * vue.echelle
	autre.z -= dy * vue.echelle
	return CarteVue.borner(autre)
end

-- Zoom de `facteur` (plus de 1 : on se rapproche) autour du pixel (px, py), qui garde le même lieu sous le doigt.
function CarteVue.zoomer(vue: Vue, facteur: number, px: number, py: number): Vue
	local x, z = CarteVue.versMonde(vue, px, py)
	local autre = table.clone(vue)
	autre.echelle = math.clamp(
		vue.echelle / math.max(facteur, 1e-3),
		CarteVue.PROCHE,
		CarteVue.large(vue.w, vue.h)
	)
	autre.x = x - (px - vue.w / 2) * autre.echelle
	autre.z = z - (py - vue.h / 2) * autre.echelle
	return CarteVue.borner(autre)
end

-- Points à moins de `rayon` studs de (x, z) ; le plus proche seul si aucun n'est à portée. Les villes sont à des
-- dizaines de milliers de studs : tout cadrer d'un coup rendrait chaque lieu illisible.
function CarteVue.voisins(points: { Point }, x: number, z: number, rayon: number): { Point }
	local garde: { Point } = {}
	local premier: Point?, distance = nil, math.huge
	for _, point in points do
		local d = math.sqrt((point.x - x) ^ 2 + (point.z - z) ^ 2)
		if d <= rayon then
			table.insert(garde, point)
		end
		if d < distance then
			premier, distance = point, d
		end
	end
	if #garde == 0 and premier ~= nil then
		garde = { premier }
	end
	return garde
end

-- Vue la plus proche qui montre tous les points, avec `marge` pixels autour.
function CarteVue.cadrer(points: { Point }, w: number, h: number, marge: number): Vue
	if #points == 0 then
		return { x = 0, z = 0, echelle = CarteVue.large(w, h), w = w, h = h }
	end
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for _, point in points do
		x0, x1 = math.min(x0, point.x), math.max(x1, point.x)
		z0, z1 = math.min(z0, point.z), math.max(z1, point.z)
	end
	local utileW, utileH = math.max(w - 2 * marge, 40), math.max(h - 2 * marge, 40)
	return CarteVue.borner({
		x = (x0 + x1) / 2,
		z = (z0 + z1) / 2,
		echelle = math.max((x1 - x0) / utileW, (z1 - z0) / utileH, CarteVue.PROCHE),
		w = w,
		h = h,
	})
end

-- Image la plus fine qui contient tout le disque (x, z, rayon) ; à défaut, la plus grande.
function CarteVue.tuilePour(tuiles: { Tuile }, x: number, z: number, rayon: number): Tuile?
	local choisie: Tuile? = nil
	local secours: Tuile? = nil
	for _, tuile in tuiles do
		if secours == nil or tuile.cote > secours.cote then
			secours = tuile
		end
		local dedans = x - rayon >= tuile.x0
			and z - rayon >= tuile.z0
			and x + rayon <= tuile.x0 + tuile.cote
			and z + rayon <= tuile.z0 + tuile.cote
		if
			dedans
			and (choisie == nil or tuile.cote / tuile.pixels < choisie.cote / choisie.pixels)
		then
			choisie = tuile
		end
	end
	return choisie or secours
end

-- Carré de l'image à montrer pour un disque du monde : angle haut gauche et côté, en pixels de l'image. Le joueur est
-- toujours exactement au milieu.
function CarteVue.fenetre(
	tuile: Tuile,
	x: number,
	z: number,
	rayon: number
): (number, number, number)
	local parStud = tuile.pixels / tuile.cote
	return (x - rayon - tuile.x0) * parStud, (z - rayon - tuile.z0) * parStud, 2 * rayon * parStud
end

-- Images utiles à une vue, de la plus grossière à la plus fine. Une image trop fine pour ce zoom (plus de `trop`
-- pixels d'image par pixel d'écran) n'est pas demandée : elle ne se verrait pas.
function CarteVue.tuilesVisibles(tuiles: { Tuile }, vue: Vue, trop: number): { Tuile }
	local x0, z0 = CarteVue.versMonde(vue, 0, 0)
	local x1, z1 = CarteVue.versMonde(vue, vue.w, vue.h)
	local grande = 0
	for _, tuile in tuiles do
		grande = math.max(grande, tuile.cote)
	end
	local liste = {}
	for _, tuile in tuiles do
		local touche = tuile.x0 < x1
			and tuile.z0 < z1
			and tuile.x0 + tuile.cote > x0
			and tuile.z0 + tuile.cote > z0
		local finesse = vue.echelle * tuile.pixels / tuile.cote
		if touche and (finesse <= trop or tuile.cote == grande) then
			table.insert(liste, tuile)
		end
	end
	table.sort(liste, function(a, b)
		return if a.cote ~= b.cote then a.cote > b.cote else a.id < b.id
	end)
	return liste
end

local function serre(a: Rect, b: Rect, ecart: number): boolean
	return a.x0 < b.x1 + ecart
		and b.x0 < a.x1 + ecart
		and a.y0 < b.y1 + ecart
		and b.y0 < a.y1 + ecart
end

-- Place chaque étiquette à côté de son point (droite, gauche, dessus, dessous) sans qu'aucune n'en touche une autre,
-- ne couvre une commande (`obstacles`) ni ne sorte de la vue. Une étiquette sans place n'est pas dans le résultat.
function CarteVue.disposer(
	etiquettes: { Etiquette },
	obstacles: { Rect },
	w: number,
	h: number,
	ecart: number
): { [string]: Rect }
	local ordre = table.clone(etiquettes)
	table.sort(ordre, function(a, b)
		return if a.priorite ~= b.priorite then a.priorite < b.priorite else a.id < b.id
	end)
	local prises = table.clone(obstacles)
	local places: { [string]: Rect } = {}
	for _, demande in ordre do
		-- Pixels entiers : un texte à cheval sur deux pixels est flou.
		local e = table.clone(demande)
		e.x, e.y = math.round(e.x), math.round(e.y)
		if e.x < 0 or e.y < 0 or e.x > w or e.y > h then
			continue
		end
		local droite, gauche = e.x + ECART_POINT, e.x - ECART_POINT - e.w
		local haut, bas = e.y - ECART_POINT - e.h, e.y + ECART_POINT
		local milieuX, milieuY = math.floor(e.x - e.w / 2), math.floor(e.y - e.h / 2)
		local essais: { { number } } = if e.centree
			then { { milieuX, milieuY } }
			else {
				{ droite, milieuY },
				{ gauche, milieuY },
				{ milieuX, haut },
				{ milieuX, bas },
				{ droite, haut },
				{ droite, bas },
				{ gauche, haut },
				{ gauche, bas },
			}
		for _, essai in essais do
			local rect: Rect =
				{ x0 = essai[1], y0 = essai[2], x1 = essai[1] + e.w, y1 = essai[2] + e.h }
			local libre = rect.x0 >= ecart
				and rect.y0 >= ecart
				and rect.x1 <= w - ecart
				and rect.y1 <= h - ecart
			if libre then
				for _, prise in prises do
					if serre(rect, prise, ecart) then
						libre = false
						break
					end
				end
			end
			if libre then
				places[e.id] = rect
				table.insert(prises, rect)
				break
			end
		end
	end
	return places
end

-- Cap en degrés, dans le sens des aiguilles d'une montre depuis le nord (-z), pour un regard (dx, dz).
function CarteVue.cap(dx: number, dz: number): number
	return math.deg(math.atan2(dx, -dz))
end

-- Point du monde, à (dx, dz) studs du joueur, dans une minicarte de demi-côté `demi` pixels tournée de `rotation`
-- degrés. Un point trop loin est ramené au bord ; la troisième valeur dit s'il est vraiment dans le disque.
function CarteVue.surMinicarte(
	dx: number,
	dz: number,
	rayon: number,
	demi: number,
	rotation: number,
	bord: number
): (number, number, boolean)
	local a = math.rad(rotation)
	local c, s = math.cos(a), math.sin(a)
	local x, y = dx * demi / rayon, dz * demi / rayon
	local px, py = x * c - y * s, x * s + y * c
	local loin = math.sqrt(px * px + py * py)
	local limite = demi - bord
	if loin <= limite then
		return px, py, true
	end
	return px * limite / loin, py * limite / loin, false
end

export type Dessin = { x: number, y: number, voulu: boolean, garder: boolean }

-- Dessins de la minicarte à montrer : du plus proche du joueur au plus lointain, chacun écarté des précédents d'au moins
-- `taille` pixels, et de la flèche du joueur (`flèche` pixels autour du milieu). Un dessin « garder » passe avant tous.
function CarteVue.eclaircir(dessins: { Dessin }, taille: number, fleche: number): { boolean }
	local function loin(d: Dessin): number
		return if d.garder then -1 else d.x * d.x + d.y * d.y
	end
	local ordre = {}
	for rang in dessins do
		table.insert(ordre, rang)
	end
	table.sort(ordre, function(a, b)
		local da, db = loin(dessins[a]), loin(dessins[b])
		return if da ~= db then da < db else a < b
	end)
	local visibles = table.create(#dessins, false)
	for _, rang in ordre do
		local d = dessins[rang]
		local libre = d.voulu and (d.garder or loin(d) >= fleche * fleche)
		for autre, visible in visibles do
			local o = dessins[autre]
			if libre and visible and (o.x - d.x) ^ 2 + (o.y - d.y) ^ 2 < taille * taille then
				libre = false
			end
		end
		visibles[rang] = libre
	end
	return visibles
end

-- Rang du lieu le plus proche et sa distance (studs) ; 0 si la liste est vide.
function CarteVue.proche(lieux: { Point }, x: number, z: number): (number, number)
	local meilleur, distance = 0, math.huge
	for rang, lieu in lieux do
		local dx, dz = lieu.x - x, lieu.z - z
		local d = math.sqrt(dx * dx + dz * dz)
		if d < distance then
			meilleur, distance = rang, d
		end
	end
	return meilleur, distance
end

return CarteVue
