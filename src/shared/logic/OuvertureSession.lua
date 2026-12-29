--!strict
-- Suivi, par le serveur, de l'ouverture d'un joueur. Pur : le temps et le profil sont fournis, les effets sont rendus
-- en liste. Le client ne décide de rien : il dit où il en est, et ce module accepte ou refuse.

local Data = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.OuvertureData else "../data/OuvertureData"
)

export type Session = {
	-- attente (le client n'a pas répondu), jeu, finie
	phase: string,
	debut: number,
	-- Rejouée par choix : rien n'est écrit au profil, et elle peut être passée.
	rejouee: boolean,
	ruban: string?,
	-- Lieu où remettre le joueur s'il réapparaît.
	lieu: string,
	depart: number,
	protege: boolean,
}

-- Effet demandé au service : partir, deplacer (lieu), terminer, liberer.
export type Effet = { genre: string, lieu: string? }

local OuvertureSession = {}

local regles = Data.serveur
OuvertureSession.MESSAGES = { "pret", "ruban", "rejoindre", "fin", "passer", "echec" }

function OuvertureSession.nouvelle(maintenant: number, depart: number, rejouee: boolean?): Session
	return {
		phase = "attente",
		debut = maintenant,
		rejouee = rejouee == true,
		ruban = nil,
		lieu = "arrivee",
		depart = depart,
		protege = true,
	}
end

-- Première place de départ libre (1 à 8) ; au-delà de huit joueurs, les places resservent.
function OuvertureSession.place(prises: { [number]: boolean }, compte: number): number
	for index = 1, #Data.departs do
		if not prises[index] then
			return index
		end
	end
	return compte % #Data.departs + 1
end

function OuvertureSession.recevoir(
	session: Session,
	message: string,
	valeur: string?,
	maintenant: number
): ({ Effet }, string?)
	if session.phase == "finie" then
		return {}, "déjà finie"
	end
	if message == "pret" then
		-- Un client qui redemande (connexion lente) repart du début : son écran, lui, est neuf.
		session.phase, session.debut, session.ruban = "jeu", maintenant, nil
		session.lieu, session.protege = "arrivee", true
		return { { genre = "deplacer", lieu = "arrivee" }, { genre = "partir" } }, nil
	end
	if message == "echec" then
		-- La scène n'a pas pu se jouer chez lui (même avant d'avoir reçu le départ) : il est libre, et elle
		-- reviendra à la prochaine connexion.
		session.phase = "finie"
		return { { genre = "liberer" } }, nil
	end
	if session.phase ~= "jeu" then
		return {}, "pas commencée"
	end
	if message == "ruban" then
		if table.find(Data.rubans, valeur) == nil then
			return {}, "ruban inconnu"
		end
		if session.ruban ~= nil then
			return {}, "ruban déjà choisi"
		end
		session.ruban = valeur
		return {}, nil
	elseif message == "rejoindre" then
		for _, temps in Data.temps do
			if valeur ~= nil and (temps.secours == valeur or temps.place == valeur) then
				session.lieu = valeur
				return { { genre = "deplacer", lieu = valeur } }, nil
			end
		end
		return {}, "lieu refusé"
	elseif message == "fin" then
		if session.ruban == nil then
			return {}, "sans ruban"
		end
		if maintenant - session.debut < regles.finMin then
			return {}, "trop tôt"
		end
		session.phase = "finie"
		return { { genre = "terminer" }, { genre = "liberer" } }, nil
	elseif message == "passer" then
		if not session.rejouee then
			return {}, "jamais vue"
		end
		session.phase = "finie"
		return { { genre = "liberer" } }, nil
	end
	return {}, "message inconnu"
end

-- À appeler régulièrement : la protection ne dure pas, et ne sert pas à se promener au loin.
function OuvertureSession.surveiller(
	session: Session,
	maintenant: number,
	distance: number?
): { Effet }
	if session.phase == "finie" or not session.protege then
		return {}
	end
	if
		maintenant - session.debut > regles.protectionMax
		or (distance ~= nil and distance > regles.protectionRayon)
	then
		session.protege = false
		return { { genre = "liberer" } }
	end
	return {}
end

return OuvertureSession
