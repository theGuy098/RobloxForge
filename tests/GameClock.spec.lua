--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
-- Heure du jeu côté serveur : l'heure du cycle quand il est actif, l'heure fixe sinon.
local GameClock = Loader.load("logic", "GameClock")
local DayNight = Loader.load("logic", "DayNight")

-- Une journée de jeu fait 2400 secondes réelles avec la configuration par défaut.
local CYCLE = DayNight.DEFAULT_CONFIG.cycleSeconds
-- Profil sans durée propre : la configuration par défaut, quel que soit le profil de démarrage.
local DEFAUT = {}
local function heure(actif, serveur, lieu)
	return GameClock.hour(actif, serveur, lieu, DEFAUT)
end

return function()
	describe("heure du jeu côté serveur", function()
		it("sans cycle, rend l'heure fixe quelle que soit l'heure serveur", function()
			expect(heure(false, 0, 15.6)).to.equal(15.6)
			expect(heure(false, 123456, 15.6)).to.equal(15.6)
		end)

		it("avec le cycle, suit l'heure serveur comme le client et ignore l'heure fixe", function()
			expect(heure(true, 0, 15.6)).to.equal(DayNight.clockTime(0))
			local quarter = heure(true, CYCLE / 4, 15.6)
			-- Au quart du cycle, il est 6 h (heure de jeu), jamais 15,6 h.
			expect(math.abs(quarter - 6) < 1e-6).to.equal(true)
		end)

		it("l'heure avance au fil de la journée et reboucle", function()
			local before = heure(true, 100, 0)
			local later = heure(true, 100 + CYCLE / 8, 0)
			expect(math.abs((later - before) % 24 - 3) < 1e-6).to.equal(true)
			expect(math.abs(heure(true, CYCLE, 0) - heure(true, 0, 0)) < 1e-9).to.equal(true)
		end)

		it("suit le cycle court du profil de démarrage, comme le client", function()
			local court = { cycleSeconds = 480, daySeconds = 360, dayFrom = 5, dayTo = 20 }
			-- À la moitié du jour : 12 h 30 ; à la moitié de la nuit : 0 h 30.
			expect(math.abs(GameClock.hour(true, 180, 0, court) - 12.5) < 1e-6).to.equal(true)
			expect(math.abs(GameClock.hour(true, 420, 0, court) - 0.5) < 1e-6).to.equal(true)
			-- Sans profil donné, c'est celui de la configuration (« balade » hors de Roblox).
			local Config = Loader.load("data", "ServerConfig")
			local courant = Config.profiles[Config.profile]
			expect(courant.cycleSeconds).to.equal(480)
			expect(GameClock.hour(true, 180, 0)).to.equal(GameClock.hour(true, 180, 0, courant))
			-- Le réglage par défaut partagé n'est pas modifié au passage.
			expect(DayNight.DEFAULT_CONFIG.cycleSeconds).to.equal(CYCLE)
		end)

		it("reste dans [0, 24[ et se protège des valeurs invalides", function()
			expect(heure(false, 0, 25.5)).to.equal(1.5)
			expect(heure(false, 0, -1)).to.equal(23)
			expect(heure(false, 0, 0 / 0)).to.equal(0)
			expect(heure(false, 0, math.huge)).to.equal(0)
			expect(heure(true, 0 / 0, 12)).to.equal(DayNight.clockTime(0))
		end)
	end)
end
