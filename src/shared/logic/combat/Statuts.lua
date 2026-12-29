--!strict
-- Statuts (brûlure, gel, poison, saignement) posés sur les monstres par les finishers. Logique pure :
-- les règles viennent de StatusEffects, le temps vient de l'appelant, les valeurs de Balance.statuses.
-- Le serveur applique ensuite les dégâts et le ralentissement (CombatActionService, drapeau `statuts`).

local StatusEffects = (require :: any)(
	if game ~= nil then script.Parent.Parent.StatusEffects else "../StatusEffects"
)
local Balance = (require :: any)(
	if game ~= nil
		then script.Parent.Parent.Parent.data.combat.Balance
		else "../../data/combat/Balance"
)

export type Coup = {
	category: string,
	finisher: boolean,
	boss: boolean,
	now: number,
	auteur: any,
	coup: number, -- dégâts d'un coup de base de l'auteur
}

export type Entree = { cible: any, container: any }
export type Board = { [any]: Entree }

export type Etat = {
	cible: any,
	degats: { { auteur: any, montant: number } },
	lenteur: number, -- 0 : vitesse normale ; 1 : immobile
}

local Statuts = {}

function Statuts.new(): Board
	return {}
end

-- Renvoie l'identifiant du statut posé, ou nil. `key` : identité stable du monstre.
function Statuts.frapper(board: Board, key: any, cible: any, coup: Coup): string?
	local id = Balance.statuses.categories[coup.category]
	local base = coup.coup
	if not coup.finisher or not id or base ~= base or base <= 0 or base == math.huge then
		return nil
	end
	local entry: Entree = board[key] :: any or { cible = cible, container = StatusEffects.new() }
	local source = { auteur = coup.auteur, vie = base * Balance.statuses.referenceHits }
	local ok = entry.container:apply(id, source, coup.now, { boss = coup.boss })
	if not ok then
		return nil
	end
	entry.cible = cible
	board[key] = entry
	return id
end

-- Fait avancer tous les statuts et oublie les monstres morts ou sans statut.
function Statuts.avancer(board: Board, now: number, vivant: (cible: any) -> boolean): { Etat }
	local states: { Etat } = {}
	for key, entry in board do
		if not vivant(entry.cible) then
			board[key] = nil
			continue
		end
		local state: Etat = { cible = entry.cible, degats = {}, lenteur = 0 }
		for _, event in entry.container:tick(now) do
			if event.kind == "degats" then
				table.insert(state.degats, {
					auteur = event.source.auteur,
					montant = event.fraction * event.source.vie + event.flat,
				})
			end
		end
		state.lenteur = 1 - math.clamp(entry.container:modifiers(now).speedMul, 0, 1)
		table.insert(states, state)
		if #entry.container.items == 0 then
			board[key] = nil
		end
	end
	return states
end

-- Écrit le ralentissement dans les effets que les monstres lisent déjà (une seule entrée « statut »).
-- Immobilisation complète : gel (`freeze`), qui arrête aussi les attaques et fige l'animation.
function Statuts.ralentir(effects: { any }, lenteur: number, now: number, duree: number)
	local index = #effects + 1
	for i, active in effects do
		if active.skillId == "statut" then
			index = i
		end
	end
	effects[index] = {
		type = if lenteur >= 1 then "freeze" else "slow",
		skillId = "statut",
		magnitude = lenteur,
		expiresAt = now + duree,
		amount = 0,
		interval = 0,
		nextTickAt = 0,
	}
end

return Statuts
