--!strict
-- Combats des boss de data/boss dans le monde : WorldService crée le monstre (corps, vie, butin, réapparition),
-- ce service le fait jouer par logic/DungeonBoss : réveil à l'approche, zones annoncées, dégâts, retour au calme.
-- La vie reste celle du monstre : ce service dit seulement ce que chaque coup retire, et il ne tue ni ne paie.
-- Il faut les deux drapeaux : `bossPhasesNouveaux`, et `bossTelegraph` sans lequel le joueur ne verrait pas les zones.
-- Une seule boucle pour tous les boss, au ralenti quand personne n'est près.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalogue = require(Shared.data.boss.Catalogue)
local ServerConfig = require(Shared.data.ServerConfig)
local Strings = require(Shared.data.Strings)
local BossScaling = require(Shared.logic.BossScaling)
local DungeonBoss = require(Shared.logic.DungeonBoss)
local CombatService = require(script.Parent.CombatService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local REVEIL = 45 -- studs : le boss se lève quand un joueur approche
local FUITE = 90 -- au-delà, on a quitté le combat
local ANNONCE = 150 -- qui reçoit les zones et les phrases
local LAISSE = 40 -- le boss ne s'éloigne pas plus de chez lui
local CALME_APRES = 6 -- secondes sans personne avant qu'il retrouve sa vie
local PAS = 0.2
local PAS_LOIN = 1
local ECART_NIVEAU = 0.03 -- dégâts en plus par niveau qui manque au joueur
local COUP_MAX = 0.6

type Etat = {
	monstre: any,
	def: any,
	base: number, -- vie pour un joueur seul
	fight: any?,
	frappeurs: { [number]: boolean },
	nombre: number,
	seul: number, -- secondes sans personne
}

local BossMondeCombat = {}

local etats: { [any]: Etat } = {}
local lancee = false
local soigne: (any) -> () = function(_monstre: any) end

-- Fiche du boss `id`, ou nil si son combat est fermé.
function BossMondeCombat.fiche(id: string): any
	local features = ServerConfig.features :: any
	if features.bossTelegraph ~= true then
		return nil
	end
	return Catalogue.pour(id, features)
end

-- Le monstre doit déjà avoir sa vie pour un joueur seul ; MonsterService ne le joue plus.
function BossMondeCombat.adopte(monstre: any, def: any)
	monstre.part:SetAttribute("BossPilote", true)
	monstre.part:SetAttribute("BossPhase", 1)
	monstre.part:SetAttribute("BossEnraged", false)
	etats[monstre] = {
		monstre = monstre,
		def = def,
		base = monstre.maxHealth,
		fight = nil,
		frappeurs = {},
		nombre = 0,
		seul = 0,
	}
end

function BossMondeCombat.pilote(monstre: any): boolean
	return etats[monstre] ~= nil
end

local function ecart(position: Vector3, maison: Vector3): number
	local dx, dz = position.X - maison.X, position.Z - maison.Z
	return math.sqrt(dx * dx + dz * dz)
end

-- Joueurs debout à moins de `portee` du repaire.
local function autour(etat: Etat, portee: number): { { player: Player, root: BasePart } }
	local maison = etat.monstre.body.home.Position
	local list = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if
			root ~= nil
			and humanoid ~= nil
			and humanoid.Health > 0
			and ProgressionService.levelOf(player) > 0
			and ecart((root :: BasePart).Position, maison) <= portee
		then
			table.insert(list, { player = player, root = root :: BasePart })
		end
	end
	return list
end

local function envoyer(etat: Etat, nom: string, message: any)
	local position = etat.monstre.part.Position
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root ~= nil and ecart((root :: BasePart).Position, position) <= ANNONCE then
			pcall(RemoteService.push, player, nom, message)
		end
	end
end

-- Plus aucune zone ne doit rester au sol.
local function effacer(etat: Etat)
	envoyer(etat, "BossPhaseChanged", { boss = etat.def.id })
end

local function annoncer(etat: Etat, event: any)
	local y = etat.monstre.body.home.Position.Y
	local zones: { any } = {}
	for _, zone in event.zones do
		local shape: any = table.clone(zone.shape)
		shape.y = y
		table.insert(zones, {
			shape = shape,
			startedAt = zone.startedAt,
			windup = zone.windup,
			danger = zone.danger,
			pattern = zone.pattern,
			color = zone.color,
		})
	end
	etat.monstre.part:SetAttribute("Geste", event.gesture)
	envoyer(etat, "BossTelegraph", {
		boss = etat.def.id,
		skill = event.skill,
		name = Strings.get(event.name),
		danger = event.danger,
		startedAt = event.startedAt,
		endsAt = event.endsAt,
		zones = zones,
	})
end

local jouer: (Etat, { any }, number) -> ()

local function etourdis(effects: { any }): boolean
	for _, actif in effects do
		if actif.type == "stun" then
			return true
		end
	end
	return false
end

local function frapper(etat: Etat, event: any, now: number)
	local part = etat.monstre.part
	for _, userId in event.hits do
		local player = Players:GetPlayerByUserId(userId)
		local character = player and player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if player == nil or humanoid == nil or root == nil then
			continue
		end
		local manque = math.max(0, etat.monstre.level - ProgressionService.levelOf(player))
		local effets: { any } = {}
		CombatService.hitPlayer(
			player,
			humanoid,
			math.min(COUP_MAX, event.damage * math.min(2, 1 + manque * ECART_NIVEAU)),
			{ part = part, effects = effets }
		)
		if etourdis(effets) and event.parry and etat.fight ~= nil then
			jouer(etat, DungeonBoss.stagger(etat.fight, now), now)
		elseif event.push ~= nil and not etourdis(effets) then
			local base = root :: BasePart
			local loin =
				Vector3.new(base.Position.X - part.Position.X, 0, base.Position.Z - part.Position.Z)
			if loin.Magnitude > 0.1 then
				base.CFrame += loin.Unit * event.push
			end
		end
	end
end

jouer = function(etat: Etat, events: { any }, now: number)
	local part = etat.monstre.part
	for _, event in events do
		if event.kind == "phase" then
			part:SetAttribute("BossPhase", event.phase)
			envoyer(etat, "BossPhaseChanged", {
				boss = etat.def.id,
				phase = event.phase,
				text = if event.text then Strings.get(event.text) else nil,
			})
		elseif event.kind == "annonce" then
			annoncer(etat, event)
		elseif event.kind == "coup" then
			frapper(etat, event, now)
		elseif event.kind == "colere" then
			part:SetAttribute("BossEnraged", true)
		elseif event.kind == "chancelle" then
			effacer(etat)
		end
	end
end

local function eveiller(etat: Etat, now: number)
	local maison = etat.monstre.body.home.Position
	local fight = DungeonBoss.new(etat.def, {
		players = 1,
		health = etat.base,
		damage = 1,
		x = maison.X,
		z = maison.Z,
		bounds = {
			minX = maison.X - LAISSE,
			maxX = maison.X + LAISSE,
			minZ = maison.Z - LAISSE,
			maxZ = maison.Z + LAISSE,
		},
	}, now)
	etat.fight = fight
	etat.seul = 0
	jouer(etat, DungeonBoss.wake(fight, now), now)
end

-- Combat fini (mort ou abandon) : la fiche repart de zéro, la vie redevient celle d'un joueur seul.
local function finir(etat: Etat)
	etat.fight = nil
	etat.frappeurs = {}
	etat.nombre = 0
	etat.seul = 0
	effacer(etat)
	etat.monstre.part:SetAttribute("BossPhase", 1)
	etat.monstre.part:SetAttribute("BossEnraged", false)
end

local function calmer(etat: Etat)
	local monstre = etat.monstre
	finir(etat)
	monstre.maxHealth, monstre.health = etat.base, etat.base
	table.clear(monstre.body.effects)
	monstre.part:PivotTo(monstre.body.home)
	monstre.part:SetAttribute("AnimState", "idle")
	soigne(monstre)
end

-- Ce que ce coup retire vraiment au monstre : rien pendant un changement de phase, tout ce qui reste au dernier coup.
-- Chaque nouveau combattant renforce le boss (BossScaling), sans changer sa part de vie restante.
function BossMondeCombat.encaisse(monstre: any, amount: number, player: Player): number
	local etat = etats[monstre]
	if etat == nil or amount <= 0 then
		return amount
	end
	local now = Workspace:GetServerTimeNow()
	if etat.fight == nil then
		eveiller(etat, now)
	end
	local fight = etat.fight :: any
	if not etat.frappeurs[player.UserId] then
		etat.frappeurs[player.UserId] = true
		etat.nombre += 1
		local part = monstre.health / monstre.maxHealth
		fight.players = etat.nombre
		fight.maxHealth = math.floor(etat.base * BossScaling.factors(etat.nombre).hpMul + 0.5)
		monstre.maxHealth = fight.maxHealth
		monstre.health = math.max(1, math.floor(part * fight.maxHealth + 0.5))
	end
	fight.health = monstre.health
	local retire, events = DungeonBoss.hurt(fight, amount, now)
	jouer(etat, events, now)
	if fight.state == "calme" then
		return monstre.health
	end
	return retire
end

-- Un battement de tous les boss. Renvoie vrai si un joueur est près de l'un d'eux.
local function battre(dt: number): boolean
	local now = Workspace:GetServerTimeNow()
	local actif = false
	for monstre, etat in etats do
		if monstre.part.Parent == nil then
			etats[monstre] = nil
		elseif monstre.health <= 0 then
			if etat.fight ~= nil then
				finir(etat)
			end
		else
			local presents = autour(etat, FUITE)
			if etat.fight == nil then
				if #presents == 0 or #autour(etat, REVEIL) == 0 then
					continue
				end
				eveiller(etat, now)
			end
			if #presents == 0 then
				actif = true
				etat.seul += dt
				if etat.seul >= CALME_APRES then
					calmer(etat)
				end
				continue
			end
			actif = true
			etat.seul = 0
			local fight = etat.fight :: any
			local targets = {}
			for _, present in presents do
				table.insert(targets, {
					userId = present.player.UserId,
					x = present.root.Position.X,
					z = present.root.Position.Z,
				})
			end
			jouer(etat, DungeonBoss.tick(fight, now, targets), now)
			local maison = monstre.body.home.Position
			local at = Vector3.new(fight.x, maison.Y, fight.z)
			local avant = monstre.part.Position
			monstre.part:PivotTo(CFrame.lookAt(at, at + Vector3.new(fight.dirX, 0, fight.dirZ)))
			monstre.part:SetAttribute(
				"AnimState",
				if (at - avant).Magnitude > 0.05 then "walk" else "idle"
			)
		end
	end
	return actif
end

-- `onHealed` : WorldService oublie les anciens coups et rafraîchit l'étiquette. Sans boss adopté, rien ne tourne.
function BossMondeCombat.demarre(onHealed: (any) -> ())
	soigne = onHealed
	if lancee or next(etats) == nil then
		return
	end
	lancee = true
	task.spawn(function()
		local pause = PAS_LOIN
		while true do
			local dt = task.wait(pause)
			local ok, actif = pcall(battre, dt)
			if not ok then
				warn("[RobloxForge] BossMondeCombat : " .. tostring(actif))
			end
			pause = if ok and actif then PAS else PAS_LOIN
		end
	end)
end

return BossMondeCombat
