--!strict
-- Signatures du relief par région et réglages de Relief. Chaque région a un profil reconnaissable ;
-- à la frontière, ses paramètres sont mélangés avec des poids continus (frontières déformées, zones
-- de transition larges, matériaux qui se mêlent). Les valeurs absentes prennent `defaults`.
--
-- Champs (studs sauf mention) :
--   plain     : facteur des collines de ContinentData (1 = inchangé, < 1 = plaine)
--   micro     : micro-relief (1 = niveau historique)
--   valley    : profondeur des vallées en V creusées le long des lignes de drainage
--   dune      : amplitude des dunes ; duneDir : direction en radians
--   mesa      : hauteur des plateaux et terrasses
--   crevasse  : profondeur des crevasses glaciaires
--   caldera   : profondeur de la cuvette d'une caldeira (bordure surélevée)
--   marsh     : 0 à 1, part de mares plates dans un marais
--   cliff     : hauteur des falaises côtières
--   snowLine  : altitude au-delà de laquelle la roche se couvre de neige
-- Les chaînes viennent de `peaks` dans ContinentData, multiplié par `ridge` ici.

local ReliefStyle = {}

-- Bornes de pente. Une transition lisse de hauteur D sur une largeur W a une pente max 1,5 D / W ;
-- une vallée en V de profondeur D sur demi-largeur D / cap a une pente max cap : les réglages
-- ci-dessous se déduisent de ces formules, et Relief les respecte par construction.
ReliefStyle.limits = {
	lowSlope = 0.55, -- pente max des détails en plaine (dunes, plateaux, vallées)
	mountainSlope = 0.95, -- pente max des faces de massif, crevasses et vallées de montagne
	noiseGradient = 2.5, -- borne de |dn/dx| * échelle pour math.noise (mesurée : 2,41)
}

ReliefStyle.tuning = {
	-- Frontières entre régions : déformées par deux octaves de bruit, puis transitions larges.
	regionWarp = 7000, -- déformation macro des frontières (studs)
	regionWarp2 = 2200, -- déformation fine des frontières (studs)
	regionBlendScale = 2.0, -- largeur des transitions, en multiple de ContinentData.regionBlend
	-- Chaînes de montagnes : ridged noise basse fréquence, étiré, avec cols et contreforts.
	ridgeLong = 7000, -- longueur d'onde des chaînes
	ridgeShort = 2800, -- longueur d'onde en travers
	ridgeAngle = 0.5, -- direction des chaînes (radians)
	ridgeWarp = 900, -- sinuosité des chaînes (studs)
	ridgePersist = 0.35, -- poids de chaque octave : les hautes fréquences restent sous ~15 %
	passScale = 3500, -- échelle des cols (creux le long des chaînes)
	-- Plaines : collines douces (macro) et micro-relief discret.
	rollScale = 1700, -- ondulations douces des plaines
	microScale = 160, -- micro-relief (fin, peu marqué)
	microAmp = 1.5, -- amplitude du micro-relief (studs)
	valleyScale = 3000, -- longueur d'onde des lignes de drainage
	valleyNetwork = 4000, -- échelle des zones où les vallées se regroupent
	duneLength = 700, -- longueur d'onde des dunes
	duneWarp = 200, -- sinuosité des dunes (studs)
	mesaScale = 1400, -- taille des plateaux (demi-largeur ~ 700 studs)
	crevasseScale = 320, -- écartement des crevasses
	crevasseCover = 1500, -- échelle des plaques glaciaires fissurées
	calderaRadius = 2600, -- rayon de la cuvette ; la bordure culmine vers 0,8 à 1,5 rayon
	calderaRim = 90, -- hauteur de la bordure de la caldeira
	-- Côtes : baies et caps à grande échelle, petites anses, îlots au large.
	coastMacro = 2600, -- amplitude des baies et caps (studs)
	coastMacroScale = 9000,
	coastMid = 850, -- amplitude des promontoires
	coastMidScale = 3200,
	coastFine = 160, -- amplitude des anses
	coastFineScale = 900,
	islandScale = 1400, -- taille des îlots
	islandLevel = 0.3, -- seuil de bruit au-delà duquel un îlot émerge
	islandHeight = 320, -- hauteur maximale d'un îlot (studs)
	-- Eau : lacs (basins sous 0), mares de marais, rivière sinueuse.
	lakeBed = -6, -- fond des lacs (la surface est à 0)
	lakeScale = 3000, -- taille des mares de marais
	lakeFrom = 0.5, -- seuil de bruit à partir duquel une mare apparaît
	lakeTo = 0.6, -- seuil où la mare est pleine
	lakeLevel = -1.5, -- surface des mares de marais (sous 0 : eau)
	riverSlope = 0.14, -- pente des berges de la rivière (profil en V)
	riverFade = 320, -- distance à laquelle le creusement de la rivière s'éteint
	riverMeander = 320, -- amplitude des méandres (studs)
	riverMeanderScale = 1800, -- longueur d'onde des méandres
	roadClear = 30, -- à moins de cette distance d'une route, aucun détail
	roadFade = 400, -- le détail a repris sa pleine force au-delà
}

