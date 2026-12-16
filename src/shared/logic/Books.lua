--!strict
-- Livres de classe : objets uniques à identifiant, possédés par un joueur.
-- Règles : un seul exemplaire d'une même classe par joueur ; aucun livre détruit ; un livre équipé
-- n'est ni vendable ni transférable ; changement de classe soumis à un délai.
-- Logique pure : l'horloge (`now`) et les identifiants sont fournis par l'appelant.

export type Book = { classId: string, state: string } -- state : "free" ou "equipped"

-- État minimal manipulé : le profil joueur en est un sur-ensemble.
export type State = {
	classId: string?,
	ecus: number,
	books: { [string]: Book },
	classChangedAt: number,
}

export type Config = {
	changeCooldownSeconds: number,
	commonBookPrice: number,
	maxBooksPerPlayer: number,
}

export type ClassLookup = {
	get: (id: string) -> any,
	isBuyable: (id: string) -> boolean,
}

export type Books = {
	count: (state: State) -> number,
	ownsClass: (state: State, classId: string) -> boolean,
	grant: (state: State, classId: string, bookId: string) -> (boolean, string?),
	buy: (state: State, classId: string, bookId: string) -> (boolean, string?),
	equip: (state: State, bookId: string, now: number) -> (boolean, string?),
	cooldownRemaining: (state: State, now: number) -> number,
	take: (state: State, bookId: string) -> (Book?, string?),
}

local Books = {}

function Books.new(config: Config, classes: ClassLookup): Books
	local function count(state: State): number
		local n = 0
		for _ in state.books do
			n += 1
		end
		return n
	end

	local function ownsClass(state: State, classId: string): boolean
		for _, book in state.books do
			if book.classId == classId then
				return true
			end
		end
		return false
	end

	-- Ajoute un livre (récompense de quête, coffre, boss). Refuse un doublon de classe ou de livre.
	local function grant(state: State, classId: string, bookId: string): (boolean, string?)
		if classes.get(classId) == nil then
			return false, "unknown_class"
		end
		if type(bookId) ~= "string" or bookId == "" or state.books[bookId] ~= nil then
			return false, "invalid_book_id"
		end
		if ownsClass(state, classId) then
			return false, "already_owned"
		end
		if count(state) >= config.maxBooksPerPlayer then
			return false, "book_limit"
		end
		state.books[bookId] = { classId = classId, state = "free" }
		return true, nil
	end

	-- Achat d'un livre de classe commune chez un PNJ. Rien n'est débité en cas de refus.
	local function buy(state: State, classId: string, bookId: string): (boolean, string?)
		if classes.get(classId) == nil then
			return false, "unknown_class"
		end
		if not classes.isBuyable(classId) then
			return false, "not_buyable"
		end
		if state.ecus < config.commonBookPrice then
			return false, "not_enough_ecus"
		end
		local ok, reason = grant(state, classId, bookId)
		if not ok then
			return false, reason
		end
		state.ecus -= config.commonBookPrice
		return true, nil
	end

	local function cooldownRemaining(state: State, now: number): number
		return math.max(0, state.classChangedAt + config.changeCooldownSeconds - now)
	end

	-- Utilise un livre : la classe devient active, l'ancien livre équipé redevient libre.
	local function equip(state: State, bookId: string, now: number): (boolean, string?)
		local book = state.books[bookId]
		if book == nil then
			return false, "unknown_book"
		end
		if book.state == "equipped" then
			return false, "already_equipped"
		end
		-- Le premier choix de classe est libre ; ensuite le délai s'applique.
		if state.classId ~= nil and cooldownRemaining(state, now) > 0 then
			return false, "cooldown"
		end
		for _, other in state.books do
			if other.state == "equipped" then
				other.state = "free"
			end
		end
		book.state = "equipped"
		state.classId = book.classId
		state.classChangedAt = now
		return true, nil
	end

	-- Retire un livre libre du profil (vente, échange : phase 8). Un livre équipé est refusé.
	local function take(state: State, bookId: string): (Book?, string?)
		local book = state.books[bookId]
		if book == nil then
			return nil, "unknown_book"
		end
		if book.state == "equipped" then
			return nil, "book_equipped"
		end
		state.books[bookId] = nil
		return book, nil
	end

	return {
		count = count,
		ownsClass = ownsClass,
		grant = grant,
		buy = buy,
		equip = equip,
		cooldownRemaining = cooldownRemaining,
		take = take,
	}
end

return Books
