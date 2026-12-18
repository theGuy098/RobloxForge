--!strict
-- Décision pure d'un reçu ProcessReceipt : quelle réponse renvoyer à Roblox, et quand la sauvegarde compte.
-- Aucun service Roblox ici. Le service (PurchaseService) fournit l'état chargé et la fonction de sauvegarde,
-- ce module décide seul de la réponse.
--
-- Règle d'or : "granted" n'est renvoyé que si le reçu est accordé ET que la sauvegarde est confirmée
-- (`save` renvoie exactement true). Dans tous les autres cas, "notYet" : Roblox représentera le reçu plus tard.
--
-- Cas :
--  * profil non chargé sur ce serveur (état nil) : notYet, sans rien lire ni écrire.
--  * reçu déjà traité ("already") : granted, sans re-don et sans sauvegarde. Répondre « livré » arrête les
--    nouvelles tentatives de Roblox, sans risque puisque l'achat est déjà inscrit dans l'état.
--  * reçu accordé mais sauvegarde en erreur ou non confirmée : notYet. L'état nouvellement calculé est
--    abandonné ici ; le service doit lui-même annuler toute écriture en mémoire faite avant l'échec.
--  * reçu inconnu, produit non configuré, passe de saison sans saison en cours : notYet.

local Receipt = if script ~= nil
	then require(script.Parent.Receipt)
	else (require :: any)("./Receipt")

type ReceiptState = typeof(Receipt.empty())

export type Outcome = "granted" | "notYet"

export type Result = {
	outcome: Outcome,
	-- Explication lisible pour les journaux. Ne contient jamais d'identifiant de joueur.
	reason: string,
}

local PurchaseFlow = {}

-- `loaded` : état d'achats du joueur, nil si son profil n'est pas chargé.
-- `save` : écrit le nouvel état et le confirme durable. Ne renvoie true QUE si la sauvegarde est confirmée.
--   Une erreur levée par `save` est interceptée et traitée comme un échec.
function PurchaseFlow.run(
	loaded: ReceiptState?,
	info: any,
	seasonId: string?,
	save: (ReceiptState) -> boolean
): Result
	if loaded == nil then
		return { outcome = "notYet", reason = "profil non chargé" }
	end

	local decision, newState, productKey = Receipt.process(loaded, info, seasonId)
	if decision == "already" then
		return { outcome = "granted", reason = "reçu déjà traité" }
	end
	if decision ~= "granted" then
		return { outcome = "notYet", reason = "reçu non accordable (" .. decision .. ")" }
	end

	-- Sauvegarder AVANT de répondre : sans écriture confirmée, Roblox considérerait l'achat livré alors qu'il
	-- serait perdu au prochain arrêt du serveur.
	local ok, saved = pcall(save, newState)
	if not ok then
		return { outcome = "notYet", reason = "sauvegarde en erreur : " .. tostring(saved) }
	end
	if saved ~= true then
		return { outcome = "notYet", reason = "sauvegarde non confirmée" }
	end
	return { outcome = "granted", reason = "accordé : " .. tostring(productKey) }
end

return PurchaseFlow
