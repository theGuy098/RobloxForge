--!strict
-- Astuces de l'écran de chargement. Données seules, sans logique (voir shared/logic/LoadingTips.lua).
-- platform : "all" (partout), "pc" (clavier et souris) ou "touch" (mobile, tactile).
-- Chaque astuce doit rester vraie d'après docs/ et src/shared/data : en cas de doute, formulation générale.

export type Tip = { text: string, platform: "all" | "pc" | "touch" }

local tips: { Tip } = {
	-- Monnaie, progression et stats
	{
		text = "Les écus servent aux achats chez les marchands et à la forge : gardez-en une réserve.",
		platform = "all",
	},
	{
		text = "Chaque niveau vous donne 3 points de stats à répartir selon le style de votre personnage.",
		platform = "all",
	},
	{
		text = "Aucune stat ne peut absorber plus de 60 % de vos points : diversifiez pour rester solide.",
		platform = "all",
	},
	{
		text = "La réattribution des points de stats est payante : réfléchissez avant de répartir les premiers.",
		platform = "all",
	},
	{
		text = "Tous les 100 niveaux, un palier d'avancement renforce plusieurs stats à la fois.",
		platform = "all",
	},
	{
		text = "Vos compétences progressent avec l'usage : plus vous les utilisez, plus elles gagnent en expérience.",
		platform = "all",
	},

	-- Classes
	{
		text = "Une classe se définit par sa rareté : commune, rare, épique ou légendaire.",
		platform = "all",
	},
	{
		text = "Un livre de classe permet d'équiper la classe visée ; vous pouvez aussi le revendre sur le marché.",
		platform = "all",
	},
	{
		text = "Les classes communes s'achètent chez les PNJ, tandis que les rares se méritent par les quêtes.",
		platform = "all",
	},
	{
		text = "Les quêtes de rareté peuvent ouvrir l'accès à des classes rares, épiques ou légendaires.",
		platform = "all",
	},

	-- Forge, métiers et fabrication
	{
		text = "La forge de Brèchemoulin, cité de forge, regroupe la forge, l'atelier et le moulin.",
		platform = "all",
	},
	{
		text = "Le forgeron de la forge propose des armes simples dès le début de votre aventure.",
		platform = "all",
	},
	{
		text = "Monter le niveau de votre forge améliore les raretés des objets que vous obtenez.",
		platform = "all",
	},
	{
		text = "Les objets de haute rareté sont plus difficiles à obtenir : la patience finit par payer.",
		platform = "all",
	},
	{
		text = "Les métiers de récolte, mineur, bûcheron ou pêcheur, fournissent les matériaux de vos fabrications.",
		platform = "all",
	},
	{
		text = "Le bois se transforme en planche : transformez vos ressources avant de les utiliser.",
		platform = "all",
	},
	{
		text = "Les matériaux sont classés par niveau, de 1 à 8 : les plus élevés servent aux objets les plus puissants.",
		platform = "all",
	},
	{
		text = "Consultez la fiche d'un objet pour lire son histoire et ses caractéristiques.",
		platform = "all",
	},
	{
		text = "Une pièce d'armure se définit par sa matière et son emplacement : trois de chaque, plus de cent pièces.",
		platform = "all",
	},
	{
		text = "La couleur du cadre d'un objet indique sa rareté : commune, rare, épique ou légendaire.",
		platform = "all",
	},

	-- Économie et serveurs
	{
		text = "Le marché permet d'acheter et de vendre entre joueurs, avec une offre partagée par tous les serveurs.",
		platform = "all",
	},
	{
		text = "Les joueurs de puissance comparable partagent un même serveur : vous retrouvez des rivaux à votre niveau.",
		platform = "all",
	},
	{
		text = "Les nouveaux joueurs bénéficient de protections en début de partie : profitez-en pour explorer.",
		platform = "all",
	},
	{
		text = "Les transferts entre continents se font par bateau ou par navire.",
		platform = "all",
	},
	{
		text = "Un nouveau continent se débloque tous les deux avancements de votre personnage.",
		platform = "all",
	},

	-- Monde, zones et exploration
	{
		text = "Les villages et les cités sont des zones sûres : préparez-vous-y avant de repartir en chasse.",
		platform = "all",
	},
	{
		text = "La minimap affiche votre position, et le nom du lieu apparaît juste en dessous.",
		platform = "all",
	},
	{
		text = "En entrant dans une nouvelle ville ou zone de chasse, son nom s'affiche brièvement en grand.",
		platform = "all",
	},
	{
		text = "Les niveaux indiqués pour une zone donnent la difficulté des ennemis : vérifiez-les avant d'avancer.",
		platform = "all",
	},
	{
		text = "Les coffres et les grottes peuvent cacher du butin : explorez les recoins avant de repartir.",
		platform = "all",
	},
	{
		text = "Le bestiaire recense les créatures rencontrées au fil de vos explorations.",
		platform = "all",
	},

	-- Combat et PNJ
	{
		text = "Un boss affiche une barre de vie dédiée à l'écran : concentrez-vous sur ses attaques.",
		platform = "all",
	},
	{
		text = "Avant une chasse, emportez des consommables : une préparation vaut mieux qu'un retour précipité.",
		platform = "all",
	},
	{
		text = "Les consommables se trouvent dans l'inventaire : gardez-en pour les combats difficiles.",
		platform = "all",
	},
	{
		text = "Parler aux PNJ fait avancer les quêtes annexes : leurs dialogues valent souvent la lecture.",
		platform = "all",
	},
	{
		text = "Les quêtes annexes complètent votre progression : n'hésitez pas à les accepter.",
		platform = "all",
	},
	{
		text = "Les marchands de la boutique proposent des armes et des objets pour bien démarrer.",
		platform = "all",
	},

	-- Raccourcis clavier (PC)
	{
		text = "Sur PC, la touche I ouvre l'inventaire, C le personnage et K les classes.",
		platform = "pc",
	},
	{ text = "Sur PC, la touche F ouvre la forge, J l'atelier et M le marché.", platform = "pc" },
	{
		text = "Sur PC, la touche N ouvre la page du Destin et B celle de l'arsenal.",
		platform = "pc",
	},
	{
		text = "Sur PC, la touche Q esquive, tandis que R et G lancent vos compétences.",
		platform = "pc",
	},

	-- Mobile (tactile)
	{
		text = "Sur mobile, les commandes de combat s'affichent à l'écran, à portée du pouce.",
		platform = "touch",
	},
	{
		text = "Sur mobile, touchez un PNJ ou un objet proche pour interagir avec lui.",
		platform = "touch",
	},
	{
		text = "Sur mobile, toutes les pages du menu restent accessibles sans clavier.",
		platform = "touch",
	},
	{
		text = "Sur mobile, les zones tactiles sont dimensionnées pour un usage au pouce.",
		platform = "touch",
	},
}

return tips
