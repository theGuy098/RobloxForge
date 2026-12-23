--!strict
-- « La Fêlure s'ouvre » (PD §19.1) : trois fois par semaine, des éclats tombent dans une région. Aucune
-- logique ici.

local RiftData = {}

RiftData.WEEK = 604800
RiftData.PER_WEEK = 3
RiftData.DURATION = 1800
-- La lueur dans le ciel annonce l'ouverture.
RiftData.SIGN_SECONDS = 1800
-- Heures laissées libres au début et à la fin de chaque tiers de semaine (évite deux ouvertures collées).
RiftData.MARGIN = 7200
RiftData.SHARDS = 24
-- Un éclat récolté se forge tant qu'il n'a pas refroidi.
RiftData.HOT_SECONDS = 600
RiftData.PER_PLAYER = 4
RiftData.MATERIAL = "eclat_de_felure"
RiftData.REACH = 14
-- Aucun éclat au Val d'Aube : la région du départ reste calme.
RiftData.CALM_REGIONS = { val_d_aube = true } :: { [string]: boolean }

return RiftData
