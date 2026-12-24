--!strict
-- Choix d'histoire faits au bout d'un donjon. Côté serveur seulement : le client ne lit jamais les issues à l'avance.
-- `after` : quête d'histoire à avoir finie pour que le choix soit proposé (un ami de passage n'y touche pas).
-- `gives` : ce que la scène de la quête aurait donné, versé ici quand le choix se fait dans le donjon.

return {
	cave_qui_respire = {
		flag = "dormeur",
		quest = "c0_07",
		after = "c0_05",
		values = { "tue", "libre" },
		-- Où l'on choisit, dans la salle du boss : au museau de la bête, ou à la vieille grille du fond.
		spots = { tue = "boss", libre = "gate" },
		gives = {
			tue = { { id = "lingot_fer", count = 4 } },
			libre = {},
		} :: { [string]: { { id: string, count: number } } },
	},
}
