"""Registre de l'agent bestiaire_e : sous-familles, builders et lots de la chaîne de refonte (suffixe de lot : e).
Séparé de especes.py pour ne pas entrer en conflit avec les autres agents de la chaîne."""

SOUS_FAMILLE = {
    "harpie_de_sable": ("harpie", "Volant"),
}

BUILDERS = {
    "harpie_de_sable": ("famille_e_harpie", "harpie_de_sable"),
}

LOTS = {
    "lot_e_01": ["harpie_de_sable", "chat_des_marees", "tapir_des_digues", "ecrevisse_cristalline", "faucon_des_digues"],
}

SOUS_FAMILLE["chat_des_marees"] = ("felin", "Quadrupede")
BUILDERS["chat_des_marees"] = ("famille_e_felin", "chat_des_marees")
SOUS_FAMILLE["tapir_des_digues"] = ("tapir", "Quadrupede")
BUILDERS["tapir_des_digues"] = ("famille_e_tapir", "tapir_des_digues")

# espèces sculptées avec sculpture_b (builder `def <id>(m)`, m = Sculpture) ; les autres utilisent noyau.Modele (m, region)
SCULPT = {"tapir_des_digues"}
SOUS_FAMILLE["ecrevisse_cristalline"] = ("ecrevisse", "Crustace")
BUILDERS["ecrevisse_cristalline"] = ("famille_e_ecrevisse", "ecrevisse_cristalline")
SCULPT.add("ecrevisse_cristalline")
SOUS_FAMILLE["faucon_des_digues"] = ("rapace", "Volant")
BUILDERS["faucon_des_digues"] = ("famille_e_faucon", "faucon_des_digues")
SCULPT.add("faucon_des_digues")
