# L0 read: Massively Parallel Exact Inference for Hawkes Processes (2604.01342)

## Paper
- Title: "Massively Parallel Exact Inference for Hawkes Processes"
- Authors: Ahmer Raza, Hudson Smith (Clemson University)
- Venue/date: the source loads `styles/neurips_2026` with options `[main, final]` (`main.tex:12`), i.e. the NeurIPS 2026 main-track camera-ready style. *Inferred:* NeurIPS 2026. arXiv 2604.01342 (April 2026 by the ID); snapshot fetched 2026-12-12 (`paper/SOURCE.txt`).
- arXiv ID: 2604.01342
- Code: https://github.com/ahmrr/HawkesTorch (footnote, §1 Introduction)

Note: page numbers are not given below. References are to sections, tables and figures, numbered in the order of the LaTeX source (`paper/src/main.tex`): Fig. 1 = scaling, Fig. 2 = ablation comparison, Table 1 = parameter recovery, Table 2 = MemeTracker, Table 3 = Chicago, Table 4 = correctness (App. D), Fig. 4/5 = App. C.

## Claims

### C1: Orders-of-magnitude speedup over other likelihood implementations
- **Claim (quoted):** "We demonstrate orders-of-magnitude speedups on simulated and real datasets" (Abstract); "the full implementation using the prefix scan is, by far, the most performance efficient, being orders of magnitude faster than the alternative implementations and scalable to arbitrary $N$ due to the constant memory usage." (§4.2, Fig. 2)
- **Compared against:** four implementations of the same likelihood, all apparently the authors' own (§4.2): (a) "naive baseline implementation, which scales quadratically ... directly computing the sum over previous events", (b) "sequential implementation uses the recurrence formulas (3), (12), and (13), and is tested on both the GPU and CPU. The CPU version is given 64 CPU cores, although there is no parallelization", (c) prefix scan with "PyTorch's default autograd gradients", (d) the full method with manual gradients. App. C adds the method on CPU and Blelloch vs Hillis-Steele scans (Figs. 4, 5). No external library (e.g. an existing Hawkes package) is a baseline.
- **Stated setup:** same synthetic data as §4.1: hub-and-spoke network, $\gamma=1.5$, one row of $\mathcal{A}$ = 0.1, hub $\mu=0.1$, $K=3$, $N=2^{10}$–$2^{26}$ (App. C: from $2^3$), $M=125$–$2000$. 1000 epochs, 24 h limit per run. GPU: "primarily on an Nvidia A100 80GB"; CPU: "64 cores of ... Intel Xeon Platinum 8580". float32, Adam, lr 0.1, $\lambda_1=0.01$, $h=0.05$ (§4 intro). Number of repeats/seeds per timing point not stated.
- **What would show it does not hold:** with the authors' code on an A100, time per epoch for (d) vs. the fastest other implementation at the largest $N$ each one finishes; a ratio below ~10× (i.e. not "orders of magnitude"), or a faster-than-stated sequential baseline (e.g. a compiled CPU loop) closing the gap to <10×, would count against it.
- **Flags:**
  - `weak_baseline`: the sequential baseline is the authors' own; "The CPU version is given 64 CPU cores, although there is no parallelization and thus negligible benefit" (§4.2), so the 64-core hardware is not used. "running on the GPU incurs significant overhead and suffers from weak single-core performance" (§4.2), so the GPU sequential baseline is a known bad setup. The language/compilation of the sequential loop is not stated (*inferred*: likely a Python-level loop in PyTorch, to be checked in L1).
  - `unequal_tuning`: App. C (Fig. 5): "Hillis-Steele outperforms it under autograd gradients", but the main text adopts Blelloch; whether the autograd baseline in Fig. 2 uses the faster Hillis-Steele scan is not stated.
  - `weak_statistics`: no seeds/repeats or error bars stated for Figs. 1, 2, 4, 5.
  - `hardware_dependence`: wall-clock comparison; "run primarily on an Nvidia A100" ("primarily" leaves which runs used other hardware unstated).
  - `selective_reporting`: "orders of magnitude" is not quantified in text; numbers are only in Fig. 2. *Inferred:* speedup ratios must be read off the figure or the logs.

