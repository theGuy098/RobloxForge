"""Classification des espèces en sous-familles d'anatomie (rives et champs de sel), morphotype du squelette, lots de travail.

`SOUS_FAMILLE[id] = (sous_famille, morphotype)`. Le morphotype est celui du catalogue (tools/monstres/squelettes.json) : il
fixe les noms d'articulations que ModelAnimator et Poses animent. Les espèces dont le builder n'existe pas encore ne sont
pas dans BUILDERS : `construire.py` refuse de les fabriquer.
"""

SOUS_FAMILLE = {
    # ---- rives de Mareval
    "gelatin": ("gelee", "Amorphe"),
    "crabe_de_roche": ("crabe", "Crustace"),
    "mouette_charognarde": ("oiseau_marin", "Volant"),
    "rat_des_cales": ("rongeur", "Quadrupede"),
    "lamproie_des_marees": ("murene", "Serpentiforme"),
    "naufrage_errant": ("noye", "Bipede"),
    "rainette_perlee": ("grenouille", "Quadrupede"),
    "tamanoir_des_marees": ("tamanoir", "Quadrupede"),
    "brigand_du_phare": ("brigand", "Bipede"),
    "perroquet_des_dunes": ("oiseau_perche", "Volant"),
    "harpie_de_sable": ("rapace", "Volant"),
    "ours_brumeux": ("ours", "Quadrupede"),
    "serpent_cotier": ("serpent", "Serpentiforme"),
    "mangouste_salee": ("loutre", "Quadrupede"),
    "ours_de_l_ecume": ("ours", "Quadrupede"),
    "esprit_des_falaises": ("spectre", "Flottant"),
    "scorpion_des_falaises": ("scorpion", "Octopode"),
    "fantome_de_l_ecume": ("spectre_noye", "Flottant"),
    "rainette_du_phare": ("grenouille", "Quadrupede"),
    "mucilage_de_l_ecume": ("gelee", "Amorphe"),
    "menhir_des_recifs": ("golem_falaise", "Massif"),
    "flamant_des_falaises": ("echassier", "Volant"),
    "chat_des_marees": ("chat", "Quadrupede"),
    "homard_du_phare": ("crabe", "Crustace"),
    "chasseur_du_phare": ("brigand", "Bipede"),
    "lancier_sale": ("brigand", "Bipede"),
    "sorciere_des_dunes": ("sorcier", "Bipede"),
    "pie_des_marees": ("oiseau_perche", "Volant"),
    "gardien_des_falaises": ("golem_falaise", "Massif"),
    "cerf_du_phare": ("cervide", "Quadrupede"),
    "singe_des_recifs": ("singe", "Quadrupede"),
    "serpent_des_marees": ("serpent", "Serpentiforme"),
    "vieux_crabe_roi": ("crabe", "Crustace"),
    # ---- champs de sel
    "epouvantail_cendre": ("epouvantail", "Bipede"),
    "loup_gris": ("canide", "Quadrupede"),
    "heron_de_sel": ("echassier", "Volant"),
    "saunier_creux": ("brigand", "Bipede"),
    "croute_vive": ("gelee", "Amorphe"),
    "mulot_meunier": ("rongeur", "Quadrupede"),
    "paon_de_cristal": ("oiseau_perche", "Volant"),
    "marmotte_blanche": ("rongeur", "Quadrupede"),
    "pillard_des_salines": ("brigand", "Bipede"),
    "tapir_des_digues": ("tamanoir", "Quadrupede"),
    "murene_des_bassins": ("murene", "Serpentiforme"),
    "gardien_des_bassins": ("golem_falaise", "Massif"),
    "pretre_des_salines": ("sorcier", "Bipede"),
    "garde_des_moulins": ("brigand", "Bipede"),
    "ecrevisse_cristalline": ("crabe", "Crustace"),
    "statue_des_digues": ("golem_falaise", "Massif"),
    "grue_rose": ("echassier", "Volant"),
    "mouflon_des_bassins": ("cervide", "Quadrupede"),
    "faucon_des_digues": ("rapace", "Volant"),
    "crapaud_cristallin": ("grenouille", "Quadrupede"),
    "herisson_des_digues": ("herisson", "Quadrupede"),
    "rainette_cristalline": ("grenouille", "Quadrupede"),
    "hibou_des_moulins": ("rapace", "Volant"),
    "chasseur_des_salines": ("sorcier", "Bipede"),
    "crabe_des_bassins": ("crabe", "Crustace"),
    "serpent_des_bassins": ("serpent", "Serpentiforme"),
    "limon_des_salines": ("gelee", "Amorphe"),
    "fantome_blanc": ("spectre_noye", "Flottant"),
    "corbeau_des_moulins": ("oiseau_perche", "Volant"),
    "feu_follet_de_sel": ("spectre", "Flottant"),
    "meunier_fendu": ("golem_falaise", "Massif"),
}

