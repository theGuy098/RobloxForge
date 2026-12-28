--!strict
-- File d'écriture du terrain : quels morceaux écrire, dans quel ordre, lesquels retirer. Logique pure, le temps
-- et les positions sont donnés par l'appelant (service TerrainContinent, tests, simulation).
-- Un morceau est un carré repéré par ses indices (i, k) ; son coin est (i, k) x côté.

export type Reglages = {
	voxel: number,
	morceau: number,
	bord: number,
	rayonMax: number,
	rayonMin: number,
	avance: number,
	surete: number, -- demi-côté du carré où le sol doit toujours exister (studs)
	prevision: number, -- secondes de galop prévues : le sol demandé d'avance passe devant le lointain
	garde: number,
	oubli: number,
	plafond: number,
	vitesseMonture: number,
	sculptees: { { x0: number, x1: number, z0: number, z1: number } },
	-- Morceaux entiers déjà dans la place, le long des routes : « i,k0,k1;... ».
	couloirs: string,
}
export type Joueur = { x: number, z: number, vx: number, vz: number }
-- Endroit à préparer avant l'arrivée d'un joueur : passe devant tout le reste.
export type Interet = { x: number, z: number, rayon: number }
-- Arrivée en préparation : `qui` l'a demandée, gardée jusqu'à `fin`.
export type Arrivee = { qui: any, x: number, z: number, rayon: number, fin: number }
export type Rect = { x0: number, x1: number, z0: number, z1: number }
export type Demande = { i: number, k: number, cout: number }
export type Morceau = { i: number, k: number, vu: number }
export type File = {
	reglages: Reglages,
	rayon: number,
	charges: { [number]: Morceau },
	nombre: number,
	sculptes: { [number]: boolean },
}

local TOUR = 4096 -- plus que le nombre de morceaux d'un bord à l'autre (68 000 / 128 = 531)
local URGENT = -1e6 -- voyages : devant tout
local SURETE = -1e5 -- sol nécessaire sous peu à un joueur : devant le lointain, derrière les voyages
local HORS = 2048 -- marge au-delà du bord où une position reste plausible (studs)
local PORTEE_MAX = 2048 -- plus grande demi-portée admise par appel (studs)
local DEMANDES_MAX = 6000 -- morceaux demandés au plus par passage : 24 joueurs seuls à pleine portée
local TENDU, CALME = 3, 1 -- secondes de travail en attente qui font baisser ou remonter la portée
local BAISSE, HAUSSE = 0.85, 1.06

local TerrainContinentFile = {}

function TerrainContinentFile.cle(i: number, k: number): number
	return (i + TOUR / 2) * TOUR + k + TOUR / 2
end

function TerrainContinentFile.new(reglages: Reglages): File
	local sculptes: { [number]: boolean } = {}
	for i, k0, k1 in string.gmatch(reglages.couloirs, "([^,;]+),([^,;]+),([^,;]+)") do
		for k = tonumber(k0) :: number, tonumber(k1) :: number do
			sculptes[TerrainContinentFile.cle(tonumber(i) :: number, k)] = true
		end
	end
	return {
		reglages = reglages,
		rayon = reglages.rayonMax,
		charges = {},
		nombre = 0,
		sculptes = sculptes,
	}
end

-- Vrai si la position peut être celle d'un joueur : finie, et sur le continent ou tout près. Le client commande la
-- physique de son personnage : NaN, infini ou 1e9 arrivent jusqu'ici, et une boucle dessus ne finirait jamais.
function TerrainContinentFile.plausible(reglages: Reglages, x: number, z: number): boolean
	local limite = reglages.bord + HORS
	-- NaN rend toute comparaison fausse : il est refusé sans cas particulier.
	return x >= -limite and x <= limite and z >= -limite and z <= limite
end

local function portee(rayon: number): number
	return if rayon >= 0 and rayon <= PORTEE_MAX
		then rayon
		else (if rayon > PORTEE_MAX then PORTEE_MAX else 0)
end

function TerrainContinentFile.indices(file: File, x: number, z: number): (number, number)
	local cote = file.reglages.morceau
	return x // cote, z // cote
end

