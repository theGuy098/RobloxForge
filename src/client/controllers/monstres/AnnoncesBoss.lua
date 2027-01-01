--!strict
-- Relie l'annonce d'une compétence de boss (remote BossTelegraph, celui des zones au sol) au geste de son corps.
-- Drapeau animAttaques, éteint : rien n'est écouté. Le serveur donne le départ et chaque impact ; ici, on ne fait
-- que retrouver le geste (data/monstres/gestes_attaques) et le confier au Lecteur du monstre.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GestesAttaques = require(Shared.data.monstres.gestes_attaques)
local ServerConfig = require(Shared.data.ServerConfig)
local RemoteClient = require(script.Parent.Parent.RemoteClient)
local Lecteur = require(script.Parent.Lecteur)

local features = ServerConfig.features :: any
local ACTIF = features.animAttaques == true
	and features.animMonstres == true
	and (features.bossTelegraph == true or features.dungeons == true)

local RETOUR = 0.7 -- s : fin du geste après le dernier impact

type Annonce = { geste: string, debut: number, impacts: { number }, fin: number, numero: number }

local AnnoncesBoss = {}

local annonces: { [string]: Annonce } = {} -- par espèce du modèle
local compte = 0
local ecoute = false

local function especeDe(boss: string): string
	return GestesAttaques.modeles[boss] or boss
end

local function surAnnonce(message: any)
	if type(message) ~= "table" or type(message.boss) ~= "string" then
		return
	end
	local gestes = GestesAttaques.boss[message.boss]
	local geste = if gestes then gestes[message.skill] else nil
	if geste == nil or type(message.zones) ~= "table" or type(message.startedAt) ~= "number" then
		return
	end
	local impacts: { number } = {}
	for _, zone in message.zones do
		if type(zone.startedAt) == "number" and type(zone.windup) == "number" then
			table.insert(impacts, zone.startedAt + zone.windup - message.startedAt)
		end
	end
	if #impacts == 0 then
		return
	end
	table.sort(impacts)
	compte += 1
	annonces[especeDe(message.boss)] = {
		geste = geste,
		debut = message.startedAt,
		impacts = impacts,
		fin = impacts[#impacts] + RETOUR,
		numero = compte,
	}
end

-- Changement de phase, sommeil : l'attaque annoncée n'aura pas lieu.
local function surPhase(message: any)
	if type(message) == "table" and type(message.boss) == "string" then
		annonces[especeDe(message.boss)] = nil
	end
end

local function ecouter()
	if ecoute then
		return
	end
	ecoute = true
	task.spawn(function()
		RemoteClient.listen("BossTelegraph", surAnnonce)
		RemoteClient.listen("BossPhaseChanged", surPhase)
	end)
end

-- À chaque image d'un monstre proche, avant Lecteur.mettreAJour.
function AnnoncesBoss.suivre(l: Lecteur.Lecteur, anchor: BasePart)
	if not ACTIF then
		return
	end
	ecouter()
	local espece = anchor:GetAttribute("Species")
	if type(espece) ~= "string" then
		return
	end
	-- Seul le boss : une bête ordinaire de la même espèce ne joue pas ses gestes.
	local boss = anchor:GetAttribute("Boss") == true
	l.speciale = if boss then annonces[espece] else nil
end

return AnnoncesBoss
