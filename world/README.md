# Générateur du monde

Scripts exécutés dans Studio en mode Edit (via le MCP, `execute_luau`), dans l'ordre :

1. `01_terrain.luau` : relief 3072×3072 (efface le terrain existant).
2. `02_villes.luau` : Anse-aux-Mouettes, Port de Mareval, Brèchemoulin, PNJ, apparition (recrée `Workspace.World`).
3. `03_vegetation.luau` : arbres, rochers, points de récolte, camps de monstres (à lancer après `02`).
4. `05_lumiere.luau` : éclairage, atmosphère, nuages.

Graines fixes : relancer donne le même monde. Toute retouche faite à la main dans `Workspace.World` est perdue si on relance `02`.

Le lieu est enregistré dans `Orrevane.rbxl` à la racine (non versionné).
