--!strict
-- Habitants vivants (drapeau `pnjVivants`) : les décisions, sans aucun service Roblox. Qui est animé, quel geste de
-- métier, et comment le geste s'efface puis reprend (marche, conversation, salut, mouvements réduits).

local AnimVie = require("../AnimVie")
local AnimVieData = require("../../data/AnimVieData")

local Vivant = {}

Vivant.reglages = {
	portee = 40, -- au-delà (studs de la caméra), le corps se fige au repos
	porteeGeste = 25, -- gestes complets et outils ; au-delà, la famille simple de npc/Gestures
	maxAnimes = 12, -- en plus du plafond de qualité de l'appareil
	maxOutils = 3,
	marge = 0.15, -- débord d'écran toléré (part de l'écran) : le corps est plus large que son centre
	effacer = 0.25, -- s pour poser le geste
	reprendre = 0.8, -- s pour le reprendre
}

-- Métiers sans famille dans npc/Gestures : ils empruntent celle d'un métier voisin.
local EMPRUNT: { [string]: string } = {
	macon = "forgeron",
	charpentier = "forgeron",
	tonnelier = "forgeron",
	cordonnier = "couturier",
	lavandier = "couturier",
	guerisseur = "apothicaire",
	lanternier = "chandelier",
}

function Vivant.famille(metier: string): string
	return EMPRUNT[metier] or metier
end

-- Un habitant debout dans la rue n'a ni meuble ni siège devant lui ; sa lance et sa canne sont déjà sur le corps.
local function possible(id: string): boolean
	local geste = AnimVieData.gestes[id]
	if geste == nil or geste.decor ~= nil or geste.assise == true or geste.boucle == nil then
		return false
	end
	for _, objet in geste.objets do
		if objet == "hampe" or objet == "canne" then
			return false
		end
	end
	return geste.entier ~= true
end

local choisis: { [string]: string | boolean } = {}

-- Geste complet de cet habitant, ou nil : il garde la famille simple.
function Vivant.geste(metier: string, activite: string?): string?
	local cle = metier .. "/" .. (activite or "")
	local connu = choisis[cle]
	if connu == nil then
		local id = AnimVie.pourHabitant(metier, activite)
		connu = if id ~= nil and possible(id) then id else false
		choisis[cle] = connu
	end
	return if type(connu) == "string" then connu else nil
end

-- Point projeté par la caméra (x, y en pixels, z devant si positif) dans l'écran de taille (largeur, hauteur).
function Vivant.aLEcran(x: number, y: number, z: number, largeur: number, hauteur: number): boolean
	local m = Vivant.reglages.marge
	return z > 0
		and x >= -largeur * m
		and x <= largeur * (1 + m)
		and y >= -hauteur * m
		and y <= hauteur * (1 + m)
end

-- `tries` : modèles du plus proche au plus lointain. Rend les premiers visibles, au plus `max`.
function Vivant.choisir<T>(
	tries: { T },
	distance: (T) -> number,
	visible: (T) -> boolean,
	max: number
): { [T]: boolean }
	local pris: { [T]: boolean } = {}
	local n = 0
	for _, modele in tries do
		if n >= max or distance(modele) > Vivant.reglages.portee then
			break
		end
		if visible(modele) then
			pris[modele] = true
			n += 1
		end
	end
	return pris
end

-- Part du geste dans la pose (0 à 1) : il se pose vite, il reprend doucement.
function Vivant.poids(poids: number, actif: boolean, delta: number): number
	local r = Vivant.reglages
	if actif then
		return math.min(1, poids + delta / r.reprendre)
	end
	return math.max(0, poids - delta / r.effacer)
end

return Vivant
