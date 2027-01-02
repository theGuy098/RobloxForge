--!strict
-- Premiers pas (drapeau `premiersPas`) : la première fois qu'un système sert, une phrase, une seule fois, dans le
-- bandeau du tutoriel. Logique pure : les astuces connues, et la file qui décide laquelle montrer. Jamais en combat,
-- jamais par-dessus un autre avis ou un écran. « Vue » est gardé dans le profil (data.tutorial.done, clés `vu_...`).

local PremiersPas = {}

-- Ordre : priorité quand plusieurs attendent. Le texte est la clé `premiers_<id>` (data/textes/PremiersPas).
PremiersPas.IDS = {
	"vu_retour",
	"vu_mort",
	"vu_sac",
	"vu_marque",
	"vu_competences",
	"vu_recolte",
	"vu_forge",
	"vu_metiers",
	"vu_cuisine",
	"vu_peche",
	"vu_guilde",
	"vu_guilde_joueurs",
	"vu_monture",
	"vu_courrier",
}

-- Dite à chaque retour : ni gardée dans le profil, ni envoyée au serveur.
PremiersPas.SESSION_ONLY = { vu_retour = true } :: { [string]: boolean }

-- Durée à l'écran ; durée à partir de laquelle la phrase compte comme lue ; silence entre deux phrases ; calme
-- exigé après un combat ; attente au-delà de laquelle une occasion est oubliée (elle reviendra).
-- Niveau à partir duquel la guilde de joueurs est présentée (après le prologue du Val).
PremiersPas.NIVEAU_GUILDE_JOUEURS = 10

PremiersPas.VISIBLE = 9
PremiersPas.READ = 3
PremiersPas.GAP = 20
PremiersPas.CALM = 5
PremiersPas.TTL = 90

export type Queue = {
	seen: { [string]: boolean },
	-- Profil reçu : avant, on ne montre rien (on ne sait pas ce qui a déjà été dit).
	ready: boolean,
	waiting: { [string]: number },
	showing: string?,
	since: number,
	quietUntil: number,
}

function PremiersPas.new(): Queue
	return { seen = {}, ready = false, waiting = {}, showing = nil, since = 0, quietUntil = 0 }
end

-- Ce que le profil dit déjà vu.
function PremiersPas.load(queue: Queue, seen: any)
	queue.ready = true
	if type(seen) ~= "table" then
		return
	end
	for _, id in seen do
		if type(id) == "string" then
			queue.seen[id] = true
			queue.waiting[id] = nil
			if queue.showing == id then
				queue.showing = nil
			end
		end
	end
end

-- Une occasion : le système `id` sert maintenant.
function PremiersPas.offer(queue: Queue, id: string, now: number)
	if not queue.seen[id] and queue.showing ~= id and table.find(PremiersPas.IDS, id) then
		queue.waiting[id] = now + PremiersPas.TTL
	end
end

local function finish(queue: Queue, now: number)
	local id = queue.showing :: string
	queue.seen[id] = true
	queue.showing = nil
	queue.quietUntil = now + PremiersPas.GAP
end

-- Le joueur ferme la phrase : elle est lue. Renvoie son identifiant.
function PremiersPas.close(queue: Queue, now: number): string?
	local id = queue.showing
	if id ~= nil then
		finish(queue, now)
	end
	return id
end

-- Ce qu'il faut montrer maintenant (ou nil), et l'identifiant qui vient de devenir « lu » (ou nil).
-- `combat` : le joueur se bat ; `busy` : un autre avis, une page, un dialogue ou une scène occupe l'écran.
function PremiersPas.step(
	queue: Queue,
	now: number,
	combat: boolean,
	busy: boolean
): (string?, string?)
	if combat then
		queue.quietUntil = math.max(queue.quietUntil, now + PremiersPas.CALM)
	end
	local showing = queue.showing
	if showing ~= nil then
		local shown = now - queue.since
		if shown >= PremiersPas.VISIBLE or ((combat or busy) and shown >= PremiersPas.READ) then
			finish(queue, now)
			return nil, showing
		end
		if combat or busy then
			-- Pas eu le temps de lire : elle reviendra.
			queue.showing = nil
			queue.waiting[showing] = now + PremiersPas.TTL
			return nil, nil
		end
		return showing, nil
	end
	if not queue.ready or combat or busy or now < queue.quietUntil then
		return nil, nil
	end
	for _, id in PremiersPas.IDS do
		local expires = queue.waiting[id]
		if expires ~= nil then
			queue.waiting[id] = nil
			if now <= expires then
				queue.showing, queue.since = id, now
				return id, nil
			end
		end
	end
	return nil, nil
end

-- Quel système une invite d'action présente. `tagged` : l'objet de l'invite (ou son modèle) porte cette étiquette.
function PremiersPas.fromPrompt(gathering: boolean, tagged: (string) -> boolean): string?
	if gathering then
		return "vu_recolte"
	elseif tagged("Forge") then
		return "vu_forge"
	elseif tagged("Workstation") then
		return "vu_metiers"
	elseif tagged("TableRepas") or tagged("FeuCuisine") then
		return "vu_cuisine"
	end
	return nil
end

return PremiersPas
