--!strict
-- GÉNÉRÉ par tools/audio/gen_npc_voices.py : ne pas modifier à la main.
-- Répliques parlées des PNJ (anglais ; accent ou mots français pour les PNJ d'origine française).
-- Chaque ligne : fichier source, texte, identifiant d'asset Roblox (vide tant que l'audio n'est pas envoyé).

export type Line = { file: string, text: string, asset: string, start: number?, length: number? }
export type Voice = { name: string, lines: { [string]: { Line } } }

local NpcVoices: { [string]: { Voice } } = {
	femme_adulte = {
		{
			name = "Alice",
			lines = {
				adieu = {
					{
						file = "femme_adulte/alice__adieu__see_you_soon.mp3",
						text = "See you soon!",
						asset = "121081377044984",
					},
				},
				donneur = {
					{
						file = "femme_adulte/alice__donneur__i_need_a_brave_soul.mp3",
						text = "I need a brave soul.",
						asset = "132327152539075",
					},
					{
						file = "femme_adulte/alice__donneur__please_i_need_your_help.mp3",
						text = "Please, I need your help.",
						asset = "88707450408070",
					},
					{
						file = "femme_adulte/alice__donneur__there_s_a_reward_for_you.mp3",
						text = "There's a reward for you.",
						asset = "75081604685202",
					},
					{
						file = "femme_adulte/alice__donneur__will_you_accept_this_quest.mp3",
						text = "Will you accept this quest?",
						asset = "119522272232831",
					},
				},
				salut = {
					{
						file = "femme_adulte/alice__salut__ah_a_new_face.mp3",
						text = "Ah, a new face.",
						asset = "120438707751416",
					},
					{
						file = "femme_adulte/alice__salut__oh_hello_how_are_you.mp3",
						text = "Oh, hello! How are you?",
						asset = "98935094930214",
					},
					{
						file = "femme_adulte/alice__salut__welcome_welcome.mp3",
						text = "Welcome, welcome!",
						asset = "71927131497598",
					},
				},
			},
		},
		{
			name = "Alice marchand",
			lines = {
				femme_adulte = {
					{
						file = "femme_adulte/alice__marchand__looking_to_buy_something_today.mp3",
						text = "Looking to buy something today?",
						asset = "124904296920296",
					},
					{
						file = "femme_adulte/alice__marchand__take_a_look_at_my_wares_friend.mp3",
						text = "Take a look at my wares, friend.",
						asset = "86912467585384",
					},
					{
						file = "femme_adulte/alice__marchand__welcome_browse_as_long_as_you_like.mp3",
						text = "Welcome! Browse as long as you like.",
						asset = "105813537521714",
					},
				},
			},
		},
		{
			name = "Bella",
			lines = {
				adieu = {
					{
						file = "femme_adulte/bella__adieu__safe_travels_friend.mp3",
						text = "Safe travels, friend.",
						asset = "103496563056265",
					},
				},
				donneur = {
					{
						file = "femme_adulte/bella__donneur__could_you_help_me.mp3",
						text = "Could you help me?",
						asset = "72499594450975",
					},
					{
						file = "femme_adulte/bella__donneur__i_have_a_task_for_you.mp3",
						text = "I have a task for you.",
						asset = "75723062627155",
					},
					{
						file = "femme_adulte/bella__donneur__i_need_a_brave_soul.mp3",
						text = "I need a brave soul.",
						asset = "110499147561861",
					},
					{
						file = "femme_adulte/bella__donneur__there_s_a_reward_for_you.mp3",
						text = "There's a reward for you.",
						asset = "134241115974062",
					},
				},
				salut = {
					{
						file = "femme_adulte/bella__salut__good_day_to_you.mp3",
						text = "Good day to you.",
						asset = "94402464838148",
					},
					{
						file = "femme_adulte/bella__salut__hello_there_traveler.mp3",
						text = "Hello there, traveler.",
						asset = "73035895575530",
					},
					{
						file = "femme_adulte/bella__salut__well_met_friend.mp3",
						text = "Well met, friend!",
						asset = "114615215825584",
					},
				},
			},
		},
		{
			name = "Bella marchand",
			lines = {
				femme_adulte = {
					{
						file = "femme_adulte/bella__marchand__hello_want_to_see_what_i_have_in_stock.mp3",
						text = "Hello, want to see what I have in stock?",
						asset = "90455439796963",
					},
					{
						file = "femme_adulte/bella__marchand__looking_to_buy_something_today.mp3",
						text = "Looking to buy something today?",
						asset = "72992580432713",
					},
					{
						file = "femme_adulte/bella__marchand__take_a_look_at_my_wares_friend.mp3",
						text = "Take a look at my wares, friend.",
						asset = "100341043197213",
					},
				},
			},
		},
		{
			name = "Lily",
			lines = {
				adieu = {
					{
						file = "femme_adulte/lily__adieu__farewell_adventurer.mp3",
						text = "Farewell, adventurer.",
						asset = "76941701131685",
					},
				},
				donneur = {
					{
						file = "femme_adulte/lily__donneur__come_back_when_it_s_done.mp3",
						text = "Come back when it's done.",
						asset = "82775437102379",
					},
					{
						file = "femme_adulte/lily__donneur__thank_you_truly.mp3",
						text = "Thank you, truly.",
						asset = "97336815174212",
					},
					{
						file = "femme_adulte/lily__donneur__the_village_is_counting_on_you.mp3",
						text = "The village is counting on you.",
						asset = "92807244166957",
					},
					{
						file = "femme_adulte/lily__donneur__you_re_just_the_hero_we_need.mp3",
						text = "You're just the hero we need.",
						asset = "96582217535473",
					},
				},
				salut = {
					{
						file = "femme_adulte/lily__salut__come_closer_don_t_be_shy.mp3",
						text = "Come closer, don't be shy.",
						asset = "126471243320524",
					},
					{
						file = "femme_adulte/lily__salut__good_to_see_you_again.mp3",
						text = "Good to see you again.",
						asset = "139461542178739",
					},
					{
						file = "femme_adulte/lily__salut__hello_how_are_you_today.mp3",
						text = "Hello, how are you today?",
						asset = "70688492890771",
					},
				},
			},
		},
		{
			name = "Lily marchand",
			lines = {
				femme_adulte = {
					{
						file = "femme_adulte/lily__marchand__hello_want_to_see_what_i_have_in_stock.mp3",
						text = "Hello, want to see what I have in stock?",
						asset = "104016974624561",
					},
					{
						file = "femme_adulte/lily__marchand__looking_to_buy_something_today.mp3",
						text = "Looking to buy something today?",
						asset = "127292047085583",
					},
					{
						file = "femme_adulte/lily__marchand__take_a_look_at_my_wares_friend.mp3",
						text = "Take a look at my wares, friend.",
						asset = "78138739657254",
					},
				},
			},
		},
		{
			name = "Matilda",
			lines = {
				adieu = {
					{
						file = "femme_adulte/matilda__adieu__take_care_out_there.mp3",
						text = "Take care out there.",
						asset = "84879892199570",
					},
				},
				donneur = {
					{
						file = "femme_adulte/matilda__donneur__come_back_when_it_s_done.mp3",
						text = "Come back when it's done.",
						asset = "118783080077654",
					},
					{
						file = "femme_adulte/matilda__donneur__please_i_need_your_help.mp3",
						text = "Please, I need your help.",
						asset = "124818872407233",
					},
					{
						file = "femme_adulte/matilda__donneur__the_village_is_counting_on_you.mp3",
						text = "The village is counting on you.",
						asset = "90995222525430",
					},
					{
						file = "femme_adulte/matilda__donneur__will_you_accept_this_quest.mp3",
						text = "Will you accept this quest?",
						asset = "107179096827019",
					},
				},
				salut = {
					{
						file = "femme_adulte/matilda__salut__fine_weather_today_isn_t_it.mp3",
						text = "Fine weather today, isn't it?",
						asset = "74479548030680",
					},
					{
						file = "femme_adulte/matilda__salut__greetings_adventurer.mp3",
						text = "Greetings, adventurer.",
						asset = "109893028538521",
					},
					{
						file = "femme_adulte/matilda__salut__hey_nice_to_see_you.mp3",
						text = "Hey! Nice to see you.",
						asset = "98886580046075",
					},
				},
			},
		},
		{
			name = "Matilda marchand",
			lines = {
				femme_adulte = {
					{
						file = "femme_adulte/matilda__marchand__need_supplies_for_the_road.mp3",
						text = "Need supplies for the road?",
						asset = "139097731805524",
					},
					{
						file = "femme_adulte/matilda__marchand__take_a_look_at_my_wares_friend.mp3",
						text = "Take a look at my wares, friend.",
						asset = "77987021018126",
					},
					{
						file = "femme_adulte/matilda__marchand__welcome_browse_as_long_as_you_like.mp3",
						text = "Welcome! Browse as long as you like.",
						asset = "79293507566359",
					},
				},
			},
		},
	},
	forgeron = {
		{
			name = "Adam",
			lines = {
				adieu = {
					{
						file = "forgeron/adam__adieu__see_you_soon.mp3",
						text = "See you soon!",
						asset = "96305036041376",
					},
				},
				forgeron = {
					{
						file = "forgeron/adam__forgeron__bring_me_ore_i_ll_bring_you_a_sword.mp3",
						text = "Bring me ore, I'll bring you a sword.",
						asset = "97111543045111",
					},
					{
						file = "forgeron/adam__forgeron__honest_work_honest_iron.mp3",
						text = "Honest work, honest iron.",
						asset = "140193990774266",
					},
					{
						file = "forgeron/adam__forgeron__mind_the_sparks.mp3",
						text = "Mind the sparks!",
						asset = "122630738589859",
					},
					{
						file = "forgeron/adam__forgeron__need_a_blade.mp3",
						text = "Need a blade?",
						asset = "87887790098289",
					},
				},
				salut = {
					{
						file = "forgeron/adam__salut__ah_a_new_face.mp3",
						text = "Ah, a new face.",
						asset = "136958380167988",
					},
					{
						file = "forgeron/adam__salut__oh_hello_how_are_you.mp3",
						text = "Oh, hello! How are you?",
						asset = "83670305384184",
					},
					{
						file = "forgeron/adam__salut__welcome_welcome.mp3",
						text = "Welcome, welcome!",
						asset = "97568903593877",
					},
				},
			},
		},
		{
			name = "Adam forgeron",
			lines = {
				forgeron = {
					{
						file = "forgeron/adam__forgeron__bring_me_your_gear_i_ll_fix_it.mp3",
						text = "Bring me your gear, I'll fix it.",
						asset = "127497709822485",
					},
					{
						file = "forgeron/adam__forgeron__hello_looking_for_steel_or_a_sharp_blade.mp3",
						text = "Hello! Looking for steel, or a sharp blade?",
						asset = "125539596477282",
					},
					{
						file = "forgeron/adam__forgeron__want_to_see_my_latest_work.mp3",
						text = "Want to see my latest work?",
						asset = "78449751654732",
					},
				},
			},
		},
		{
			name = "CalleNord",
			lines = {
				adieu = {
					{
						file = "forgeron/callenord__adieu__farewell_adventurer.mp3",
						text = "Farewell, adventurer.",
						asset = "74685670798993",
					},
				},
				forgeron = {
					{
						file = "forgeron/callenord__forgeron__hammer_and_heat_that_s_all_it_is.mp3",
						text = "Hammer and heat, that's all it is.",
						asset = "120162390839326",
					},
					{
						file = "forgeron/callenord__forgeron__i_ll_sharpen_that_for_you.mp3",
						text = "I'll sharpen that for you.",
						asset = "72364997903619",
					},
					{
						file = "forgeron/callenord__forgeron__quality_takes_time.mp3",
						text = "Quality takes time.",
						asset = "134220761724783",
					},
					{
						file = "forgeron/callenord__forgeron__your_armor_needs_mending.mp3",
						text = "Your armor needs mending.",
						asset = "112166875051854",
					},
				},
				salut = {
					{
						file = "forgeron/callenord__salut__come_closer_don_t_be_shy.mp3",
						text = "Come closer, don't be shy.",
						asset = "87953096049252",
					},
					{
						file = "forgeron/callenord__salut__good_to_see_you_again.mp3",
						text = "Good to see you again.",
						asset = "96766935644697",
					},
					{
						file = "forgeron/callenord__salut__hello_how_are_you_today.mp3",
						text = "Hello, how are you today?",
						asset = "88617934722877",
					},
				},
			},
		},
		{
			name = "CalleNord forgeron",
			lines = {
				forgeron = {
					{
						file = "forgeron/callenord__forgeron__bring_me_your_gear_i_ll_fix_it.mp3",
						text = "Bring me your gear, I'll fix it.",
						asset = "91997831703558",
					},
					{
						file = "forgeron/callenord__forgeron__hello_looking_for_steel_or_a_sharp_blade.mp3",
						text = "Hello! Looking for steel, or a sharp blade?",
						asset = "110190920735372",
					},
					{
						file = "forgeron/callenord__forgeron__want_to_see_my_latest_work.mp3",
						text = "Want to see my latest work?",
						asset = "127918513916884",
					},
				},
			},
		},
		{
			name = "Callum",
			lines = {
				adieu = {
					{
						file = "forgeron/callum__adieu__safe_travels_friend.mp3",
						text = "Safe travels, friend.",
						asset = "126751325836459",
					},
				},
				forgeron = {
					{
						file = "forgeron/callum__forgeron__finest_steel_in_the_realm.mp3",
						text = "Finest steel in the realm.",
						asset = "111260883195792",
					},
					{
						file = "forgeron/callum__forgeron__honest_work_honest_iron.mp3",
						text = "Honest work, honest iron.",
						asset = "96660915181452",
					},
					{
						file = "forgeron/callum__forgeron__need_a_blade.mp3",
						text = "Need a blade?",
						asset = "124195614195162",
					},
					{
						file = "forgeron/callum__forgeron__the_fire_never_lies.mp3",
						text = "The fire never lies.",
						asset = "85544426101484",
					},
				},
				salut = {
					{
						file = "forgeron/callum__salut__good_day_to_you.mp3",
						text = "Good day to you.",
						asset = "127571660648166",
					},
					{
						file = "forgeron/callum__salut__hello_there_traveler.mp3",
						text = "Hello there, traveler.",
						asset = "116158107633085",
					},
					{
						file = "forgeron/callum__salut__well_met_friend.mp3",
						text = "Well met, friend!",
						asset = "132837785691327",
					},
				},
			},
		},
		{
			name = "Callum forgeron",
			lines = {
				forgeron = {
					{
						file = "forgeron/callum__forgeron__hello_looking_for_steel_or_a_sharp_blade.mp3",
						text = "Hello! Looking for steel, or a sharp blade?",
						asset = "134920307764501",
					},
					{
						file = "forgeron/callum__forgeron__need_something_forged_or_repaired.mp3",
						text = "Need something forged or repaired?",
						asset = "133160125522122",
					},
					{
						file = "forgeron/callum__forgeron__want_to_see_my_latest_work.mp3",
						text = "Want to see my latest work?",
						asset = "119113100292482",
					},
				},
			},
		},
		{
			name = "Jeff",
			lines = {
				adieu = {
					{
						file = "forgeron/jeff__adieu__take_care_out_there.mp3",
						text = "Take care out there.",
						asset = "94859120440463",
					},
				},
				forgeron = {
					{
						file = "forgeron/jeff__forgeron__bring_me_ore_i_ll_bring_you_a_sword.mp3",
						text = "Bring me ore, I'll bring you a sword.",
						asset = "130569105134859",
					},
					{
						file = "forgeron/jeff__forgeron__mind_the_sparks.mp3",
						text = "Mind the sparks!",
						asset = "82830431559916",
					},
					{
						file = "forgeron/jeff__forgeron__quality_takes_time.mp3",
						text = "Quality takes time.",
						asset = "107231650167930",
					},
					{
						file = "forgeron/jeff__forgeron__your_armor_needs_mending.mp3",
						text = "Your armor needs mending.",
						asset = "101070145636751",
					},
				},
				salut = {
					{
						file = "forgeron/jeff__salut__fine_weather_today_isn_t_it.mp3",
						text = "Fine weather today, isn't it?",
						asset = "101744730449857",
					},
					{
						file = "forgeron/jeff__salut__greetings_adventurer.mp3",
						text = "Greetings, adventurer.",
						asset = "135918565715636",
					},
					{
						file = "forgeron/jeff__salut__hey_nice_to_see_you.mp3",
						text = "Hey! Nice to see you.",
						asset = "89666841768110",
					},
				},
			},
		},
		{
			name = "Jeff forgeron",
			lines = {
				forgeron = {
					{
						file = "forgeron/jeff__forgeron__hello_looking_for_steel_or_a_sharp_blade.mp3",
						text = "Hello! Looking for steel, or a sharp blade?",
						asset = "131832999427996",
					},
					{
						file = "forgeron/jeff__forgeron__need_something_forged_or_repaired.mp3",
						text = "Need something forged or repaired?",
						asset = "72064559353549",
					},
					{
						file = "forgeron/jeff__forgeron__want_to_see_my_latest_work.mp3",
						text = "Want to see my latest work?",
						asset = "118334921524644",
					},
				},
			},
		},
	},
	garde = {
		{
			name = "Alan",
			lines = {
				adieu = {
					{
						file = "garde/alan__adieu__safe_travels_friend.mp3",
						text = "Safe travels, friend.",
						asset = "108177007895104",
					},
				},
				garde = {
					{
						file = "garde/alan__garde__all_quiet_on_my_watch.mp3",
						text = "All quiet on my watch.",
						asset = "73440639297913",
					},
					{
						file = "garde/alan__garde__halt_state_your_business.mp3",
						text = "Halt! State your business.",
						asset = "94915818700283",
					},
					{
						file = "garde/alan__garde__keep_the_peace.mp3",
						text = "Keep the peace.",
						asset = "124444402274606",
					},
					{
						file = "garde/alan__garde__move_along_citizen.mp3",
						text = "Move along, citizen.",
						asset = "80315041348254",
					},
				},
				salut = {
					{
						file = "garde/alan__salut__good_day_to_you.mp3",
						text = "Good day to you.",
						asset = "92577953119608",
					},
					{
						file = "garde/alan__salut__hello_there_traveler.mp3",
						text = "Hello there, traveler.",
						asset = "106341083112519",
					},
					{
						file = "garde/alan__salut__well_met_friend.mp3",
						text = "Well met, friend!",
						asset = "",
						start = 0.0,
						length = 1.44,
					},
				},
			},
		},
		{
			name = "Jacob",
			lines = {
				adieu = {
					{
						file = "garde/jacob__adieu__take_care_out_there.mp3",
						text = "Take care out there.",
						asset = "",
						start = 0.0,
						length = 1.2,
					},
				},
				garde = {
					{
						file = "garde/jacob__garde__beware_the_roads_at_night.mp3",
						text = "Beware the roads at night.",
						asset = "",
						start = 0.0,
						length = 1.84,
					},
					{
						file = "garde/jacob__garde__move_along_now.mp3",
						text = "Move along now.",
						asset = "",
						start = 1.79,
						length = 1.04,
					},
					{
						file = "garde/jacob__garde__stay_out_of_trouble.mp3",
						text = "Stay out of trouble.",
						asset = "",
						start = 1.55,
						length = 1.28,
					},
					{
						file = "garde/jacob__garde__the_city_is_under_my_protection.mp3",
						text = "The city is under my protection.",
						asset = "",
						start = 2.19,
						length = 2.4,
					},
				},
				salut = {
					{
						file = "garde/jacob__salut__fine_weather_today_isn_t_it.mp3",
						text = "Fine weather today, isn't it?",
						asset = "",
						start = 3.18,
						length = 1.92,
					},
					{
						file = "garde/jacob__salut__greetings_adventurer.mp3",
						text = "Greetings, adventurer.",
						asset = "",
						start = 3.18,
						length = 1.76,
					},
					{
						file = "garde/jacob__salut__hey_nice_to_see_you.mp3",
						text = "Hey! Nice to see you.",
						asset = "",
						start = 4.94,
						length = 1.76,
					},
				},
			},
		},
		{
			name = "Olivier",
			lines = {
				adieu = {
					{
						file = "garde/olivierfr__adieu__au_revoir_my_friend.mp3",
						text = "Au revoir, my friend!",
						asset = "",
						start = 5.45,
						length = 1.68,
					},
				},
			},
		},
		{
			name = "OlivierFR",
			lines = {
				garde = {
					{
						file = "garde/olivierfr__garde__all_is_calm_mon_ami.mp3",
						text = "All is calm, mon ami.",
						asset = "",
						start = 5.29,
						length = 1.84,
					},
					{
						file = "garde/olivierfr__garde__halt_who_goes_there.mp3",
						text = "Halt! Who goes there?",
						asset = "",
						start = 7.05,
						length = 1.68,
					},
					{
						file = "garde/olivierfr__garde__move_along_s_il_vous_pla_t.mp3",
						text = "Move along, s'il vous plaît.",
						asset = "",
						start = 7.48,
						length = 1.76,
					},
					{
						file = "garde/olivierfr__garde__stay_out_of_trouble_d_accord.mp3",
						text = "Stay out of trouble, d'accord?",
						asset = "",
						start = 7.48,
						length = 2.08,
					},
				},
				salut = {
					{
						file = "garde/olivierfr__salut__ah_voil_a_visitor.mp3",
						text = "Ah, voilà! A visitor!",
						asset = "",
						start = 9.08,
						length = 2.4,
					},
					{
						file = "garde/olivierfr__salut__good_day_to_you_mon_ami.mp3",
						text = "Good day to you, mon ami.",
						asset = "",
						start = 9.59,
						length = 1.92,
					},
					{
						file = "garde/olivierfr__salut__oh_bonjour_how_are_you.mp3",
						text = "Oh, bonjour! How are you?",
						asset = "",
						start = 9.91,
						length = 2.24,
					},
				},
			},
		},
		{
			name = "Victor",
			lines = {
				adieu = {
					{
						file = "garde/victor__adieu__see_you_soon.mp3",
						text = "See you soon!",
						asset = "",
						start = 11.83,
						length = 0.96,
					},
				},
				garde = {
					{
						file = "garde/victor__garde__all_quiet_on_my_watch.mp3",
						text = "All quiet on my watch.",
						asset = "",
						start = 11.86,
						length = 1.68,
					},
					{
						file = "garde/victor__garde__halt_state_your_business.mp3",
						text = "Halt! State your business.",
						asset = "",
						start = 12.5,
						length = 1.92,
					},
					{
						file = "garde/victor__garde__stay_out_of_trouble.mp3",
						text = "Stay out of trouble.",
						asset = "",
						start = 13.14,
						length = 1.36,
					},
					{
						file = "garde/victor__garde__the_city_is_under_my_protection.mp3",
						text = "The city is under my protection.",
						asset = "",
						start = 13.89,
						length = 2.48,
					},
				},
				salut = {
					{
						file = "garde/victor__salut__ah_a_new_face.mp3",
						text = "Ah, a new face.",
						asset = "",
						start = 14.77,
						length = 1.84,
					},
					{
						file = "garde/victor__salut__oh_hello_how_are_you.mp3",
						text = "Oh, hello! How are you?",
						asset = "",
						start = 14.85,
						length = 2.08,
					},
					{
						file = "garde/victor__salut__welcome_welcome.mp3",
						text = "Welcome, welcome!",
						asset = "",
						start = 16.72,
						length = 1.6,
					},
				},
			},
		},
	},
	homme_adulte = {
		{
			name = "Chris",
			lines = {
				adieu = {
					{
						file = "homme_adulte/chris__adieu__farewell_adventurer.mp3",
						text = "Farewell, adventurer.",
						asset = "",
						start = 16.96,
						length = 2.0,
					},
				},
				donneur = {
					{
						file = "homme_adulte/chris__donneur__come_back_when_it_s_done.mp3",
						text = "Come back when it's done.",
						asset = "",
						start = 17.28,
						length = 1.2,
					},
					{
						file = "homme_adulte/chris__donneur__thank_you_truly.mp3",
						text = "Thank you, truly.",
						asset = "",
						start = 18.67,
						length = 1.68,
					},
					{
						file = "homme_adulte/chris__donneur__the_village_is_counting_on_you.mp3",
						text = "The village is counting on you.",
						asset = "",
						start = 19.31,
						length = 2.0,
					},
					{
						file = "homme_adulte/chris__donneur__you_re_just_the_hero_we_need.mp3",
						text = "You're just the hero we need.",
						asset = "",
						start = 18.83,
						length = 2.0,
					},
				},
				salut = {
					{
						file = "homme_adulte/chris__salut__hello_how_are_you_today.mp3",
						text = "Hello, how are you today?",
						asset = "",
						start = 21.18,
						length = 1.76,
					},
				},
			},
		},
		{
			name = "Chris salut",
			lines = {
				salut = {
					{
						file = "homme_adulte/chris__salut__come_closer_don_t_be_shy.mp3",
						text = "Come closer, don't be shy.",
						asset = "",
						start = 20.7,
						length = 2.08,
					},
					{
						file = "homme_adulte/chris__salut__good_to_see_you_again.mp3",
						text = "Good to see you again.",
						asset = "",
						start = 21.66,
						length = 1.28,
					},
				},
			},
		},
		{
			name = "Eric",
			lines = {
				adieu = {
					{
						file = "homme_adulte/eric__adieu__take_care_out_there.mp3",
						text = "Take care out there.",
						asset = "",
						start = 23.13,
						length = 1.36,
					},
				},
				donneur = {
					{
						file = "homme_adulte/eric__donneur__come_back_when_it_s_done.mp3",
						text = "Come back when it's done.",
						asset = "",
						start = 23.29,
						length = 1.44,
					},
					{
						file = "homme_adulte/eric__donneur__please_i_need_your_help.mp3",
						text = "Please, I need your help.",
						asset = "",
						start = 23.29,
						length = 2.16,
					},
					{
						file = "homme_adulte/eric__donneur__the_village_is_counting_on_you.mp3",
						text = "The village is counting on you.",
						asset = "",
						start = 24.84,
						length = 2.0,
					},
					{
						file = "homme_adulte/eric__donneur__will_you_accept_this_quest.mp3",
						text = "Will you accept this quest?",
						asset = "",
						start = 25.08,
						length = 1.76,
					},
				},
				salut = {
					{
						file = "homme_adulte/eric__salut__greetings_adventurer.mp3",
						text = "Greetings, adventurer.",
						asset = "",
						start = 27.19,
						length = 1.84,
					},
				},
			},
		},
		{
			name = "Eric salut",
			lines = {
				salut = {
					{
						file = "homme_adulte/eric__salut__fine_weather_today_isn_t_it.mp3",
						text = "Fine weather today, isn't it?",
						asset = "",
						start = 25.8,
						length = 2.0,
					},
					{
						file = "homme_adulte/eric__salut__hey_nice_to_see_you.mp3",
						text = "Hey! Nice to see you.",
						asset = "",
						start = 27.19,
						length = 1.76,
					},
				},
			},
		},
		{
			name = "George",
			lines = {
				adieu = {
					{
						file = "homme_adulte/george__adieu__see_you_soon.mp3",
						text = "See you soon!",
						asset = "",
						start = 28.15,
						length = 0.96,
					},
				},
				donneur = {
					{
						file = "homme_adulte/george__donneur__i_need_a_brave_soul.mp3",
						text = "I need a brave soul.",
						asset = "",
						start = 29.38,
						length = 1.92,
					},
					{
						file = "homme_adulte/george__donneur__please_i_need_your_help.mp3",
						text = "Please, I need your help.",
						asset = "",
						start = 29.3,
						length = 2.08,
					},
					{
						file = "homme_adulte/george__donneur__there_s_a_reward_for_you.mp3",
						text = "There's a reward for you.",
						asset = "",
						start = 29.46,
						length = 1.6,
					},
					{
						file = "homme_adulte/george__donneur__will_you_accept_this_quest.mp3",
						text = "Will you accept this quest?",
						asset = "",
						start = 31.65,
						length = 1.84,
					},
				},
				salut = {
					{
						file = "homme_adulte/george__salut__oh_hello_how_are_you.mp3",
						text = "Oh, hello! How are you?",
						asset = "",
						start = 31.41,
						length = 2.08,
					},
				},
			},
		},
		{
			name = "George salut",
			lines = {
				salut = {
					{
						file = "homme_adulte/george__salut__ah_a_new_face.mp3",
						text = "Ah, a new face.",
						asset = "",
						start = 31.73,
						length = 1.84,
					},
					{
						file = "homme_adulte/george__salut__welcome_welcome.mp3",
						text = "Welcome, welcome!",
						asset = "",
						start = 33.84,
						length = 1.92,
					},
				},
			},
		},
		{
			name = "Roger",
			lines = {
				adieu = {
					{
						file = "homme_adulte/roger__adieu__safe_travels_friend.mp3",
						text = "Safe travels, friend.",
						asset = "",
						start = 33.92,
						length = 1.44,
					},
				},
				donneur = {
					{
						file = "homme_adulte/roger__donneur__could_you_help_me.mp3",
						text = "Could you help me?",
						asset = "",
						start = 33.84,
						length = 1.12,
					},
					{
						file = "homme_adulte/roger__donneur__i_have_a_task_for_you.mp3",
						text = "I have a task for you.",
						asset = "",
						start = 36.11,
						length = 1.68,
					},
					{
						file = "homme_adulte/roger__donneur__i_need_a_brave_soul.mp3",
						text = "I need a brave soul.",
						asset = "",
						start = 35.71,
						length = 1.76,
					},
					{
						file = "homme_adulte/roger__donneur__there_s_a_reward_for_you.mp3",
						text = "There's a reward for you.",
						asset = "",
						start = 35.31,
						length = 1.52,
					},
				},
				salut = {
					{
						file = "homme_adulte/roger__salut__hello_there_traveler.mp3",
						text = "Hello there, traveler.",
						asset = "",
						start = 37.82,
						length = 1.36,
					},
				},
			},
		},
		{
			name = "Roger salut",
			lines = {
				salut = {
					{
						file = "homme_adulte/roger__salut__good_day_to_you.mp3",
						text = "Good day to you.",
						asset = "",
						start = 38.14,
						length = 1.28,
					},
					{
						file = "homme_adulte/roger__salut__well_met_friend.mp3",
						text = "Well met, friend!",
						asset = "",
						start = 37.18,
						length = 1.6,
					},
				},
			},
		},
	},
	jeune_fille = {
		{
			name = "Jessica",
			lines = {
				adieu = {
					{
						file = "jeune_fille/jessica__adieu__take_care_out_there.mp3",
						text = "Take care out there.",
						asset = "",
						start = 39.77,
						length = 1.2,
					},
				},
				habitant = {
					{
						file = "jeune_fille/jessica__habitant__have_you_heard_the_rumors.mp3",
						text = "Have you heard the rumors?",
						asset = "",
						start = 39.53,
						length = 1.6,
					},
					{
						file = "jeune_fille/jessica__habitant__i_just_want_some_peace.mp3",
						text = "I just want some peace.",
						asset = "",
						start = 39.13,
						length = 1.92,
					},
					{
						file = "jeune_fille/jessica__habitant__the_forest_is_dangerous_now.mp3",
						text = "The forest is dangerous now.",
						asset = "",
						start = 41.32,
						length = 2.24,
					},
				},
				salut = {
					{
						file = "jeune_fille/jessica__salut__fine_weather_today_isn_t_it.mp3",
						text = "Fine weather today, isn't it?",
						asset = "",
						start = 41.48,
						length = 2.16,
					},
					{
						file = "jeune_fille/jessica__salut__greetings_adventurer.mp3",
						text = "Greetings, adventurer.",
						asset = "",
						start = 41.4,
						length = 1.76,
					},
					{
						file = "jeune_fille/jessica__salut__hey_nice_to_see_you.mp3",
						text = "Hey! Nice to see you.",
						asset = "",
						start = 43.91,
						length = 1.92,
					},
				},
			},
		},
		{
			name = "Laura",
			lines = {
				adieu = {
					{
						file = "jeune_fille/laura__adieu__see_you_soon.mp3",
						text = "See you soon!",
						asset = "",
						start = 43.99,
						length = 0.96,
					},
				},
				habitant = {
					{
						file = "jeune_fille/laura__habitant__have_you_heard_the_rumors.mp3",
						text = "Have you heard the rumors?",
						asset = "",
						start = 43.51,
						length = 1.6,
					},
					{
						file = "jeune_fille/laura__habitant__monsters_are_getting_bolder.mp3",
						text = "Monsters are getting bolder.",
						asset = "",
						start = 46.18,
						length = 2.24,
					},
					{
						file = "jeune_fille/laura__habitant__the_harvest_looks_good.mp3",
						text = "The harvest looks good.",
						asset = "",
						start = 45.3,
						length = 1.52,
					},
				},
				salut = {
					{
						file = "jeune_fille/laura__salut__ah_a_new_face.mp3",
						text = "Ah, a new face.",
						asset = "",
						start = 45.46,
						length = 1.92,
					},
					{
						file = "jeune_fille/laura__salut__oh_hello_how_are_you.mp3",
						text = "Oh, hello! How are you?",
						asset = "",
						start = 48.77,
						length = 2.24,
					},
					{
						file = "jeune_fille/laura__salut__welcome_welcome.mp3",
						text = "Welcome, welcome!",
						asset = "",
						start = 47.17,
						length = 1.36,
					},
				},
			},
		},
		{
			name = "LeaFR",
			lines = {
				adieu = {
					{
						file = "jeune_fille/leafr__adieu__take_care_mon_ami.mp3",
						text = "Take care, mon ami.",
						asset = "",
						start = 47.73,
						length = 1.68,
					},
				},
				habitant = {
					{
						file = "jeune_fille/leafr__habitant__bonjour_isn_t_it_lovely_today.mp3",
						text = "Bonjour! Isn't it lovely today?",
						asset = "",
						start = 51.36,
						length = 2.64,
					},
					{
						file = "jeune_fille/leafr__habitant__oh_l_l_a_visitor.mp3",
						text = "Oh là là, a visitor!",
						asset = "",
						start = 48.88,
						length = 2.24,
					},
					{
						file = "jeune_fille/leafr__habitant__voil_here_i_am.mp3",
						text = "Voilà, here I am!",
						asset = "",
						start = 49.76,
						length = 1.92,
					},
				},
				salut = {
					{
						file = "jeune_fille/leafr__salut__ah_welcome_welcome_bienvenue.mp3",
						text = "Ah, welcome, welcome! Bienvenue!",
						asset = "",
						start = 54.35,
						length = 3.2,
					},
					{
						file = "jeune_fille/leafr__salut__bonjour_my_friend.mp3",
						text = "Bonjour, my friend!",
						asset = "",
						start = 51.47,
						length = 1.6,
					},
					{
						file = "jeune_fille/leafr__salut__hello_traveler_salut.mp3",
						text = "Hello, traveler. Salut!",
						asset = "",
						start = 52.03,
						length = 2.16,
					},
				},
			},
		},
		{
			name = "Mary",
			lines = {
				adieu = {
					{
						file = "jeune_fille/mary__adieu__farewell_adventurer.mp3",
						text = "Farewell, adventurer.",
						asset = "",
						start = 57.9,
						length = 1.84,
					},
				},
				habitant = {
					{
						file = "jeune_fille/mary__habitant__lovely_day_for_a_walk.mp3",
						text = "Lovely day for a walk.",
						asset = "",
						start = 53.42,
						length = 1.84,
					},
					{
						file = "jeune_fille/mary__habitant__nice_weather_we_re_having.mp3",
						text = "Nice weather we're having.",
						asset = "",
						start = 54.54,
						length = 1.68,
					},
					{
						file = "jeune_fille/mary__habitant__the_forest_is_dangerous_now.mp3",
						text = "The forest is dangerous now.",
						asset = "",
						start = 60.09,
						length = 2.32,
					},
				},
				salut = {
					{
						file = "jeune_fille/mary__salut__come_closer_don_t_be_shy.mp3",
						text = "Come closer, don't be shy.",
						asset = "",
						start = 55.61,
						length = 2.24,
					},
					{
						file = "jeune_fille/mary__salut__good_to_see_you_again.mp3",
						text = "Good to see you again.",
						asset = "",
						start = 56.57,
						length = 1.36,
					},
					{
						file = "jeune_fille/mary__salut__hello_how_are_you_today.mp3",
						text = "Hello, how are you today?",
						asset = "",
						start = 62.76,
						length = 1.92,
					},
				},
			},
		},
		{
			name = "Sarah",
			lines = {
				adieu = {
					{
						file = "jeune_fille/sarah__adieu__safe_travels_friend.mp3",
						text = "Safe travels, friend.",
						asset = "",
						start = 58.2,
						length = 1.6,
					},
				},
				habitant = {
					{
						file = "jeune_fille/sarah__habitant__careful_on_the_road.mp3",
						text = "Careful on the road.",
						asset = "",
						start = 58.28,
						length = 1.68,
					},
					{
						file = "jeune_fille/sarah__habitant__lovely_day_for_a_walk.mp3",
						text = "Lovely day for a walk.",
						asset = "",
						start = 65.03,
						length = 1.84,
					},
					{
						file = "jeune_fille/sarah__habitant__monsters_are_getting_bolder.mp3",
						text = "Monsters are getting bolder.",
						asset = "",
						start = 60.15,
						length = 2.24,
					},
				},
				salut = {
					{
						file = "jeune_fille/sarah__salut__good_day_to_you.mp3",
						text = "Good day to you.",
						asset = "",
						start = 60.31,
						length = 1.36,
					},
					{
						file = "jeune_fille/sarah__salut__hello_there_traveler.mp3",
						text = "Hello there, traveler.",
						asset = "",
						start = 67.22,
						length = 1.52,
					},
					{
						file = "jeune_fille/sarah__salut__well_met_friend.mp3",
						text = "Well met, friend!",
						asset = "",
						start = 62.74,
						length = 1.68,
					},
				},
			},
		},
	},
	jeune_homme = {
		{
			name = "CharlieAu",
			lines = {
				adieu = {
					{
						file = "jeune_homme/charlieau__adieu__take_care_out_there.mp3",
						text = "Take care out there.",
						asset = "",
						start = 62.02,
						length = 1.36,
					},
				},
				habitant = {
					{
						file = "jeune_homme/charlieau__habitant__have_you_heard_the_rumors.mp3",
						text = "Have you heard the rumors?",
						asset = "",
						start = 69.09,
						length = 1.44,
					},
					{
						file = "jeune_homme/charlieau__habitant__i_just_want_some_peace.mp3",
						text = "I just want some peace.",
						asset = "",
						start = 64.77,
						length = 1.92,
					},
					{
						file = "jeune_homme/charlieau__habitant__the_forest_is_dangerous_now.mp3",
						text = "The forest is dangerous now.",
						asset = "",
						start = 63.73,
						length = 2.16,
					},
				},
				salut = {
					{
						file = "jeune_homme/charlieau__salut__fine_weather_today_isn_t_it.mp3",
						text = "Fine weather today, isn't it?",
						asset = "",
						start = 70.88,
						length = 1.92,
					},
					{
						file = "jeune_homme/charlieau__salut__greetings_adventurer.mp3",
						text = "Greetings, adventurer.",
						asset = "",
						start = 67.04,
						length = 1.68,
					},
					{
						file = "jeune_homme/charlieau__salut__hey_nice_to_see_you.mp3",
						text = "Hey! Nice to see you.",
						asset = "",
						start = 66.24,
						length = 1.84,
					},
				},
			},
		},
		{
			name = "Harry",
			lines = {
				adieu = {
					{
						file = "jeune_homme/harry__adieu__farewell_adventurer.mp3",
						text = "Farewell, adventurer.",
						asset = "",
						start = 73.15,
						length = 1.92,
					},
				},
				habitant = {
					{
						file = "jeune_homme/harry__habitant__lovely_day_for_a_walk.mp3",
						text = "Lovely day for a walk.",
						asset = "",
						start = 69.07,
						length = 1.76,
					},
					{
						file = "jeune_homme/harry__habitant__nice_weather_we_re_having.mp3",
						text = "Nice weather we're having.",
						asset = "",
						start = 68.43,
						length = 1.6,
					},
					{
						file = "jeune_homme/harry__habitant__the_forest_is_dangerous_now.mp3",
						text = "The forest is dangerous now.",
						asset = "",
						start = 75.42,
						length = 2.16,
					},
				},
				salut = {
					{
						file = "jeune_homme/harry__salut__come_closer_don_t_be_shy.mp3",
						text = "Come closer, don't be shy.",
						asset = "",
						start = 71.18,
						length = 2.08,
					},
					{
						file = "jeune_homme/harry__salut__good_to_see_you_again.mp3",
						text = "Good to see you again.",
						asset = "",
						start = 70.38,
						length = 1.44,
					},
					{
						file = "jeune_homme/harry__salut__hello_how_are_you_today.mp3",
						text = "Hello, how are you today?",
						asset = "",
						start = 77.93,
						length = 1.76,
					},
				},
			},
		},
		{
			name = "Liam",
			lines = {
				adieu = {
					{
						file = "jeune_homme/liam__adieu__safe_travels_friend.mp3",
						text = "Safe travels, friend.",
						asset = "",
						start = 73.61,
						length = 1.36,
					},
				},
				salut = {
					{
						file = "jeune_homme/liam__salut__hello_there_traveler.mp3",
						text = "Hello there, traveler.",
						asset = "",
						start = 82.07,
						length = 1.52,
					},
				},
			},
		},
		{
			name = "Liam habitant",
			lines = {
				habitant = {
					{
						file = "jeune_homme/liam__habitant__careful_on_the_road.mp3",
						text = "Careful on the road.",
						asset = "",
						start = 72.17,
						length = 1.52,
					},
					{
						file = "jeune_homme/liam__habitant__lovely_day_for_a_walk.mp3",
						text = "Lovely day for a walk.",
						asset = "",
						start = 80.04,
						length = 1.68,
					},
					{
						file = "jeune_homme/liam__habitant__monsters_are_getting_bolder.mp3",
						text = "Monsters are getting bolder.",
						asset = "",
						start = 75.32,
						length = 2.0,
					},
				},
			},
		},
		{
			name = "Liam salut",
			lines = {
				salut = {
					{
						file = "jeune_homme/liam__salut__good_day_to_you.mp3",
						text = "Good day to you.",
						asset = "",
						start = 74.04,
						length = 1.12,
					},
					{
						file = "jeune_homme/liam__salut__well_met_friend.mp3",
						text = "Well met, friend!",
						asset = "",
						start = 77.67,
						length = 1.52,
					},
				},
			},
		},
		{
			name = "Will",
			lines = {
				adieu = {
					{
						file = "jeune_homme/will__adieu__see_you_soon.mp3",
						text = "See you soon!",
						asset = "",
						start = 75.51,
						length = 0.96,
					},
				},
				habitant = {
					{
						file = "jeune_homme/will__habitant__have_you_heard_the_rumors.mp3",
						text = "Have you heard the rumors?",
						asset = "",
						start = 83.94,
						length = 1.52,
					},
					{
						file = "jeune_homme/will__habitant__monsters_are_getting_bolder.mp3",
						text = "Monsters are getting bolder.",
						asset = "",
						start = 79.54,
						length = 2.32,
					},
					{
						file = "jeune_homme/will__habitant__the_harvest_looks_good.mp3",
						text = "The harvest looks good.",
						asset = "",
						start = 76.82,
						length = 1.6,
					},
				},
				salut = {
					{
						file = "jeune_homme/will__salut__ah_a_new_face.mp3",
						text = "Ah, a new face.",
						asset = "",
						start = 85.81,
						length = 1.92,
					},
					{
						file = "jeune_homme/will__salut__oh_hello_how_are_you.mp3",
						text = "Oh, hello! How are you?",
						asset = "",
						start = 82.21,
						length = 2.08,
					},
					{
						file = "jeune_homme/will__salut__welcome_welcome.mp3",
						text = "Welcome, welcome!",
						asset = "",
						start = 78.77,
						length = 1.6,
					},
				},
			},
		},
	},
	marchand = {
		{
			name = "Brian",
			lines = {
				adieu = {
					{
						file = "marchand/brian__adieu__see_you_soon.mp3",
						text = "See you soon!",
						asset = "",
						start = 88.08,
						length = 1.04,
					},
				},
				marchand = {
					{
						file = "marchand/brian__marchand__a_fair_price_i_promise.mp3",
						text = "A fair price, I promise.",
						asset = "",
						start = 84.64,
						length = 2.32,
					},
					{
						file = "marchand/brian__marchand__anything_catch_your_eye.mp3",
						text = "Anything catch your eye?",
						asset = "",
						start = 80.72,
						length = 1.36,
					},
					{
						file = "marchand/brian__marchand__coin_first_goods_after.mp3",
						text = "Coin first, goods after.",
						asset = "",
						start = 89.47,
						length = 2.32,
					},
					{
						file = "marchand/brian__marchand__fresh_stock_just_arrived.mp3",
						text = "Fresh stock, just arrived.",
						asset = "",
						start = 87.31,
						length = 2.08,
					},
				},
				salut = {
					{
						file = "marchand/brian__salut__ah_a_new_face.mp3",
						text = "Ah, a new face.",
						asset = "",
						start = 84.38,
						length = 1.92,
					},
					{
						file = "marchand/brian__salut__oh_hello_how_are_you.mp3",
						text = "Oh, hello! How are you?",
						asset = "",
						start = 94.49,
						length = 2.0,
					},
					{
						file = "marchand/brian__salut__welcome_welcome.mp3",
						text = "Welcome, welcome!",
						asset = "",
						start = 92.57,
						length = 1.84,
					},
				},
			},
		},
		{
			name = "Brian marchand",
			lines = {
				marchand = {
					{
						file = "marchand/brian__marchand__looking_to_buy_something_today.mp3",
						text = "Looking to buy something today?",
						asset = "",
						start = 82.43,
						length = 1.6,
					},
					{
						file = "marchand/brian__marchand__take_a_look_at_my_wares_friend.mp3",
						text = "Take a look at my wares, friend.",
						asset = "",
						start = 92.14,
						length = 2.0,
					},
					{
						file = "marchand/brian__marchand__welcome_browse_as_long_as_you_like.mp3",
						text = "Welcome! Browse as long as you like.",
						asset = "",
						start = 89.74,
						length = 2.48,
					},
				},
			},
		},
		{
			name = "CharlieTheatre",
			lines = {
				adieu = {
					{
						file = "marchand/charlietheatre__adieu__safe_travels_friend.mp3",
						text = "Safe travels, friend.",
						asset = "",
						start = 86.65,
						length = 1.52,
					},
				},
				marchand = {
					{
						file = "marchand/charlietheatre__marchand__anything_catch_your_eye.mp3",
						text = "Anything catch your eye?",
						asset = "",
						start = 96.84,
						length = 1.36,
					},
					{
						file = "marchand/charlietheatre__marchand__best_prices_in_the_land.mp3",
						text = "Best prices in the land!",
						asset = "",
						start = 94.76,
						length = 2.0,
					},
					{
						file = "marchand/charlietheatre__marchand__fresh_stock_just_arrived.mp3",
						text = "Fresh stock, just arrived.",
						asset = "",
						start = 88.52,
						length = 2.08,
					},
					{
						file = "marchand/charlietheatre__marchand__take_a_look_at_my_wares.mp3",
						text = "Take a look at my wares.",
						asset = "",
						start = 90.95,
						length = 1.68,
					},
				},
				salut = {
					{
						file = "marchand/charlietheatre__salut__good_day_to_you.mp3",
						text = "Good day to you.",
						asset = "",
						start = 99.14,
						length = 1.12,
					},
					{
						file = "marchand/charlietheatre__salut__hello_there_traveler.mp3",
						text = "Hello there, traveler.",
						asset = "",
						start = 92.98,
						length = 1.52,
					},
					{
						file = "marchand/charlietheatre__salut__well_met_friend.mp3",
						text = "Well met, friend!",
						asset = "",
						start = 103.57,
						length = 1.52,
					},
				},
			},
		},
		{
			name = "CharlieTheatre marchand",
			lines = {
				marchand = {
					{
						file = "marchand/charlietheatre__marchand__hello_want_to_see_what_i_have_in_stock.mp3",
						text = "Hello, want to see what I have in stock?",
						asset = "",
						start = 98.55,
						length = 2.32,
					},
					{
						file = "marchand/charlietheatre__marchand__looking_to_buy_something_today.mp3",
						text = "Looking to buy something today?",
						asset = "",
						start = 97.11,
						length = 1.68,
					},
					{
						file = "marchand/charlietheatre__marchand__take_a_look_at_my_wares_friend.mp3",
						text = "Take a look at my wares, friend.",
						asset = "",
						start = 101.22,
						length = 2.0,
					},
				},
			},
		},
		{
			name = "Daniel",
			lines = {
				adieu = {
					{
						file = "marchand/daniel__adieu__take_care_out_there.mp3",
						text = "Take care out there.",
						asset = "",
						start = 100.61,
						length = 1.44,
					},
				},
				marchand = {
					{
						file = "marchand/daniel__marchand__a_fair_price_i_promise.mp3",
						text = "A fair price, I promise.",
						asset = "",
						start = 94.85,
						length = 2.16,
					},
					{
						file = "marchand/daniel__marchand__buy_two_i_ll_give_you_a_discount.mp3",
						text = "Buy two, I'll give you a discount.",
						asset = "",
						start = 105.44,
						length = 2.32,
					},
					{
						file = "marchand/daniel__marchand__coin_first_goods_after.mp3",
						text = "Coin first, goods after.",
						asset = "",
						start = 102.4,
						length = 2.4,
					},
					{
						file = "marchand/daniel__marchand__rare_finds_right_here.mp3",
						text = "Rare finds, right here!",
						asset = "",
						start = 108.11,
						length = 2.32,
					},
				},
				salut = {
					{
						file = "marchand/daniel__salut__fine_weather_today_isn_t_it.mp3",
						text = "Fine weather today, isn't it?",
						asset = "",
						start = 110.78,
						length = 2.08,
					},
					{
						file = "marchand/daniel__salut__greetings_adventurer.mp3",
						text = "Greetings, adventurer.",
						asset = "",
						start = 107.74,
						length = 1.68,
					},
					{
						file = "marchand/daniel__salut__hey_nice_to_see_you.mp3",
						text = "Hey! Nice to see you.",
						asset = "",
						start = 102.46,
						length = 1.92,
					},
				},
			},
		},
		{
			name = "Daniel marchand",
			lines = {
				marchand = {
					{
						file = "marchand/daniel__marchand__need_supplies_for_the_road.mp3",
						text = "Need supplies for the road?",
						asset = "",
						start = 97.36,
						length = 1.76,
					},
					{
						file = "marchand/daniel__marchand__take_a_look_at_my_wares_friend.mp3",
						text = "Take a look at my wares, friend.",
						asset = "",
						start = 105.15,
						length = 2.24,
					},
					{
						file = "marchand/daniel__marchand__welcome_browse_as_long_as_you_like.mp3",
						text = "Welcome! Browse as long as you like.",
						asset = "",
						start = 99.47,
						length = 2.64,
					},
				},
			},
		},
		{
			name = "JulienFR",
			lines = {
				adieu = {
					{
						file = "marchand/julienfr__adieu__au_revoir_my_friend.mp3",
						text = "Au revoir, my friend!",
						asset = "",
						start = 113.21,
						length = 1.68,
					},
				},
				marchand = {
					{
						file = "marchand/julienfr__marchand__a_fair_price_mon_ami.mp3",
						text = "A fair price, mon ami.",
						asset = "",
						start = 109.77,
						length = 1.92,
					},
					{
						file = "marchand/julienfr__marchand__come_come_look_at_this.mp3",
						text = "Come, come, look at this!",
						asset = "",
						start = 104.73,
						length = 2.24,
					},
					{
						file = "marchand/julienfr__marchand__magnifique_goods_just_for_you.mp3",
						text = "Magnifique goods, just for you.",
						asset = "",
						start = 107.32,
						length = 2.4,
					},
					{
						file = "marchand/julienfr__marchand__voil_only_the_best.mp3",
						text = "Voilà, only the best!",
						asset = "",
						start = 113.99,
						length = 2.24,
					},
				},
				salut = {
					{
						file = "marchand/julienfr__salut__ah_voil_a_visitor.mp3",
						text = "Ah, voilà! A visitor!",
						asset = "",
						start = 110.07,
						length = 2.48,
					},
					{
						file = "marchand/julienfr__salut__good_day_to_you_mon_ami.mp3",
						text = "Good day to you, mon ami.",
						asset = "",
						start = 120.34,
						length = 1.92,
					},
					{
						file = "marchand/julienfr__salut__oh_bonjour_how_are_you.mp3",
						text = "Oh, bonjour! How are you?",
						asset = "",
						start = 116.58,
						length = 2.24,
					},
				},
			},
		},
		{
			name = "JulienFR marchand",
			lines = {
				marchand = {
					{
						file = "marchand/julienfr__marchand__hello_want_to_see_what_i_have_in_stock.mp3",
						text = "Hello, want to see what I have in stock?",
						asset = "",
						start = 115.24,
						length = 2.24,
					},
					{
						file = "marchand/julienfr__marchand__looking_to_buy_something_today.mp3",
						text = "Looking to buy something today?",
						asset = "",
						start = 112.04,
						length = 1.6,
					},
					{
						file = "marchand/julienfr__marchand__take_a_look_at_my_wares_friend.mp3",
						text = "Take a look at my wares, friend.",
						asset = "",
						start = 117.83,
						length = 2.16,
					},
				},
			},
		},
	},
	vieil_homme = {
		{
			name = "Bestfield",
			lines = {
				adieu = {
					{
						file = "vieil_homme/bestfield__adieu__take_care_out_there.mp3",
						text = "Take care out there.",
						asset = "",
						start = 112.9,
						length = 1.28,
					},
				},
				salut = {
					{
						file = "vieil_homme/bestfield__salut__fine_weather_today_isn_t_it.mp3",
						text = "Fine weather today, isn't it?",
						asset = "",
						start = 124.64,
						length = 2.0,
					},
					{
						file = "vieil_homme/bestfield__salut__greetings_adventurer.mp3",
						text = "Greetings, adventurer.",
						asset = "",
						start = 121.6,
						length = 1.68,
					},
					{
						file = "vieil_homme/bestfield__salut__hey_nice_to_see_you.mp3",
						text = "Hey! Nice to see you.",
						asset = "",
						start = 117.04,
						length = 1.84,
					},
				},
			},
		},
		{
			name = "Bestfield - Mature",
			lines = {
				habitant = {
					{
						file = "vieil_homme/bestfield__habitant__have_you_heard_the_rumors.mp3",
						text = "Have you heard the rumors?",
						asset = "",
						start = 122.61,
						length = 1.68,
					},
					{
						file = "vieil_homme/bestfield__habitant__i_just_want_some_peace.mp3",
						text = "I just want some peace.",
						asset = "",
						start = 119.17,
						length = 2.08,
					},
					{
						file = "vieil_homme/bestfield__habitant__the_forest_is_dangerous_now.mp3",
						text = "The forest is dangerous now.",
						asset = "",
						start = 114.53,
						length = 2.16,
					},
				},
			},
		},
		{
			name = "Bill",
			lines = {
				adieu = {
					{
						file = "vieil_homme/bill__adieu__safe_travels_friend.mp3",
						text = "Safe travels, friend.",
						asset = "",
						start = 126.99,
						length = 1.6,
					},
				},
				habitant = {
					{
						file = "vieil_homme/bill__habitant__careful_on_the_road.mp3",
						text = "Careful on the road.",
						asset = "",
						start = 123.63,
						length = 1.6,
					},
					{
						file = "vieil_homme/bill__habitant__lovely_day_for_a_walk.mp3",
						text = "Lovely day for a walk.",
						asset = "",
						start = 119.23,
						length = 2.0,
					},
					{
						file = "vieil_homme/bill__habitant__monsters_are_getting_bolder.mp3",
						text = "Monsters are getting bolder.",
						asset = "",
						start = 128.94,
						length = 2.32,
					},
				},
				salut = {
					{
						file = "vieil_homme/bill__salut__good_day_to_you.mp3",
						text = "Good day to you.",
						asset = "",
						start = 125.58,
						length = 1.36,
					},
					{
						file = "vieil_homme/bill__salut__hello_there_traveler.mp3",
						text = "Hello there, traveler.",
						asset = "99293320646248",
					},
					{
						file = "vieil_homme/bill__salut__well_met_friend.mp3",
						text = "Well met, friend!",
						asset = "",
						start = 121.58,
						length = 1.6,
					},
				},
			},
		},
		{
			name = "Earl",
			lines = {
				adieu = {
					{
						file = "vieil_homme/earl__adieu__farewell_adventurer.mp3",
						text = "Farewell, adventurer.",
						asset = "",
						start = 131.61,
						length = 1.92,
					},
				},
				salut = {
					{
						file = "vieil_homme/earl__salut__hello_how_are_you_today.mp3",
						text = "Hello, how are you today?",
						asset = "",
						start = 136.55,
						length = 2.0,
					},
				},
			},
		},
		{
			name = "Earl habitant",
			lines = {
				habitant = {
					{
						file = "vieil_homme/earl__habitant__lovely_day_for_a_walk.mp3",
						text = "Lovely day for a walk.",
						asset = "",
						start = 127.29,
						length = 1.84,
					},
					{
						file = "vieil_homme/earl__habitant__nice_weather_we_re_having.mp3",
						text = "Nice weather we're having.",
						asset = "",
						start = 123.53,
						length = 1.68,
					},
					{
						file = "vieil_homme/earl__habitant__the_forest_is_dangerous_now.mp3",
						text = "The forest is dangerous now.",
						asset = "",
						start = 133.88,
						length = 2.32,
					},
				},
			},
		},
		{
			name = "Earl salut",
			lines = {
				salut = {
					{
						file = "vieil_homme/earl__salut__come_closer_don_t_be_shy.mp3",
						text = "Come closer, don't be shy.",
						asset = "",
						start = 129.48,
						length = 2.4,
					},
					{
						file = "vieil_homme/earl__salut__good_to_see_you_again.mp3",
						text = "Good to see you again.",
						asset = "",
						start = 125.56,
						length = 1.52,
					},
				},
			},
		},
		{
			name = "McGrodes",
			lines = {
				adieu = {
					{
						file = "vieil_homme/mcgrodes__adieu__see_you_soon.mp3",
						text = "See you soon!",
						asset = "",
						start = 132.23,
						length = 1.2,
					},
				},
				habitant = {
					{
						file = "vieil_homme/mcgrodes__habitant__have_you_heard_the_rumors.mp3",
						text = "Have you heard the rumors?",
						asset = "",
						start = 127.43,
						length = 1.6,
					},
					{
						file = "vieil_homme/mcgrodes__habitant__monsters_are_getting_bolder.mp3",
						text = "Monsters are getting bolder.",
						asset = "",
						start = 138.9,
						length = 2.16,
					},
					{
						file = "vieil_homme/mcgrodes__habitant__the_harvest_looks_good.mp3",
						text = "The harvest looks good.",
						asset = "",
						start = 133.78,
						length = 1.76,
					},
				},
				salut = {
					{
						file = "vieil_homme/mcgrodes__salut__ah_a_new_face.mp3",
						text = "Ah, a new face.",
						asset = "",
						start = 129.38,
						length = 1.92,
					},
					{
						file = "vieil_homme/mcgrodes__salut__oh_hello_how_are_you.mp3",
						text = "Oh, hello! How are you?",
						asset = "",
						start = 141.41,
						length = 2.16,
					},
					{
						file = "vieil_homme/mcgrodes__salut__welcome_welcome.mp3",
						text = "Welcome, welcome!",
						asset = "",
						start = 135.89,
						length = 1.84,
					},
				},
			},
		},
	},
	vieille_femme = {
		{
			name = "Dolly",
			lines = {
				adieu = {
					{
						file = "vieille_femme/dolly__adieu__see_you_soon.mp3",
						text = "See you soon!",
						asset = "",
						start = 131.65,
						length = 1.28,
					},
				},
				habitant = {
					{
						file = "vieille_femme/dolly__habitant__have_you_heard_the_rumors.mp3",
						text = "Have you heard the rumors?",
						asset = "",
						start = 143.92,
						length = 1.68,
					},
					{
						file = "vieille_femme/dolly__habitant__monsters_are_getting_bolder.mp3",
						text = "Monsters are getting bolder.",
						asset = "",
						start = 138.08,
						length = 2.16,
					},
					{
						file = "vieille_femme/dolly__habitant__the_harvest_looks_good.mp3",
						text = "The harvest looks good.",
						asset = "",
						start = 133.28,
						length = 1.68,
					},
				},
				salut = {
					{
						file = "vieille_femme/dolly__salut__ah_a_new_face.mp3",
						text = "Ah, a new face.",
						asset = "",
						start = 145.95,
						length = 2.0,
					},
					{
						file = "vieille_femme/dolly__salut__oh_hello_how_are_you.mp3",
						text = "Oh, hello! How are you?",
						asset = "",
						start = 140.59,
						length = 2.24,
					},
					{
						file = "vieille_femme/dolly__salut__welcome_welcome.mp3",
						text = "Welcome, welcome!",
						asset = "",
						start = 135.31,
						length = 2.08,
					},
				},
			},
		},
		{
			name = "IlonaDE",
			lines = {
				adieu = {
					{
						file = "vieille_femme/ilonade__adieu__farewell_adventurer.mp3",
						text = "Farewell, adventurer.",
						asset = "",
						start = 148.3,
						length = 1.92,
					},
				},
				habitant = {
					{
						file = "vieille_femme/ilonade__habitant__lovely_day_for_a_walk.mp3",
						text = "Lovely day for a walk.",
						asset = "",
						start = 143.18,
						length = 1.92,
					},
					{
						file = "vieille_femme/ilonade__habitant__nice_weather_we_re_having.mp3",
						text = "Nice weather we're having.",
						asset = "",
						start = 137.74,
						length = 1.68,
					},
					{
						file = "vieille_femme/ilonade__habitant__the_forest_is_dangerous_now.mp3",
						text = "The forest is dangerous now.",
						asset = "",
						start = 150.57,
						length = 2.4,
					},
				},
				salut = {
					{
						file = "vieille_femme/ilonade__salut__come_closer_don_t_be_shy.mp3",
						text = "Come closer, don't be shy.",
						asset = "",
						start = 145.45,
						length = 2.4,
					},
					{
						file = "vieille_femme/ilonade__salut__good_to_see_you_again.mp3",
						text = "Good to see you again.",
						asset = "",
						start = 139.77,
						length = 1.6,
					},
					{
						file = "vieille_femme/ilonade__salut__hello_how_are_you_today.mp3",
						text = "Hello, how are you today?",
						asset = "",
						start = 153.32,
						length = 2.0,
					},
				},
			},
		},
		{
			name = "Nan",
			lines = {
				adieu = {
					{
						file = "vieille_femme/nan__adieu__safe_travels_friend.mp3",
						text = "Safe travels, friend.",
						asset = "",
						start = 148.2,
						length = 1.6,
					},
				},
				habitant = {
					{
						file = "vieille_femme/nan__habitant__careful_on_the_road.mp3",
						text = "Careful on the road.",
						asset = "",
						start = 141.72,
						length = 1.52,
					},
					{
						file = "vieille_femme/nan__habitant__lovely_day_for_a_walk.mp3",
						text = "Lovely day for a walk.",
						asset = "",
						start = 155.67,
						length = 1.84,
					},
					{
						file = "vieille_femme/nan__habitant__monsters_are_getting_bolder.mp3",
						text = "Monsters are getting bolder.",
						asset = "",
						start = 150.15,
						length = 2.16,
					},
				},
				salut = {
					{
						file = "vieille_femme/nan__salut__good_day_to_you.mp3",
						text = "Good day to you.",
						asset = "",
						start = 143.59,
						length = 1.28,
					},
					{
						file = "vieille_femme/nan__salut__hello_there_traveler.mp3",
						text = "Hello there, traveler.",
						asset = "",
						start = 157.86,
						length = 1.52,
					},
					{
						file = "vieille_femme/nan__salut__well_met_friend.mp3",
						text = "Well met, friend!",
						asset = "",
						start = 152.66,
						length = 1.6,
					},
				},
			},
		},
		{
			name = "Sherry",
			lines = {
				adieu = {
					{
						file = "vieille_femme/sherry__adieu__take_care_out_there.mp3",
						text = "Take care out there.",
						asset = "",
						start = 145.22,
						length = 1.52,
					},
				},
				habitant = {
					{
						file = "vieille_femme/sherry__habitant__have_you_heard_the_rumors.mp3",
						text = "Have you heard the rumors?",
						asset = "",
						start = 159.73,
						length = 1.76,
					},
					{
						file = "vieille_femme/sherry__habitant__i_just_want_some_peace.mp3",
						text = "I just want some peace.",
						asset = "",
						start = 154.61,
						length = 2.08,
					},
					{
						file = "vieille_femme/sherry__habitant__the_forest_is_dangerous_now.mp3",
						text = "The forest is dangerous now.",
						asset = "",
						start = 147.09,
						length = 2.4,
					},
				},
				salut = {
					{
						file = "vieille_femme/sherry__salut__fine_weather_today_isn_t_it.mp3",
						text = "Fine weather today, isn't it?",
						asset = "",
						start = 161.84,
						length = 2.08,
					},
					{
						file = "vieille_femme/sherry__salut__greetings_adventurer.mp3",
						text = "Greetings, adventurer.",
						asset = "",
						start = 157.04,
						length = 1.6,
					},
					{
						file = "vieille_femme/sherry__salut__hey_nice_to_see_you.mp3",
						text = "Hey! Nice to see you.",
						asset = "",
						start = 149.84,
						length = 1.92,
					},
				},
			},
		},
	},
}

return NpcVoices
