--!strict
-- Registre des touches remappées côté client. Les autres contrôleurs et écrans demandent la touche d'une
-- action par son identifiant (KeyBindController.keyFor("combatSkill1")) au lieu d'un Enum.KeyCode en dur.
-- Aucun fichier existant ne l'utilise encore : voir docs/touches_integration.md pour le branchement.
--
-- Persistance : une touche modifiée est écrite en attribut du joueur local, « Touche_<identifiant> ». Une
-- touche par défaut n'a pas d'attribut. Ces attributs sont en session seulement ; la sauvegarde serveur
-- n'est pas branchée. Les attributs sont relus et validés par KeyBindings.sanitize à chaque changement,
-- donc une valeur étrangère écrite par un autre script ne peut pas casser le registre.
--
-- Démarrage : optionnel (ServerConfig.features.keyBindings, désactivé). Sans démarrage, le registre
-- renvoie les touches par défaut, comme avant le remappage.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local KeyBindings = require(Shared.logic.KeyBindings)
local Strings = require(Shared.data.Strings)

-- Préfixe des attributs du joueur, identique à celui de SettingsPage (« Touche_<action> »).
local ATTRIBUTE_PREFIX = "Touche_"

export type Bindings = KeyBindings.Bindings
export type Plan = KeyBindings.Plan

local KeyBindController = {}

local localPlayer = Players.LocalPlayer
local started = false
-- État courant ; les défauts tant que start() n'a pas relu les attributs du joueur.
local current: Bindings = KeyBindings.defaults()
local listeners: { (Bindings) -> () } = {}

local function attributeOf(action: string): string
	return ATTRIBUTE_PREFIX .. action
end

-- Lit les attributs du joueur et renvoie l'état validé. Sans joueur local, les défauts.
local function readFromPlayer(): Bindings
	if localPlayer == nil then
		return KeyBindings.defaults()
	end
	local raw: { [string]: any } = {}
	for _, action in KeyBindings.actions() do
		raw[action] = localPlayer:GetAttribute(attributeOf(action))
	end
	return KeyBindings.sanitize(raw)
end

-- Vrai si les deux états donnent la même touche à chaque action remappable.
local function sameBindings(a: Bindings, b: Bindings): boolean
	for _, action in KeyBindings.actions() do
		if a[action] ~= b[action] then
			return false
		end
	end
	return true
end

local function notify()
	local snapshot = table.clone(current)
	for _, listener in listeners do
		task.spawn(listener, table.clone(snapshot))
	end
end

-- Écrit dans les attributs seulement les actions dont la touche diffère de la valeur par défaut.
-- Un attribut déjà identique n'est pas réécrit, ce qui évite les allers-retours inutiles.
local function writeToPlayer(bindings: Bindings)
	if localPlayer == nil then
		return
	end
	local defaults = KeyBindings.defaults()
	for _, action in KeyBindings.actions() do
		local key = bindings[action]
		local wanted: string? = if key ~= defaults[action] then key else nil
		local attribute = attributeOf(action)
		if localPlayer:GetAttribute(attribute) ~= wanted then
			localPlayer:SetAttribute(attribute, wanted)
		end
	end
end

-- Touche (nom d'Enum.KeyCode) de l'action, ou nil si l'action n'est pas remappable.
function KeyBindController.keyFor(action: string): string?
	return KeyBindings.keyOf(current, action)
end

-- Enum.KeyCode de l'action. Un nom inconnu d'Enum.KeyCode donne nil au lieu d'une erreur.
function KeyBindController.keyCodeFor(action: string): EnumItem?
	local name = KeyBindController.keyFor(action)
	if name == nil then
		return nil
	end
	local ok, keyCode = pcall(function()
		return (Enum.KeyCode :: any)[name]
	end)
	if ok and typeof(keyCode) == "EnumItem" then
		return keyCode
	end
	return nil
end

function KeyBindController.bindings(): Bindings
	return table.clone(current)
end

-- Libellé de l'action : clé de Strings si elle existe, sinon le libellé français de repli.
function KeyBindController.labelOf(action: string): string?
	local spec = KeyBindings.spec(action)
	if spec == nil then
		return nil
	end
	local key = spec.labelKey :: string
	if Strings.has(key) then
		return Strings.get(key)
	end
	return spec.labelFr :: string
end

-- Affecte une touche. Un conflit reste sans effet, sauf si `allowSwap` est vrai (échange accepté).
-- L'état n'est modifié et sauvegardé que si l'affectation a réussi.
function KeyBindController.assign(action: string, key: string, allowSwap: boolean?): Plan
	local plan = KeyBindings.assign(current, action, key, allowSwap)
	if plan.status == "applied" or plan.status == "swapped" then
		current = plan.bindings
		writeToPlayer(current)
		notify()
	end
	return plan
end

-- Remet une action, ou toutes les actions, à leurs touches par défaut.
function KeyBindController.reset(action: string?): Plan
	local plan = KeyBindings.reset(current, action)
	if plan.status == "applied" or plan.status == "swapped" then
		current = plan.bindings
		writeToPlayer(current)
		notify()
	end
	return plan
end

-- Écoute les changements (remappage, réinitialisation, attributs modifiés ailleurs).
function KeyBindController.onChange(listener: (Bindings) -> ())
	table.insert(listeners, listener)
end

-- Relit les attributs et écoute leurs changements. Idempotent. À appeler seulement quand le drapeau
-- keyBindings est activé : tant que ce n'est pas le cas, le registre reste sur les touches par défaut.
function KeyBindController.start()
	if started or localPlayer == nil then
		return
	end
	started = true
	current = readFromPlayer()
	for _, action in KeyBindings.actions() do
		-- Un attribut illisible ou une erreur de signal ne doit pas bloquer les autres actions.
		local ok, err = pcall(function()
			localPlayer:GetAttributeChangedSignal(attributeOf(action)):Connect(function()
				-- Une écriture faite par ce module donne le même état : aucune notification en double.
				local updated = readFromPlayer()
				if not sameBindings(updated, current) then
					current = updated
					notify()
				end
			end)
		end)
		if not ok then
			warn(
				"[RobloxForge] KeyBindController : écoute de « "
					.. action
					.. " » impossible : "
					.. tostring(err)
			)
		end
	end
end

return KeyBindController
