--!strict
-- Administrateurs du jeu, identifiés uniquement par leur UserId (nombre entier positif). Un nom de
-- compte peut être changé par le joueur : il n'est jamais utilisé pour accorder un droit.
--
-- La liste est volontairement VIDE. Tant qu'elle ne contient aucun identifiant, aucune commande
-- d'administration n'est activée (voir AdminPolicy.commandsEnabled) et seul Studio ouvre les remotes de test.
--
-- Pour ajouter le créateur : ouvrir son profil Roblox, relever le nombre de l'adresse
-- roblox.com/users/<UserId>/profile, puis le placer dans `adminUserIds` ci-dessous.
-- Ne jamais écrire ici un nom de compte, ni un identifiant qui ne vient pas du profil concerné.

return {
	adminUserIds = {} :: { number },
}