# builders disponibles : id -> (module, fonction). Les autres espèces attendent leur sous-famille.
BUILDERS = {
    "rat_des_cales": ("famille_rongeur", "rat_des_cales"),
    "mulot_meunier": ("famille_rongeur", "mulot_meunier"),
    "mouette_charognarde": ("famille_oiseau", "mouette_charognarde"),
    "heron_de_sel": ("famille_oiseau", "heron_de_sel"),
    "naufrage_errant": ("famille_humanoide", "naufrage_errant"),
    "epouvantail_cendre": ("famille_humanoide", "epouvantail_cendre"),
    "vieux_crabe_roi": ("famille_crabe", "vieux_crabe_roi"),
    "meunier_fendu": ("famille_golem", "meunier_fendu"),
    "brigand_du_phare": ("famille_brigand", "brigand_du_phare"),
    "chasseur_du_phare": ("famille_brigand", "chasseur_du_phare"),
    "lancier_sale": ("famille_brigand", "lancier_sale"),
    "saunier_creux": ("famille_brigand", "saunier_creux"),
    "pillard_des_salines": ("famille_brigand", "pillard_des_salines"),
    "garde_des_moulins": ("famille_brigand", "garde_des_moulins"),
    "menhir_des_recifs": ("famille_golem", "menhir_des_recifs"),
    "gardien_des_falaises": ("famille_golem", "gardien_des_falaises"),
    "gardien_des_bassins": ("famille_golem", "gardien_des_bassins"),
    "statue_des_digues": ("famille_golem", "statue_des_digues"),
    "gelatin": ("famille_gelee", "gelatin"),
    "mucilage_de_l_ecume": ("famille_gelee", "mucilage_de_l_ecume"),
    "croute_vive": ("famille_gelee", "croute_vive"),
    "limon_des_salines": ("famille_gelee", "limon_des_salines"),
    "rainette_perlee": ("famille_grenouille", "rainette_perlee"),
    "rainette_du_phare": ("famille_grenouille", "rainette_du_phare"),
    "crapaud_cristallin": ("famille_batracien", "crapaud_cristallin"),
    "rainette_cristalline": ("famille_batracien", "rainette_cristalline"),
    "crabe_de_roche": ("famille_crabe", "crabe_de_roche"),
    "loup_gris": ("famille_canide", "loup_gris"),
}

# lots d'au plus 6 espèces : un GLB, un manifeste, une planche (couleur + silhouettes) chacun. Ordre demandé par le pilote.
LOTS = {
    "lot_01": ["rat_des_cales", "mouette_charognarde", "naufrage_errant", "heron_de_sel", "mulot_meunier", "epouvantail_cendre"],
    "lot_02": ["vieux_crabe_roi", "meunier_fendu"],
    "lot_04": ["gardien_des_bassins", "statue_des_digues", "gelatin", "mucilage_de_l_ecume", "croute_vive", "limon_des_salines", "rainette_perlee", "rainette_du_phare"],
    "lot_05": ["crabe_de_roche", "loup_gris"],
    "lot_03": ["brigand_du_phare", "chasseur_du_phare", "lancier_sale", "saunier_creux", "pillard_des_salines", "garde_des_moulins", "menhir_des_recifs", "gardien_des_falaises"],
}


# ---- refonte à la chaîne : chaque agent déclare ses espèces dans son propre fichier `especes_<suffixe>.py` (jamais dans celui-ci).
# Un tel fichier définit au choix SOUS_FAMILLE (id -> (sous_famille, morphotype)), BUILDERS (id -> (module, fonction)) et LOTS (nom -> [ids]) ;
# ils sont fusionnés ici au chargement. Un id déjà déclaré ici n'est pas écrasé.
def _fusionner_agents():
    import glob
    import importlib
    import os
    for chemin in sorted(glob.glob(os.path.join(os.path.dirname(os.path.abspath(__file__)), "especes_*.py"))):
        mod = importlib.import_module(os.path.splitext(os.path.basename(chemin))[0])
        for nom, cible in (("SOUS_FAMILLE", SOUS_FAMILLE), ("BUILDERS", BUILDERS), ("LOTS", LOTS)):
            for cle, val in getattr(mod, nom, {}).items():
                cible.setdefault(cle, val)


_fusionner_agents()