-- Parties du morceau à écrire, zones sculptées retirées : vide si tout est déjà dans la place.
function TerrainContinentFile.parties(reglages: Reglages, i: number, k: number): { Rect }
	local cote = reglages.morceau
	local reste: { Rect } =
		{ { x0 = i * cote, x1 = (i + 1) * cote, z0 = k * cote, z1 = (k + 1) * cote } }
	for _, zone in reglages.sculptees do
		local suite: { Rect } = {}
		for _, r in reste do
			local x0, x1 = math.max(r.x0, zone.x0), math.min(r.x1, zone.x1)
			local z0, z1 = math.max(r.z0, zone.z0), math.min(r.z1, zone.z1)
			if x0 >= x1 or z0 >= z1 then
				table.insert(suite, r)
				continue
			end
			if r.z0 < z0 then
				table.insert(suite, { x0 = r.x0, x1 = r.x1, z0 = r.z0, z1 = z0 })
			end
			if z1 < r.z1 then
				table.insert(suite, { x0 = r.x0, x1 = r.x1, z0 = z1, z1 = r.z1 })
			end
			if r.x0 < x0 then
				table.insert(suite, { x0 = r.x0, x1 = x0, z0 = z0, z1 = z1 })
			end
			if x1 < r.x1 then
				table.insert(suite, { x0 = x1, x1 = r.x1, z0 = z0, z1 = z1 })
			end
		end
		reste = suite
	end
	return reste
end

-- Retire de `rects` les cases de `maille` studs où il y a déjà du sol (`occupe`, au centre de la case). Rend les
-- parties libres, et vrai si tout l'était : le morceau n'appartient alors à personne d'autre.
function TerrainContinentFile.libres(
	rects: { Rect },
	maille: number,
	occupe: (x: number, z: number) -> boolean
): ({ Rect }, boolean)
	local reste: { Rect } = {}
	local pris = false
	for _, r in rects do
		for x = r.x0, r.x1 - 1, maille do
			local x1 = math.min(x + maille, r.x1)
			local depuis: number? = nil
			for z = r.z0, r.z1 - 1, maille do
				local z1 = math.min(z + maille, r.z1)
				if occupe((x + x1) / 2, (z + z1) / 2) then
					pris = true
					if depuis then
						table.insert(reste, { x0 = x, x1 = x1, z0 = depuis, z1 = z })
						depuis = nil
					end
				elseif not depuis then
					depuis = z
				end
			end
			if depuis then
				table.insert(reste, { x0 = x, x1 = x1, z0 = depuis, z1 = r.z1 })
			end
		end
	end
	if not pris then
		return rects, true
	end
	return reste, false
end

-- Entièrement sculpté, ou hors du continent : rien à écrire.
function TerrainContinentFile.dispense(file: File, i: number, k: number): boolean
	if file.sculptes[TerrainContinentFile.cle(i, k)] then
		return true
	end
	local reglages = file.reglages
	local cote, bord = reglages.morceau, reglages.bord
	local x0, z0 = i * cote, k * cote
	if x0 >= bord or z0 >= bord or x0 + cote <= -bord or z0 + cote <= -bord then
		return true
	end
	for _, zone in reglages.sculptees do
		if x0 >= zone.x0 and x0 + cote <= zone.x1 and z0 >= zone.z0 and z0 + cote <= zone.z1 then
			return true
		end
	end
	return false
end

-- Tous les morceaux qui touchent le carré de demi-côté `rayon` sont écrits (ou déjà dans la place).
function TerrainContinentFile.pret(file: File, x: number, z: number, rayon: number): boolean
	-- Hors du continent, aucun sol ne viendra jamais : ce n'est pas prêt, et il n'y a rien à parcourir.
	if not TerrainContinentFile.plausible(file.reglages, x, z) then
		return false
	end
	rayon = portee(rayon)
	local cote = file.reglages.morceau
	for i = (x - rayon) // cote, (x + rayon) // cote do
		for k = (z - rayon) // cote, (z + rayon) // cote do
			if
				not file.charges[TerrainContinentFile.cle(i, k)]
				and not TerrainContinentFile.dispense(file, i, k)
			then
				return false
			end
		end
	end
	return true
end

