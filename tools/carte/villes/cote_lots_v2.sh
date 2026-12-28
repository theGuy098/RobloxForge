#!/usr/bin/env bash
# Lots de Mareval v2. A lancer avant l'envoi (maillages fondus), puis de nouveau une fois les quatre numeros notes :
#   python tools/carte/lots_village.py noter cote_9_maillages <numero>   (et cote_10, cote_11, cote_12)
set -eu
cd "$(dirname "$0")/../../.."
L=tools/carte/villes/cote_lots.py
python $L preparer cote_9 mareval_ville/mareval_maison_09_voilerie mareval_ville/mareval_maison_10_lanternes mareval_ville/mareval_maison_11_saleur mareval_ville/mareval_maison_12_escalier mareval_ville/mareval_maison_13_herboriste mareval_ville/mareval_maison_14_boulange mareval_ville/mareval_maison_15_tonnelier mareval_ville/mareval_maison_16_tourelle mareval_ville/mareval_maison_17_galerie mareval_ville/mareval_maison_18_mareyeur mareval_ville/mareval_maison_19_tisserande mareval_ville/mareval_maison_20_pignons_jumeaux || true
python $L preparer cote_10 mareval_ville/mareval_criee mareval_ville/mareval_forge mareval_ville/mareval_ecurie mareval_ville/mareval_hospice mareval_ville/mareval_poste_de_garde mareval_ville/mareval_maison_oreline || true
python $L preparer cote_11 navires/trois_mats_passeurs navires/cogue_marchande navires/sloop_peche navires/barque_rames navires/barque_mat navires/barque_tableau ouvrages/escalier_volee ouvrages/escalier_palier ouvrages/mur_soutenement ouvrages/parapet || true
python $L preparer cote_12 mobilier_ville/tonneaux_caisses mobilier_ville/etal_fruits mobilier_ville/etal_poteries mobilier_ville/etal_etoffes mobilier_ville/abreuvoir mobilier_ville/borne_pierre mobilier_ville/charrette mobilier_ville/poteau_indicateur mobilier_ville/banc_pierre mobilier_ville/lampadaire_pierre_fer || true
python tools/carte/villes/cote_habiller.py cote_9 cote_10 cote_11 cote_12
