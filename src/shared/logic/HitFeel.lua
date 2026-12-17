--!strict
-- « Game feel » des coups, en fonctions pures : classer un coup, produire son profil, calculer le
-- tremblement et le recul à un instant donné, et fusionner les coups rapprochés sans cumul
-- dangereux. Aucun appel Roblox : le contrôleur client applique les valeurs renvoyées.
--
-- Unités : tremblement et recul en studs, roulis en degrés, temps en secondes, horloge injectée
-- (`now`), donc tout est déterministe et testable sous Lune.

local HitFeelData = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.HitFeelData else "../data/HitFeelData"
)

export type Shake = {
	amplitude: number,
	roll: number,
	duration: number,
	frequency: number,
}

export type Flash = {
	color: { number },
	duration: number,
}

export type Profile = {
	category: string,
	sound: string?,
	pitch: number,
	volume: number,
	hitStop: number,
	shake: Shake,
	flash: Flash,
	recoil: number,
}

-- Un coup encore « actif » : quand il a commencé, jusqu'à quand il pèse, et l'arrêt accordé.
export type Entry = {
	startedAt: number,
	expiresAt: number,
	hitStop: number,
	profile: Profile,
}

local HitFeel = {}

local TAU = 2 * math.pi
-- Plafonds globaux : on ne cumule jamais plus que ça, quel que soit le nombre de coups.
local MAX_SHAKE = 0.6 -- studs
local MAX_ROLL = 3 -- degrés
local MAX_RECOIL = 0.6 -- studs
-- Arrêt sur image : une seule fenêtre glissante, avec un total maximum sur cette fenêtre.
local HIT_WINDOW = 0.5 -- s
local HIT_STOP_MAX = 0.15 -- s cumulés sur HIT_WINDOW
local HIT_STOP_CEILING = 0.12 -- s, plafond d'un seul coup (voir HitFeelData)
-- Durée du recul visuel, court et sec.
local RECOIL_SECONDS = 0.15

local function isNumber(value: any): boolean
	return type(value) == "number" and value == value
end

local function clampNumber(value: number, low: number, high: number): number
	return math.max(low, math.min(high, value))
end

-- Bruit déterministe borné dans [-1, 1] : deux sinusoïdes à rapports irrationnels, décalées par
-- `seed` pour que x, y et le roulis ne bougent pas en bloc.
local function wobble(phase: number, seed: number): number
	return math.sin(TAU * phase + seed) * 0.7 + math.sin(TAU * 2.3 * phase + seed * 1.9) * 0.3
end

-- Classe un coup. L'ordre compte : un coup mortel l'emporte sur tout, puis ce qui subit le joueur
-- (son propre ressenti reste lisible), puis la parade, puis le critique, et enfin la taille du coup
-- rapportée aux points de vie maximum de la cible.
function HitFeel.classify(
	damage: number,
	maxHp: number,
	isCrit: boolean,
	killed: boolean,
	blocked: boolean,
	isPlayerHurt: boolean
): string
	if killed then
		return "killed"
	end
	if isPlayerHurt then
		return "hurt"
	end
	if blocked then
		return "blocked"
	end
	if isCrit then
		return "critical"
	end
	-- Dégâts absents, négatifs ou invalides : coup considéré comme nul, donc léger.
	local amount = if isNumber(damage) and damage > 0 then damage else 0
	-- Sans points de vie maximum fiables, on ne peut pas juger la taille : on reste léger.
	local ratio = if isNumber(maxHp) and maxHp > 0 then amount / maxHp else 0
	if ratio >= HitFeelData.thresholds.heavy then
		return "heavy"
	end
	if ratio >= HitFeelData.thresholds.medium then
		return "medium"
	end
	return "light"
end

-- Profil complet d'un coup : catégorie + variante de matière. Renvoie toujours une copie, pour
-- qu'un appelant ne modifie jamais les données partagées. Avec `reducedMotion`, le tremblement, le
-- roulis, l'arrêt sur image et le recul sont coupés ; le flash et le son restent (accessibilité).
function HitFeel.profile(category: any, targetMaterial: any, reducedMotion: boolean?): Profile
	-- Catégorie ou matière inconnues : on retombe sur les valeurs par défaut, sans erreur.
	local name = if type(category) == "string" and HitFeelData.categories[category] ~= nil
		then category
		else HitFeelData.defaultCategory
	local data = HitFeelData.categories[name]
	local materialName = if type(targetMaterial) == "string"
			and HitFeelData.materials[targetMaterial] ~= nil
		then targetMaterial
		else HitFeelData.defaultMaterial
	local material = HitFeelData.materials[materialName]
	local still = reducedMotion == true
	local shake = data.shake
	local sound = data.sound
	if data.materialSounds and material.sound ~= nil then
		sound = material.sound
	end
	return {
		category = name,
		sound = sound,
		pitch = data.impact.pitch * material.pitch,
		volume = data.impact.volume,
		hitStop = if still then 0 else clampNumber(data.hitStop, 0, HIT_STOP_CEILING),
		shake = {
			amplitude = if still then 0 else shake.amplitude,
			roll = if still then 0 else shake.roll,
			duration = shake.duration,
			frequency = shake.frequency,
		},
		flash = { color = table.clone(data.flash.color), duration = data.flash.duration },
		recoil = if still then 0 else data.recoil,
	}
