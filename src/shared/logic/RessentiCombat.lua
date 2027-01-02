--!strict
-- Ressenti de combat (drapeau `ressentiCombat`), partie pure : ce qu'on voit, entend et sent dans la main quand un
-- coup compte. Aucun dégât n'est lu ni changé ici : seulement l'écran, la secousse, l'arrêt d'image, le son et la
-- vibration, selon les réglages de confort.

export type Plan = {
	flash: { color: { number }, alpha: number, duration: number }?,
	shake: { strength: number, duration: number }?,
	freeze: number,
	sound: string?, -- clé de SfxData.combat, seulement si le jeu n'en joue pas déjà un
	vibration: { strength: number, duration: number }?,
}

export type Comfort = {
	reducedMotion: boolean,
	shake: boolean,
	flash: boolean,
	vibration: boolean,
}

local RessentiCombat = {}

-- Perte de vie (part du maximum) sous laquelle un dégât ne se signale pas.
RessentiCombat.HURT_MIN = 0.03
-- Perte à partir de laquelle le dégât reçu est au plus fort.
RessentiCombat.HURT_FULL = 0.3

-- `shake` absent : CombatController secoue déjà (critique, parade) ; on n'ajoute pas une deuxième secousse.
RessentiCombat.moments = {
	parfait = {
		color = { 255, 200, 80 },
		alpha = 0.3,
		flash = 0.18,
		freeze = 0.07,
		vibration = 0.6,
		buzz = 0.08,
		cooldown = 0.5,
	},
	parade = {
		color = { 170, 215, 255 },
		alpha = 0.4,
		flash = 0.22,
		freeze = 0.1,
		vibration = 0.7,
		buzz = 0.1,
		cooldown = 0.3,
	},
	esquive = {
		color = { 120, 240, 220 },
		alpha = 0.25,
		flash = 0.25,
		freeze = 0,
		vibration = 0.4,
		buzz = 0.06,
		sound = "vent",
		cooldown = 0.6,
	},
	final = {
		color = { 255, 235, 200 },
		alpha = 0.35,
		flash = 0.3,
		freeze = 0.12,
		vibration = 1,
		buzz = 0.18,
		shake = 0.45,
		shakeSeconds = 0.25,
		sound = "quake",
		cooldown = 0.5,
	},
	subi = {
		color = { 220, 30, 30 },
		alpha = 0.55,
		flash = 0.35,
		freeze = 0,
		vibration = 0.9,
		buzz = 0.15,
		shake = 0.4,
		shakeSeconds = 0.2,
		sound = "pierre",
		cooldown = 0.35,
	},
} :: { [string]: any }

-- Force d'un dégât reçu (0,4 à 1), ou nil s'il est trop petit pour être signalé.
function RessentiCombat.hurtStrength(before: number, now: number, maximum: number): number?
	if maximum <= 0 or now >= before then
		return nil
	end
	local lost = (before - now) / maximum
	if lost < RessentiCombat.HURT_MIN then
		return nil
	end
	return 0.4 + 0.6 * math.min(1, lost / RessentiCombat.HURT_FULL)
end

-- Moment d'un lot de coups envoyé par le serveur : un monstre abattu passe devant un coup parfait.
function RessentiCombat.fromHits(event: any, userId: number): string?
	if type(event) ~= "table" or event.user ~= userId or type(event.hits) ~= "table" then
		return nil
	end
	local perfect = false
	for _, hit in event.hits do
		if hit.killed == true then
			return "final"
		end
		perfect = perfect or hit.critical == true
	end
	return if perfect then "parfait" else nil
end

-- `strength` : 1 par défaut (voir hurtStrength). Confort : « réduire les mouvements » ôte secousse et arrêt
-- d'image et adoucit l'éclat ; chaque effet se coupe aussi à part.
function RessentiCombat.plan(kind: string, comfort: Comfort, strength: number?): Plan?
	local data = RessentiCombat.moments[kind]
	if data == nil then
		return nil
	end
	local power = math.clamp(strength or 1, 0, 1)
	local still = comfort.reducedMotion
	local plan: Plan = { freeze = if still then 0 else data.freeze, sound = data.sound }
	if comfort.flash then
		plan.flash = {
			color = data.color,
			alpha = data.alpha * power * (if still then 0.5 else 1),
			duration = data.flash,
		}
	end
	if comfort.shake and not still and data.shake then
		plan.shake = { strength = data.shake * power, duration = data.shakeSeconds }
	end
	if comfort.vibration then
		plan.vibration = { strength = data.vibration * power, duration = data.buzz }
	end
	return plan
end

return RessentiCombat
