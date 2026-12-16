--!strict
-- Enchaînement du combo, identique chez le client (prédiction) et le serveur (validation).

export type Step = { duration: number }

export type Machine = {
	index: number,
	startedAt: number,
	endsAt: number,
	opensAt: number,
}

local ComboMachine = {}

function ComboMachine.new(): Machine
	return { index = 0, startedAt = -math.huge, endsAt = -math.huge, opensAt = -math.huge }
end

-- Coup qui démarrerait à `now`, ou nil si le coup en cours ne peut pas encore être annulé.
function ComboMachine.peek(
	machine: Machine,
	steps: { Step },
	now: number,
	resetAfter: number,
	tolerance: number
): number?
	if machine.index == 0 or now > machine.endsAt + resetAfter + tolerance then
		return 1
	end
	if now < machine.opensAt - tolerance then
		return nil
	end
	return machine.index % #steps + 1
end

function ComboMachine.commit(
	machine: Machine,
	steps: { Step },
	index: number,
	now: number,
	speed: number,
	cancelAt: number
)
	local duration = steps[index].duration / speed
	machine.index = index
	machine.startedAt = now
	machine.endsAt = now + duration
	machine.opensAt = now + duration * cancelAt
end

function ComboMachine.reset(machine: Machine)
	machine.index = 0
	machine.startedAt, machine.endsAt, machine.opensAt = -math.huge, -math.huge, -math.huge
end

return ComboMachine
