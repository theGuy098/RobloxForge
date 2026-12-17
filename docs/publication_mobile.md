# Publier le jeu et l'essayer sur téléphone

**État au 17/12/2026 : le jeu n'a pas été publié par Claude.** Le code est dans le dépôt GitHub ; une place Studio « Orrevane »
existe chez toi (la synchronisation du 13/12 est décrite dans `docs/sync_studio.md`), mais je ne sais pas si elle est publiée ni
si elle contient le dernier code. Aucun outil ne me permet d'ouvrir Studio, et la clé Open Cloud actuelle n'a que la permission « Assets ».

## Option A — depuis un ordinateur (la plus simple)
1. Installe Rojo (`rojo.space`) et le plugin Rojo dans Studio ; ouvre le dépôt (`git pull`).
2. Dans le dossier du dépôt : `rojo serve`, puis dans Studio (place vide ou « Orrevane ») : plugin Rojo → **Connect**. Les scripts se synchronisent.
   - Autre voie : `rojo build default.project.json -o RobloxForge.rbxlx`, puis dans Studio **File → Open from File**.
3. Studio → **Game Settings** : *Basic Info → Devices* : coche **Phone**, *Security → Enable Studio Access to API Services* (pour tester les sauvegardes), *Permissions → Privacy* : **Private** (ou Friends).
4. **File → Publish to Roblox** (Create new / Update). Choisis ton compte.
5. Sur le téléphone : app Roblox connectée au **même compte** → onglet *Créations/Profil* ou recherche du nom → **Jouer**. Une expérience privée n'apparaît que pour toi.
6. Si Studio a un « Mobile Emulator » (onglet Test → Device) : essaie d'abord là, ça évite des allers-retours.

## Option B — sans ordinateur (je publie depuis mon environnement)
1. Sur ton téléphone, navigateur → `create.roblox.com` → **Creations → Create → Experience** (nom, privé). Note le **Universe ID** et le **Place ID** (page de l'expérience → menu « Copy… »).
2. Creator Hub → **Credentials** → nouvelle clé : permission **Places → Write** (système « Places », *universe-places:write*) sur cette expérience ; IP `0.0.0.0/0`, expiration courte.
3. Tu me donnes les deux identifiants et la clé (comme pour l'envoi d'assets).
4. Je construis la place (`rojo build`) et je la publie par l'API Place Publishing (`POST /universes/v1/{universeId}/places/{placeId}/versions?versionType=Published`).
5. Tu ouvres l'expérience depuis l'app Roblox.

Limites honnêtes : jamais testé en Studio ; au premier lancement des erreurs de démarrage sont probables (nouveaux services, chargement des armures par identifiants, terrain/grottes). Envoie-moi le texte des erreurs (Studio : fenêtre Output ; téléphone : tu peux jouer en Studio sur ordinateur pour les lire), je corrige.
