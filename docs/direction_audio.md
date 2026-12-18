# Direction audio de RobloxForge

Ce document fixe la musique à composer ou trouver, les règles de mixage et de transition, et ce qui
reste à fournir. Il décrit l'état du code au moment de l'écriture. Rien n'est encore testé dans Studio :
les décisions de transition sont vérifiées par les tests Lune, pas à l'oreille.

## 1. Architecture

| Fichier | Rôle | Statut |
|---|---|---|
| `src/shared/data/MusicData.lua` | Pistes logiques, volumes, fondus, délais | Données seules |
| `src/shared/logic/MusicDirector.lua` | Choix de la piste selon le contexte, avec hystérésis | Logique pure |
| `src/client/controllers/MusicController.lua` | Lit le contexte toutes les 0,5 s, joue en fondu croisé | Client, non branché |
| `src/shared/logic/Footsteps.lua` | Famille de sol, cadence, variations, audition, plafond | Logique pure, non branché |
| `src/shared/logic/AssetPreload.lua` | Priorités, lots de 25, délai de 8 s, replis | Logique pure, non branché |
| `tools/assets/verify_assets.py` | Contrôle des registres d'identifiants | Outil |
| `docs/assets_registre.md` | Résultat du contrôle hors ligne | Généré |

Aucun de ces modules n'est encore branché : `init.client.lua` et les autres fichiers partagés sont
à compléter par l'orchestrateur (voir le rapport `docs/rapports_agents/W6_T3_audio_assets.md`).

## 2. Plan musical

Chaque piste est un identifiant logique (`musique_…`). Tant que `assetId` vaut `nil`, la piste est
silencieuse. Les durées sont des cibles de composition ; une piste en boucle doit se refermer sans
couture.

### 2.1 Pistes par état

| Clé | Quand | Durée cible | Boucle | Ambiance (mots de référence) |
|---|---|---|---|---|
| `musique_menu` | Menu d'arrivée | 2 min 30 à 3 min 30 | oui | Calme, accueillant, cordes et vent doux ; reprend la piste existante `musicMenu` si elle est conservée |
| `musique_ville` | Villes et hameaux | 1 min 30 à 2 min 30 | oui | Chaleureux, petites percussions de marché, luth, voix lointaines |
| `musique_nuit` | Nuit hors ville et hors combat | 2 min à 3 min | oui | Lent, bleuté, nappes de synthé doux, flûte basse, silence entre les notes |
| `musique_grotte` | Intérieur des grottes du plateau | 2 min à 3 min | oui | Sombre, bourdons très graves, gouttes d'eau, écho long, peu de mélodie |
| `musique_combat` | Monstre hostile à moins de 40 studs, ou action de combat | 1 min 30 à 2 min | oui | Rythme ferme, cordes en pizzicato, percussions sèches, cuivre court |
| `musique_boss` | Boss proche | 2 min à 2 min 30 | oui | Plus lourd que le combat, chœur grave, cor, montée de tension |
| `musique_victoire` | Dix secondes après la chute d'un boss | 10 à 15 s | non | Fanfare brève, résolution harmonique, pas de boucle |

### 2.2 Pistes d'exploration par région

Une piste par région de `ContinentData.regions`. Une région inconnue ou la haute mer prend
`musique_exploration_generique`.

| Clé | Région | Ambiance (mots de référence) |
|---|---|---|
| `musique_exploration_rives` | Rives | Côtier, mouettes lointaines, guitare de bois, pulsation lente |
| `musique_exploration_champs_de_sel` | Champs de sel | Plaine blanche, cuivres sourds, cordes étirées, sécheresse |
| `musique_exploration_sylve_grise` | Sylve grise | Forêt, flûtes, bois, rythme de marche, tons gris-vert |
| `musique_exploration_brume_noire` | Brume noire | Brouillard, nappes sombres, chuchotements filtrés, lenteur |
| `musique_exploration_col_noir` | Col noir | Montagne, cor lointain, percussions espacées, vent de crête |
| `musique_exploration_sablerune` | Sablerune | Désert, oud, percussions sèches, mélodie modale |
| `musique_exploration_cendres_vives` | Cendres vives | Volcanique, basses profondes, crépitements, tension douce |
| `musique_exploration_couronne_blanche` | Couronne blanche | Neige, cloches lointaines, chœur étouffé, clarté froide |
| `musique_exploration_antique_couronne` | Antique couronne | Ruines royales, orgue, chœur, solennité |
| `musique_exploration_generique` | Haute mer, zones inconnues | Neutre, cordes légères, sans identité de lieu |

Chaque piste d'exploration dure 2 min 30 à 3 min 30 et boucle. Entre deux régions, le joueur entend un
silence de 5 à 25 s, tiré de façon déterministe (`MusicDirector.silenceFor`).

### 2.3 Références de style

Les références sont décrites en mots, pour guider le créateur sans copier une œuvre existante. Une
piste doit tenir seule, sans décalage visible avec les autres régions : une même tonalité de base
et un même tempo de référence (environ 80 à 90 BPM) facilitent les transitions.

## 3. Règles de transition

Ces règles sont codées dans `MusicDirector` et couvertes par `tests/MusicDirector.spec.lua`.

- **Priorité** : menu, victoire, boss, combat, grotte, ville, nuit, exploration. Le premier état vrai
  l'emporte.
