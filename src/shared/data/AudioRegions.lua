--!strict
-- GÉNÉRÉ par art/audio/outils/bandes_val.py (regions.json) : ne pas modifier à la main.
-- Région de chaque son court dans sa bande : lecture par AudioPlayer.PlaybackRegion (secondes).

local AudioRegions: { [string]: { band: string, from: number, to: number } } = {
	amb_cloche_a = { band = "bande_cloches", from = 0.5, to = 8.5 },
	amb_cloche_b = { band = "bande_cloches", from = 9.0, to = 17.0 },
	amb_cloche_c = { band = "bande_cloches", from = 17.5, to = 25.5 },
	amb_enclume_1 = { band = "bande_metier", from = 0.5, to = 2.1 },
	amb_enclume_2 = { band = "bande_metier", from = 2.6, to = 4.2 },
	amb_enclume_3 = { band = "bande_metier", from = 4.7, to = 6.3 },
	amb_etincelle_1 = { band = "bande_metier", from = 9.5, to = 10.05 },
	amb_etincelle_2 = { band = "bande_metier", from = 10.55, to = 11.1 },
	amb_etincelle_3 = { band = "bande_metier", from = 11.6, to = 12.15 },
	amb_goutte_1 = { band = "bande_metier", from = 12.65, to = 15.05 },
	amb_goutte_2 = { band = "bande_metier", from = 15.55, to = 17.95 },
	amb_goutte_3 = { band = "bande_metier", from = 18.45, to = 20.85 },
	amb_goutte_4 = { band = "bande_metier", from = 21.35, to = 23.75 },
	amb_trempe = { band = "bande_metier", from = 6.8, to = 9.0 },
	pas_bois_1 = { band = "bande_pas", from = 11.9, to = 12.35 },
	pas_bois_2 = { band = "bande_pas", from = 12.85, to = 13.3 },
	pas_bois_3 = { band = "bande_pas", from = 13.8, to = 14.25 },
	pas_bois_4 = { band = "bande_pas", from = 14.75, to = 15.2 },
	pas_eau_1 = { band = "bande_pas", from = 15.7, to = 16.15 },
	pas_eau_2 = { band = "bande_pas", from = 16.65, to = 17.1 },
	pas_eau_3 = { band = "bande_pas", from = 17.6, to = 18.05 },
	pas_eau_4 = { band = "bande_pas", from = 18.55, to = 19.0 },
	pas_herbe_1 = { band = "bande_pas", from = 0.5, to = 0.95 },
	pas_herbe_2 = { band = "bande_pas", from = 1.45, to = 1.9 },
	pas_herbe_3 = { band = "bande_pas", from = 2.4, to = 2.85 },
	pas_herbe_4 = { band = "bande_pas", from = 3.35, to = 3.8 },
	pas_pierre_1 = { band = "bande_pas", from = 8.1, to = 8.55 },
	pas_pierre_2 = { band = "bande_pas", from = 9.05, to = 9.5 },
	pas_pierre_3 = { band = "bande_pas", from = 10.0, to = 10.45 },
	pas_pierre_4 = { band = "bande_pas", from = 10.95, to = 11.4 },
	pas_terre_1 = { band = "bande_pas", from = 4.3, to = 4.75 },
	pas_terre_2 = { band = "bande_pas", from = 5.25, to = 5.7 },
	pas_terre_3 = { band = "bande_pas", from = 6.2, to = 6.65 },
	pas_terre_4 = { band = "bande_pas", from = 7.15, to = 7.6 },
}

return AudioRegions
