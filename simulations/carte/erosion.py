"""Érosion fluviale du continent : crêtes, ravins et vallées ramifiées à la place d'un bruit partout semblable.

Principe (modèle « stream power », schéma implicite de Braun et Willett, 2013) : chaque case s'écoule vers sa voisine
la plus basse, une cuvette déborde par son col le plus bas, et une case se creuse d'autant plus qu'elle draine de pays.
À chaque passe, la grande forme (`cible`) est remise à son altitude : l'érosion sculpte la montagne, elle ne la rase pas.
Tout est vectorisé par niveaux d'écoulement (numpy seul), donc déterministe.
"""
import numpy as np
from scipy import ndimage as ndi
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import breadth_first_order, minimum_spanning_tree

VOISINS = [(1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)]


def flou(a, sigma, masque=None):
    """Flou gaussien ; avec un masque, la mer ne tire pas la côte vers le bas."""
    if masque is None:
        return ndi.gaussian_filter(a, sigma)
    m = masque.astype(float)
    return ndi.gaussian_filter(a * m, sigma) / np.maximum(ndi.gaussian_filter(m, sigma), 1e-6)


def receveurs(h, base, gout):
    """Indice de la case vers laquelle chaque case s'écoule, et distance en cases. Une base s'écoule en elle-même.
    `gout` : attrait fixe et inégal de chaque voisine, sans quoi l'eau court en lignes droites selon la grille."""
    n, p = h.shape
    ici = np.arange(n * p).reshape(n, p)
    pente, rec, pas = np.zeros((n, p)), ici.copy(), np.ones((n, p))
    for k, (di, dj) in enumerate(VOISINS):
        long_ = np.hypot(di, dj)
        s = np.s_[max(-di, 0):n - max(di, 0), max(-dj, 0):p - max(dj, 0)]
        t = np.s_[max(di, 0):n - max(-di, 0), max(dj, 0):p - max(-dj, 0)]
        chute = (h[s] - h[t]) / long_ * gout[k][s]
        mieux = chute > pente[s]
        pente[s] = np.where(mieux, chute, pente[s])
        rec[s] = np.where(mieux, ici[t], rec[s])
        pas[s] = np.where(mieux, long_, pas[s])
    rec, pas = rec.ravel(), pas.ravel()
    rec[base.ravel()] = np.flatnonzero(base.ravel())
    return rec, pas


def deborder(h, rec, base):
    """Relie chaque cuvette à sa voisine par le col le plus bas (arbre couvrant minimal, mer comprise)."""
    n, p = h.shape
    racine = rec.copy()
    while True:
        suivant = racine[racine]
        if np.array_equal(suivant, racine):
            break
        racine = suivant
    fond = np.flatnonzero((rec == np.arange(rec.size)) & ~base.ravel())
    if fond.size == 0:
        return rec
    bassin = np.zeros(rec.size, int)          # 0 : tout ce qui rejoint une base
    numero = np.zeros(rec.size, int)
    numero[fond] = np.arange(1, fond.size + 1)
    bassin = numero[racine]
    ici, plat = np.arange(n * p).reshape(n, p), h.ravel()
    a, b = [], []
    for s, t in ((np.s_[:-1, :], np.s_[1:, :]), (np.s_[:, :-1], np.s_[:, 1:]), (np.s_[:-1, :-1], np.s_[1:, 1:]), (np.s_[:-1, 1:], np.s_[1:, :-1])):
        u, v = ici[s].ravel(), ici[t].ravel()
        m = bassin[u] != bassin[v]
        a.append(u[m])
        b.append(v[m])
    a, b = np.concatenate(a), np.concatenate(b)
    col = np.maximum(plat[a], plat[b])
    lo, hi = np.minimum(bassin[a], bassin[b]), np.maximum(bassin[a], bassin[b])
    ordre = np.lexsort((col, hi, lo))
    garde = np.ones(ordre.size, bool)
    garde[1:] = (lo[ordre][1:] != lo[ordre][:-1]) | (hi[ordre][1:] != hi[ordre][:-1])
    k = ordre[garde]                          # le col le plus bas de chaque paire de bassins
    m = fond.size + 1
    poids = col[k] - col[k].min() + 1.0
    arbre = minimum_spanning_tree(coo_matrix((poids, (lo[k], hi[k])), shape=(m, m)).tocsr())
    _, pere = breadth_first_order(arbre + arbre.T, 0, directed=False)
    enfant = np.flatnonzero(pere >= 0)
    enfant = enfant[enfant > 0]
    cle = lo[k] * m + hi[k]
    paire = np.minimum(enfant, pere[enfant]) * m + np.maximum(enfant, pere[enfant])
    tri = np.argsort(cle)
    q = k[tri[np.searchsorted(cle[tri], paire)]]
    sortie = np.where(bassin[a[q]] == enfant, b[q], a[q])  # la case de l'autre côté du col
    rec = rec.copy()
    rec[fond[enfant - 1]] = sortie
    return rec


def niveaux(rec):
    """Cases rangées par nombre de pas jusqu'à leur base : liste d'indices, de la base vers l'amont."""
    loin = (rec != np.arange(rec.size)).astype(np.int32)
    saut = rec.copy()
    while True:
        ajout = loin[saut]
        if not ajout.any():
            break
        loin = loin + ajout
        saut = saut[saut]
    ordre = np.argsort(loin, kind="stable")
    bornes = np.flatnonzero(np.diff(loin[ordre])) + 1
    return np.split(ordre, bornes)


def eroder(h, cible, base, force, pente_max, poids, bas, haut, passes, rappel=0.18, sigma=7.0, diffusion=None, tortueux=0.12):
    """h, cible : studs ; base : cases dont l'altitude ne bouge pas ; force : creusement ; pente_max : studs par CASE ;
    poids : 0 = terrain d'origine gardé, 1 = libre ; bas, haut : enveloppe à respecter (routes, berges)."""
    depart, terre = h.copy(), ~base
    alea = np.random.default_rng(20261227)
    gout = np.exp(tortueux * ndi.gaussian_filter(alea.standard_normal((8, *h.shape)), (0, 1.6, 1.6)) / 0.176)
    for passe in range(passes):
        h = h + rappel * flou(cible - h, sigma) * terre
        h = np.where(base, depart, np.clip(h, bas, haut))
        rec, pas = receveurs(h, base, gout)
        rec = deborder(h, rec, base)
        etages = niveaux(rec)
        aire = np.ones(rec.size)
        for e in etages[:0:-1]:
            np.add.at(aire, rec[e], aire[e])
        f = force.ravel() * aire ** 0.45 / pas
        raide = pente_max.ravel() * pas
        y = h.ravel().copy()
        for e in etages[1:]:
            r = y[rec[e]]
            y[e] = np.where(y[e] > r, np.minimum((y[e] + f[e] * r) / (1 + f[e]), r + raide[e]), y[e])
        h = y.reshape(h.shape)
        if diffusion is not None:
            h = h + diffusion * (ndi.uniform_filter(h, 3) - h)
        h = np.where(base, depart, np.clip(depart + (h - depart) * poids, bas, haut))
    return h, aire.reshape(h.shape)
