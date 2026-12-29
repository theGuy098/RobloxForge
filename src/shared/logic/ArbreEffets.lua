--!strict
-- Ce que l'arbre de la marque change en jeu SANS classe. Seul le surplus venu des nœuds (au-dessus de
-- StatsAuto.base) compte : sans nœud, rien ne change. Chiffres dans ProgressionData.arbre.
-- Endurance : coups reçus réduits. Agilité : esquive qui revient plus vite. Esprit : vie rendue hors combat.
-- Quatre clefs ajoutent une règle avec un défaut. Logique pure : le serveur pose des attributs sur le joueur et
-- chaque service en lit un seul (comme les attributs « Repas »).

local ProgressionData = require("../data/ProgressionData")
local ArbreMarque = require("./ArbreMarque")
local StatsAuto = require("./StatsAuto")

local regles = ProgressionData.arbre

local ArbreEffets = {}

ArbreEffets.STATS = { "Endurance", "Agilite", "Esprit" }

-- Attributs posés sur le joueur (absents quand ils valent zéro).
ArbreEffets.ATTRIBUTS = {
	"ArbreEndurance", -- part des dégâts reçus en moins (CombatService.hitPlayer)
	"ArbreSubis", -- part des dégâts reçus en plus (CombatService.hitPlayer)
	"ArbreDegats", -- part des dégâts portés en plus (ProgressionService.damageOf)
	"ArbreGarde", -- ajouté à la part arrêtée par la garde (CombatActionService)
	"ArbreEsquive", -- part retirée à la recharge de l'esquive (CombatActionService)
	"ArbreRegen", -- part de la vie rendue par période, hors combat (CombatActionService)
	"ArbreRegenCombat", -- part de cette régénération gardée pendant le combat (CombatActionService)
}

-- Effet d'une stat pour `points` venus des nœuds : de 0 au plafond.
function ArbreEffets.valeur(stat: string, points: number): number
	local regle = regles.effets[stat]
	if regle == nil or not (points > 0) then
		return 0
	end
	return math.min(regle.plafond, points * regle.parPoint)
end

function ArbreEffets.plafond(stat: string): number
	local regle = regles.effets[stat]
	return if regle then regle.plafond else 0
end

-- Branches dont une clef à règle est acquise (une clef se répète tous les 25 anneaux : la règle compte une fois).
function ArbreEffets.clefs(noeuds: any): { [number]: boolean }
	local acquises: { [number]: boolean } = {}
	for id in ArbreMarque.ensemble(noeuds) do
		local anneau, secteur, voie = ArbreMarque.lireId(id)
		if anneau and secteur and voie and regles.clefs[secteur] then
			if ArbreMarque.fiche(anneau, secteur, voie).genre == "clef" then
				acquises[secteur] = true
			end
		end
	end
	return acquises
end

-- Valeur de chaque attribut pour ce profil. Tout vaut zéro tant qu'il n'est pas converti.
function ArbreEffets.attributs(profil: any): { [string]: number }
	local result: { [string]: number } = {}
	for _, nom in ArbreEffets.ATTRIBUTS do
		result[nom] = 0
	end
	if not StatsAuto.converti(profil) then
		return result
	end
	local stats = StatsAuto.stats(profil)
	local base = StatsAuto.base(profil.level)
	result.ArbreEndurance = ArbreEffets.valeur("Endurance", stats.Endurance - base)
	result.ArbreEsquive = ArbreEffets.valeur("Agilite", stats.Agilite - base)
	result.ArbreRegen = ArbreEffets.valeur("Esprit", stats.Esprit - base)
	for secteur in ArbreEffets.clefs(profil.arbre.noeuds) do
		for nom, valeur in regles.clefs[secteur] do
			-- Les règles « Tech… » ne sont pas des attributs : ArbreTechniques les lit sur la compétence.
			if result[nom] then
				result[nom] += valeur
			end
		end
	end
	result.ArbreEsquive = math.clamp(result.ArbreEsquive, regles.esquive.min, regles.esquive.max)
	return result
end

-- Les seuls nœuds qui changent une compétence : techniques des premiers anneaux et clefs à règle, dans l'ordre
-- d'achat. Posés en texte sur le joueur (attribut « ArbreTechniques ») pour que sa barre calcule comme le serveur.
function ArbreEffets.utiles(noeuds: any): { string }
	local liste: { string } = {}
	local set = ArbreMarque.ensemble(noeuds)
	if type(noeuds) ~= "table" then
		return liste
	end
	for _, id in noeuds do
		if set[id] then
			set[id] = nil -- une seule fois
			local anneau, secteur, voie = ArbreMarque.lireId(id)
			if anneau and secteur and voie then
				local genre = ArbreMarque.fiche(anneau, secteur, voie).genre
				local technique = genre == "technique" and anneau <= regles.techniques.dernierAnneau
				if technique or (genre == "clef" and regles.clefs[secteur] ~= nil) then
					table.insert(liste, id)
				end
			end
		end
	end
	return liste
end

-- Pose (ou retire) les attributs sur le joueur. Serveur seulement.
function ArbreEffets.poser(player: any, profil: any)
	for nom, valeur in ArbreEffets.attributs(profil) do
		player:SetAttribute(nom, if valeur ~= 0 then valeur else nil)
	end
	local utiles = if StatsAuto.converti(profil)
		then ArbreEffets.utiles(profil.arbre.noeuds)
		else {}
	player:SetAttribute("ArbreTechniques", if #utiles > 0 then table.concat(utiles, ",") else nil)
end

return ArbreEffets
