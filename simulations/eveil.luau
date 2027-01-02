-- Éveil au niveau 100 : combat avant / après, avec les vraies formules (logic/BalanceSim). Aucun hasard.
-- Usage : lune run simulations/eveil   (simulations/params.json est seulement lu)
local fs = require("@lune/fs")
local serde = require("@lune/serde")

local BalanceSim = require("../src/shared/logic/BalanceSim")
local Data = require("../src/shared/data/EveilData")

local params = serde.decode("json", fs.readFile("simulations/params.json"))
local LEVELS = { 100, 130, 200 }
local CLASSES = { "epeiste", "hacheur", "lancier", "assassin", "archer" }

local function gain(a: number, b: number): string
	return string.format("%+.1f %%", (b / a - 1) * 100)
end

print(
	"niveau classe    | TTK normal s (ardent) | TTK boss s (ardent) | mort boss s (gardien) | rapport boss avant / gardien"
)
for _, level in LEVELS do
	for _, class in CLASSES do
		local e = BalanceSim.evaluate(level, class)
		local dmg = 1 + Data.voies[1].degats
		local taken = 1 - Data.voies[2].garde
		local hit = BalanceSim.attackFraction(e.boss.monster, level)
		local die = math.ceil(1 / hit) * BalanceSim.ATTACK_INTERVAL
		local guarded = math.ceil(1 / (hit * taken)) * BalanceSim.ATTACK_INTERVAL
		print(
			string.format(
				"%6d %-9s | %5.1f -> %5.1f          | %6.1f -> %6.1f     | %5.1f -> %5.1f          | %.2f / %.2f",
				level,
				class,
				e.normal.ttk.realistic,
				e.normal.ttk.realistic / dmg,
				e.boss.ttk.realistic,
				e.boss.ttk.realistic / dmg,
				die,
				guarded,
				die / e.boss.ttk.realistic,
				guarded / e.boss.ttk.realistic
			)
		)
		assert(e.normal.ttk.realistic / dmg >= BalanceSim.MIN_TTK, "monstre normal tué trop vite")
		assert(
			guarded / e.boss.ttk.realistic <= BalanceSim.BOSS_SAFETY_RATIO
				or die / e.boss.ttk.realistic > BalanceSim.BOSS_SAFETY_RATIO,
			"boss rendu inoffensif par l'éveil"
		)
	end
end

print("\nPour comparer, un niveau de plus (dégâts) :")
for _, level in LEVELS do
	local a = BalanceSim.playerProfile(level, "epeiste")
	local b = BalanceSim.playerProfile(level + 1, "epeiste")
	print(`  niveau {level} : {gain(a.dps, b.dps)}`)
end

-- Temps des épreuves, au rythme de params.json (monstres par minute) ; un donjon vaut 20 minutes (visée des réglages).
local perMinute = params.xp.monstres_par_minute
print("\nTemps d'épreuve (seul, donjons de 20 min) :")
for _, trial in Data.trials do
	local minutes = trial.kills / perMinute + trial.clears * 20
	print(`  {trial.id} : {math.floor(minutes)} min (donjons seuls : {trial.clears * 20} min)`)
end
