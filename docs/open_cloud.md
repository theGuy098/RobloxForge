# Connecter Roblox Open Cloud à l'environnement de Claude — guide pas à pas

Ce document explique **pourquoi** j'ai besoin d'Open Cloud, **ce que je ferais avec**, et **comment** le brancher sans jamais
exposer ta clé. Tout est à faire **par toi** (je n'ai pas le droit de créer une clé ni de la voir). Compte ~15 minutes.

> Règle d'or : **ne colle jamais ta clé dans le chat, dans un fichier du dépôt, ni dans un commit.** Elle se saisit
> uniquement dans le formulaire sécurisé de l'environnement (étape 5). Je ne vois jamais sa valeur : le proxy de l'environnement
> l'ajoute lui-même aux requêtes vers `apis.roblox.com`.

---

## 1. À quoi ça me sert (et à quoi ça ne sert pas)

Roblox n'accepte pas les fichiers audio/images/modèles « posés dans le dépôt » : ils doivent être **envoyés** sur ton compte
(ou ton groupe), ce qui donne un **identifiant d'asset** (`rbxassetid://123456`). Sans identifiant, le jeu reste muet / sans texture.
Open Cloud est l'API officielle qui permet de le faire **depuis mon environnement**, sans Studio.

Ce que j'enverrais (l'outil `tools/assets/upload.py` existe déjà, il n'a jamais été lancé) :

| Famille | Dossier source | Type Roblox | Résultat | Utilisé par |
|---|---|---|---|---|
| **Voix des PNJ** (315 mp3 anglais) | `art/audio/voix/**/*.mp3` | Audio | `art/audio/voix/assets.json` (fichier → id) | `gen_npc_voices.py` → `NpcVoices.lua` → `NpcVoiceController` |
| Bruitages (SFX, ogg) | `art/audio/sfx/*.ogg` | Audio | `art/audio/asset_ids.json` | `tools/sfx/export_lua.py` → `SfxData` |
| Textures d'effets (VFX) | `art/vfx/textures/*.png` | Decal | `art/vfx/texture_ids.json` | VfxController |
| Textures d'armures | `art/armor/textures/*.png` | Decal | `art/armor/texture_ids.json` | ArmorBuilder |

Ce que je **ne** peux **pas** faire avec Open Cloud (et que tu dois donc faire dans Studio) :
- Importer les **GLB d'armures** (`art/armor/glb/`) et **de monstres** (`art/export/…`) comme MeshParts et les ranger dans
  `ReplicatedStorage` : l'API Assets accepte des modèles, mais l'extraction des MeshParts et le placement dans le DataModel
  se font dans Studio (voir `docs/armures_meshpart.md`, `docs/sync_studio.md`).
- Tester le jeu (Play, mobile, performances) : aucune API ne le permet.
- Publier le lieu (place) : possible via Open Cloud (« Place Publishing »), **non prévu** pour l'instant ; je ne le ferai
  que si tu me le demandes explicitement.

---

## 2. Prérequis côté compte Roblox

1. Un compte Roblox avec **vérification d'identité / e-mail** : l'envoi d'audio exige un compte vérifié ; sans cela l'API
   refuse (`403`/`PERMISSION_DENIED`).
2. **Quotas** : Roblox limite le nombre d'envois d'audio et d'images par mois selon la vérification du compte et la durée des
   audios. Mes 315 répliques durent ~1–2 s chacune ; vérifie ton quota actuel (Creator Hub → Assets/Monétisation) avant de tout
   envoyer. Si le quota est atteint, l'outil échoue proprement et **reprend où il s'est arrêté** au prochain lancement.
3. **Modération** : tout audio/image est modéré par Roblox (quelques secondes à quelques heures). Un asset « en attente »
   n'est pas encore jouable ; un asset rejeté doit être régénéré. Mes répliques sont des phrases anodines de PNJ.
4. Décider **où ranger les assets** : sur ton **compte utilisateur** (simple, par défaut) ou sur un **groupe** (nécessaire si
   le jeu appartient à un groupe : les assets doivent appartenir au même propriétaire que le jeu pour être lisibles).

> Si le jeu est publié sous un groupe : utilise l'ID du groupe à l'étape 6 et la clé du groupe (étape 3).

---

## 3. Créer la clé API (Creator Hub)

1. Va sur **https://create.roblox.com/dashboard/credentials** (connecté à ton compte, ou au groupe via le sélecteur en haut).
2. Clique **« Create API Key »** et remplis :
   - **Name** : `RobloxForge-assets` (n'importe quoi de reconnaissable).
   - **Owner** : ton compte (ou le groupe).
3. **Access Permissions → Add API System → choisis « Assets »** puis coche **uniquement** :
   - ✅ **Read** (lire l'état d'un envoi) et ✅ **Write** (créer des assets).
   - Ne coche **rien d'autre** (pas DataStore, pas Universe, pas Places) : moindre privilège.
   - Sous la ligne « Assets », la liste d'**Experiences** peut rester « all »; les assets, eux, appartiennent au propriétaire.
4. **Security → Accepted IP Addresses** :
   - Les adresses de sortie de mon conteneur **ne sont pas fixes** et ne peuvent pas être garanties. Mets **`0.0.0.0/0`**
     (toutes) — acceptable car la clé n'a que « Assets Read/Write » ; sinon la clé sera refusée (`403` « IP not allowed »).
   - Si tu préfères restreindre : n'envoie qu'en lançant l'outil **sur ta machine** (étape 9, option B).
5. **Expiration** : choisis une date courte (ex. 7–30 jours). Tu pourras en recréer une.
6. Clique **Save & Generate Key** puis **copie la clé immédiatement** (Roblox ne la réaffiche plus). Garde-la dans ton
   gestionnaire de mots de passe, **pas** dans le chat.

---

## 4. Trouver ton « Creator ID »

- **Compte utilisateur** : ouvre ton profil Roblox ; le nombre dans l'URL `roblox.com/users/`**`123456789`**`/profile` est ton
  `userId`.
- **Groupe** : sur la page du groupe, l'URL `roblox.com/communities/`**`987654`**`/…` donne le `groupId`.
- Ce n'est **pas un secret** : on peut le mettre comme variable d'environnement normale (étape 6).

---

## 5. Brancher la clé à mon environnement (le formulaire sécurisé)

Le proxy de l'environnement sait **injecter la clé dans l'en-tête `x-api-key`** des requêtes vers `apis.roblox.com`, sans que
je la lise. Deux façons de l'enregistrer :

**A. Par moi (recommandé).** Tu me dis simplement « prête, déclenche la demande de clé ». J'appelle l'outil
`request_credential` pour l'hôte `apis.roblox.com` avec : en-tête `x-api-key`, **sans préfixe** (la clé est envoyée brute,
pas `Bearer …`). Une **carte sécurisée** s'affiche dans ton application : tu y colles la clé, tu valides. La valeur ne transite
jamais par le chat. L'hôte est alors **autorisé automatiquement** pour cette clé.

**B. Par les réglages de l'environnement.** Dans l'application : menu de l'environnement (barre de titre de la session) →
**Edit** → section **Network secrets** (parfois « API credentials ») → **Add** :
- Host : `apis.roblox.com`
- Header name : `x-api-key`
- Value : ta clé (sans préfixe)
- Nom : `Roblox Open Cloud (Assets)`

Ensuite **démarre une nouvelle session** (ou attends ≈1 minute) : les nouveaux secrets sont pris en compte par le proxy.

> Une clé enregistrée sur l'environnement est **utilisable par toutes les sessions de cet environnement** (et, s'il est
> partagé avec ton organisation, par d'autres personnes). Vérifie que l'environnement est **personnel**.

### Autoriser aussi les hôtes nécessaires
Le réseau de l'environnement est restreint (liste blanche). Il faut que ces hôtes soient joignables :
- `apis.roblox.com` (envoi + suivi des opérations) — ajouté automatiquement par l'étape A ;
- `assetdelivery.roblox.com` / `create.roblox.com` ne sont **pas** nécessaires pour l'envoi.
Si quelque chose est bloqué (`Host not in allowlist`), je te proposerai une carte « autoriser cet hôte » ; tu valides ou non.

---

## 6. Variables d'environnement (non secrètes)

L'outil lit deux variables :

| Variable | Contenu | Secret ? |
|---|---|---|
| `ROBLOX_CREATOR_ID` | l'ID de l'étape 4 | non |
| `ROBLOX_API_KEY` | **valeur factice** (ex. `placeholder`) | non — le proxy la **remplace** par la vraie clé dans l'en-tête |

Je peux les définir moi-même (`update_environment`, après ta validation sur la carte d'approbation) : tu m'envoies seulement
ton ID de créateur. **Je ne mets jamais la vraie clé dans une variable** (elles sont stockées en clair).

---

## 7. Premier test (à blanc, sans rien gâcher)

Demande-moi : « teste Open Cloud avec 1 fichier ». Je ferai :
1. `curl https://apis.roblox.com/assets/v1/operations/...` n'est pas nécessaire : je lance directement
   `python3 tools/assets/upload.py voix` **limité à 1 fichier** (copie du dossier dans le scratchpad) ;
2. l'envoi renvoie une *operation* ; l'outil l'interroge jusqu'à `done` (≤ 60 s) puis écrit l'identifiant dans
   `art/audio/voix/assets.json` ;
3. je vérifie qu'un `rbxassetid://` valide est obtenu, et je te dis si le compte accepte l'audio (vérification/quotas).

Erreurs fréquentes :
| Message | Cause | Remède |
|---|---|---|
| `401 / Invalid API key` | clé absente ou fausse | refaire l'étape 5 ; la clé ne doit pas avoir d'espace/retour ligne |
| `403 PERMISSION_DENIED` | permission « Assets » manquante, ou IP refusée, ou compte non vérifié | étape 3 (permissions, IP `0.0.0.0/0`), vérifier l'identité |
| `Host not in allowlist` | hôte non autorisé | accepter la carte « autoriser l'hôte » |
| `429` | quota ou débit | relancer plus tard : l'outil reprend où il s'est arrêté |
| opération `done` avec erreur de modération | contenu refusé | régénérer la ligne concernée |

---

## 8. Envoi complet et intégration dans le jeu

1. **Voix** : `python3 tools/assets/upload.py voix` → remplit `art/audio/voix/assets.json`
   (`{"vieil_homme/bill__salut__hello_there_traveler.mp3": "123456", …}`).
2. `python3 tools/audio/gen_npc_voices.py` → met à jour `src/shared/data/NpcVoices.lua` : les répliques deviennent audibles
   (`NpcVoiceController` joue `rbxassetid://<id>` à l'ouverture du dialogue d'un PNJ).
3. `lune run tools/lune/run_tests` → tout doit passer ; je commite et pousse.
4. **SFX / textures** : `upload.py audio|textures|armor`, puis `tools/sfx/export_lua.py` (SFX) ; les ids sont repris par les
   données du jeu.
5. L'outil est **repreneur** (idempotent) : les fichiers déjà envoyés (déjà dans le fichier d'ids) sont sautés.

Au final je te donne : nombre d'assets envoyés, échecs éventuels, ids manquants, et ce qui reste à valider dans Studio.

---

## 9. Option B — tout faire sur ta machine (sans exposer ta clé à mon environnement)

Si tu préfères ne **jamais** donner la clé à l'environnement distant :
```bash
git pull                       # récupère art/audio/voix et tools/assets/upload.py
export ROBLOX_API_KEY='ta_clé'        # dans ton terminal uniquement
export ROBLOX_CREATOR_ID='123456789'
python3 tools/assets/upload.py voix
python3 tools/audio/gen_npc_voices.py
git add art/audio/voix/assets.json src/shared/data/NpcVoices.lua
git commit -m "Identifiants d'assets des voix" && git push
```
(Python 3 suffit, aucune dépendance.) Tu peux ensuite me dire « c'est poussé » et je continue.

---

## 10. Sécurité : récapitulatif

- Clé à **permissions minimales** (Assets Read/Write), **expiration courte**, nom explicite.
- **Jamais** dans le chat, les fichiers, les commits, les logs. L'outil lit `ROBLOX_API_KEY` uniquement depuis l'environnement.
- Révoque-la dès que l'envoi est fini : Creator Hub → Credentials → la clé → **Revoke** (ou laisse-la expirer).
- Si un doute (clé collée par erreur quelque part) : **révoque et recrée** immédiatement.
- Open Cloud n'ouvre **aucun** accès à tes autres données Roblox (pas de Robux, pas de DataStore) avec ces permissions.

## 11. Checklist rapide

- [ ] Compte vérifié, quotas d'audio vérifiés
- [ ] Clé créée (Assets Read+Write, IP `0.0.0.0/0`, expiration courte)
- [ ] ID créateur trouvé (utilisateur ou groupe)
- [ ] Clé enregistrée via la carte sécurisée (`apis.roblox.com`, en-tête `x-api-key`, sans préfixe)
- [ ] `ROBLOX_CREATOR_ID` défini ; `ROBLOX_API_KEY=placeholder`
- [ ] Test sur 1 fichier OK → envoi complet → `gen_npc_voices.py` → tests → commit
- [ ] Clé révoquée après usage

---

## 12. Retour d'expérience (envoi réel du 17/12)

- **Modèles 3D** : les 108 GLB d'armures (`armormodels`) et les 9 GLB de monstres par zone (`monstres`) ont été envoyés (`art/armor/model_ids.json`, `art/export/monstres_model_ids.json`). `quadrupedes.glb` (60 Mo) est refusé : il faudra le découper par espèce. Les armures se chargent en jeu avec `ArmorModelService` (InsertService:LoadAsset). Le chargement des monstres n'est **pas** encore écrit.
- **Audio** : après environ 96 envois, l'API répond `429` à tous les audios (plafond mensuel du compte, probablement) tandis que les modèles passent. Contournement : `python3 tools/audio/pack_voices.py 3` regroupe les répliques restantes en 3 planches (`art/audio/voix_packs/`) ; `python3 tools/assets/upload.py voixpacks` les envoie (3 envois seulement) puis `python3 tools/audio/gen_npc_voices.py` active les 219 répliques (le jeu joue la bonne portion de la planche).
- La clé utilisée a été collée dans le chat : **révoque-la** et recrée-en une si besoin.