-- Lacs : centre et rayon (studs). Choisis loin des routes, villes, chemins et du fleuve.
ReliefStyle.lakes = {
	{ x = -14000, z = 0, r = 2400 }, -- à l'ouest du plateau central (PlateauData)
	{ x = 8000, z = 36000, r = 1800 },
	{ x = 26000, z = 22000, r = 2600 },
	{ x = -12000, z = 40000, r = 1700 },
}

-- Plateau central (PlateauData) : micro-relief du dessus par type de secteur, falaise irrégulière et
-- marches de roche (paliers de `march` studs de dénivelé, avec une contremarche de `riser` du palier).
ReliefStyle.plateau = {
	topMicro = { champs = 1.5, foret_dense = 3, foret_claire = 2.5, prairie = 2, capitale = 0.5 }, -- studs
	edgeNoise = 35, -- irrégularité du bord de la falaise (studs, de part et d'autre)
	edgeScale = 700, -- échelle de cette irrégularité
	march = 11, -- dénivelé entre deux marches
	marchMix = 0.25, -- part des marches dans le profil (0 = falaise lisse)
	riser = 0.4, -- fraction de chaque palier occupée par la contremarche
	cardinalGap = 3.5, -- degrés autour d'une rampe : falaise régulière (le chemin y est posé)
	cardinalFade = 7, -- degrés de transition vers l'irrégularité
}

ReliefStyle.defaults = {
	plain = 1,
	micro = 1,
	ridge = 0,
	valley = 0,
	dune = 0,
	duneDir = 0,
	mesa = 0,
	crevasse = 0,
	caldera = 0,
	marsh = 0,
	cliff = 0,
	snowLine = 480,
}

-- Une signature par région de ContinentData (clé = id).
ReliefStyle.regions = {
	-- Rives : falaises au sud, criques, relief marqué.
	rives = { cliff = 24, valley = 2, micro = 1.6 },
	-- Champs de sel : plats presque nivelés, bassins en gradins.
	champs_de_sel = { plain = 0.3, mesa = 2, micro = 0.6 },
	-- Sylve grise : collines boisées traversées de ravins.
	sylve_grise = { valley = 6, micro = 1.4 },
	-- Brume noire : marais plats, mares d'eau basse.
	brume_noire = { plain = 0.25, marsh = 1, micro = 0.5 },
	-- Col noir : massif à chaînes, cols et vallées en V, roche et neige.
	col_noir = { ridge = 1.3, valley = 60, snowLine = 420, micro = 1.4 },
	-- Sablerune : dunes, mesas, plaines sèches.
	sablerune = { plain = 0.4, dune = 20, duneDir = 0.5, mesa = 26, micro = 0.6 },
	-- Cendres vives : champs de lave en plaques, caldeira, pas de neige.
	cendres_vives = {
		plain = 0.6,
		caldera = 38,
		ridge = 0.2,
		mesa = 4,
		snowLine = 9999,
		micro = 1.4,
	},
	-- Couronne blanche : glacier, crevasses, sommets enneigés.
	couronne_blanche = { ridge = 0.6, crevasse = 22, snowLine = 240, micro = 1 },
	-- Antique couronne : plaines avec terrasses de pierre autour de la capitale.
	antique_couronne = { plain = 0.6, mesa = 6, micro = 0.8 },
}

return ReliefStyle