-- Secondes avant que le morceau (i, k) entre dans le carré de sûreté d'un joueur qui va tout droit ; nil s'il n'y entre
-- pas avant `prevision`.
local function echeance(
	reglages: Reglages,
	i: number,
	k: number,
	x: number,
	z: number,
	vx: number,
	vz: number
): number?
	local cote, surete = reglages.morceau, reglages.surete
	local entree, sortie = 0, reglages.prevision
	for axe = 1, 2 do
		local bas = (if axe == 1 then i * cote - x else k * cote - z) - surete
		local haut = bas + cote + 2 * surete
		local v = if axe == 1 then vx else vz
		if math.abs(v) < 1 then
			if bas > 0 or haut < 0 then
				return nil
			end
		else
			local t0, t1 = bas / v, haut / v
			entree = math.max(entree, math.min(t0, t1))
			sortie = math.min(sortie, math.max(t0, t1))
		end
	end
	return if entree <= sortie then entree else nil
end

-- Vrai si la demande touche un voyage ou le sol nécessaire à un joueur ; faux pour le paysage lointain.
function TerrainContinentFile.pressant(demande: Demande): boolean
	return demande.cout < 0
end

-- Morceaux manquants, du plus urgent au moins urgent : voyages, puis sol nécessaire dans les secondes qui viennent (par
-- échéance), puis le lointain. Devant un joueur qui avance, un morceau compte pour plus
-- proche qu'il n'est ; derrière lui, pour plus loin.
function TerrainContinentFile.classer(
	file: File,
	joueurs: { Joueur },
	interets: { Interet },
	maintenant: number
): { Demande }
	local reglages = file.reglages
	local cote, rayon, avance = reglages.morceau, file.rayon, reglages.avance
	local vus: { [number]: Demande } = {}
	local liste: { Demande } = {}

	local function demander(i: number, k: number, cout: number)
		local cle = TerrainContinentFile.cle(i, k)
		local charge = file.charges[cle]
		if charge then
			charge.vu = maintenant
			return
		end
		local deja = vus[cle]
		if deja then
			deja.cout = math.min(deja.cout, cout)
		elseif #liste < DEMANDES_MAX and not TerrainContinentFile.dispense(file, i, k) then
			local demande = { i = i, k = k, cout = cout }
			vus[cle] = demande
			table.insert(liste, demande)
		end
	end

	for _, interet in interets do
		if not TerrainContinentFile.plausible(reglages, interet.x, interet.z) then
			continue
		end
		local r = portee(interet.rayon)
		for i = (interet.x - r) // cote, (interet.x + r) // cote do
			for k = (interet.z - r) // cote, (interet.z + r) // cote do
				local dx, dz = (i + 0.5) * cote - interet.x, (k + 0.5) * cote - interet.z
				demander(i, k, URGENT + math.sqrt(dx * dx + dz * dz))
			end
		end
	end
	for _, joueur in joueurs do
		if not TerrainContinentFile.plausible(reglages, joueur.x, joueur.z) then
			continue
		end
		local vitesse = math.sqrt(joueur.vx * joueur.vx + joueur.vz * joueur.vz)
		-- Vitesse truquée (NaN, infinie) : le joueur compte comme immobile.
		if not (vitesse >= 0 and vitesse < 1e6) then
			vitesse = 0
		end
		local elan = math.min(vitesse / reglages.vitesseMonture, 1)
		local ux, uz = 0, 0
		if vitesse > 1 then
			ux, uz = joueur.vx / vitesse, joueur.vz / vitesse
		end
		-- Allure bornée : une vitesse truquée ne rend pas pressant un ruban de morceaux à l'autre bout de la carte.
		local allure = math.min(vitesse, reglages.vitesseMonture)
		local vx, vz = ux * allure, uz * allure
		local loin = portee(rayon * (1 + avance * elan))
		for i = (joueur.x - loin) // cote, (joueur.x + loin) // cote do
			for k = (joueur.z - loin) // cote, (joueur.z + loin) // cote do
				local dx, dz = (i + 0.5) * cote - joueur.x, (k + 0.5) * cote - joueur.z
				local d = math.sqrt(dx * dx + dz * dz)
				local face = if d > cote then (dx * ux + dz * uz) / d * elan else 0
				local delai = echeance(reglages, i, k, joueur.x, joueur.z, vx, vz)
				if delai then
					demander(i, k, SURETE + delai * cote + d / cote)
				elseif d <= rayon * (1 + avance * face) then
					demander(i, k, d * (1 - 0.55 * face))
				end
			end
		end
	end
	table.sort(liste, function(a, b)
		if a.cout ~= b.cout then
			return a.cout < b.cout
		end
		return TerrainContinentFile.cle(a.i, a.k) < TerrainContinentFile.cle(b.i, b.k)
	end)
	return liste
