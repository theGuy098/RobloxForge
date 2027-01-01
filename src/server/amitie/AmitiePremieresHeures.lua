--!strict
-- Douze personnes de plus, celles que l'on croise pendant les premières heures : dix habitants du Val d'Aube et deux
-- de Hautépine. Mêmes champs et mêmes paliers que les huit premiers (AmitieData), aucune récompense nouvelle.
-- Drapeau `amisPremieresHeures` : AmitieData ne les ajoute que s'il est allumé. Côté serveur seulement.
-- Aucune confidence ne touche à l'histoire : pas de `after`.

local function line(fr: string, en: string)
	return { fr = fr, en = en }
end

return {
	-- Val d'Aube ------------------------------------------------------------------------------------------------
	val_daube_mahaut = {
		city = "val_daube",
		name = line("Boulangère Mahaut", "Mahaut the Baker"),
		loves = { "cereale_orge", "fruit_melon_des_rives" },
		dislikes = { "os" },
		moment = "shared_fire",
		scenes = {
			line(
				"Tiens, ta tête me revient. C'est celle de quelqu'un qui n'a pas déjeuné !",
				"There's that face again. That's the face of someone who skipped breakfast!"
			),
			line(
				"La fournée d'aujourd'hui s'appelle comme toi. Elle est un peu trop cuite, ne te vexe pas.",
				"Today's batch is named after you. It's a bit overdone, don't take it personally."
			),
			line(
				"Il y aura toujours un pain de côté pour toi. Ne le dis pas aux autres, ils en voudraient un.",
				"There'll always be a loaf put by for you. Don't tell the others, they'd want one."
			),
			line(
				"Je ris fort pour ne pas m'endormir debout. Avec toi, je peux bâiller.",
				"I laugh loud so I don't fall asleep standing up. With you, I can yawn."
			),
		},
	},
	val_daube_bastien = {
		city = "val_daube",
		name = line("Vieux Bastien", "Old Bastien"),
		loves = { "cereale_ble", "legume_poireau" },
		dislikes = { "plume" },
		moment = "shared_fire",
		scenes = {
			line(
				"Ninon t'a regardé sans crier. Tu peux rester.",
				"Ninon looked at you and didn't squawk. You may stay."
			),
			line(
				"Je t'ai sorti un tabouret. Il boite, comme moi.",
				"I've put out a stool for you. It limps, like me."
			),
			line(
				"Si je suis au lit, tu fermes le poulailler. Je ne confie ça à personne, alors applique-toi.",
				"If I'm laid up, you shut the hen house. I trust nobody with that, so do it properly."
			),
			line(
				"Je dis que je n'ai besoin de rien. J'ai besoin qu'on vienne, voilà.",
				"I say I need nothing. I need people to drop by, there."
			),
		},
	},
	val_daube_perrette = {
		city = "val_daube",
		name = line("Perrette", "Perrette"),
		loves = { "minerai_minerai_de_cuivre", "fleur_rose_sauvage" },
		dislikes = { "champignon" },
		moment = "monster",
		scenes = {
			line(
				"Toi, tu marches vite. Moi je cours, alors je gagne.",
				"You walk fast. I run, so I win."
			),
			line(
				"Tu veux voir mes clous ? Regarde avec les yeux, pas avec les doigts.",
				"Want to see my nails? Look with your eyes, not your fingers."
			),
			line(
				"Je te prête le numéro un, mon plus beau clou. Tu me le rends, hein.",
				"You can borrow number one, my best nail. You give it back, right."
			),
			line(
				"Les grands disent que j'invente. Toi, tu écoutes jusqu'au bout.",
				"Grown-ups say I make things up. You listen to the very end."
			),
		},
	},
	val_daube_rosamonde = {
		city = "val_daube",
		name = line("Aubergiste Rosamonde", "Innkeeper Rosamonde"),
		loves = { "champi_pleurote", "legume_navet" },
		dislikes = { "monstre" },
		moment = "shared_fire",
		scenes = {
			line(
				"Essuie tes pieds et assieds-toi. Ici, les nouveaux ont droit au bon bout du banc.",
				"Wipe your feet and sit down. Newcomers get the good end of the bench here."
			),
			line(
				"Je sais comment tu aimes ta soupe. Chaude et sans questions.",
				"I know how you like your soup. Hot and with no questions."
			),
			line(
				"La chaise près du feu, tu peux la prendre. Ne fais pas cette tête, c'est un grand honneur.",
				"The chair by the fire, you can have it. Don't pull that face, it's a great honour."
			),
			line(
				"Je la gardais pour quelqu'un qui devait revenir. Ça fait du bien de la voir occupée.",
				"I was saving it for someone who meant to come back. It's good to see it taken."
			),
		},
	},
	val_daube_orian = {
		city = "val_daube",
		name = line("Ménestrel Orian", "Minstrel Orian"),
		loves = { "bois_bois_de_erable_des_rives", "fruit_noix_des_rives" },
		dislikes = { "metal" },
		moment = "monster",
		scenes = {
			line(
				"Un nouveau visage ! Je cherche justement une rime.",
				"A new face! I was just looking for a rhyme."
			),
			line(
				"J'ai mis ta démarche en musique. C'est entraînant, un peu de travers.",
				"I've set your walk to music. It's catchy, slightly crooked."
			),
			line(
				"Cette chanson-là est à toi. Je ne la joue que quand tu es dans la salle.",
				"That song is yours. I only play it when you're in the room."
			),
			line(
				"Je devais rester une nuit. J'ai peur de repartir et que personne ne me réclame.",
				"I was meant to stay one night. I'm afraid I'll leave and nobody will ask for me."
			),
		},
	},
	val_daube_isaure = {
		city = "val_daube",
		name = line("Marchande Isaure", "Merchant Isaure"),
		loves = { "fibre_lin_brut", "gemme_amethyste_brute" },
		dislikes = { "viande" },
		moment = "monster",
		scenes = {
			line(
				"Toi, tu regardes avant de toucher. Mes abricots te disent merci.",
				"You look before you touch. My apricots thank you."
			),
			line(
				"Prends celle-ci, elle est un peu tapée mais très sucrée. Les belles, je les vends.",
				"Take this one, it's bruised but very sweet. The pretty ones are for selling."
			),
			line(
				"Surveille mon panier un instant. Je ne le laisse à personne, d'habitude.",
				"Watch my basket for a moment. I don't usually leave it with anyone."
			),
			line(
				"Je pèse tout à l'œil, sauf une chose. Les soucis de mon père, je n'ose plus les peser.",
				"I weigh everything by eye, except one thing. I don't dare weigh my father's worries anymore."
			),
		},
	},
	val_daube_anselme = {
		city = "val_daube",
		name = line("Herboriste Anselme", "Herbalist Anselme"),
		loves = { "herbe_achillee_des_rives", "herbe_millepertuis_des_rives" },
		dislikes = { "gemme" },
		moment = "monster",
		scenes = {
			line(
				"Ah, un patient, non ? Dommage, j'avais un nom latin tout neuf.",
				"Ah, a patient, no? Pity, I had a brand new Latin name."
			),
			line(
				"Sens cette feuille et dis-moi ce que c'est. Si tu te trompes, on dira que c'est du latin.",
				"Smell this leaf and tell me what it is. If you're wrong, we'll call it Latin."
			),
			line(
				"Je t'ai préparé un sachet pour les longues marches. Ça sent mauvais, donc ça marche.",
				"I've made you a pouch for long walks. It stinks, so it works."
			),
			line(
				"La moitié de mes noms savants, je les invente. Les soins, eux, je ne les invente jamais.",
				"I make up half my learned names. I never make up the cures."
			),
		},
	},
	val_daube_alderic = {
		city = "val_daube",
		name = line("Charpentier Aldéric", "Carpenter Aldéric"),
		loves = { "bois_bois_de_chene_des_rives", "bois_bois_de_frene_des_rives" },
		dislikes = { "fleur" },
		moment = "fine_work",
		scenes = {
			line(
				"Tends la main. Un empan et demi : bonne main pour tenir une poutre.",
				"Hold out your hand. A span and a half: a good hand for holding a beam."
			),
			line(
				"Tiens ce bout pendant que je coupe. Tu ne bouges pas, c'est rare.",
				"Hold this end while I cut. You don't wobble, that's rare."
			),
			line(
				"J'ai gravé un petit trait sur mon mètre, à ta taille. Comme ça, je sais quelle porte te faire.",
				"I've notched your height on my rule. That way I know what door to build you."
			),
			line(
				"Ma première charpente s'est écroulée. Depuis, je mesure deux fois et je dors mal.",
				"My first roof frame fell down. Since then I measure twice and sleep badly."
			),
		},
	},
	val_daube_sylvain = {
		city = "val_daube",
		name = line("Pêcheur Sylvain", "Fisherman Sylvain"),
		loves = { "poisson_truite", "poisson_carpe" },
		dislikes = { "os" },
		moment = "monster",
		scenes = {
			line("Chut. Voilà, maintenant bonjour.", "Hush. There, now good morning."),
			line(
				"Tu peux t'asseoir à côté. Tu te tais presque aussi bien que Basile.",
				"You can sit beside me. You keep quiet nearly as well as Basile."
			),
			line(
				"Voici mon coin, derrière les roseaux. Si tu en parles, je dirai que tu mens.",
				"This is my spot, behind the reeds. If you tell, I'll say you're lying."
			),
			line(
				"Certains soirs, je pêche sans hameçon. Je veux juste être dehors.",
				"Some evenings I fish with no hook. I just want to be out."
			),
		},
	},
	val_daube_armelle = {
		city = "val_daube",
		name = line("Veuve Armelle", "Widow Armelle"),
		loves = { "fleur_violette", "herbe_melisse_des_rives" },
		dislikes = { "monstre" },
		moment = "shared_fire",
		scenes = {
			line(
				"Prends une prune, mon petit. On se présentera après.",
				"Have a plum, little one. We'll do names after."
			),
			line(
				"Te revoilà. J'ai sorti le deuxième tabouret.",
				"You're back. I've brought out the second stool."
			),
			line(
				"Ce tablier rouge, il me l'avait offert. Je te raconte, mais reprends une prune.",
				"He gave me this red apron. I'll tell you, but have another plum."
			),
			line(
				"Le deuxième bol, le soir, c'est pour lui. Avec toi à table, il me pèse moins.",
				"The second bowl at night is for him. With you at the table, it weighs less."
			),
		},
	},
	-- Hautépine -------------------------------------------------------------------------------------------------
	hautepine_habitant = {
		city = "hautepine",
		name = line("Bûcheron Maëlis", "Maëlis the Woodcutter"),
		loves = { "champi_pleurote", "herbe_thym_de_la_sylve_grise" },
		dislikes = { "gemme" },
		moment = "monster",
		scenes = {
			line(
				"Attention à la branche. Bon, tu t'es baissé, tu apprends vite.",
				"Mind the branch. Good, you ducked, you learn fast."
			),
			line(
				"Je casse la croûte sur cette souche. Il y a de la place pour deux.",
				"I eat my bread on this stump. There's room for two."
			),
			line(
				"Écoute le manche quand tu frappes. S'il chante faux, arrête-toi.",
				"Listen to the handle when you strike. If it sings flat, stop."
			),
			line(
				"Le bois, je sais le fendre. Demander de l'aide, j'apprends encore.",
				"Splitting wood, I know. Asking for help, I'm still learning."
			),
		},
	},
	hautepine_donneur = {
		city = "hautepine",
		name = line("Chasseuse Rédan", "Rédan the Hunter"),
		loves = { "bois_bois_de_frene_de_la_sylve_grise", "herbe_bardane_de_la_sylve_grise" },
		dislikes = { "fleur" },
		moment = "monster",
		scenes = {
			line(
				"Tu fais du bruit en marchant. On va arranger ça.",
				"You're noisy when you walk. We'll fix that."
			),
			line(
				"Accroupis-toi ici. Le vent vient de face, personne ne nous sent.",
				"Crouch here. The wind's in our faces, nothing can smell us."
			),
			line(
				"Je t'ai taillé un appeau. N'en joue pas près de moi.",
				"I carved you a bird call. Don't blow it near me."
			),
			line(
				"On me prend pour une folle, à force de rester seule dehors. Avec toi, je parle moins aux arbres.",
				"People think I'm mad, out alone so long. With you around, I talk to the trees less."
			),
		},
	},
}
