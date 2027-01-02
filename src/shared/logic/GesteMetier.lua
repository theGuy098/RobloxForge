--!strict
-- Quel geste du joueur pour ce qui vient d'arriver (drapeau animMetiers) : objet bu ou mangé, potion mélangée, chute.
-- Logique pure : aucun service Roblox. Les poses sont dans data/gestes/Metiers.

local GesteMetier = {}

-- Vitesse verticale à l'arrivée (studs/s). Un saut ordinaire retombe à 50 environ ; 75 : 14 studs de chute, 108 : 30.
GesteMetier.CHUTE = { reception = 75, relever = 108 }

-- Sons que le geste joue lui-même à l'instant du choc : SfxController les lui laisse.
GesteMetier.sonsConfies = {
	["objet.boire"] = true,
	["artisanat.fait"] = true,
	["recolte.miner"] = true,
	["recolte.couper"] = true,
	["recolte.cueillir"] = true,
	["recolte.lancer_ligne"] = true,
	["recolte.prise"] = true,
	["recolte.casse"] = true,
} :: { [string]: boolean }

-- Ce que l'on boit sans que son nom commence par « potion ».
local BOISSONS = { elixir_vital = true, panacee = true }

local function stock(sac: any): { [string]: number }
	local compte: { [string]: number } = {}
	if type(sac) ~= "table" then
		return compte
	end
	for cle, valeur in sac do
		if type(valeur) == "number" then
			compte[tostring(cle)] = valeur
		elseif type(valeur) == "table" and type(valeur.id) == "string" then
			compte[valeur.id] = (compte[valeur.id] or 0) + (tonumber(valeur.count) or 1)
		end
	end
	return compte
end

-- Consommable dont le nombre a changé entre deux états du sac. `sens` : 1 s'il a augmenté, -1 s'il a diminué.
function GesteMetier.change(avant: any, apres: any, sens: number): string?
	local a, b = stock(avant), stock(apres)
	for id, nombre in if sens > 0 then b else a do
		local autre = (if sens > 0 then a[id] else b[id]) or 0
		if nombre > autre then
			return id
		end
	end
	return nil
end

function GesteMetier.seBoit(id: string): boolean
	return string.sub(id, 1, 7) == "potion_" or BOISSONS[id] == true
end

function GesteMetier.pourConsommable(id: string): string
	if GesteMetier.seBoit(id) then
		return "boire_potion"
	end
	return if string.sub(id, 1, 5) == "pain_" then "manger_pain" else "manger_plat"
end

-- Matière travaillée : préfixe de la sortie -> geste et bruit (sons déjà au jeu).
GesteMetier.matieres = {
	planche = { geste = "raboter", son = "forge.polissage" },
	lingot = { geste = "couler", son = "cuisine.griller" },
	tissu = { geste = "tisser", son = "recolte.cueillir" },
	cuir = { geste = "tanner", son = "forge.polissage" },
} :: { [string]: { geste: string, son: string } }

-- Une matière ouvragée de plus et une autre de moins, sans échange d'écus : elle vient d'être fabriquée.
function GesteMetier.fabrique(avant: any, apres: any): { geste: string, son: string }?
	if type(avant) ~= "table" or type(apres) ~= "table" or avant.ecus ~= apres.ecus then
		return nil
	end
	local a, b = stock(avant.materials), stock(apres.materials)
	local choix, prise = nil, false
	for id, nombre in b do
		local travail = GesteMetier.matieres[string.match(id, "^%a+") or ""]
		if travail ~= nil and nombre > (a[id] or 0) then
			choix = travail
		end
	end
	for id, nombre in a do
		prise = prise or nombre > (b[id] or 0)
	end
	return if prise then choix else nil
end

-- `vitesse` : vitesse vers le bas juste avant de toucher le sol.
function GesteMetier.pourChute(vitesse: number): string?
	if vitesse >= GesteMetier.CHUTE.relever then
		return "relever_chute"
	end
	return if vitesse >= GesteMetier.CHUTE.reception then "reception" else nil
end

return GesteMetier
