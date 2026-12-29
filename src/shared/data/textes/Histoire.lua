--!strict
-- Textes de l'histoire. Les phrases du récit s'écrivent dans data/histoire/, français et anglais côte à côte ;
-- ici, on y ajoute seulement les mots de l'interface (panneau de dialogue, messages, journal).

local Recit = (require :: any)(
	if game ~= nil then script.Parent.Parent.histoire.Recit else "../histoire/Recit"
)

local fr: { [string]: string } = {
	hist_continuer = "Continuer",
	hist_discuter = "Discuter",
	hist_partir = "Plus tard",
	hist_suite = "La suite s'écrit encore",
	hist_quete_finie = "Quête accomplie : %s",
	hist_quete_debut = "Nouvelle quête : %s",
	hist_chapitre_fini = "Fin du chapitre : %s",
	hist_plus_tard = "Haldren : « Reviens quand tes mains sauront. » (niveau %d)",
	hist_refus_not_enough_items = "Il te manque quelque chose.",
	hist_refus_choice_locked = "Tu as déjà choisi. On ne revient pas dessus.",
	hist_refus_book_limit = "Ton sac de livres est plein.",
	hist_refus_choice_unavailable = "Ce n'est plus possible.",
	hist_refus_autre = "Un instant... Réessaie.",
	hist_retour = "Des charretiers te prennent avec eux. Le Val d'Aube, enfin.",
}
local en: { [string]: string } = {
	hist_continuer = "Continue",
	hist_discuter = "Talk",
	hist_partir = "Later",
	hist_suite = "The rest is still being written",
	hist_quete_finie = "Quest complete: %s",
	hist_quete_debut = "New quest: %s",
	hist_chapitre_fini = "End of chapter: %s",
	hist_plus_tard = 'Haldren: "Come back when your hands know." (level %d)',
	hist_refus_not_enough_items = "You're missing something.",
	hist_refus_choice_locked = "You've already chosen. There's no taking it back.",
	hist_refus_book_limit = "Your book bag is full.",
	hist_refus_choice_unavailable = "That's no longer possible.",
	hist_refus_autre = "One moment... Try again.",
	hist_retour = "Some carters give you a ride. Val d'Aube at last.",
}
for key, text in Recit.textes.fr do
	fr[key] = text
	en[key] = Recit.textes.en[key]
end

return { fr = fr, en = en }
