"""L3 C3 reference R64: our own float64 sequential recurrence for the multivariate exponential Hawkes
log-likelihood, its intensities and its gradients. Independent of the authors' code.

Model (the authors' convention, L2 gen.py): alpha[k, p, q] = source p -> destination q,
  lambda_q(t) = mu_q + sum_k gamma_k sum_{j before i} alpha[k, m_j, q] exp(-gamma_k (t - t_j)),
  logL = sum_i log lambda_{m_i}(t_i) - T sum_q mu_q - sum_j sum_k sum_q alpha[k, m_j, q] (1 - exp(-gamma_k (T - t_j))).
"Before" means a smaller index (j < i), also at an equal time: the recurrence's tie convention (L3 rule).

States, for event i, kernel k, source node p (Delta-t form, no absolute times):
  R[k,p] = sum_{j<i, m_j=p} exp(-gamma_k (t_i - t_j))
  D[k,p] = sum_{j<i, m_j=p} (t_i - t_j) exp(-gamma_k (t_i - t_j))      (= -dR/dgamma_k)
  with Rp = R_{i-1} + e_{m_{i-1}}, e = exp(-gamma_k (t_i - t_{i-1})):  R_i = e Rp,  D_i = e (D_{i-1} + dt Rp).
Gradients of logL (derived by hand):
  d/dmu_q      = sum_{i: m_i=q} 1/lambda_i - T
  d/dalpha[kpq]= sum_{i: m_i=q} gamma_k R_i[k,p]/lambda_i - sum_{j: m_j=p} (1 - exp(-gamma_k (T - t_j)))
  d/dgamma_k   = sum_i (1/lambda_i) sum_p alpha[k,p,m_i] (R_i[k,p] - gamma_k D_i[k,p])
                 - sum_j sum_q alpha[k,m_j,q] (T - t_j) exp(-gamma_k (T - t_j))
"""
import numpy as np
import numba


@numba.njit(cache=True)
def _core(t, m, mu, alpha, gamma, T):
    K, M, _ = alpha.shape
    N = t.shape[0]
    R = np.zeros((K, M))
    D = np.zeros((K, M))
    lam = np.empty(N)
    g_mu = np.zeros(M)
    g_alpha = np.zeros((K, M, M))
    g_gamma = np.zeros(K)
    logsum = 0.0
    for i in range(N):
        q = m[i]
        if i > 0:
            dt = t[i] - t[i - 1]
            pm = m[i - 1]
            for k in range(K):
                e = np.exp(-gamma[k] * dt)
                R[k, pm] += 1.0
                for p in range(M):
                    D[k, p] = e * (D[k, p] + dt * R[k, p])
                    R[k, p] = e * R[k, p]
        exc = 0.0
        for k in range(K):
            for p in range(M):
                exc += gamma[k] * alpha[k, p, q] * R[k, p]
        li = mu[q] + exc
        lam[i] = li
        logsum += np.log(li)
        inv = 1.0 / li
        g_mu[q] += inv
        for k in range(K):
            s = 0.0
            for p in range(M):
                g_alpha[k, p, q] += gamma[k] * R[k, p] * inv
                s += alpha[k, p, q] * (R[k, p] - gamma[k] * D[k, p])
            g_gamma[k] += s * inv
    # integral terms
    integ = 0.0
    for q in range(M):
        integ += mu[q] * T
        g_mu[q] -= T
    rowsum = np.zeros((K, M))
    for k in range(K):
        for p in range(M):
            for q in range(M):
                rowsum[k, p] += alpha[k, p, q]
    for j in range(N):
        p = m[j]
        u = T - t[j]
        for k in range(K):
            ex = np.exp(-gamma[k] * u)
            w = 1.0 - ex
            integ += rowsum[k, p] * w
            for q in range(M):
                g_alpha[k, p, q] -= w
            g_gamma[k] -= rowsum[k, p] * u * ex
    return lam, logsum - integ, g_mu, g_alpha, g_gamma


def sigmoid(x):
    return 1.0 / (1.0 + np.exp(-x))


def reference(t, m, mu, alpha, gamma, T, raw=None):
    """float64 inputs. Returns dict: lam [N], nll = -logL/N, and gradients of nll with respect to
    mu, alpha, gamma; with raw = (raw_mu, raw_alpha, raw_gamma) (softplus-inverse values), also
    the gradients with respect to the raw parameters (chain factor softplus' = sigmoid, float64)."""
    t = np.ascontiguousarray(t, np.float64)
    m = np.ascontiguousarray(m, np.int64)
    N = t.shape[0]
    lam, logL, gm, ga, gg = _core(t, m, np.asarray(mu, np.float64), np.asarray(alpha, np.float64),
                                  np.asarray(gamma, np.float64), float(T))
    out = {"lam": lam, "nll": -logL / N, "mu": -gm / N, "alpha": -ga / N, "gamma": -gg / N}
    if raw is not None:
        rm, ra, rg = (np.asarray(x, np.float64) for x in raw)
        out["raw_mu"] = out["mu"] * sigmoid(rm)
        out["raw_alpha"] = out["alpha"] * sigmoid(ra)
        out["raw_gamma"] = out["gamma"] * sigmoid(rg)
    return out


def naive_autograd64(t, m, mu, alpha, gamma, T):
    """Gate check: direct O(N^2) sum in float64 torch with autograd gradients (our code, same tie
    convention j < i by index). Returns the same dict keys as reference() without the raw ones."""
    import torch
    t = torch.tensor(t, dtype=torch.float64)
    m = torch.tensor(m, dtype=torch.long)
    mu = torch.tensor(mu, dtype=torch.float64, requires_grad=True)
    alpha = torch.tensor(alpha, dtype=torch.float64, requires_grad=True)
    gamma = torch.tensor(gamma, dtype=torch.float64, requires_grad=True)
    N = t.shape[0]
    before = torch.tril(torch.ones(N, N, dtype=torch.bool), diagonal=-1)  # [i, j]: j < i
    dt = (t[:, None] - t[None, :]).clamp(min=0)  # [N, N]
    a = alpha[:, m][:, :, m]  # [K, N(j: source m_j), N(i: dest m_i)]
    a = a.permute(0, 2, 1)  # [K, i, j]
    ker = gamma[:, None, None] * torch.exp(-gamma[:, None, None] * dt[None]) * before[None]
    lam = mu[m] + (a * ker).sum(dim=(0, 2))
    integ = T * mu.sum() + (alpha.sum(2)[:, m] * (1 - torch.exp(-gamma[:, None] * (T - t)[None]))).sum()
    nll = -(torch.log(lam).sum() - integ) / N
    nll.backward()
    return {"lam": lam.detach().numpy(), "nll": float(nll), "mu": mu.grad.numpy(),
            "alpha": alpha.grad.numpy(), "gamma": gamma.grad.numpy()}