### C2: Linear time scaling and constant memory to tens of millions of events and thousands of nodes
- **Claim (quoted):** "Our method reduces the computational complexity to approximately $O(N/P)$ ... and naturally yields a batching scheme to maintain constant memory usage" (Abstract); "the epoch time and memory grow linearly with the number of events ... Once batching begins, the memory usage peaks at 47.31 GiB ... each doubling of $N$ causes a consistent doubling in the average epoch time, which peaks at $246.67$ seconds." (§4.1, Fig. 1)
- **Compared against:** none (scaling study of the method alone).
- **Stated setup:** as C1 synthetic data; $N=2^{10}$ to $2^{26}$, $M=125$ to 2000 doubling, $K=3$; 1000 epochs, max 72 h wall time; batching "with batch size $2^{19}=524288$" (Fig. 1 caption). "the prefix scan internally pads shorter sequences to the next power of two" (§4.1). GPU A100 80GB.
- **What would show it does not hold:** at $M=2000$, $N=2^{26}$, the authors' code on an A100 with batch size $2^{19}$ needs much more than 47.31 GiB peak memory or much more than ~247 s/epoch; or epoch time at fixed $M$ grows clearly faster than 2× per doubling of $N$ in the batched region.
- **Flags:**
  - `hardware_dependence`: absolute epoch times (246.67 s) and the sublinear-to-linear crossover depend on the GPU ("scaling is sublinear due to vacant parallel cores on the GPU").
  - `selective_reporting`: only power-of-two $N$ are run, "since the prefix scan internally pads shorter sequences to the next power of two"; *inferred:* real lengths just above a power of two could cost up to ~2× more, which the scaling plot does not show.
  - `paper_code_mismatch` (possible): batch size is $2^{19}$ in Fig. 1 but "an initial batch size of $2^{18}$ events" for real data (§4 intro); to check which the code uses.
  - `weak_statistics`: single run per setting implied; no repeats stated.

### C3: Exactness: matches the sequential recurrence to float32 precision
- **Claim (quoted):** "it computes the exact likelihood without any additional assumptions or approximations" (Abstract); "across all sequence lengths, the maximum relative error compared to the sequential implementation is less than $10^{-5}$ for the intensity and less than $10^{-4}$ for the gradients. This indicates that our implementation is also exact in practice" (§4.4); App. D: "the maximum relative error in the intensities is $4.39\times10^{-7}$ and in the parameter gradients is $6.68\times10^{-5}$" (Table 4a).
- **Compared against:** the sequential recurrence (all $N$) and the naive $O(N^2)$ sum (only $N\le10^4$: "the naive implementation could not be run past $N=10^4$ due to memory constraints", App. D).
- **Stated setup:** $M=10$, $K=3$, 5 seeds, $N\in\{10^2,\dots,10^6\}$, 10 epochs of fitting, max relative error $\max_j |x_j-x^*_j|/(|x^*_j|+10^{-12})$ over indices, epochs and seeds (App. D). float32.
- **What would show it does not hold:** rerun App. D with the authors' code and compare against an independent float64 naive (or float64 sequential) reference; relative error in intensity >1e-5 or in gradients >1e-4, or log-likelihood error that keeps growing with $N$, at $N\ge10^5$.
- **Flags:**
  - `numerics`: the main-text summary omits the log-likelihood column, whose scan-vs-sequential error grows with $N$: $3.58\times10^{-7}$ at $10^2$ to $4.50\times10^{-3}$ at $10^6$ (Table 4a). float32 throughout ("We use single-precision floating-point arithmetic", §4). The gradient formulas use $(T-t_i)$ (Eqs. 11, 12, App. A), a difference of absolute times that grows with the sequence. The paper itself notes "the prefix scan reorders operations, which can introduce small numerical differences" (§4.4).
  - `numerics` (reference shares formula): the main reference, the sequential implementation, uses the same recurrences and the same manual gradient formulas (Eqs. 3, 12, 13; §4.2). The only independent reference (naive) stops at $N=10^4$, where the $\gamma$ gradient already differs by $1.41\times10^{-2}$ and the $\alpha$ gradient by $3.09\times10^{-3}$ for both scan and sequential vs naive (Tables 4b, 4c).
  - `weak_statistics`: 5 seeds, $M=10$ only; exactness at the headline scales ($M$ in the thousands, $N\sim10^7$) is not tested.
  - `selective_reporting`: the §4.4 sentence reports only intensity and gradients, not the log-likelihood column or the naive comparison.

