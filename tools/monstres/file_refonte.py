"""File d'attente de la refonte 3D du bestiaire : un agent prend un monstre, le finit, prend le suivant.
L'état est dans art/blender/monstres_v2/file_refonte.json : il survit aux coupures. Un verrou empêche deux agents de
prendre le même monstre ; un monstre pris depuis plus de 8 h redevient libre.

  python tools/monstres/file_refonte.py etat
  python tools/monstres/file_refonte.py prendre <agent>            -> la fiche complète du prochain monstre (JSON)
  python tools/monstres/file_refonte.py fini <agent> <id> <note>   -> note sur 10, 8 au minimum
  python tools/monstres/file_refonte.py rendre <agent> <id>        -> abandonne, remet le monstre dans la file
"""
import glob
import json
import os
import sys
import time

RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
V2 = os.path.join(RACINE, "art", "blender", "monstres_v2")
ETAT = os.path.join(V2, "file_refonte.json")
VERROU = ETAT + ".verrou"
PERIME = 8 * 3600
sys.path.insert(0, V2)
sys.stdout.reconfigure(encoding="utf-8")


def deja_faits():
    faits = set()
    for chemin in glob.glob(os.path.join(RACINE, "art", "export", "monstres_v2", "lot_*.json")):
        with open(chemin, encoding="utf-8") as f:
            faits |= {e["id"] for e in json.load(f)["especes"]}
    return faits


def catalogue():
    """Espèces puis boss, dans l'ordre des régions : ce que le joueur croise d'abord est refait d'abord."""
    from bestiaire_lu import lire_zones

    liste = []
    for zone in lire_zones():
        for genre in ("species", "bosses"):
            for e in zone.get(genre) or []:
                if isinstance(e, dict) and e.get("id"):
                    fiche = dict(e)
                    fiche.pop("loot", None)
                    fiche["region"] = zone["id"]
                    fiche["boss"] = genre == "bosses"
                    fiche["ancien_modele"] = "art/export/monstres/%s.glb, objet Monstre_%s" % (
                        zone["id"].replace("zone_", ""), e["id"])
                    liste.append(fiche)
    return liste


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    for _ in range(200):
        try:
            os.close(os.open(VERROU, os.O_CREAT | os.O_EXCL))
            break
        except FileExistsError:
            if time.time() - os.path.getmtime(VERROU) > 30:
                os.remove(VERROU)
            time.sleep(0.1)
    try:
        etat = {}
        if os.path.exists(ETAT):
            with open(ETAT, encoding="utf-8") as f:
                etat = json.load(f)
        fiches, faits, now = catalogue(), deja_faits(), time.time()
        for i in faits:
            etat.setdefault(i, {"etat": "fini", "agent": "bestiaire", "note": None})

        def libre(i):
            e = etat.get(i)
            return e is None or (e["etat"] == "pris" and now - e["depuis"] > PERIME)

        action = sys.argv[1]
        if action == "etat":
            finis = sum(1 for f in fiches if etat.get(f["id"], {}).get("etat") == "fini")
            pris = [(f["id"], etat[f["id"]]["agent"]) for f in fiches
                    if etat.get(f["id"], {}).get("etat") == "pris" and not libre(f["id"])]
            print("%d monstres : %d finis, %d en cours, %d à faire" % (
                len(fiches), finis, len(pris), len(fiches) - finis - len(pris)))
            for p in pris:
                print("  en cours : %s (%s)" % p)
        elif action == "prendre":
            agent = sys.argv[2]
            mien = [f for f in fiches if etat.get(f["id"], {}).get("agent") == agent and etat[f["id"]]["etat"] == "pris"]
            suite = mien or [f for f in fiches if libre(f["id"])]
            if not suite:
                print("FILE VIDE : tout est refait.")
            else:
                etat[suite[0]["id"]] = {"etat": "pris", "agent": agent, "depuis": now}
                print(json.dumps(suite[0], ensure_ascii=False, indent=1))
        elif action == "fini":
            agent, ident, note = sys.argv[2], sys.argv[3], float(sys.argv[4])
            if note < 8:
                sys.exit("Note sous 8 : le monstre n'est pas fini, corrige-le.")
            etat[ident] = {"etat": "fini", "agent": agent, "note": note, "le": now}
            print("Fini : %s (%.1f). Prends le suivant." % (ident, note))
        elif action == "rendre":
            etat.pop(sys.argv[3], None)
            print("Rendu à la file : " + sys.argv[3])
        else:
            sys.exit(__doc__)
        with open(ETAT, "w", encoding="utf-8") as f:
            json.dump(etat, f, ensure_ascii=False, indent=1, sort_keys=True)
    finally:
        os.remove(VERROU)


if __name__ == "__main__":
    main()
