--!strict
-- La matrice des liens (PD §22.1) : une ligne par système. tests/Liens.spec.lua échoue si un système a moins
-- de trois liens. `receives` : ce qui le nourrit ; `gives` : ce qu'il nourrit.

export type System = { id: string, name: string, receives: { string }, gives: { string } }

local SystemLinks = {}

-- stylua: ignore
SystemLinks.list = {
	{ id = "combat", name = "Combat", receives = { "forge", "regions", "classes" }, gives = { "recolte", "amitie", "histoire" } },
	{ id = "recolte", name = "Récolte", receives = { "regions" }, gives = { "forge", "marche", "chantiers" } },
	{ id = "forge", name = "Forge et métiers", receives = { "recolte", "combat", "maitre_apprenti" }, gives = { "combat", "marche", "lieux", "chantiers" } },
	{ id = "cuisine", name = "Cuisine et pêche", receives = { "recolte", "regions" }, gives = { "groupe", "chantiers", "evenements" } },
	{ id = "classes", name = "Classe et voie", receives = { "secrets", "histoire" }, gives = { "combat", "secrets" } },
	{ id = "tour", name = "La Tour", receives = { "histoire" }, gives = { "groupe", "guilde", "contrats" } },
	{ id = "marche", name = "Marché et transport", receives = { "forge", "recolte" }, gives = { "crime", "contrats" } },
	{ id = "contrats", name = "Boutiques et contrats", receives = { "forge", "tour" }, gives = { "crime", "marche" } },
	{ id = "crime", name = "Crime et prison", receives = { "marche", "lieux" }, gives = { "secrets", "factions" } },
	{ id = "factions", name = "Factions", receives = { "histoire", "crime" }, gives = { "marche", "secrets" } },
	{ id = "mort", name = "Mort", receives = { "combat", "regions", "crime" }, gives = { "reparation", "cuisine" } },
	{ id = "reparation", name = "Réparation", receives = { "mort", "combat", "evenements" }, gives = { "forge" } },
	{ id = "maitre_apprenti", name = "Maître et apprenti", receives = { "forge", "histoire" }, gives = { "forge", "honneurs" } },
	{ id = "guilde", name = "Guilde et étage", receives = { "contrats", "chantiers" }, gives = { "lieux", "cuisine" } },
	{ id = "lieux", name = "Lieux à tenir", receives = { "guilde", "forge" }, gives = { "marche", "recolte" } },
	{ id = "chantiers", name = "Grands chantiers", receives = { "recolte", "forge", "cuisine" }, gives = { "marche", "honneurs", "regions" } },
	{ id = "evenements", name = "Événements", receives = { "histoire", "secrets" }, gives = { "recolte", "reparation", "forge" } },
	{ id = "amitie", name = "Amitié", receives = { "groupe", "combat" }, gives = { "secrets", "cuisine" } },
	{ id = "secrets", name = "Secrets et quêtes rares", receives = { "classes", "factions", "amitie" }, gives = { "classes", "histoire" } },
	{ id = "donjons", name = "Donjons", receives = { "histoire", "forge" }, gives = { "forge", "combat" } },
	{ id = "honneurs", name = "Honneurs", receives = { "chantiers", "lieux", "forge" }, gives = { "tour" } },
	{ id = "histoire", name = "Histoire", receives = { "combat", "secrets" }, gives = { "tour", "donjons", "factions" } },
	{ id = "regions", name = "Règle de région", receives = { "forge", "cuisine" }, gives = { "combat", "mort", "recolte" } },
	{ id = "groupe", name = "Groupe", receives = { "tour" }, gives = { "combat", "donjons" } },
} :: { System }

return SystemLinks
