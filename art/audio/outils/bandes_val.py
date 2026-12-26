"""Regroupe les sons courts en bandes (un seul envoi par bande), avec un silence entre chaque son.
Chaque son est lu par région : AudioPlayer.PlaybackRegion = NumberRange.new(debut, fin).
Sortie : art/export/audio/bandes/<bande>.ogg + regions.json. Usage : python art/audio/outils/bandes_val.py"""
import json, sys, tempfile
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).parent))
import synthese_val as S

SORTIE = S.RACINE / "art" / "export" / "audio" / "bandes"
SILENCE = 0.5  # secondes de silence avant et après chaque son : aucune fuite d'un son dans la région voisine

BANDES = {
    "bande_pas": [n for n in S.catalogue() if n.startswith("pas_")],
    "bande_metier": [n for n in S.catalogue() if n.startswith(("amb_enclume", "amb_trempe", "amb_etincelle", "amb_goutte"))],
    "bande_cloches": ["amb_cloche_a", "amb_cloche_b", "amb_cloche_c"],
}

def main():
    SORTIE.mkdir(parents=True, exist_ok=True)
    cat = S.catalogue()
    regions, mesures = {}, {}
    with tempfile.TemporaryDirectory() as td:
        for bande, noms in BANDES.items():
            parts, t = [np.zeros(int(SILENCE * S.SR))], SILENCE
            for nom in noms:
                x = np.clip(cat[nom]["fn"](), -0.98, 0.98)
                regions[nom] = {"bande": bande, "debut": round(t, 3), "fin": round(t + len(x) / S.SR, 3)}
                parts += [x, np.zeros(int(SILENCE * S.SR))]
                t += len(x) / S.SR + SILENCE
            y = np.concatenate(parts)
            chemin = SORTIE / f"{bande}.ogg"
            S.ecrire_ogg(y, chemin, Path(td))
            d = S.decoder(chemin, Path(td))
            mesures[bande] = {"duree_s": round(len(y) / S.SR, 2), "sons": len(noms), "niveau_rms_dbfs": round(S.rms_db(d), 1),
                              "pic_dbfs": round(float(20 * np.log10(np.max(np.abs(d)))), 1), "taille_octets": chemin.stat().st_size}
            print(bande, mesures[bande])
    (SORTIE / "regions.json").write_text(json.dumps({"regions": regions, "bandes": mesures}, indent=1, sort_keys=True), encoding="utf-8")

main()
