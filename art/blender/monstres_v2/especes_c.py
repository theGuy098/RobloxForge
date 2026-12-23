"""Espèces de bestiaire_c (complète especes.py sans y toucher) : morphotype du catalogue, builder, lots."""

SOUS_FAMILLE = {
    "tamanoir_des_marees": ("tamanoir", "Quadrupede"),
    "mangouste_salee": ("mangouste", "Quadrupede"),
    "scorpion_des_falaises": ("scorpion", "Crustace"),
    "fantome_de_l_ecume": ("spectre_noye", "Flottant"),
    "sorciere_des_dunes": ("sorciere", "Bipede"),
    "cerf_du_phare": ("cervide", "Quadrupede"),
    "serpent_des_marees": ("serpent_de_mer", "Serpentiforme"),
    "murene_des_bassins": ("murene", "Serpentiforme"),
}
BUILDERS = {i: ("famille_c1", i) for i in SOUS_FAMILLE}
LOT_2 = {
    "herisson_des_digues": ("herisson", "Quadrupede"),
    "hibou_des_moulins": ("hibou", "Volant"),
    "paon_de_cristal": ("paon", "Volant"),
    "serpent_des_bassins": ("serpent_crapaud", "Serpentiforme"),
    "fantome_blanc": ("spectre_drap", "Flottant"),
    "corbeau_des_moulins": ("corbeau", "Volant"),
    "feu_follet_de_sel": ("feu_follet", "Flottant"),
    "sanglier_cuirasse": ("sanglier", "Quadrupede"),
}
SOUS_FAMILLE.update(LOT_2)
BUILDERS.update({i: ("famille_c2", i) for i in LOT_2})
LOTS = {"lot_c_01": ["tamanoir_des_marees", "mangouste_salee", "scorpion_des_falaises", "fantome_de_l_ecume", "sorciere_des_dunes", "cerf_du_phare",
                     "serpent_des_marees", "murene_des_bassins"],
        "lot_c_02": list(LOT_2)}
