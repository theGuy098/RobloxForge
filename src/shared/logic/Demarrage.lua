--!strict
-- Démarrage protégé des modules, commun au serveur et au client. Un module absent, en erreur ou qui attend sans fin
-- n'empêche jamais les autres de démarrer ; l'erreur est journalisée avec son nom. Logique pure : le fil et le
-- journal sont fournis par l'appelant.

export type State = "en_cours" | "demarre" | "erreur"

export type Options = {
	-- Lance une fonction dans son propre fil (task.spawn) ; par défaut, appel direct (tests).
	spawn: ((run: () -> ()) -> ())?,
	-- Reçoit chaque message d'erreur (warn).
	log: (message: string) -> (),
}

export type Launcher = {
	-- Modules chargés, par nom : sert aux appels croisés (pushInitial, forget).
	modules: { [string]: any },
	states: { [string]: State },
	errors: { [string]: string },
	-- Charge puis démarre un module. `load` renvoie le module, qui doit avoir une fonction `start`.
	run: (name: string, load: () -> any) -> (),
	-- Noms des modules dans cet état, triés.
	named: (state: State) -> { string },
	-- Appelle `functionName` sur chaque module chargé qui l'expose, chacun protégé.
	each: (functionName: string, ...any) -> (),
}

local Demarrage = {}

local function call(run: () -> ())
	run()
end

function Demarrage.new(options: Options): Launcher
	local spawn = options.spawn or call
	local modules: { [string]: any } = {}
	local states: { [string]: State } = {}
	local errors: { [string]: string } = {}
	-- Ordre de démarrage, gardé pour les appels groupés.
	local order: { string } = {}

	local function fail(name: string, message: string)
		states[name] = "erreur"
		errors[name] = message
		options.log(name .. " : " .. message)
	end

	local function run(name: string, load: () -> any)
		if states[name] ~= nil then
			-- Deux démarrages poseraient deux fois les mêmes abonnements.
			options.log(name .. " : déjà lancé, second démarrage ignoré")
			return
		end
		states[name] = "en_cours"
		table.insert(order, name)
		spawn(function()
			local ok, result = pcall(function(): any
				local module = load()
				assert(
					type(module) == "table" and type(module.start) == "function",
					"module sans fonction start"
				)
				modules[name] = module
				module.start()
				return nil
			end)
			if ok then
				states[name] = "demarre"
			else
				fail(name, tostring(result))
			end
		end)
	end

	local function named(state: State): { string }
		local list = {}
		for name, current in states do
			if current == state then
				table.insert(list, name)
			end
		end
		table.sort(list)
		return list
	end

	local function each(functionName: string, ...: any)
		for _, name in order do
			local module = modules[name]
			local callback = if module ~= nil then module[functionName] else nil
			if type(callback) == "function" then
				local ok, message = pcall(callback, ...)
				if not ok then
					options.log(name .. "." .. functionName .. " : " .. tostring(message))
				end
			end
		end
	end

	return {
		modules = modules,
		states = states,
		errors = errors,
		run = run,
		named = named,
		each = each,
	}
end

-- Ensemble pour tester vite l'appartenance d'un nom à une liste de profil.
function Demarrage.set(list: { string }): { [string]: boolean }
	local set: { [string]: boolean } = {}
	for _, name in list do
		set[name] = true
	end
	return set
end

return Demarrage