### C4: About 10× faster than Lazy MHP on MemeTracker, and fits up to 3.2×10^7 events
- **Claim (quoted):** "Across the four shared subsets, our per-epoch runtimes are approximately an order of magnitude lower than the reported Lazy MHP timings. ... our approach successfully fits substantially larger subsets, up to approximately $3.2\times10^7$ events. To the best of our knowledge, this is the first time the standard multivariate Hawkes process, fit via exact maximum likelihood estimation, has been applied at this scale." (§4.5, Table 2)
- **Compared against:** Lazy MHP timings "obtained from [nickel_modeling_2021]"; "This is not a controlled hardware comparison between our method and Lazy MHP" (Table 2 caption). Lazy MHP "uses a low-rank parameterization and exploits sparsity in event sequences" (§4.5). Table 2: Bail Out 0.06 s vs 0.47 s; Miami Heat 0.21 vs 1.60; Amy Winehouse 0.34 vs 3.30; Arab Spring 0.46 vs 4.60. Largest subset: Prince William, 2,494 nodes, 32,687,780 events, 48.33 s/epoch.
- **Stated setup:** MemeTracker as curated by Gomez-Rodriguez et al.; ten subsets ($6.4\times10^4$ to $3.2\times10^7$ events), $K=1$, 1000 epochs (§4.5). Real-data batch size $2^{18}$, halved if needed (§4). How subsets were selected ("ten representative subsets") and preprocessing are not stated.
- **What would show it does not hold:** run Lazy MHP (its authors' code) and this method on the four shared subsets on the same machine; a per-epoch ratio well below 10× would contradict "an order of magnitude". Separately, failing to fit the Prince William subset with the authors' code on an 80 GB A100, or an epoch time far above 48.33 s, would contradict the scale claim.
- **Flags:**
  - `unequal_tuning`: "Lazy MHP results are obtained from [nickel_modeling_2021]", i.e. baseline numbers taken from another paper.
  - `hardware_dependence`: "This is not a controlled hardware comparison" (Table 2 caption); different hardware, and *inferred* possibly different model size/rank and epoch definition.
  - `selective_reporting`: "ten representative subsets", with no rule given for the choice; the speedup ratio is computed only on the four subsets Lazy MHP reported (ratios 7.8×, 7.6×, 9.7×, 10.0×, from Table 2; *inferred* arithmetic).
  - `weak_statistics`: single timing per subset, no repeats stated.

## Risk summary
- **`numerics` (C3, also C1/C2 credibility):** float32 log-likelihood error vs the sequential method grows ~10× per decade of $N$ (4.50e-3 at $N=10^6$, Table 4a) and is left out of the main-text summary; at $N\sim3\times10^7$ (C4) it could be larger. Exactness is checked mainly against a reference that uses the same formulas; the independent naive check stops at $N=10^4$ and already shows $\gamma$-gradient differences of 1.4e-2.
- **`weak_baseline` (C1):** all comparators are the authors' own implementations; the sequential recurrence runs without parallelism on a 64-core CPU, and its implementation language/compilation is unstated. A compiled sequential loop could close much of the gap.
- **`unequal_tuning` / `hardware_dependence` (C4):** the Lazy MHP comparison uses numbers copied from another paper on different hardware and a different model parameterization, which the caption itself admits.
- **`unequal_tuning` (C1):** App. C shows Hillis-Steele beats Blelloch under autograd, so the autograd baseline in Fig. 2 may not be its best configuration.
- **`weak_statistics` (C1, C2, C4):** no repeats or error bars on any timing result; C3 uses 5 seeds at $M=10$ only.
- **`selective_reporting` / `paper_code_mismatch` (C2):** power-of-two $N$ only (padding cost hidden); batch size $2^{19}$ (Fig. 1) vs $2^{18}$ (real data) needs checking against the code.
