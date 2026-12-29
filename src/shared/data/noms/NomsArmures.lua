--!strict
-- Armures en anglais (pièces, tenues, capacités), composées des mêmes morceaux que data/ArmorData.

local THEMES = {
	{ "de braise", "Ember" },
	{ "de givre", "Frost" },
	{ "de foudre", "Storm" },
	{ "d'ombre", "Shadow" },
	{ "de lumière", "Light" },
	{ "de sang", "Blood" },
	{ "de vent", "Wind" },
	{ "des bois", "Woodland" },
	{ "de pierre", "Stone" },
	{ "d'acier", "Steel" },
	{ "des runes", "Rune" },
	{ "de venin", "Venom" },
}
-- Noms des pièces puis des capacités : « <nom> <thème> » -> « <thème> <name> ».
local NOMS = {
	Capuche = "Hood",
	Robe = "Robe",
	Sandales = "Sandals",
	Coiffe = "Cap",
	Veste = "Jacket",
	Bottes = "Boots",
	Heaume = "Helm",
	Cuirasse = "Cuirass",
	Solerets = "Sabatons",
	Trait = "Bolt",
	Regard = "Gaze",
	Cri = "Shout",
	["Bénédiction"] = "Blessing",
	Posture = "Stance",
	Rempart = "Bulwark",
	Pas = "Step",
	Embuscade = "Ambush",
	["Piétinement"] = "Stomp",
}
local MATIERES = { tissu = "cloth", cuir = "leather", plaque = "plate" }
local TEXTES = {
	["Un trait lancé sur la cible la plus proche du viseur"] = "A bolt fired at the target closest to your aim",
	["Une onde devant vous qui entrave les ennemis"] = "A wave in front of you that hinders enemies",
	["Un cri qui étourdit les ennemis autour de vous"] = "A shout that stuns the enemies around you",
	["Soigne les alliés proches et vous"] = "Heals you and nearby allies",
	["Vos prochains coups frappent plus fort"] = "Your next blows hit harder",
	["Vous protège d'un bouclier et réduit les dégâts"] = "Shields you and reduces damage",
	["Un souffle qui vous régénère"] = "A breath that regenerates you",
	["Une attaque en ligne droite devant vous"] = "A straight-line attack in front of you",
	["Un coup de talon qui secoue tout autour de vous"] = "A heel stomp that shakes everything around you",
}
local SAVEURS = {
	[""] = "",
	[", enflamme"] = ", sets foes ablaze",
	[", ralentit"] = ", slows",
	[", étourdit"] = ", stuns",
	[", vous rend de la vie"] = ", restores your health",
	[", régénère"] = ", regenerates",
	[", fait saigner"] = ", causes bleeding",
	[", renforce vos coups"] = ", strengthens your blows",
	[", ajoute un bouclier"] = ", adds a shield",
	[", réduit les dégâts subis"] = ", reduces damage taken",
}

local function theme(francais: string): string?
	for _, paire in THEMES do
		if paire[1] == francais then
			return paire[2]
		end
	end
	return nil
end

local function traduire(francais: string): string?
	local nom, suite = string.match(francais, "^(%S+) (d.+)$")
	if nom and NOMS[nom] then
		local anglais = theme(suite :: string)
		if anglais then
			return `{anglais} {NOMS[nom]}`
		end
	end
	local tenue, matiere = string.match(francais, "^Tenue (.-) %((%a+)%)$")
	if tenue then
		local anglais = theme(tenue)
		return if anglais and MATIERES[matiere]
			then `{anglais} Outfit ({MATIERES[matiere]})`
			else nil
	end
	if string.sub(francais, -1) == "." then
		for debut, anglais in TEXTES :: { [string]: string } do
			if string.sub(francais, 1, #debut) == debut then
				local saveur = SAVEURS[string.sub(francais, #debut + 1, -2)]
				return if saveur then anglais .. saveur .. "." else nil
			end
		end
	end
	return nil
end

return { traduire = traduire }
