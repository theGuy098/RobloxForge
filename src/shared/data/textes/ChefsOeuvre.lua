--!strict
-- Textes des chefs-d'œuvre (drapeau `chefsOeuvre`), en français et en anglais.

local fr = {
	chef_titre = "Chefs-d'œuvre",
	chef_menu = "Chefs-d'œuvre",
	chef_chargement = "Chargement...",
	chef_aide = "Une de tes pièces de qualité %d ou plus peut devenir un chef-d'œuvre. Sans pari.",
	chef_vide = "Forge à la main une pièce de qualité %d ou plus.",
	chef_argent = "%d écus",
	chef_filtre_a_faire = "Dignes",
	chef_filtre_faits = "Chefs-d'œuvre",
	chef_note = "Qualité %d · niveau %d",
	chef_rang = "Ton chef-d'œuvre n° %d",
	chef_cout = "Coût : %d écus et %d matériaux épiques ou légendaires (tu en as %d).",
	chef_effet = "La pièce garde ses chiffres. Elle porte un rang et scintille en main.",
	chef_faire = "Consacrer",
	chef_fait = "C'est un chef-d'œuvre.",
	chef_err_ecus = "Pas assez d'écus.",
	chef_sac_rang = "Chef-d'œuvre n° %d",
	chef_sac_serie = "Chef-d'œuvre n° %d · série %d/100",
	chef_serie = "Série n° %d",
	chef_err_materiaux = "Pas assez de matériaux épiques ou légendaires.",
	chef_err_en_echange = "C'est proposé dans un échange.",
	chef_err_generique = "Impossible pour le moment.",
}

local en = {
	chef_titre = "Masterpieces",
	chef_menu = "Masterpieces",
	chef_chargement = "Loading...",
	chef_aide = "A piece you forged with quality %d or more can become a masterpiece. No gamble.",
	chef_vide = "Forge a piece by hand with quality %d or more.",
	chef_argent = "%d coins",
	chef_filtre_a_faire = "Worthy",
	chef_filtre_faits = "Masterpieces",
	chef_note = "Quality %d · level %d",
	chef_rang = "Your masterpiece no. %d",
	chef_cout = "Cost: %d coins and %d epic or legendary materials (you have %d).",
	chef_effet = "The piece keeps its numbers. It gets a rank and sparkles in hand.",
	chef_faire = "Consecrate",
	chef_fait = "It is a masterpiece.",
	chef_err_ecus = "Not enough coins.",
	chef_sac_rang = "Masterpiece no. %d",
	chef_sac_serie = "Masterpiece no. %d · series %d/100",
	chef_serie = "Series no. %d",
	chef_err_materiaux = "Not enough epic or legendary materials.",
	chef_err_en_echange = "It is offered in a trade.",
	chef_err_generique = "Not possible right now.",
}

return { fr = fr, en = en }
