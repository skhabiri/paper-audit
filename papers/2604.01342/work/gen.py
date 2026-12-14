"""Exact simulation of multivariate exponential Hawkes processes by the cluster (branching)
representation. Our code, not the authors': their simulator (hawkes_base.py:117-177 at
ae72972) appends one event at a time with torch.cat and is O(N^2), impractical past ~1e5.

Kernel convention matches the authors' code: lambda_q(t) = mu_q + sum_k sum_{i: t_i < t}
alpha[k, m_i, q] * gamma_k * exp(-gamma_k (t - t_i)), so alpha[k, p, q] is the expected
number of direct children on node q of an event on node p through kernel k
(hawkes_base.py:577-610 at ae72972: alpha is indexed [k, source, destination]).

Times are simulated in float64 and returned in float64; callers cast to float32 (the
paper's precision) and record how many ties the cast creates.
"""
import numpy as np


def simulate_cluster(mu, alpha, gamma, T, rng):
    """mu [M], alpha [K, M, M], gamma [K]; returns (t float64 [N], m int64 [N]) sorted on [0, T]."""
    mu, alpha, gamma = np.asarray(mu, float), np.asarray(alpha, float), np.asarray(gamma, float)
    K, M, _ = alpha.shape
    counts = rng.poisson(mu * T)
    gen_t = rng.uniform(0, T, counts.sum())
    gen_m = np.repeat(np.arange(M), counts)
    all_t, all_m = [gen_t], [gen_m]
    while gen_t.size:
        child_t, child_m = [], []
        # alpha rows for each parent: [n, K, M]; sparse loop over nonzero (k, q) entries
        for k in range(K):
            for q in range(M):
                lam = alpha[k, gen_m, q]
                nz = lam > 0
                if not nz.any():
                    continue
                c = rng.poisson(lam[nz])
                if c.sum() == 0:
                    continue
                pt = np.repeat(gen_t[nz], c)
                ct = pt + rng.exponential(1.0 / gamma[k], pt.size)
                keep = ct <= T
                child_t.append(ct[keep])
                child_m.append(np.full(keep.sum(), q))
        gen_t = np.concatenate(child_t) if child_t else np.empty(0)
        gen_m = np.concatenate(child_m).astype(np.int64) if child_m else np.empty(0, np.int64)
        all_t.append(gen_t)
        all_m.append(gen_m)
    t = np.concatenate(all_t)
    m = np.concatenate(all_m).astype(np.int64)
    order = np.argsort(t, kind="stable")
    return t[order], m[order]


def simulate_n(mu, alpha, gamma, N, rng, rate_guess):
    """Simulate until at least N events exist, return the first N (a valid prefix of the process)."""
    T = 1.3 * N / rate_guess
    while True:
        t, m = simulate_cluster(mu, alpha, gamma, T, rng)
        if t.size >= N:
            return t[:N], m[:N]
        T *= 1.5 * N / max(t.size, 1)


def hub_and_spoke(M, N, seed, gamma=1.5, hub_mu=0.1, row=0.1):
    """Paper section 4.1 (main.tex:419): one row of the interaction matrix = 0.1, hub base rate 0.1,
    gamma = 1.5. Not stated and chosen here: spoke base rates 0, the hub row includes the hub's own
    entry, one kernel in the simulator.

    Spokes excite nothing, so the process is: hub = univariate Hawkes(mu=0.1, alpha=0.1) and each hub
    event sends Poisson(0.1) children to each spoke. Simulated directly in O(N)."""
    rng = np.random.default_rng(seed)
    branching_hub = row
    rate = hub_mu / (1 - branching_hub) * (1 + row * (M - 1))
    T = 1.3 * N / rate
    while True:
        # hub process: cluster simulation with one node
        ht, _ = simulate_cluster([hub_mu], [[[row]]], [gamma], T, rng)
        n_child = rng.poisson(row * (M - 1), ht.size)
        ct = np.repeat(ht, n_child) + rng.exponential(1.0 / gamma, n_child.sum())
        cm = rng.integers(1, M, n_child.sum())
        keep = ct <= T
        t = np.concatenate([ht, ct[keep]])
        m = np.concatenate([np.zeros(ht.size, np.int64), cm[keep]])
        if t.size >= N:
            order = np.argsort(t, kind="stable")[:N]
            return t[order], m[order]
        T *= 1.5 * N / max(t.size, 1)


def appd_params(seed, M=10, K=3):
    """App. D ground truth (not stated in the paper; chosen here): mu = 0.05 on every node,
    gamma = (0.2, 1.5, 8), alpha: each (p, q) pair nonzero with prob 0.3 (diagonal always),
    weights U(0.5, 1), split over the K kernels by a Dirichlet(1,1,1) draw, and scaled so the
    spectral radius of sum_k alpha_k is 0.6."""
    rng = np.random.default_rng(10_000 + seed)
    mask = (rng.uniform(size=(M, M)) < 0.3) | np.eye(M, dtype=bool)
    w = rng.uniform(0.5, 1.0, (M, M)) * mask
    w *= 0.6 / np.max(np.abs(np.linalg.eigvals(w)))
    split = rng.dirichlet(np.ones(K), size=(M, M))  # [M, M, K]
    alpha = np.transpose(w[..., None] * split, (2, 0, 1))  # [K, M, M]
    mu = np.full(M, 0.05)
    gamma = np.array([0.2, 1.5, 8.0])
    rate = mu.sum() / (1 - 0.6)  # rough: stationary rate <= sum(mu) / (1 - rho)
    return mu, alpha, gamma, rate
