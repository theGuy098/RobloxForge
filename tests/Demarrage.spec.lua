--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Demarrage = Loader.load("logic", "Demarrage")

return function()
	local function launcher()
		local log = {}
		return Demarrage.new({
			log = function(message)
				table.insert(log, message)
			end,
		}),
			log
	end

	describe("démarrage protégé", function()
		it(
			"un module en panne ou absent n'arrête pas les suivants, et son erreur est écrite",
			function()
				local run, log = launcher()
				local started = false
				run.run("Absent", function()
					error("module introuvable")
				end)
				run.run("SansStart", function()
					return {}
				end)
				run.run("Bon", function()
					return {
						start = function()
							started = true
						end,
					}
				end)
				expect(started).to.equal(true)
				expect(run.states.Absent).to.equal("erreur")
				expect(run.states.SansStart).to.equal("erreur")
				expect(run.states.Bon).to.equal("demarre")
				expect(#log).to.equal(2)
				expect(string.find(log[1], "Absent", 1, true)).to.be.ok()
			end
		)

		it("refuse un second démarrage du même module", function()
			local run, log = launcher()
			local count = 0
			for _ = 1, 2 do
				run.run("Bon", function()
					return {
						start = function()
							count += 1
						end,
					}
				end)
			end
			expect(count).to.equal(1)
			expect(#log).to.equal(1)
		end)

		it("signale un module qui attend encore, et appelle les autres sans lui", function()
			local calls = 0
			local run = Demarrage.new({
				spawn = function(f)
					coroutine.resume(coroutine.create(f))
				end,
				log = function() end,
			})
			run.run("Lent", function()
				return { start = coroutine.yield }
			end)
			run.run("Panne", function()
				return {
					start = function() end,
					forget = function()
						error("non")
					end,
				}
			end)
			run.run("Bon", function()
				return {
					start = function() end,
					forget = function(value)
						calls += value
					end,
				}
			end)
			run.each("forget", 2)
			expect(calls).to.equal(2)
			expect(run.named("en_cours")[1]).to.equal("Lent")
		end)
	end)
end