end

function TerrainContinentFile.poser(file: File, i: number, k: number, maintenant: number)
	local cle = TerrainContinentFile.cle(i, k)
	if not file.charges[cle] then
		file.nombre += 1
	end
	file.charges[cle] = { i = i, k = k, vu = maintenant }
end

function TerrainContinentFile.oter(file: File, i: number, k: number)
	local cle = TerrainContinentFile.cle(i, k)
	if file.charges[cle] then
		file.charges[cle] = nil
		file.nombre -= 1
	end
end

-- Réserve la préparation d'une arrivée. Une seule par demandeur : la nouvelle remplace l'ancienne, un joueur ne peut donc
-- pas occuper les places des autres. Rend nil quand toutes les places sont prises par d'autres.
function TerrainContinentFile.reserver(
	arrivees: { Arrivee },
	qui: any,
	x: number,
	z: number,
	rayon: number,
	fin: number,
	maximum: number
): Arrivee?
	TerrainContinentFile.liberer(arrivees, qui)
	if #arrivees >= maximum then
		return nil
	end
	local arrivee: Arrivee = { qui = qui, x = x, z = z, rayon = rayon, fin = fin }
	table.insert(arrivees, arrivee)
	return arrivee
end

function TerrainContinentFile.liberer(arrivees: { Arrivee }, qui: any)
	for index = #arrivees, 1, -1 do
		if arrivees[index].qui == qui then
			table.remove(arrivees, index)
		end
	end
end

-- Vrai si le prochain morceau revient à un voyage. Quand un joueur présent manque aussi de sol, c'est un tour sur deux :
-- des voyages en série ne privent personne du sol sous ses pieds.
function TerrainContinentFile.tourVoyage(
	voyage: Demande?,
	joueur: Demande?,
	dernierVoyage: boolean
): boolean
	if not voyage then
		return false
	end
	return not (dernierVoyage and joueur ~= nil and TerrainContinentFile.pressant(joueur))
end

-- Morceaux à retirer : loin de tous les joueurs, et oubliés depuis longtemps ou en surnombre (les plus anciens
-- d'abord). Une route fréquentée reste donc écrite, et ne coûte qu'une fois par serveur.
function TerrainContinentFile.perimes(
	file: File,
	joueurs: { Joueur },
	interets: { Interet },
	maintenant: number
): { Morceau }
	local reglages = file.reglages
	local surplus = file.nombre - reglages.plafond
	local candidats: { Morceau } = {}
	for _, morceau in file.charges do
		if surplus <= 0 and maintenant - morceau.vu < reglages.oubli then
			continue
		end
		local x, z = (morceau.i + 0.5) * reglages.morceau, (morceau.k + 0.5) * reglages.morceau
		local loin = true
		for _, points in { joueurs :: { any }, interets :: { any } } do
			for _, p in points do
				if (p.x - x) ^ 2 + (p.z - z) ^ 2 < reglages.garde ^ 2 then
					loin = false
					break
				end
			end
		end
		if loin then
			table.insert(candidats, morceau)
		end
	end
	table.sort(candidats, function(a, b)
		if a.vu ~= b.vu then
			return a.vu < b.vu
		end
		return TerrainContinentFile.cle(a.i, a.k) < TerrainContinentFile.cle(b.i, b.k)
	end)
	local liste: { Morceau } = {}
	for index, morceau in candidats do
		if index <= surplus or maintenant - morceau.vu >= reglages.oubli then
			table.insert(liste, morceau)
		end
	end
	return liste
end

-- `attente` : secondes de travail dans la file. Trop de cavaliers dispersés : la portée baisse, jamais la sûreté. Elle baisse aussi
-- quand trop de morceaux sont gardés : on écrirait plus vite qu'on ne retire.
function TerrainContinentFile.ajuster(file: File, attente: number)
	local reglages = file.reglages
	if attente > TENDU or file.nombre > reglages.plafond then
		file.rayon = math.max(file.rayon * BAISSE, reglages.rayonMin)
	elseif attente < CALME then
		file.rayon = math.min(file.rayon * HAUSSE, reglages.rayonMax)
	end
end

return TerrainContinentFile
