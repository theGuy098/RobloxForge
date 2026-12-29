--!strict
-- Maître et apprenti (PD §17.2, P34). Les seuils de niveau sont une proposition à valider.

local MentorData = {}

-- Deux apprentis au plus par maître (P34 ; même borne que le profil).
MentorData.maxApprentices = 2
-- Niveau de forge pour prendre un apprenti (« métier au rang élevé »).
MentorData.masterForgeLevel = 50
-- Écart de forge entre maître et apprenti.
MentorData.minLevelGap = 10
-- Un contrat proposé attend ce temps (secondes).
MentorData.offerSeconds = 60
-- Distance entre maître et apprenti pour signer et transmettre (studs).
MentorData.range = 24
-- Préfixes rangés dans profil.mentor.techniques : un feu de trempe, et la trace « ce maître m'a déjà transmis ».
MentorData.techniquePrefix = "feu_"
MentorData.taughtPrefix = "maitre_"

return MentorData
