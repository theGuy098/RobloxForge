--!strict
-- Voyager (drapeau `voyage`) : ce qu'on trouve dans un lieu, le brouillard de la carte, et l'arrêt du trajet
-- automatique au premier danger. Logique pure : les données et les drapeaux sont donnés par l'appelant ou lus dans
-- data/, sans service Roblox.

local function charger(nom: string): any
	return (require :: any)(
		if game ~= nil then (script :: any).Parent.Parent.data[nom] else "../data/" .. nom
	)
end

local RegionMap = charger("RegionMap")
local Services = charger("ServicesVilleData")
local Boutiques = charger("BoutiquesData")
local Factions = charger("FactionsVillesData")

local Trajet = {}

Trajet.ETENDUE = 33000
Trajet.CASE = 2750 -- côté d'une case de brouillard (24 x 24)
Trajet.VU_VILLE = 6000 -- rayon découvert autour d'une ville connue
Trajet.VU_PAS = 2200 -- rayon découvert autour du joueur qui passe
Trajet.DEPART = "val_daube" -- connue dès le premier jour
Trajet.DANGER = 45 -- un monstre plus près que cela arrête le trajet (studs)
Trajet.BLOQUE = 4 -- secondes sans avancer
Trajet.ARRIVE = 25 -- destination atteinte (studs)

export type Lieu = { x: number, z: number, rayon: number }
export type Rect = { x0: number, z0: number, x1: number, z1: number }

function Trajet.ville(id: string): any
	for _, town in RegionMap.towns do
		if town.id == id then
			return town
		end
	end
	return nil
end

-- La ville dont le territoire contient (x, z).
function Trajet.villeEn(x: number, z: number): string?
	for _, town in RegionMap.towns do
		if (town.x - x) ^ 2 + (town.z - z) ^ 2 <= town.radius ^ 2 then
			return town.id
		end
	end
	return nil
end

function Trajet.connue(connues: { [string]: boolean }, id: string): boolean
	return id == Trajet.DEPART or connues[id] == true
end

export type Fiche = {
	connue: boolean,
	niveauMin: number,
	niveauMax: number,
	services: { string },
	banniere: { fr: string, en: string }?,
}

-- Ce qu'une ville propose. Les services suivent leurs drapeaux : on n'annonce pas ce qui n'est pas ouvert. Une ville
-- pas encore découverte ne montre que le niveau conseillé (pour ne pas y aller à l'aveugle).
function Trajet.fiche(id: string, connues: { [string]: boolean }, drapeaux: any): Fiche?
	local town = Trajet.ville(id)
	if town == nil then
		return nil
	end
	local region: any = nil
	for _, r in RegionMap.regions do
		if r.id == town.region then
			region = r
		end
	end
	local fiche: Fiche = {
		connue = Trajet.connue(connues, id),
		niveauMin = region.minLevel,
		niveauMax = region.maxLevel,
		services = {},
		banniere = nil,
	}
	if not fiche.connue then
		return fiche
	end
	local function ajouter(cle: string, drapeau: string, present: boolean)
		if present and drapeaux[drapeau] == true then
			table.insert(fiche.services, cle)
		end
	end
	local services = Services.villes[id] ~= nil
	ajouter("coffre", "coffres", services)
	ajouter("passeur", "passeurs", services)
	ajouter("garde", "crime", services)
	ajouter("etals", "boutiquesLouees", Boutiques.villes[id] ~= nil)
	ajouter("encheres", "encheres", town.kind ~= "camp" and town.kind ~= "village")
	local banniere = Factions.byId[id]
	if banniere then
		fiche.banniere = banniere.nom
	end
	return fiche
end

-- Cases encore dans le brouillard, réunies par rangées (peu de cadres à dessiner).
function Trajet.brouillard(vus: { Lieu }): { Rect }
	local rects: { Rect } = {}
	local cote, bord = Trajet.CASE, Trajet.ETENDUE
	local n = math.ceil(2 * bord / cote)
	for j = 0, n - 1 do
		local z = -bord + (j + 0.5) * cote
		local debut: number? = nil
		for i = 0, n do
			local cache = false
			if i < n then
				local x = -bord + (i + 0.5) * cote
				cache = true
				for _, vu in vus do
					if (vu.x - x) ^ 2 + (vu.z - z) ^ 2 <= vu.rayon ^ 2 then
						cache = false
						break
					end
				end
			end
			if cache and debut == nil then
				debut = i
			elseif not cache and debut ~= nil then
				table.insert(rects, {
					x0 = -bord + debut * cote,
					z0 = -bord + j * cote,
					x1 = -bord + i * cote,
					z1 = -bord + (j + 1) * cote,
				})
				debut = nil
			end
		end
	end
	return rects
end

-- Les lieux d'où l'on voit : villes connues, puis les passages de cette visite.
function Trajet.vus(
	connues: { [string]: boolean },
	passages: { { x: number, z: number } }
): { Lieu }
	local vus: { Lieu } = {}
	for _, town in RegionMap.towns do
		if Trajet.connue(connues, town.id) then
			table.insert(vus, { x = town.x, z = town.z, rayon = Trajet.VU_VILLE })
		end
	end
	for _, p in passages do
		table.insert(vus, { x = p.x, z = p.z, rayon = Trajet.VU_PAS })
	end
	return vus
end

export type Etat = {
	enSelle: boolean,
	pilote: boolean, -- le joueur reprend la main
	blesse: boolean,
	combat: boolean,
	monstre: number?, -- distance du monstre le plus proche
	immobile: number, -- secondes sans avancer
}

-- Raison d'arrêter le trajet automatique, ou nil. La première qui compte gagne.
function Trajet.arret(etat: Etat): string?
	if etat.blesse then
		return "blesse"
	elseif etat.combat then
		return "combat"
	elseif etat.monstre ~= nil and etat.monstre <= Trajet.DANGER then
		return "monstre"
	elseif etat.pilote then
		return "pilote"
	elseif not etat.enSelle then
		return "pied"
	elseif etat.immobile >= Trajet.BLOQUE then
		return "bloque"
	end
	return nil
end

return Trajet
