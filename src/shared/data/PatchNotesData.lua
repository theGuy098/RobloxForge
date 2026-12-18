--!strict
-- Notes de patch affichables en jeu. Une entrée par version, la plus ancienne en premier.
-- Format et règles de comparaison : voir shared/logic/PatchNotes.lua.
-- Contenu établi uniquement d'après docs/journal.md et docs/rapports_agents/ : chaque ligne correspond
-- à un système écrit dans le dépôt. Rien n'est promis au-delà de ce qui est listé ici.
-- Les chiffres d'équilibrage sont ceux validés par le créateur (journal du 2026-12-09) ; l'essai réel
-- en Studio reste à faire pour chaque système avant l'ouverture au public.

return {
	{
		version = "0.1.0",
		date = "2026-12-09",
		title = "Première version jouable (test fermé)",
		sections = {
			{
				kind = "ajouts",
				items = {
					"Tutoriel guidé des premières minutes : un indice après 90 secondes d'attente, puis un bouton « passer » après 3 minutes.",
					"Quête principale et journal de quêtes.",
					"Altérations d'état pendant les combats.",
					"Pénalité de mort douce et usure de l'équipement (durabilité).",
					"Retours de frappe : effets visuels et sonores lors des coups.",
					"Succès, classements et réputation.",
					"Enchantements, cuisine, alchimie et maîtrise des métiers.",
					"Donjons instanciés, boss mondiaux planifiés et événements saisonniers.",
					"Tables de butin avec système de pitié et partage du butin en groupe.",
					"Verrouillage de cible, montures et planeur.",
					"Dialogues à embranchements, emplois du temps des habitants et journal de lore.",
					"Maison personnelle et points d'intérêt.",
					"Groupes, guildes et chat.",
					"Boss à plusieurs phases, avec annonce de leurs attaques.",
					"Cycle jour et nuit, météo par région et zones de danger.",
					"Récompense quotidienne, sans punition si l'on oublie un jour.",
					"Commandes tactiles et interface adaptée au mobile.",
					"Mixage audio et options d'accessibilité.",
					"Carte du joueur et barre de menu : Inventaire (I), Personnage (C), Classes (K).",
				},
			},
			{
				kind = "corrections",
				items = {
					"Un excès de clics d'attaque est ignoré au lieu d'exclure le joueur : seul un véritable déluge de requêtes est sanctionné.",
					"Le client n'envoie plus d'attaque plus vite que la cadence autorisée : un clic ne produit plus deux attaques.",
				},
			},
			{
				kind = "equilibrage",
				items = {
					"Points de départ : 10 points par statistique dès le niveau 1.",
					"Plafond de 60 % par statistique.",
					"Au-delà du niveau 300, un plateau de 4 heures par niveau.",
					"Taxe de vente du marché : 12 % (6 % avec l'abonnement VIP) ; frais d'annonce : 2,5 % (1 % avec le VIP).",
				},
			},
		},
	},
}
