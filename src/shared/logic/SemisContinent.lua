--!strict
-- Ce qui pousse sur un morceau de terrain du continent : liste déterministe de plantes selon le biome, la pente, l'eau
-- et les routes, jamais dans une ville ni dans une zone sculptée ; et, pour un joueur, quoi montrer et à quel niveau de
-- détail sans dépasser le budget. Logique pure : les réglages (data/VegetationContinentData), la lecture de la carte
-- (CarteRelief) et les zones interdites sont donnés par l'appelant.
-- Le semis du Val d'Aube (PlanVegetation) travaille un pays entier d'un coup ; ici chaque morceau se calcule seul.

export type Rect = { x0: number, x1: number, z0: number, z1: number }
export type Lecteur = {
	sample: (x: number, z: number) -> (number, number?, any, number, number, number, number, any),
	biome: (x: number, z: number) -> string?,
}
export type Plante = {
	x: number,
	z: number,
	y: number, -- sol de la carte ; le service le confirme sur le terrain écrit
	famille: string, -- "arbre", "buisson" ou "plante"
	modele: string,
	echelle: number,
	angle: number, -- radians
	rang: number, -- [0, 1) : ordre d'éclaircie au loin
}
export type Choisie = { i: number, k: number, index: number, plante: Plante, niveau: number }
export type Exclusions = {
	rects: { Rect },
	couloirs: string, -- morceaux entiers déjà sculptés : « i,k0,k1;... » (TerrainContinentData)
}
export type Semis = {
	exclu: (x: number, z: number) -> boolean,
	morceau: (i: number, k: number, densite: number?) -> { Plante },
}

local FAMILLES = { "arbre", "buisson", "plante" }
local NIVEAU_DE = { proche = 1, moyen = 2, loin = 3 }
local APPUI = 4 -- studs : pas de la pente mesurée sur le relief fin
local MER_MIN = 1.5 -- studs : sous cette altitude, plage mouillée
local BORD = 0.12 -- part d'une case laissée libre à chaque bord, pour que deux voisins ne se collent pas

local SemisContinent = {}

-- Nombre dans [0, 1) propre à (graine, i, k, famille, case, tirage) : le même à chaque appel et sur chaque serveur.
local function hasard(a: number, b: number, c: number, d: number, e: number, f: number): number
	local h = 2166136261
	for _, v in { a, b, c, d, e, f } do
		h = bit32.bxor(h, v % 4294967296)
		h = bit32.bxor(h, bit32.lshift(h, 13))
		h = bit32.bxor(h, bit32.rshift(h, 17))
		h = bit32.bxor(h, bit32.lshift(h, 5))
		h = (h + 2654435761) % 4294967296
	end
	h = bit32.bxor(h, bit32.rshift(h, 15))
	return h / 4294967296
end

