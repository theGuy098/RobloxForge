--!strict
-- Gestes d'animaux par espèce (voir logic/monstres/Gestes.lua). Une espèce absente n'a aucun geste propre.
--  * brouter : quadrupèdes herbivores, au repos (tête au sol, mâchoire, puis tête levée en alerte) ;
--  * picorer : oiseaux de terre, au repos (coups de bec, regard autour) ;
--  * envol   : drapeau des oiseaux de terre qui décollent quand ils courent (fuite) ;
--  * nager   : animaux qui nagent quand le sol est sous l'eau (le client détecte l'eau, voir MonsterVisuals).
-- `fuite` : allure de course (galop tête haute, ample) des proies ; voir poses/Quadrupede.lua.
-- Les identifiants sont ceux de WildlifeData (faune_*). Les espèces du bestiaire qui ressemblent à ces animaux
-- (cerf_du_phare, chat_des_marees...) peuvent être ajoutées ici sans toucher au code.

export type Gestes = {
	famille: string?, -- brouter | picorer : geste du repos
	envol: boolean?, -- à la course (fuite), l'oiseau de terre décolle
	nage: boolean?, -- nage quand le sol est sous l'eau
	fuite: boolean?, -- course = galop de fuite (Quadrupede)
}

local GestesAnimaux: { [string]: Gestes } = {
	-- Herbivores : broutent, fuient au galop, les plus lourds traversent l'eau à la nage.
	faune_cerf = { famille = "brouter", fuite = true, nage = true },
	faune_biche = { famille = "brouter", fuite = true, nage = true },
	faune_daim = { famille = "brouter", fuite = true },
	faune_elan = { famille = "brouter", fuite = true, nage = true },
	faune_chevre = { famille = "brouter", fuite = true },
	faune_mouflon = { famille = "brouter", fuite = true },
	faune_bouquetin = { famille = "brouter", fuite = true },
	faune_mouton = { famille = "brouter", fuite = true },
	faune_cheval = { famille = "brouter", fuite = true, nage = true },
	faune_bison = { famille = "brouter" },
	faune_aurochs = { famille = "brouter" },
	faune_sanglier = { famille = "brouter", nage = true },
	faune_lapin = { famille = "brouter", fuite = true },
	faune_lievre = { famille = "brouter", fuite = true },
	-- Oiseaux de terre : picorent, s'envolent pour fuir ; les palmipèdes nagent.
	faune_faisan = { famille = "picorer", envol = true },
	faune_perdrix = { famille = "picorer", envol = true },
	faune_dinde = { famille = "picorer" },
	faune_canard = { famille = "picorer", envol = true, nage = true },
	faune_oie = { famille = "picorer", envol = true, nage = true },
}

return GestesAnimaux
