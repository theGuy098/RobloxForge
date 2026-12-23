"""Lance toutes les simulations de la phase 2. Code de sortie non nul si un taux est hors tolérance."""

from __future__ import annotations

import sys

import sim_activites
import sim_classes
import sim_equipement
import sim_maitrise
import sim_prix
import sim_xp_stats


def main() -> int:
    for module in (sim_classes, sim_equipement, sim_maitrise, sim_xp_stats, sim_activites, sim_prix):
        module.main()
    print("\nToutes les simulations de la phase 2 sont valides.")
    return 0


if __name__ == "__main__":
    sys.exit(main())