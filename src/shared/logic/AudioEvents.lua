--!strict
-- Résolution d'un événement sonore nommé (logique pure) : fichier synthétisé si envoyé, sinon repli.

local Shared = if game ~= nil
	then game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	else nil
local Data = (require :: any)(
	if Shared then Shared.data.AudioEventsData else "../data/AudioEventsData"
)
local AudioAssets = (require :: any)(
	if Shared then Shared.data.AudioAssets else "../data/AudioAssets"
)

export type Resolved = {
	-- "file" : fichier envoyé ; "fallback" : son officiel SfxData ; "native" : joué par le moteur ; "none" : inconnu.
	kind: string,
	file: string?,
	sound: string?,
	pitch: number?,
	volume: number,
	cooldown: number,
	group: string,
}

local AudioEvents = {}

function AudioEvents.names(): { string }
	local out = {}
	for name in Data.events do
		table.insert(out, name)
	end
	table.sort(out)
	return out
end

-- Hauteur et volume propres à une espèce ; nil : pas de voix pour elle.
function AudioEvents.bete(species: any): { pitch: number, volume: number, repli: string? }?
	return if type(species) == "string" then Data.betes[species] else nil
end

-- Sons d'un combat de monstre quand sa voix remplace le bruit qui la doublerait.
function AudioEvents.withoutSound(cue: { any }, sound: string): { any }
	local out = {}
	for _, part in cue do
		if part.sound ~= sound then
			table.insert(out, part)
		end
	end
	return out
end

-- `roll` : nombre entre 0 et 1 (choix de la variante). Un nom inconnu donne kind = "none", jamais d'erreur.
function AudioEvents.resolve(name: string, roll: number): Resolved
	local event = Data.events[name]
	if event == nil then
		return { kind = "none", volume = 0, cooldown = 0, group = "effects" }
	end
	local files = event.files
	if files and #files > 0 then
		local file = files[math.min(#files, math.floor(roll * #files) + 1)]
		if AudioAssets.asset(file) ~= nil then
			return {
				kind = "file",
				file = file,
				volume = event.volume,
				cooldown = event.cooldown,
				group = event.group,
			}
		end
	end
	if event.fallback then
		return {
			kind = "fallback",
			sound = event.fallback.sound,
			pitch = event.fallback.pitch,
			volume = event.fallback.volume,
			cooldown = event.cooldown,
			group = event.group,
		}
	end
	return { kind = "native", volume = event.volume, cooldown = event.cooldown, group = event.group }
end

---------------------------------------------------------------------------------------------------
-- Quel événement jouer pour ce que le serveur annonce (drapeau sonsActions). Pur : `memory` est une table
-- vide gardée par l'appelant, elle retient le dernier état du sac.

local GATHER: { [string]: string } = {
	minerai = "recolte.miner",
	arbre = "recolte.couper",
	berge = "recolte.couper",
}

local FISHING: { [string]: string } = {
	attente = "recolte.lancer_ligne",
	touche = "recolte.touche",
	prise = "recolte.prise",
	casse = "recolte.casse",
	echappe = "ui.refus",
	echappee = "ui.refus",
	trop_tot = "ui.refus",
}

-- Invite « appuyer pour » : le genre du gisement, sinon un simple appui.
function AudioEvents.prompt(gatherKind: any): string
	if type(gatherKind) ~= "string" then
		return "ui.interagir"
	end
	return GATHER[gatherKind] or "recolte.cueillir"
end

-- "cuisine_couper" -> "cuisine.couper", "repas_poser_plat" -> "repas.poser_plat".
function AudioEvents.cooking(name: any): string?
	if type(name) ~= "string" then
		return nil
	end
	local family, rest = string.match(name, "^(%a+)_(.+)$")
	return if family then `{family}.{rest}` else nil
end

-- Somme d'un stock, que ce soit { id = nombre } ou une liste { {count = nombre} }.
local function total(stock: any): number
	local sum = 0
	if type(stock) == "table" then
		for _, value in stock do
			if type(value) == "number" then
				sum += value
			elseif type(value) == "table" then
				sum += tonumber(value.count) or 1
			end
		end
	end
	return sum
end

local function worn(snapshot: any): string
	local out = { tostring(snapshot.equippedWeaponId) }
	for slot, id in snapshot.equipment or {} do
		table.insert(out, `{slot}={id}`)
	end
	table.sort(out)
	return table.concat(out, ";")
end

local function forge(snapshot: any, memory: any): string?
	local now = {
		items = total(snapshot.items),
		materials = total(snapshot.materials),
		ecus = tonumber(snapshot.ecus) or 0,
		worn = worn(snapshot),
	}
	local before = memory.forge
	memory.forge = now
	if before == nil then
		return nil
	end
	if now.worn ~= before.worn then
		return "equip.objet"
	elseif now.materials < before.materials then
		-- Matière consommée : un objet de plus = pièce finie, sinon un travail (amélioration, essai raté).
		return if now.items > before.items then "forge.fini" else "forge.marteau"
	elseif now.items > before.items and now.ecus < before.ecus then
		return "ui.achat"
	end
	return nil
end

local function crafting(snapshot: any, memory: any): string?
	local now = {
		consumables = total(snapshot.consumables),
		materials = total(snapshot.materials),
		ecus = tonumber(snapshot.ecus) or 0,
	}
	local before = memory.crafting
	memory.crafting = now
	if before == nil then
		return nil
	end
	if now.consumables > before.consumables then
		if now.ecus < before.ecus then
			return "ui.achat"
		end
		return "artisanat.fait"
	elseif now.consumables < before.consumables then
		return "objet.boire"
	end
	return nil
end

-- `remote` : nom de l'événement du serveur. nil : rien à jouer.
function AudioEvents.reaction(remote: string, payload: any, memory: any): string?
	if type(payload) ~= "table" then
		return nil
	end
	if remote == "DeathState" then
		return "joueur.mort"
	elseif remote == "LootReceived" then
		-- Les écus ont déjà leur son (SfxController suit le solde).
		local any = total(payload.materials) + total(payload.equipment)
		return if any > 0 then "butin.objet" else nil
	elseif remote == "AchievementUnlocked" then
		return "ui.succes"
	elseif remote == "ChestOpened" then
		return "coffre.ouvrir"
	elseif remote == "PlayFinisher" then
		return "combat.finisher"
	elseif remote == "DialogueNode" then
		-- Une réplique affichée ; un refus ou une fin de conversation reste muet.
		local shown = payload.ok == true
			and payload.ended ~= true
			and type(payload.text) == "string"
		return if shown then "dialogue.replique" else nil
	elseif remote == "PecheEtat" then
		-- Le combat se répète à chaque image du serveur : seul un changement de phase sonne.
		local changed = payload.phase ~= memory.fishing
		memory.fishing = payload.phase
		return if changed then FISHING[payload.phase] else nil
	elseif remote == "CuisineSon" then
		return AudioEvents.cooking(payload.name)
	elseif remote == "DungeonNotice" then
		-- "donjon_sabot" -> "donjon.sabot" ; une annonce sans son reste muette.
		return AudioEvents.cooking(payload.sound)
	elseif remote == "ForgeChanged" then
		return forge(payload, memory)
	elseif remote == "CraftingChanged" then
		return crafting(payload, memory)
	end
	return nil
end

return AudioEvents