local function tirer(liste: any, u: number): string
	local total = 0
	for _, choix in liste do
		total += choix.poids
	end
	local reste = u * total
	for _, choix in liste do
		reste -= choix.poids
		if reste < 0 then
			return choix.modele
		end
	end
	return liste[#liste].modele
end

function SemisContinent.new(reglages: any, lecteur: Lecteur, exclusions: Exclusions): Semis
	local cote: number = reglages.cote
	local marge: number = reglages.marge
	local sculptes: { [string]: boolean } = {}
	for i, k0, k1 in string.gmatch(exclusions.couloirs, "([^,;]+),([^,;]+),([^,;]+)") do
		for k = tonumber(k0) :: number, tonumber(k1) :: number do
			sculptes[`{tonumber(i)},{k}`] = true
		end
	end

	local function exclu(x: number, z: number): boolean
		for _, r in exclusions.rects do
			if x > r.x0 - marge and x < r.x1 + marge and z > r.z0 - marge and z < r.z1 + marge then
				return true
			end
		end
		return sculptes[`{x // cote},{z // cote}`] == true
	end

	-- Sol où `regle` permet de planter, ou nil : eau, rive, chaussée, paroi.
	local function sol(x: number, z: number, regle: any): number?
		local h, niveau, _, pente, rive, axe, demi = lecteur.sample(x, z)
		if niveau ~= nil or h < MER_MIN or rive < regle.eau or axe - demi < regle.route then
			return nil
		end
		if pente > regle.pente then
			return nil
		end
		-- La pente de la grille ignore les bosses et les arêtes de roche : on la confirme sur le relief fin.
		local dx = (lecteur.sample(x + APPUI, z) - h) / APPUI
		local dz = (lecteur.sample(x, z + APPUI) - h) / APPUI
		if dx * dx + dz * dz > regle.pente * regle.pente then
			return nil
		end
		return h
	end

	local function morceau(i: number, k: number, densite: number?): { Plante }
		local plantes: { Plante } = {}
		local facteur = math.clamp(densite or 1, 0, 2)
		local x0, z0 = i * cote, k * cote
		for f, famille in FAMILLES do
			local regle = reglages.regles[famille]
			local cases: number = regle.cases
			local pas = cote / cases
			for case = 0, cases * cases - 1 do
				local function u(tirage: number): number
					return hasard(reglages.graine, i, k, f, case, tirage)
				end
				local x = x0 + (case % cases + BORD + (1 - 2 * BORD) * u(1)) * pas
				local z = z0 + (case // cases + BORD + (1 - 2 * BORD) * u(2)) * pas
				local biome = lecteur.biome(x, z)
				local couche = biome and reglages.biomes[biome] and reglages.biomes[biome][famille]
				if not couche then
					continue
				end
				-- Clairières et bosquets : un bruit large module la chance, de 0,15 à 1,85 fois.
				local bosquet = math.noise(x / reglages.bosquet, z / reglages.bosquet, f * 17.3)
				local chance = couche.part * facteur * math.clamp(1 + 2.4 * bosquet, 0.15, 1.85)
				if u(3) >= chance or exclu(x, z) then
					continue
				end
				local y = sol(x, z, regle)
				if not y then
					continue
				end
				local e = reglages.echelle
				table.insert(plantes, {
					x = x,
					z = z,
					y = y,
					famille = famille,
					modele = tirer(couche.liste, u(4)),
					echelle = e.min + (e.max - e.min) * u(5),
					angle = u(6) * 2 * math.pi,
					rang = u(7),
				})
			end
		end
		return plantes
	end

	return { exclu = exclu, morceau = morceau }
end

-- Niveau montré à `distance` du joueur (1 proche, 2 moyen, 3 loin), ou nil si la plante n'est pas montrée.
function SemisContinent.niveau(reglages: any, plante: Plante, distance: number): number?
	local portee = reglages.portee[plante.famille]
	if distance > portee.loin then
		return nil
	end
	if plante.famille == "arbre" then
		for index = #reglages.eclaircie, 1, -1 do
			local seuil = reglages.eclaircie[index]
			if distance > seuil.distance then
				if plante.rang >= seuil.part then
					return nil
				end
				break
			end
		end
	end
	local niveau = if distance < portee.proche
		then NIVEAU_DE.proche
		elseif distance < portee.moyen then NIVEAU_DE.moyen
		else NIVEAU_DE.loin
	local triangles = reglages.triangles[plante.modele]
	while niveau < 3 and triangles[niveau] == 0 do
		niveau += 1
	end
	return niveau
end

-- Décalages de morceaux autour d'un joueur, du plus proche au plus lointain.
function SemisContinent.anneaux(cote: number, rayon: number): { { di: number, dk: number } }
	local liste: { { di: number, dk: number } } = {}
	local portee = math.ceil(rayon / cote)
	for di = -portee, portee do
		for dk = -portee, portee do
			if math.sqrt(di * di + dk * dk) * cote <= rayon + cote * 0.71 then
				table.insert(liste, { di = di, dk = dk })
			end
		end
	end
	table.sort(liste, function(a, b)
		local da, db = a.di * a.di + a.dk * a.dk, b.di * b.di + b.dk * b.dk
		if da ~= db then
			return da < db
		end
		return if a.di ~= b.di then a.di < b.di else a.dk < b.dk
	end)
	return liste
end

-- Plantes à montrer à un joueur en (px, pz), les morceaux les plus proches servis d'abord, sans dépasser les plafonds
-- d'objets et de triangles. `plantes(i, k)` rend nil pour un morceau pas encore calculé. `pause` est appelé entre deux
-- morceaux (le service y rend la main quand son temps est écoulé).
function SemisContinent.choisir(
	reglages: any,
	anneaux: { { di: number, dk: number } },
	px: number,
	pz: number,
	plantes: (i: number, k: number) -> { Plante }?,
	pause: (() -> ())?
): ({ Choisie }, number)
	local choisies: { Choisie } = {}
	local triangles = 0
	local i0, k0 = px // reglages.cote, pz // reglages.cote
	for _, anneau in anneaux do
		local i, k = i0 + anneau.di, k0 + anneau.dk
		local liste = plantes(i, k)
		if liste then
			for index, plante in liste do
				local dx, dz = plante.x - px, plante.z - pz
				local niveau = SemisContinent.niveau(reglages, plante, math.sqrt(dx * dx + dz * dz))
				if niveau then
					local cout = reglages.triangles[plante.modele][niveau]
					if
						#choisies < reglages.plafondObjets
						and triangles + cout <= reglages.plafondTriangles
					then
						triangles += cout
						table.insert(
							choisies,
							{ i = i, k = k, index = index, plante = plante, niveau = niveau }
						)
					end
				end
			end
		end
		if pause then
			pause()
		end
	end
	return choisies, triangles
end

return SemisContinent