- **Combat** : il ne retombe en exploration qu'après 8 s sans action et sans monstre hostile proche.
- **Délai** : deux changements de piste sont séparés d'au moins 12 s. Le boss est la seule exception.
- **Silence** : entre deux régions d'exploration uniquement, de 5 à 25 s. Pas de silence entre un combat
  et l'exploration, ni entre une ville et l'exploration.
- **Fondus** : aucun fondu n'est inférieur à 0,8 s. Le fondu d'entrée et de sortie est propre à chaque piste
  (`MusicData.tracks`).
- **Monstres passifs** : la faune pacifique (attribut `Passive`) ne déclenche jamais la musique de combat.

## 4. Mixage

Le mixage passe par les `SoundGroup` créés par `AudioMixController` : `Master`, `Music`, `Effects`,
`Voices`, `Ambience`, `UI`. Les réglages du joueur sont les attributs `Mix_<groupe>`.

| Paramètre | Valeur | Source |
|---|---|---|
| Gain d'un groupe | (master × groupe)², soit 0,25 pour la musique à réglage par défaut | `AudioMix.gain` |
| Musique à réglage par défaut | 0,5 (soit 0,25 de gain effectif) | `AudioMix.defaults` |
| Baisse pendant une réplique de PNJ | −8 dB sur la musique et les ambiances | `AudioMix.DUCK_DB` |
| Attaque de la baisse | 0,15 s | `AudioMix.DUCK_ATTACK` |
| Retour après la réplique | 0,6 s | `AudioMix.DUCK_RELEASE` |
| Coupure en arrière-plan | 0,2 s | `AudioMix.FOCUS_FADE_OUT` |
| Retour dans le jeu | 1,5 s | `AudioMix.FOCUS_FADE_IN` |

**Point à trancher** : les volumes de `MusicData` sont des volumes de piste, avant le gain du groupe.
Une piste à 0,28 sort donc à environ 0,07 avec les réglages par défaut. Les pistes actuelles de
`SfxController` (menu et exploration) ne passent pas par le groupe `Music` et sortent à 0,28. Il faut
choisir : soit relever les volumes de `MusicData` d'environ quatre fois, soit ne pas router la musique
par le groupe. Ce choix doit être fait avant le premier essai en Studio.

## 5. Pas

- **Familles** : herbe, terre, pierre, bois, métal, neige, sable, eau, tapis. Un matériau inconnu
  prend la terre.
- **Cadence** : longueur de pas de 2,4 studs à la marche et 3,2 studs à la course, bornée entre 0,22 s et
  0,9 s. À l'arrêt (moins de 1 stud/s), aucun pas.
- **Variantes** : quatre sons par famille (`step_<famille>_<1..4>`). Chaque pas reçoit une variation déterministe
  de ±12 % de volume et ±6 % de hauteur.
- **Audition** : pleine intensité jusqu'à 10 studs, nulle à partir de 45 studs.
- **Plafond** : 8 pas simultanés sur ordinateur, 4 sur mobile.
- **Identifiants** : logiques. Les pas du personnage restent ceux de Roblox tant qu'aucun son n'est fourni.

## 6. Préchargement

- **Priorité 1** : interface, sons de combat de base, armes équipées, assets marqués critiques.
- **Priorité 2** : assets de la zone courante.
- **Priorité 3** : le reste.
- **Lots** : 25 assets au plus, jamais deux priorités dans un même lot, ordre alphabétique pour un plan identique
  d'un client à l'autre.
- **Délai** : un asset qui ne répond pas dans les 8 s est abandonné et remplacé par son repli
  (`AssetPreload.fallbackFor`) : `silence` pour les sons, `boite_neutre` pour les modèles, `texture_unie`
  pour les textures.

## 7. Ce qui reste à fournir

1. **Musiques** : les 17 pistes de `MusicData.tracks` sans identifiant (9 explorations régionales, une
   exploration générique, une menu, une ville, une nuit, une grotte, un combat, un boss, une victoire). Format
   audio à fournir : mp3 ou ogg, stéréo, 44,1 kHz, boucle propre pour les pistes en boucle.
2. **Sons de pas** : 9 familles × 4 variantes = 36 sons `step_<famille>_<n>`.
3. **Identifiants Open Cloud** : une fois les fichiers envoyés, reporter les identifiants dans
   `MusicData.lua` (champ `assetId`, forme `rbxassetid://…`).
4. **Voix des PNJ** : 219 répliques sur 315 n'ont pas encore d'identifiant (voir `docs/assets_registre.md`).
5. **Licences** : chaque piste doit venir d'une source dont la licence autorise l'usage commercial dans
   un jeu Roblox. Consigner la provenance dans la même table que les identifiants.

## 8. Points à valider en Studio

- Le volume final de la musique (point du mixage ci-dessus).
- Le doublon entre `SfxData.music` (menu et exploration, jouées par `SfxController`) et `MusicController`.
  Une fois les pistes fournies, il faut retirer l'une des deux pour ne pas jouer deux musiques à la fois.
- Le fondu croisé entre deux régions, à l'oreille, sur téléphone.
- Les longueurs de pas (2,4 et 3,2 studs) : elles sont des estimations, à comparer au déplacement réel du
  personnage.
- Le seuil de 40 studs des monstres hostiles, qui peut être trop large dans les camps.
- La propriété `Sound.Looped` utilisée pour les boucles : acceptée par luau-lsp avec les définitions du dépôt,
  mais non vérifiée dans Studio.
