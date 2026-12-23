--!nocheck
-- Croise les remotes cités par le client (RemoteClient.listen / fire / invoke) avec ceux que déclare
-- shared/data/RemoteDefinitions, et ceux que le serveur traite (RemoteService.on) ou envoie (RemoteService.push).
-- Un nom absent de la déclaration fait attendre le client jusqu'à 60 s (RemoteClient.find) : c'est ce que ce test évite.
-- Limites : seuls les noms écrits en littéral sont vus ; un remote traité ou envoyé par un nom calculé doit figurer
-- dans DYNAMIC_SERVER_NAMES avec sa raison.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Validators = Loader.load("logic", "Validators")
local RemoteDefinitions = Loader.load("data", "RemoteDefinitions")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")

local definitions =
	RemoteDefinitions.build(Validators, PlayerDefaults.statNames, PlayerDefaults.classIds)

-- Remotes dont le nom côté serveur n'est pas un littéral à l'endroit de l'appel (liste à justifier une par une).
local DYNAMIC_SERVER_NAMES: { [string]: string } = {}

-- Remotes déclarés seulement quand leur fonction est active (le module data/remotes/<Fonction>.lua renvoie une liste
-- vide sinon) : leur gestionnaire serveur existe sans déclaration tant que le drapeau est coupé.
local FEATURE_GATED_HANDLERS: { [string]: string } = {
	AdminCommand = "features.admin et AdminConfig.adminUserIds (data/remotes/Admin.lua)",
}

-- Valeur maximale tolérée pour la capacité d'une cadence : au-delà, le seau ne limite plus rien.
local MAX_RATE_CAPACITY = 200

local function definitionNamed(name: string): any?
	for _, definition in definitions do
		if definition.name == name then
			return definition
		end
	end
	return nil
end

-- Lit tous les .lua d'un dossier (Lune seulement) et renvoie le texte concaténé.
local function readTree(root: string): string
	local fs = (require :: any)("@lune/fs")
	local parts = {}
	local function walk(dir: string)
		for _, name in fs.readDir(dir) do
			local path = dir .. "/" .. name
			if fs.isDir(path) then
				walk(path)
			elseif name:match("%.lua$") then
				table.insert(parts, fs.readFile(path))
			end
		end
	end
	walk(root)
	return table.concat(parts, "\n")
end

-- Noms littéraux trouvés par un motif à une capture (ou deux : verbe puis nom).
local function collect(source: string, pattern: string): { [string]: { [string]: boolean } }
	local found: { [string]: { [string]: boolean } } = {}
	for first, second in source:gmatch(pattern) do
		local verb, name = first, second
		if second == nil or second == "" then
			verb, name = "", first
		end
		found[name] = found[name] or {}
		found[name][verb] = true
	end
	return found
end

return function()
	if game ~= nil then
		return
	end
	local clientSource = readTree("src/client")
	local serverSource = readTree("src/server")
	local used = collect(clientSource, 'RemoteClient%.(%a+)%(%s*"([%w_]+)"')
	local handled = collect(serverSource, 'RemoteService%.(on)%(%s*"([%w_]+)"')
	-- Accepte RemoteService.push(joueur, "Nom", ...) et pcall(RemoteService.push, joueur, "Nom", ...).
	local pushed = collect(serverSource, 'RemoteService%.push[%(,]%s*[%w_.]+,%s*"([%w_]+)"')

	describe("remotes cités par le client", function()
		it("sont tous déclarés, avec le bon type", function()
			local expectedKind = { listen = "serverEvent", fire = "event", invoke = "function" }
			local problems = {}
			for name, verbs in used do
				local definition = definitionNamed(name)
				if definition == nil then
					table.insert(
						problems,
						name .. " : cité par le client, absent de RemoteDefinitions"
					)
				else
					for verb in verbs do
						local wanted = expectedKind[verb]
						if wanted ~= nil and definition.kind ~= wanted then
							table.insert(
								problems,
								string.format(
									"%s : %s côté client, déclaré « %s »",
									name,
									verb,
									definition.kind
								)
							)
						end
					end
				end
			end
			table.sort(problems)
			if #problems > 0 then
				error("Remotes incohérents :\n" .. table.concat(problems, "\n"))
			end
		end)

		it("en nombre non nul (le balayage trouve bien des appels)", function()
			local count = 0
			for _ in used do
				count += 1
			end
			expect(count > 40).to.equal(true)
		end)
	end)

	describe("remotes déclarés", function()
		it(
			"client vers serveur : chaque remote cité par le client est traité par le serveur",
			function()
				local problems = {}
				for name, verbs in used do
					if
						(verbs.fire or verbs.invoke)
						and handled[name] == nil
						and DYNAMIC_SERVER_NAMES[name] == nil
					then
						table.insert(problems, name .. " : aucun RemoteService.on")
					end
				end
				table.sort(problems)
				if #problems > 0 then
					error("Remotes sans gestionnaire serveur :\n" .. table.concat(problems, "\n"))
				end
			end
		)

		it(
			"serveur vers client : chaque remote écouté par le client est envoyé par le serveur",
			function()
				local problems = {}
				for name, verbs in used do
					if
						verbs.listen
						and pushed[name] == nil
						and DYNAMIC_SERVER_NAMES[name] == nil
					then
						table.insert(problems, name .. " : aucun RemoteService.push")
					end
				end
				table.sort(problems)
				if #problems > 0 then
					error(
						"Remotes écoutés mais jamais envoyés :\n" .. table.concat(problems, "\n")
					)
				end
			end
		)

		it("tout gestionnaire serveur porte sur un remote client vers serveur déclaré", function()
			local problems = {}
			for name in handled do
				local definition = definitionNamed(name)
				if definition == nil and FEATURE_GATED_HANDLERS[name] ~= nil then
					continue
				end
				if definition == nil then
					table.insert(
						problems,
						name .. " : RemoteService.on sans déclaration (gestionnaire orphelin)"
					)
				elseif definition.kind == "serverEvent" then
					table.insert(
						problems,
						name .. " : gestionnaire sur un remote serveur vers client"
					)
				end
			end
			table.sort(problems)
			if #problems > 0 then
				error("Gestionnaires incohérents :\n" .. table.concat(problems, "\n"))
			end
		end)

		it("tout remote client vers serveur a une cadence bornée", function()
			for _, definition in definitions do
				if definition.kind == "event" or definition.kind == "function" then
					expect(type(definition.rate)).to.equal("table")
					expect(definition.rate.capacity > 0).to.equal(true)
					expect(definition.rate.capacity <= MAX_RATE_CAPACITY).to.equal(true)
					expect(definition.rate.refill >= 0).to.equal(true)
					expect(definition.rate.refill < math.huge).to.equal(true)
				end
			end
		end)
	end)
end
