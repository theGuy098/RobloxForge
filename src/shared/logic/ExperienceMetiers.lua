--!strict
-- Expérience des métiers : quel fait paie, combien de fois par jour. Module pur.
-- État gardé dans `data.experienceMetiers`, remis à zéro chaque jour :
-- { jour, faits = { [source] = n }, acheteurs, vendeurs, articles = { [texte] = true } }.
--
-- Commerce, contre les boucles : un acheteur compte une fois par jour ; vendre à quelqu'un à qui on a acheté dans
-- la journée ne compte pas ; revendre un objet acheté dans la journée ne compte pas.

local Data = (require :: any)(
	if game ~= nil
		then (script :: any).Parent.Parent.data.ExperienceMetiersData
		else "../data/ExperienceMetiersData"
)

local M = {}

local function texte(value: any): string?
	return if type(value) == "string" and value ~= "" and #value <= 64 then value else nil
end

local function etat(data: any, jour: number): any
	local state = data.experienceMetiers
	if type(state) ~= "table" or state.jour ~= jour then
		state = { jour = jour, faits = {}, acheteurs = {}, vendeurs = {}, articles = {} }
		data.experienceMetiers = state
	end
	return state
end

-- Vrai tant que la liste a de la place (ou contient déjà la clé).
local function noter(liste: any, cle: string): boolean
	if liste[cle] then
		return true
	end
	local n = 0
	for _ in liste do
		n += 1
	end
	if n >= Data.memoire then
		return false
	end
	liste[cle] = true
	return true
end

-- Un achat : on retient le vendeur et l'objet. Une liste pleine coupe le commerce du jour.
local function achat(state: any, fait: any)
	local vendeur, objet = texte(fait.seller), texte(fait.item)
	if vendeur ~= nil and not noter(state.vendeurs, vendeur) then
		state.faits.commerce = Data.sources.commerce.parJour
	end
	if objet ~= nil and not noter(state.articles, objet) then
		state.faits.commerce = Data.sources.commerce.parJour
	end
end

local function venteValable(state: any, fait: any, moi: string): boolean
	local acheteur, objet = texte(fait.buyer), texte(fait.item)
	local valeur = fait.value
	if acheteur == nil or objet == nil or acheteur == moi then
		return false
	end
	if type(valeur) ~= "number" or not (valeur >= Data.venteMinimale) then
		return false
	end
	if state.vendeurs[acheteur] or state.articles[objet] or state.acheteurs[acheteur] then
		return false
	end
	return noter(state.acheteurs, acheteur)
end

-- Applique un fait au profil. Renvoie la source à payer, ou nil (fait inconnu, refusé ou plafond atteint).
function M.appliquer(data: any, eventName: string, payload: any, jour: number, moi: string): string?
	local fait = if type(payload) == "table" then payload else {}
	if eventName == "tradeBought" then
		achat(etat(data, jour), fait)
		return nil
	end
	local source = (Data.faits :: any)[eventName]
	if source == nil then
		return nil
	end
	local state = etat(data, jour)
	local fois = state.faits[source] or 0
	if fois >= (Data.sources :: any)[source].parJour then
		return nil
	end
	if
		source == "forge"
		and fait.materials ~= nil
		and not (type(fait.materials) == "number" and fait.materials >= Data.forgeMinimale)
	then
		return nil
	end
	if source == "commerce" and not venteValable(state, fait, moi) then
		return nil
	end
	state.faits[source] = fois + 1
	return source
end

return M
