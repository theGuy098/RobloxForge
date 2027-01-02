--!nocheck
-- Contrats de la Tour : Côte des Brisants. Format : voir Catalogue.lua.

local region: any = {
	region = "cote_des_brisants",
	base = "port_de_mareval",
	monde = "repairesCote",
	recolte = "repairesCote",
	lots = {
		membrures = {
			fr = "bois de marine",
			en = "shipwright timber",
			"bois_bois_de_chene_des_rives",
			"bois_bois_de_orme_des_rives",
		},
		embruns = {
			fr = "herbes des dunes",
			en = "dune herbs",
			"herbe_sauge_des_rives",
			"herbe_achillee_des_rives",
			"fleur_fleur_de_sel",
		},
		cordages = {
			fr = "fibres à cordage",
			en = "rope fibres",
			"fibre_lin_brut",
			"fibre_chanvre_brut",
		},
		ferraille = {
			fr = "minerai et pierre",
			en = "ore and stone",
			"minerai_minerai_de_fer",
			"minerai_minerai_de_etain",
			"pierre_bloc_de_granit",
		},
	},
	{
		"chasse",
		28,
		"mouette_charognarde",
		q = { "La poissonnière", "The fishmonger" },
		fr = {
			"Les mouettes vident les paniers avant la vente.",
			"Mon étal n'a plus que des arêtes.",
		},
		en = { "Gulls empty the baskets before market.", "My stall is down to fishbones." },
	},
	{
		"chasse",
		31,
		"crabe_de_roche",
		q = { "Le ramasseur de coques", "The cockle picker" },
		fr = {
			"Des crabes gros comme des tonneaux tiennent l'estran.",
			"Je n'ai plus dix orteils à perdre.",
		},
		en = { "Barrel-sized crabs have taken over the flats.", "I cannot spare another toe." },
	},
	{
		"chasse",
		35,
		"lancier_sale",
		debout = true,
		q = { "Le douanier", "The customs officer" },
		fr = {
			"Des lanciers couverts de sel bloquent le sentier côtier.",
			"Ma tournée s'arrête au premier virage.",
		},
		en = { "Salt-crusted lancers block the coast path.", "My rounds end at the first bend." },
	},
	{
		"chasse",
		38,
		"brigand_du_phare",
		q = { "La veuve du gardien", "The keeper's widow" },
		fr = { "Des brigands campent au pied du phare.", "On n'ose plus monter l'huile." },
		en = {
			"Brigands are camped at the foot of the lighthouse.",
			"Nobody dares carry the oil up.",
		},
	},
	{
		"recolte",
		27,
		"membrures",
		q = { "Le calfat", "The caulker" },
		fr = { "Une barque attend ses membrures.", "La marée d'équinoxe n'attendra pas." },
		en = { "A boat is waiting for its ribs.", "The equinox tide will not wait." },
	},
	{
		"recolte",
		33,
		"embruns",
		q = { "La guérisseuse du port", "The harbour healer" },
		fr = { "Les marins reviennent les mains fendues par le sel.", "Mon onguent est fini." },
		en = { "Sailors come home with salt-split hands.", "My salve has run out." },
	},
	{
		"recolte",
		39,
		"cordages",
		q = { "Le cordier", "The ropemaker" },
		fr = { "Trois amarres ont cédé dans la même nuit.", "Il me faut de quoi tordre." },
		en = { "Three moorings snapped in one night.", "I need something to twist." },
	},
	{
		"recolte",
		45,
		"ferraille",
		q = { "La forgeronne du quai", "The quayside smith" },
		fr = { "Les ancres à réparer s'empilent.", "La forge a faim." },
		en = { "Anchors in need of repair are piling up.", "The forge is hungry." },
	},
	{
		"livraison",
		29,
		{ "port_de_mareval", "anse_aux_mouettes" },
		q = { "La factrice", "The postwoman" },
		fr = {
			"Porter le courrier du port à l'Anse-aux-Mouettes.",
			"La route est longue et mon genou court.",
		},
		en = { "Carry the harbour post to Gull Cove.", "The road is long and my knee is short." },
	},
	{
		"livraison",
		37,
		{ "port_de_mareval", "semaphore_haut_vent" },
		q = { "Le guetteur", "The lookout" },
		fr = {
			"Monter des fanions neufs au Sémaphore de Haut-Vent.",
			"Les navires ne lisent plus rien.",
		},
		en = { "Take new flags up to the High Wind signal tower.", "Ships cannot read a thing." },
	},
	{
		"exploration",
		32,
		{ "cimetiere_des_nefs" },
		q = { "L'armateur", "The shipowner" },
		fr = {
			"Aller voir ce que la tempête a déplacé au Cimetière des Nefs.",
			"Une de mes coques y dort.",
		},
		en = { "See what the storm moved at the Ship Graveyard.", "One of my hulls rests there." },
	},
	{
		"exploration",
		44,
		{ "arches_du_geant", "semaphore_haut_vent" },
		q = { "La pilote", "The harbour pilot" },
		fr = { "Reconnaître les Arches puis le Sémaphore.", "Je retrace les amers de la côte." },
		en = { "Scout the Arches, then the signal tower.", "I am redrawing the coast's sea marks." },
	},
	{
		"donjon",
		34,
		"galeries_du_phare",
		q = { "Le maire du port", "The harbour mayor" },
		fr = {
			"Traverser les Galeries du Phare jusqu'à la dernière salle.",
			"L'eau y monte d'une façon qui m'inquiète.",
		},
		en = {
			"Cross the Lighthouse Galleries to the last chamber.",
			"The water rises in there in a way I dislike.",
		},
	},
	{
		"boss",
		40,
		"galeries_du_phare",
		q = { "Le vieux plongeur", "The old diver" },
		fr = {
			"Le maître des galeries a repris ses aises. Le remettre à sa place.",
			"Je ne plonge plus tant qu'il est là.",
		},
		en = {
			"The lord of the galleries has grown bold. Put it back in its place.",
			"I will not dive while it is there.",
		},
	},
}

return region
