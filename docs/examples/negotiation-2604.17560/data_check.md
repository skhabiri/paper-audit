# Data check: The Multi-Block DC Function Class: Theory, Algorithms, and Applications (2604.17560), round 1

Scope note: `L2_reproduce.md` holds only C4/C5 anchors. Rules C1 and C2 judge quantities that the test will compute
(sympy expansions, flattening ranks, A/B from the authors' `relu_bdc_AB`), so there is no L2 data for them to be
applied to. I checked the names, counts and meaning against the TeX and the code. I did not open any judged quantity.
I did not run a permutation test: both rules are deterministic and compute their quantities from the code, so there
are no outcome values to permute. `work/run_l3.sh` and `work/data_check/` do not exist yet, and no torch or sympy
environment is installed in `work/` (only `uv.lock`), so nothing was loaded. I checked the logic by reading it.

## C1
- quantities: present as computable. The identity is at `paper/src/main.tex:402-404` (lines 401 and 405 are `\begin{align*}` and `\end{align*}`, so the 401-405 window the rule parses contains it). The theorem is at `tex:379-392`. The Lemma `lem:polar` at `tex:1704-1715` gives weights $(b_i/2-v_i)$, so the pairing $v\leftrightarrow b-v$ and the "zero direction vanishes" step are as the rule assumes. `sympy` is not a direct dependency of `work/pyproject.toml`; it appears in `uv.lock` only as a transitive dependency of torch (see D1.3).
- counts: 93 monomials = partitions of 1..10 into at most 4 parts (1+2+3+5+6+9+11+15+18+23 = 93, correct); `quick` 26 = 1+2+3+5+6+9, correct. 4 one-variable blocks: correct. For $b=(1,1,2,4)$ the theorem bounds are $2\cdot3\cdot5=30$ and $\lfloor 60/2\rfloor=30$. Since $b_1,b_2$ are odd, the pairing leaves no zero direction, and the first two weight entries are $\pm1$, so no two directions are collinear. The merged and unmerged counts coincide for this monomial, so "exactly 30 atoms" is a well-defined test. The identity's second factor has 7 directions up to sign (six of the form $(1,\pm k)$ and $(0,1)$), the first has 2. Reachability: HOLDS is reachable for every part. The "does not hold" and INCONCLUSIVE branches are reachable only through a coding error or a failed R-check, because the test is deterministic algebra. That is by design, not an impossibility.
- meaning: ok with two wording points (D1.1, D1.2). Counting "after pairing" is unmerged. Merging collinear atoms matters only for even $s$. It can lower the count (for example $\theta^4$ gives 2 unmerged and 1 merged), and both stay inside the theorem's bounds. The odd case is never collinear because the $t$ entry is $\pm1$.

## C2
- quantities: present. `ReluMLP` is at NN:230-247, with the plain forward at NN:241-247. `relu_bdc_AB` is at NN:292-328 and returns `(A, B, A-B)`. `bdc_ce_g_from_AB` and `bdc_ce_h_from_AB` are at NN:331-341. The toy net is `SMOKE_DIMS=(16,8,5,3)` (NN:158). The authors' saved check is at NN:286-287 (`7.451e-08`), produced by `sanity_check_bdc_decomposition` with `set_seed(0)` and `torch.randn(32,16)` (NN:362-381).
- counts: blocks are `model.linears`, one block per Linear layer (NN:259-262), so M1 has 3, M2 has 4 and M3 has 6, which is 13 in total. All three dims tuples are valid for `ReluMLP` (len ≥ 3). The nonnegativity of A and B is exact by construction, because Zp, Zm and the biases passed through `relu` are nonnegative and `torch.maximum(p, Zm_new)` is at least `Zm_new`. So the (i) check is well posed with no tolerance. All branches are reachable: HOLDS, DOES NOT HOLD (a counterexample would need a code or theorem defect), the numerical bands and the incomplete gate. My rough cost estimate (*inferred*, not measured) is that float64 with 256 inputs on M1's 3072×1024 first layer costs about 0.1-0.3 s per line, because every block's line re-runs the whole forward. The full 13×2000 float64 may then exceed 1 h, but the gate (500 lines per block) looks reachable inside the budget. The "float32 only after the gate" ordering does not prevent the gate verdict.
- meaning: ok. A−B equals the plain forward algebraically (Zp−Zm = relu(W(Zp−Zm)+b)). Convexity in block l holds with the other blocks fixed because Zp, Zm are then constants. C-neg is meaningful because the plain logits are bilinear in the middle blocks; the last block is affine, so the violation must come from the hidden blocks (the rule says "at least one violation per model", which is fine).

## L2 statements checked
The L2 notes on the code concern C4/C5 and do not touch C1/C2. The ones I could check cheaply:
- "`n_mc` is forced to 10 (NN:126, 176)" (brief note, same facts as L2): correct (`FIXED_N_MC = 10` at NN:126, `cfg.n_mc = FIXED_N_MC` at NN:176).
- "the reported value is the last iterate (NN:994)" (L2 note 2): correct (docstring at NN:994: "The final solution is always the last iterate").
- "authors used Python 3.14.4 (NN:7040)": correct (`"version": "3.14.4"`).
- "the authors' code has no FashionMNIST run and none of its paper settings (NN:121-127)": consistent with NN:120-127 (`REQUESTED_DATASETS = ["cifar10"]`, NN:127; epochs 50, SGD lr 1e-1 at bs 4096). A `fashionmnist` config exists (NN:131) but is not run: correct in substance.
- "the authors' commented-out cell 12 labels them `sparsities_*`" and the SDL statements: not checked (not relevant to C1/C2).
- No L2 statement was found wrong.

## Findings
- **D1.1** [advisory] C1 (c)/(e): "constructed count" is not defined as merged or unmerged. Smallest fix: state that the judged count is the unmerged count after the $v\leftrightarrow b-v$ pairing with the zero-weight direction removed, which equals $\lfloor\prod(b_i+1)/2\rfloor$ for even $s$ and $\prod(b_i+1)$ for odd $s$, and that the merged count is only reported. This changes no verdict for the worked monomial. Merged and unmerged agree there (30).
- **D1.2** [advisory] C1 (d), Acc-D: the rule says "θ₄⁴ → 1 by the theorem". For $b=(4)$ the theorem gives $1\le N\le\lfloor5/2\rfloor=2$, so 1 comes from the explicit one-atom form $\theta_4^4=(1\cdot\theta_4)^4$, not from the theorem. For $\theta_3^2$ the theorem gives exactly 1. Wording only: the Acc-D sum of 6 (and the verdict PARTLY HOLDS) is unchanged either way, since 7 or 6 both differ from 4.
- **D1.3** [advisory] C1 and C2 environment: `sympy` is only a transitive dependency in `uv.lock`; add it explicitly (`uv add sympy`) so the script does not rely on that. `work/nn_run.py:load_source` (NN loader) executes cells 0-9, which run `sanity_check_bdc_decomposition()` (NN:381) and import torchvision, and its two patches leave the placeholders `__AUDIT_DEVICE__` and `__AUDIT_RESULTS_DIR__` that the exec namespace must define (the L2 driver does). The rule's "no patch applied to these definitions" is true (the patches touch only `DEVICE` and `RESULTS_DIR`), but the C2 script must define those two names.
- **D1.4** [advisory] C2 C-ref: the text says "float64 `relu_bdc_AB` on a 3-layer toy net" and then "run in float32". It is contradictory. The rest of the sentence (error below 1e-5, float32, seed 0, 4 inputs after the weights) is clear, so float32 is the only reading consistent with the authors' number and no blocking change is needed. Please read "float64" there as "float32".
- **D1.5** [advisory] C2 time: float64 `full` probably does not finish all 2000 lines per block in 1 h together with C1 (*inferred*). The rule already handles this with interleaving and the 500-line gate, so no change is needed.

Data check: OK

Data check round: 1
Checked rule sha256: 6e1d30bcd9eb2bf193fcb102f93307d0d64bff08ccce9e74bee7725efa7f37e3
