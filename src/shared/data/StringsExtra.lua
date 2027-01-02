--!strict
-- Textes ajoutés par les chantiers récents. Chaque chantier écrit les siens dans son propre module
-- `data/textes/<Chantier>.lua` (`return { fr = { cle = "..." }, en = { cle = "..." } }`), listé ci-dessous :
-- ainsi plusieurs chantiers ajoutent des textes sans modifier le même fichier.
-- tests/StringsExtra.spec.lua vérifie que chaque clé existe dans les deux langues, au même format.

type TextTable = { [string]: string }
type Pack = { fr: TextTable, en: TextTable }

-- Textes d'une fonction à drapeau : le module n'est envoyé dans la place que si le profil l'allume (voir
-- tools/demarrage/manifeste.luau), pour qu'aucun joueur ne reçoive des textes qu'il ne peut pas encore lire en jeu.
local function optional(name: string, _flag: string): Pack
	if game ~= nil then
		local module = (script :: any).Parent.textes:FindFirstChild(name)
		return if module ~= nil then (require :: any)(module) else { fr = {}, en = {} }
	end
	return (require :: any)("./textes/" .. name)
end

local packs: { [string]: Pack } = {
	Commun = require("./textes/Commun"),
	Atelier = require("./textes/Atelier"),
	Monde = require("./textes/Monde"),
	Interfaces = require("./textes/Interfaces"),
	Crime = optional("Crime", "crime"),
	Histoire = optional("Histoire", "story"),
	Donjon = optional("Donjon", "dungeons"),
	Marche = optional("Marche", "coffres"),
	Guilde = optional("Guilde", "guilde"),
	Reputation = optional("Reputation", "reputation"),
	Ouverture = optional("Ouverture", "ouverture"),
	Groupe = require("./textes/Groupe"),
	NpcRoles = optional("NpcRoles", "reputation"),
	Mentor = optional("Mentor", "mentor"),
	Recolte = optional("Recolte", "recolte"),
	PageUnique = require("./textes/PageUnique"),
	EchangeGel = optional("EchangeGel", "trade"),
	Cuisine = optional("Cuisine", "cuisine"),
	Forge = optional("Forge", "forgeGestes"),
	Arbre = optional("Arbre", "arbreMarque"),
	RetoursCombat = optional("RetoursCombat", "retoursCombat"),
	BossNouveaux = optional("BossNouveaux", "bossPhasesNouveaux"),
	ContratsRegions = optional("ContratsRegions", "contratsRegions"),
	DonjonsSuite = optional("DonjonsSuite", "donjonsChapitres"),
	DonjonsFin = optional("DonjonsFin", "donjonsFin"),
	QueteRare = optional("QueteRare", "quetesRares"),
	Boutiques = optional("Boutiques", "boutiquesLouees"),
	Etage = optional("Etage", "etageGuilde"),
	ProjetsGuilde = optional("ProjetsGuilde", "projetsGuilde"),
	Courrier = optional("Courrier", "courrier"),
	BossDeMonde = optional("BossDeMonde", "bossDeMonde"),
	Eveil = optional("Eveil", "eveil"),
	ChefsOeuvre = optional("ChefsOeuvre", "chefsOeuvre"),
	Hospice = optional("Hospice", "hospice"),
	Chroniques = optional("Chroniques", "chroniques"),
	MarcheInfos = optional("MarcheInfos", "marcheInfos"),
	LieuxVivants = optional("Lieux", "lieuxVivants"),
	Chambre = optional("Chambre", "chambre"),
	ReserveGravure = optional("ReserveGravure", "reserveGravure"),
	MaitriseArmes = optional("MaitriseArmes", "maitriseArmes"),
	Fetes = optional("Fetes", "fetesSaison"),
	Decouvertes = optional("Decouvertes", "decouvertes"),
	Encheres = optional("Encheres", "encheres"),
	TravauxVal = optional("TravauxVal", "travauxVal"),
	Montures = optional("Montures", "mounts"),
	FactionsVilles = optional("FactionsVilles", "factionsVilles"),
	PremiersPas = optional("PremiersPas", "premiersPas"),
	GuildeJoueurs = optional("GuildeJoueurs", "guildeJoueurs"),
	ContratsJoueurs = optional("ContratsJoueurs", "contratsJoueurs"),
	EcranMort = optional("EcranMort", "ecranMort"),
	FenetreDonjon = optional("FenetreDonjon", "dungeons"),
	PresenceRecit = optional("PresenceRecit", "presenceRecit"),
	Succes = optional("Succes", "rewards"),
	Chantier = require("./textes/Chantier"),
	CompetencesBoss = require("./textes/CompetencesBoss"),
	DangersFelure = require("./textes/DangersFelure"),
}

local fr: TextTable = {}
local en: TextTable = {}
for _, pack in packs do
	for key, text in pack.fr do
		fr[key] = text
	end
	for key, text in pack.en do
		en[key] = text
	end
end

return { packs = packs, fr = fr, en = en }
