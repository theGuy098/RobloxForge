--!strict
-- Ordonnanceur des conversations visibles des scènes à deux (logique pure, côté client) : choisit quelle scène
-- parle, quel échange, et quelle réplique est affichée à l'instant `now`. Règles : seulement près du joueur, une scène
-- à la fois, un temps de silence entre deux échanges d'un même couple et entre deux échanges quelconques, un
-- échange différent du précédent. Les textes viennent de Strings (clés de NpcConversations) ; rien n'est dessiné ici.

local Conversations = {}

export type Timing = {
	range: number,
	lineSeconds: number,
	gapSeconds: number,
	exchangePause: number,
	globalPause: number,
}
-- Scène candidate : distance du joueur (studs), nombre de répliques de chaque échange, et `ready` (les deux membres
-- existent et sont dans la rue).
export type Scene = { id: string, distance: number, exchanges: { number }, ready: boolean }
type SceneState = { nextAt: number, exchange: number }
type Active = { scene: string, exchange: number, lines: number, started: number }
export type State = { scenes: { [string]: SceneState }, globalAt: number, active: Active? }
-- Réplique à afficher : `speaker` vaut 1 (premier membre de la scène) ou 2.
export type Line = { scene: string, exchange: number, line: number, speaker: number }

function Conversations.new(): State
	return { scenes = {}, globalAt = -math.huge, active = nil }
end

-- Entier stable tiré d'un texte : un échange de départ différent pour chaque couple, sans hasard.
local function checksum(text: string): number
	local sum = 0
	for i = 1, #text do
		sum = (sum * 31 + string.byte(text, i)) % 1000003
	end
	return sum
end

local function stateOf(state: State, scene: Scene): SceneState
	local found = state.scenes[scene.id]
	if found == nil then
		-- Le premier échange diffère d'un couple à l'autre ; `exchange` est celui qui précède le choix.
		found =
			{ nextAt = -math.huge, exchange = checksum(scene.id) % math.max(1, #scene.exchanges) }
		state.scenes[scene.id] = found
	end
	return found
end

local function finish(state: State, now: number, timing: Timing)
	local active = state.active
	if active == nil then
		return
	end
	local sceneState = state.scenes[active.scene]
	if sceneState ~= nil then
		sceneState.nextAt = now + timing.exchangePause
	end
	state.globalAt = now + timing.globalPause
	state.active = nil
end

-- Réplique à afficher à l'instant `now` (nil : silence). `scenes` : les scènes à portée de vue du client.
function Conversations.step(state: State, now: number, scenes: { Scene }, timing: Timing): Line?
	local active = state.active
	if active ~= nil then
		local current: Scene? = nil
		for _, scene in scenes do
			if scene.id == active.scene then
				current = scene
			end
		end
		local period = timing.lineSeconds + timing.gapSeconds
		local line = math.floor((now - active.started) / period) + 1
		-- L'échange s'arrête si le couple n'est plus là, si le joueur s'éloigne ou si toutes les répliques sont dites.
		if
			current == nil
			or not current.ready
			or current.distance > timing.range
			or line > active.lines
		then
			finish(state, now, timing)
		else
			if (now - active.started) % period >= timing.lineSeconds then
				return nil
			end
			return {
				scene = active.scene,
				exchange = active.exchange,
				line = line,
				speaker = (line - 1) % 2 + 1,
			}
		end
	end
	if now < state.globalAt then
		return nil
	end
	-- Scène la plus proche prête à parler.
	local best: Scene? = nil
	for _, scene in scenes do
		if scene.ready and scene.distance <= timing.range and #scene.exchanges > 0 then
			if now >= stateOf(state, scene).nextAt then
				if
					best == nil
					or scene.distance < best.distance
					or (scene.distance == best.distance and scene.id < best.id)
				then
					best = scene
				end
			end
		end
	end
	if best == nil then
		return nil
	end
	local sceneState = stateOf(state, best)
	sceneState.exchange = sceneState.exchange % #best.exchanges + 1
	state.active = {
		scene = best.id,
		exchange = sceneState.exchange,
		lines = best.exchanges[sceneState.exchange],
		started = now,
	}
	return { scene = best.id, exchange = sceneState.exchange, line = 1, speaker = 1 }
end

return Conversations