end

-- Décalage de caméra à `t` secondes après le coup : (x, y) en studs, roulis en degrés. Enveloppe
-- quadratique qui s'amortit jusqu'à zéro à la durée ; nulle avant 0 et à partir de la durée.
function HitFeel.shake(profile: Profile, t: number): (number, number, number)
	local shake = profile.shake
	if not isNumber(t) or t < 0 or not (shake.duration > 0) or t >= shake.duration then
		return 0, 0, 0
	end
	if not (shake.amplitude > 0) and not (shake.roll > 0) then
		return 0, 0, 0
	end
	local amplitude = math.min(shake.amplitude, MAX_SHAKE)
	local roll = math.min(shake.roll, MAX_ROLL)
	local frequency = if shake.frequency > 0 then shake.frequency else 0
	local progress = t / shake.duration
	local envelope = (1 - progress) * (1 - progress)
	local phase = t * frequency
	return amplitude * envelope * wobble(phase, 0),
		amplitude * envelope * wobble(phase, 1.7),
		roll * envelope * wobble(phase, 3.1)
end

-- Recul visuel à `t` secondes du coup, en studs : fort au départ, nul après RECOIL_SECONDS.
function HitFeel.recoil(profile: Profile, t: number): number
	if not isNumber(t) or t < 0 or t >= RECOIL_SECONDS or not (profile.recoil > 0) then
		return 0
	end
	local progress = t / RECOIL_SECONDS
	return profile.recoil * (1 - progress) * (1 - progress)
end

-- Ajoute un coup à la liste des coups actifs, sans cumul dangereux.
-- Renvoie la nouvelle liste (les anciens coups expirés sont retirés, la liste d'entrée n'est pas
-- modifiée) et l'arrêt sur image réellement accordé : le total des arrêts accordés sur HIT_WINDOW
-- ne dépasse jamais HIT_STOP_MAX, même si de nombreux coups tombent en rafale.
function HitFeel.stack(active: { Entry }, profile: Profile, now: number): ({ Entry }, number)
	local kept: { Entry } = {}
	local spent = 0
	for _, entry in active do
		if entry.expiresAt > now then
			table.insert(kept, entry)
		end
		if now - entry.startedAt < HIT_WINDOW then
			spent += entry.hitStop
		end
	end
	local wanted =
		clampNumber(if isNumber(profile.hitStop) then profile.hitStop else 0, 0, HIT_STOP_CEILING)
	local granted = math.max(0, math.min(wanted, HIT_STOP_MAX - spent))
	table.insert(kept, {
		startedAt = now,
		expiresAt = now + math.max(HIT_WINDOW, profile.shake.duration, RECOIL_SECONDS),
		hitStop = granted,
		profile = profile,
	})
	return kept, granted
end

-- Somme des effets encore actifs à `now`, plafonnée : tremblement de 0,6 stud au plus, roulis de
-- 3° au plus, recul de 0,6 stud au plus. Renvoie x, y, roulis (degrés), recul (studs).
function HitFeel.combine(entries: { Entry }, now: number): (number, number, number, number)
	local x, y, roll, recoil = 0, 0, 0, 0
	for _, entry in entries do
		local t = now - entry.startedAt
		local dx, dy, dr = HitFeel.shake(entry.profile, t)
		x += dx
		y += dy
		roll += dr
		recoil += HitFeel.recoil(entry.profile, t)
	end
	local magnitude = math.sqrt(x * x + y * y)
	if magnitude > MAX_SHAKE then
		local scale = MAX_SHAKE / magnitude
		x *= scale
		y *= scale
	end
	return x, y, clampNumber(roll, -MAX_ROLL, MAX_ROLL), clampNumber(recoil, 0, MAX_RECOIL)
end

HitFeel.MAX_SHAKE = MAX_SHAKE
HitFeel.MAX_ROLL = MAX_ROLL
HitFeel.HIT_WINDOW = HIT_WINDOW
HitFeel.HIT_STOP_MAX = HIT_STOP_MAX

return HitFeel
