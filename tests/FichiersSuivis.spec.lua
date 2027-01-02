--!nocheck
-- Un fichier de src suivi par git ne doit jamais avoir besoin d'un fichier que git ne suit pas : la branche envoyée ne
-- démarrerait pas. Regarde l'index : un `git add` suffit à satisfaire le test. Sans git, il ne vérifie rien.
return function()
	if game ~= nil then
		return
	end
	local process = (require :: any)("@lune/process")
	local fs = (require :: any)("@lune/fs")

	-- Chemin résolu d'un `require`, ou nil s'il n'est pas lisible ou ne mène à aucun fichier.
	local function resout(depuis, expression)
		local morceaux = string.split(depuis, "/")
		local texte = string.match(expression, '^%s*"(%.[^"]*)"')
		if texte then
			table.remove(morceaux)
		else
			local debut, reste = string.match(expression, "^%s*([%a_]+)([%w_%.:%(%)\"']*)")
			if debut == "script" then
				if
					morceaux[#morceaux] == "init.server.lua"
					or morceaux[#morceaux] == "init.client.lua"
				then
					table.remove(morceaux)
				else
					morceaux[#morceaux] = (string.gsub(morceaux[#morceaux], "%.lua$", ""))
				end
			elseif debut == "Shared" then
				morceaux = { "src", "shared" }
			else
				return nil
			end
			texte = string.gsub(reste, ":WaitForChild%([\"']([%w_]+)[\"'][^%)]*%)", ".%1")
			texte = string.gsub(texte, "%.", "/")
		end
		for segment in string.gmatch(texte, "[^/]+") do
			if segment == ".." or segment == "Parent" then
				table.remove(morceaux)
			elseif segment ~= "." then
				table.insert(morceaux, segment)
			end
		end
		local base = table.concat(morceaux, "/")
		for _, candidat in { base, base .. ".lua", base .. "/init.lua" } do
			if fs.isFile(candidat) then
				return candidat
			end
		end
		return nil
	end

	local function fichiersSuivis()
		local ok, sortie = pcall(process.exec, "git", { "ls-files", "-z", "--", "src" })
		if not ok or not sortie.ok or sortie.stdout == "" then
			return nil
		end
		local suivis = {}
		for _, chemin in string.split(sortie.stdout, "\0") do
			if chemin ~= "" then
				suivis[chemin] = true
			end
		end
		return suivis
	end

	describe("fichiers suivis par git", function()
		it("lit les formes de require du projet", function()
			local init = "src/server/init.server.lua"
			expect(resout(init, "script.services.PlayerService")).to.equal(
				"src/server/services/PlayerService.lua"
			)
			expect(resout("src/server/services/DeathService.lua", "script.Parent.CombatService")).to.equal(
				"src/server/services/CombatService.lua"
			)
			expect(resout(init, 'Shared:WaitForChild("data").ServerConfig')).to.equal(
				"src/shared/data/ServerConfig.lua"
			)
			expect(resout("src/shared/data/Strings.lua", '"./StringsExtra"')).to.equal(
				"src/shared/data/StringsExtra.lua"
			)
		end)

		it("aucun require d'un fichier non suivi", function()
			local suivis = fichiersSuivis()
			if suivis == nil then
				print("git absent : FichiersSuivis ne vérifie rien")
				return
			end
			local manquants, lus = {}, 0
			for depuis in suivis do
				if not string.match(depuis, "%.lua$") or not fs.isFile(depuis) then
					continue
				end
				for ligne in string.gmatch(fs.readFile(depuis), "[^\n]+") do
					if string.match(ligne, "^%s*%-%-") then
						continue
					end
					for expression in string.gmatch(ligne, "require[^%(\n]-(%b())") do
						local cible = resout(depuis, string.sub(expression, 2, -2))
						if cible then
							lus += 1
							if not suivis[cible] then
								table.insert(manquants, depuis .. " -> " .. cible)
							end
						end
					end
				end
			end
			table.sort(manquants)
			expect(lus > 500).to.equal(true)
			expect(table.concat(manquants, "\n")).to.equal("")
		end)
	end)
end
