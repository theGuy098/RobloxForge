--!strict
-- Porte d'activation de la correction du butin (logique pure, sans service Roblox). LootService lit le
-- drapeau dans ServerConfig.features et passe le résultat ici : drapeau coupé = quantité inchangée,
-- drapeau actif = quantité corrigée par LootTuningApply.

local LootTuningApply = require("./LootTuningApply")

local LootTuningGate = {}

-- Nom du drapeau dans ServerConfig.features.
LootTuningGate.FLAG = "lootTuning"

-- Vrai seulement si le drapeau vaut exactement `true`. Une table absente, un drapeau manquant ou une
-- valeur qui n'est pas un booléen (chaîne, nombre) comptent comme coupé : une faute de frappe dans la
-- configuration ne doit jamais activer une correction qui modifie les taux de tout le jeu.
function LootTuningGate.isEnabled(features: any): boolean
	if type(features) ~= "table" then
		return false
	end
	return features[LootTuningGate.FLAG] == true
end

-- Quantité d'un matériau donné par un monstre de `level`. Drapeau coupé : `count` est renvoyé tel quel,
-- sans passer par la correction. Drapeau actif : quantité corrigée. Une entrée que LootTuningApply refuse
-- (niveau NaN, quantité négative...) ne corrige rien plutôt que d'interrompre le tirage : le butin reste
-- celui d'aujourd'hui. `tuning` permet de tester avec une autre table ; par défaut, la table générée.
function LootTuningGate.monsterCount(
	enabled: boolean,
	count: number,
	level: number,
	tuning: any?
): number
	if enabled ~= true then
		return count
	end
	local ok, scaled = pcall(LootTuningApply.scaleCount, count, level, tuning)
	if not ok then
		return count
	end
	return scaled
end

return LootTuningGate
