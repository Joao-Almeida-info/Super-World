"""Derrete o músculo esculpido do corpo: alisa a malha sem encolher, menos cabeça, mãos e pés."""
import sys, numpy as np, scipy.sparse as sp
D = sys.argv[1]
r = lambda n, t, w: np.fromfile(f"{D}/{n}.bin", t).reshape(-1, w)
v, f, u, u2 = r("v", "<f4", 3).astype(float), r("i", "<i4", 3), r("u", "<f4", 2), r("u2", "<f4", 2)
key, inv = np.unique(np.round(v, 5), axis=0, return_inverse=True); inv = inv.ravel(); n = len(key)
P = np.zeros((n, 3)); np.add.at(P, inv, v); c = np.bincount(inv, minlength=n); P /= c[:, None]
q = np.zeros((n, 4)); np.add.at(q, inv, np.c_[u, u2]); q /= c[:, None]     # x, y, z de repouso e cabeça
F = inv[f]
e = np.r_[F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]; e = np.r_[e, e[:, ::-1]]
W = sp.csr_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (n, n)); W.data[:] = 1
W = sp.diags(1 / np.maximum(np.asarray(W.sum(1)).ravel(), 1)) @ W
s = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
ax = np.abs(q[:, 0])
k = (1 - s(.60, .67, ax)) * s(.10, .17, q[:, 1]) * (q[:, 3] < .5) * (1 - s(1.50, 1.56, q[:, 1]))
Q = P.copy()
for i in range(90):
    Q += .55 * k[:, None] * (W @ Q - Q)
    Q -= .565 * k[:, None] * (W @ Q - Q)
def normals(X):
    g = np.cross(X[F[:, 1]] - X[F[:, 0]], X[F[:, 2]] - X[F[:, 0]]); N = np.zeros((n, 3))
    for j in range(3): np.add.at(N, F[:, j], g)
    return N / np.maximum(np.linalg.norm(N, axis=1), 1e-12)[:, None]
N = normals(Q)
if (N * (P - P.mean(0))).sum() < 0: N = -N
Q[inv].astype("<f4").tofile(f"{D}/nv.bin"); N[inv].astype("<f4").tofile(f"{D}/nn.bin")
print(n, "deslocou", np.linalg.norm(Q - P, axis=1).max())
