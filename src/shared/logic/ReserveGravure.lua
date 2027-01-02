--!strict
-- Gravure d'un souvenir et Réserve interdite (drapeau `reserveGravure`). Logique pure : le serveur seul appelle.
-- Profil : `reserveGravure = { obtenus = { [classId] = true }, livres = { [bookId] = formule } }`, facultatif.
-- La gravure d'une arme est écrite dans l'objet lui-même (ItemHistory, code « grave ») : elle le suit.

local Data = (require :: any)(
	if game ~= nil
		then script.Parent.Parent.data.ReserveGravureData
		else "../data/ReserveGravureData"
)
local ItemHistory = (require :: any)(
	if game ~= nil then script.Parent.ItemHistory else "./ItemHistory"
)

local ReserveGravure = {}

local formulas: { [string]: boolean } = {}
for _, id in Data.formulas do
	formulas[id] = true
end

local function count(set: any): number
	local n = 0
	if type(set) == "table" then
		for _ in set do
			n += 1
		end
	end
	return n
end

local function questDone(data: any, quest: string): boolean
	local main = data.mainQuest
	return type(main) == "table" and type(main.done) == "table" and main.done[quest] == true
end

function ReserveGravure.canEngrave(data: any): boolean
	return questDone(data, Data.engraveQuest)
end

function ReserveGravure.isOpen(data: any): boolean
	return questDone(data, Data.reserveQuest)
end

-- Où en est le joueur pour un acte : (fait, but). Rien ici ne s'achète.
function ReserveGravure.progress(data: any, deed: any): (number, number)
	local done = 0
	if deed.kind == "quete" then
		done = if questDone(data, deed.quest) then 1 else 0
	elseif deed.kind == "quetes" then
		done = count(data.quests and data.quests.done)
	elseif deed.kind == "lieux" then
		done = count(data.discovered)
	elseif deed.kind == "niveau" then
		done = tonumber(data.level) or 0
	end
	return math.min(done, deed.target), deed.target
end

function ReserveGravure.obtained(data: any, classId: string): boolean
	local state = data.reserveGravure
	return type(state) == "table"
		and type(state.obtenus) == "table"
		and state.obtenus[classId] == true
end

local function stateOf(data: any): any
	local state = data.reserveGravure
	if type(state) ~= "table" then
		state = {}
		data.reserveGravure = state
	end
	state.obtenus = state.obtenus or {}
	state.livres = state.livres or {}
	return state
end

-- Prend un livre de la Réserve : une seule fois par classe et par joueur, même s'il est ensuite cédé.
-- `books` : logic/Books. Renvoie nil, ou la raison du refus.
function ReserveGravure.claim(data: any, books: any, classId: any, bookId: string): string?
	if not ReserveGravure.isOpen(data) then
		return "fermee"
	end
	local deed: any = nil
	for _, book in Data.books do
		if book.classId == classId then
			deed = book.deed
		end
	end
	if deed == nil then
		return "inconnu"
	end
	if ReserveGravure.obtained(data, classId) then
		return "deja_pris"
	end
	local done, target = ReserveGravure.progress(data, deed)
	if done < target then
		return "acte"
	end
	local ok, reason = books.grant(data, classId, bookId)
	if not ok then
		return reason or "inconnu"
	end
	stateOf(data).obtenus[classId] = true
	return nil
end

-- Formule gravée sur un objet (nil s'il n'en porte pas).
function ReserveGravure.itemFormula(item: any): string?
	for _, raw in item.history or {} do
		local line = ItemHistory.decode(raw)
		if line ~= nil and line.code == "grave" then
			return line.args[1]
		end
	end
	return nil
end

function ReserveGravure.bookFormula(data: any, bookId: string): string?
	local state = data.reserveGravure
	local livres = type(state) == "table" and state.livres
	return if type(livres) == "table" then livres[bookId] else nil
end

-- Grave une arme. Une seule gravure par objet : la nouvelle remplace l'ancienne.
function ReserveGravure.engraveItem(item: any, formula: any, day: number): string?
	if formulas[formula] ~= true then
		return "formule"
	end
	if ReserveGravure.itemFormula(item) == formula then
		return "deja_grave"
	end
	if not ItemHistory.add(item, "grave", day, formula) then
		return "plein"
	end
	return nil
end

function ReserveGravure.engraveBook(data: any, bookId: any, formula: any): string?
	if formulas[formula] ~= true then
		return "formule"
	end
	if type(bookId) ~= "string" or data.books[bookId] == nil then
		return "inconnu"
	end
	if ReserveGravure.bookFormula(data, bookId) == formula then
		return "deja_grave"
	end
	local livres = stateOf(data).livres
	if livres[bookId] == nil and count(livres) >= Data.maxBooksEngraved then
		-- Les gravures de livres qu'on n'a plus laissent la place.
		for old in livres do
			if data.books[old] == nil then
				livres[old] = nil
			end
		end
		if count(livres) >= Data.maxBooksEngraved then
			return "plein"
		end
	end
	livres[bookId] = formula
	return nil
end

-- Forme lisible et bornée (les identifiants inconnus d'une version plus neuve sont admis).
function ReserveGravure.entries(value: any): ({ [string]: boolean }, { [string]: string })
	local obtenus: { [string]: boolean }, livres: { [string]: string } = {}, {}
	if type(value) ~= "table" then
		return obtenus, livres
	end
	local function word(text: any): boolean
		return type(text) == "string" and #text >= 1 and #text <= 64
	end
	local taken = 0
	if type(value.obtenus) == "table" then
		for id, flag in value.obtenus do
			if word(id) and flag == true and taken < Data.maxBooksEngraved then
				obtenus[id] = true
				taken += 1
			end
		end
	end
	taken = 0
	if type(value.livres) == "table" then
		for id, formula in value.livres do
			if word(id) and word(formula) and taken < Data.maxBooksEngraved then
				livres[id] = formula
				taken += 1
			end
		end
	end
	return obtenus, livres
end

return ReserveGravure
