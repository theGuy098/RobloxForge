--!strict
-- Le corps de tous les jours, geste par geste : récolte, pêche, cuisine, réparation, ramassage, coffre, repos, marque,
-- travail des habitants. Poses dans data/gestes, lues par logic/AnimVie. Même format que ForgeAnimData.
-- L'ouverture des pages reste dans GestureData, la roue du joueur dans EmoteData, la forge dans ForgeAnimData.

local Base = require("./gestes/Base")
local Habitants = require("./gestes/Habitants")
local Maison = require("./gestes/Maison")
local Marque = require("./gestes/Marque")
local Metiers = require("./gestes/Metiers")
local Objets = require("./gestes/Objets")
local Recolte = require("./gestes/Recolte")

local AnimVieData = {}

export type Geste = Base.Geste

AnimVieData.familles = {
	recolte = Recolte,
	maison = Maison,
	marque = Marque,
	metiers = Metiers, -- drapeau animMetiers, joués par controllers/GestesMetiers
	habitants = Habitants,
} :: { [string]: { [string]: Geste } }

local gestes: { [string]: Geste } = {}
for _, famille in AnimVieData.familles do
	for id, geste in famille do
		assert(gestes[id] == nil, "geste en double : " .. id)
		gestes[id] = geste
	end
end
AnimVieData.gestes = gestes
AnimVieData.objets = Objets.objets
AnimVieData.decor = Objets.decor

-- Genre de gisement (GatherRegions) -> geste.
AnimVieData.parGisement = {
	minerai = "miner",
	arbre = "couper",
	verger = "verger",
	herbe = "faucille",
	champ = "faucille",
	berge = "faucille",
	champignon = "cueillir",
} :: { [string]: string }

-- Outil annoncé par le serveur, quand le genre n'est pas connu.
AnimVieData.parOutil = {
	pioche = "miner",
	hache = "couper",
	faucille = "faucille",
	panier = "cueillir",
	canne = "pecher_attendre",
} :: { [string]: string }

-- Phase de pêche (remote PecheEtat) -> geste qui la commence. Le lancer finit en attente et le ferrage en traction
-- (`vers`, enchaîné par GesteVieController) ; pendant la touche on attend encore : c'est le joueur qui ferre. Une phase
-- absente (casse, fuite) finit la scène.
AnimVieData.parPeche = {
	attente = "pecher_lancer",
	touche = "pecher_attendre",
	combat = "pecher_ferrer",
	prise = "pecher_prise",
} :: { [string]: string }

-- Identifiants de CuisineData.gestures -> geste réglé ici.
AnimVieData.parCuisine = {
	couper = "cuisine_couper",
	remuer = "cuisine_remuer",
	griller = "cuisine_griller",
	poser_plat = "cuisine_poser_plat",
	assis = "assis_banc",
	manger = "cuisine_manger",
	trinquer = "cuisine_trinquer",
} :: { [string]: string }

-- Métier de NpcLook -> geste de travail. Un métier absent garde sa famille de logic/npc/Gestures.
AnimVieData.parMetier = {
	lavandier = "laver",
	charpentier = "scier",
	tonnelier = "scier",
	tisserand = "coudre",
	couturier = "coudre",
	cordonnier = "coudre",
	jardinier = "becher",
	fossoyeur = "becher",
	porteur_eau = "puiser",
	palefrenier = "balayer",
	ramoneur = "balayer",
	macon = "reparer",
	aubergiste = "servir",
	garde = "garder",
	veilleur = "garder",
	pecheur = "pecher_attendre",
} :: { [string]: string }

-- Activité de NpcScheduleData -> geste. Elle passe avant le métier.
AnimVieData.parActivite = {
	aller_au_puits = "puiser",
	allumer_la_forge = "allumer",
	allumer_le_feu = "allumer",
	boire_un_verre = "assis_banc",
	cultiver = "semer",
	dormir = "dormir",
	fermer_la_salle = "balayer",
	garder_les_portes = "garder",
	manger = "cuisine_manger",
	pause_repas = "cuisine_manger",
	ranger_la_forge = "balayer",
	se_lever = "etirer",
	servir = "servir",
	servir_la_nuit = "servir",
	souper = "cuisine_manger",
	traire = "traire",
	veiller = "repos_feu",
} :: { [string]: string }

return AnimVieData
