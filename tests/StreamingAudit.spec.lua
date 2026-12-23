--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local StreamingAudit = Loader.load("logic", "StreamingAudit")

local function rules(source: string): { string }
	local list = {}
	for _, violation in StreamingAudit.scan(source) do
		table.insert(list, violation.rule)
	end
	return list
end

return function()
	describe("StreamingAudit.scan : détecteur", function()
		it("refuse la lecture directe de Workspace.World", function()
			expect(rules("local w = Workspace.World")[1]).to.equal("index_direct")
			expect(rules("local w = workspace.World.Spawn")[1]).to.equal("index_direct")
			expect(rules("local w = game.Workspace.Npcs")[1]).to.equal("index_direct")
		end)

		it("accepte les membres du moteur", function()
			expect(#rules("local c = Workspace.CurrentCamera\nlocal t = Workspace.Terrain")).to.equal(
				0
			)
		end)

		it("refuse l'attente de World sans délai et accepte l'attente bornée", function()
			expect(rules('local w = Workspace:WaitForChild("World")')[1]).to.equal(
				"attente_sans_delai"
			)
			expect(#rules('local w = Workspace:WaitForChild("World", 60)')).to.equal(0)
		end)

		it("refuse l'usage d'un FindFirstChild sans test de nil", function()
			local bad =
				'local world = Workspace:FindFirstChild("World")\nlocal a = world:GetAttribute("X")'
			expect(rules(bad)[1]).to.equal("usage_sans_garde")
		end)

		it("accepte les tests de nil usuels", function()
			local forms = {
				'local w = Workspace:FindFirstChild("World")\nif w == nil then return end',
				'local w = Workspace:FindFirstChild("World")\nif w ~= nil then print(w) end',
				'local w = Workspace:FindFirstChild("World")\nif w then print(w) end',
				'local w = Workspace:FindFirstChild("World")\nlocal a = w and w:GetAttribute("X")',
				'local w = Workspace:FindFirstChild("World")\n\n-- note\nif not w then return end',
			}
			for _, form in forms do
				expect(#rules(form)).to.equal(0)
			end
		end)

		it("ignore les commentaires et respecte l'exception explicite", function()
			expect(#rules("-- Workspace.World est lu ici")).to.equal(0)
			expect(
				#rules("local w = Workspace.World -- streaming-ok : conteneur toujours répliqué")
			).to.equal(0)
			expect(#rules("-- streaming-ok : test\nlocal w = Workspace.World")).to.equal(0)
		end)

		it("donne le numéro de ligne", function()
			local found = StreamingAudit.scan("local a = 1\nlocal w = Workspace.World")
			expect(found[1].line).to.equal(2)
		end)
	end)

	describe("src/client tolère l'absence du décor (StreamingEnabled)", function()
		it("aucune lecture de Workspace sans garde dans les scripts client", function()
			if game ~= nil then
				return
			end
			local fs = (require :: any)("@lune/fs")
			local failures = {}
			local function walk(dir: string)
				for _, name in fs.readDir(dir) do
					local path = dir .. "/" .. name
					if fs.isDir(path) then
						walk(path)
					elseif name:match("%.lua$") then
						for _, violation in StreamingAudit.scan(fs.readFile(path)) do
							table.insert(
								failures,
								string.format(
									"%s:%d [%s] %s",
									path,
									violation.line,
									violation.rule,
									violation.text
								)
							)
						end
					end
				end
			end
			walk("src/client")
			if #failures > 0 then
				error(
					"Lecture de Workspace non tolérante à l'absence (marque `-- streaming-ok : raison` si voulu) :\n"
						.. table.concat(failures, "\n"),
					0
				)
			end
		end)
	end)
end
