# L2 reproduce: Layerwise LQR for Geometry-Aware Optimization of Deep Networks (2605.04230)

Run: `L2_reproduce, unattended, fresh, 2026-12-15T13:45:06Z` (`logs/env_20261215T134506Z_L2_reproduce.txt`). Scope: the
brief's only `[x]` claim, **C1** (Table 1, CIFAR-100 / SGDM / Top-1 Acc.). Every number below is newly computed in this
run; no earlier result was reused (see Notes).

## Setup
- **Hardware:** one Lor GPU instance `284747eb-48c8-44bc-bb98-a08715b403b3` (`pa-2605-l2b`), cluster asia-south-1
  (`gke-asia-south1-h100`), preemptible, **8x NVIDIA H100 80GB HBM3**, driver 580.196.07 (nvidia-smi reports CUDA 13.0),
  Intel Xeon Platinum 8481C, 208 cores, 1.8 TB RAM, Linux 6.12.114+ (`logs/hardware_lor_20261215T142629Z.txt`). Image
  `ghcr.io/skhabiri/paper-audit@sha256:61f453cacdf28d4719c53109fa2a5a320a286b2e02bfc4d797f3f627af63a1e0` (v0.8). Egress:
  `www.cs.toronto.edu`, `cave.cs.toronto.edu`, `storage.googleapis.com` (`logs/lor_create_*` of 13:46Z). No preemption
  (`preemption_count: 0`). This Mac only orchestrated. Paper's GPU: NVIDIA L40S (Fig. 5 caption).
- **Environment:** uv project in `work/` (`work/pyproject.toml` sha256 `83f321b6…`, `work/uv.lock` sha256 `224b988d…`),
  synced with `uv sync --frozen` on the node: Python 3.11.18, jax/jaxlib 0.5.3 with `jax-cuda12-plugin` 0.5.3
  (nvidia-cuda-runtime-cu12 12.9.79, cudnn 9.29.0.40), flax 0.10.6, optax 0.2.6, numpy 2.3.4, tensorflow 2.20.0,
  tensorflow-datasets 4.9.9, aim 3.29.1, hydra-core 1.3.2 (`logs/hardware_lor_20261215T142629Z.txt`). The only change
  from the authors' `code/pyproject.toml` and `code/uv.lock` is `jax[cuda12-local]==0.5.3` → `jax[cuda12]==0.5.3`
  (pip CUDA wheels; the image has no system CUDA 12), which the brief allows. Python is pinned to 3.11
  (`work/.python-version`).
- **Code:** pinned commit `d2c62b344ff067fc0e4f6d10f389d1d7e0f6e246` (the brief: paper-era = pinned), shipped as a `git
  archive` in bundle `bundle/b.tgz` (sha256 `f537236795b3…819163`, the same on the node: `logs/bundle_sha_remote_l2b.txt`).
  I checked the staged copy against `git archive d2c62b3` with `diff -r`: identical. `code/` was not edited. The
  wrappers are `work/run.sh` (setup | quick | full), `work/parse_logs.py`, `work/summarize_c1.py`, `work/make_meta.py`
  and `work/sync_back.sh`.
- **Data:** CIFAR-100 through TFDS `cifar100/3.0.2` auto-download from `www.cs.toronto.edu` (redirects to
  `cave.cs.toronto.edu`). It printed train 50,000 and test 10,000 (`logs/setup_20261215T135156Z.log`). sha256:
  `cifar-100-binary.tar.gz` `58a81ae192c23a4be8b1804d68e518ed807d710a4eb253b1f2a199162a40d8ec`; train tfrecord
  `a5f65de7871b13f5d0f2a0445beeb17674f4acbab54af1e7f1f11291d6e79f9a`; test tfrecord
  `b9b81aa20d085bd8106309519524d6882cfa70dc4eb46258da39d33799c7412b` (same log).
- **Settings run** (the brief's C1 line, from `logs/c1_*` `CMD:` lines and the printed Hydra config):
  - LLQR: `experiment=resnet18-cifar100 sam_mode=null use_preconditioner=true block_structure=e-kfac divergence=ngd
    ema_decay=0.95 precond_steps=25 precond_lr=0.005 update_preconditioner_every=500 warm_start_precond=false
    weight_decay=1e-3 init_key=<s>`.
  - SGDM: `experiment=resnet18-cifar100 sam_mode=null use_preconditioner=false block_structure=diagonal
    weight_decay=1e-3 init_key=<s>`.
  - Both arms: 200 epochs, `t_max` 200, and `init_key` 0-4.
  - Every log's printed config confirms `total_epochs: 200` and `t_max: 200`. LLQR logs also show `block_structure:
    e-kfac`, `warm_start_precond: false`, `precond_steps: 25`, `precond_lr: 0.005`, `update_preconditioner_every: 500`,
    `ema_decay: 0.95` and `weight_decay: 0.001`. Source: `results/c1/c1_parsed.json`, `config_check`.
- **Cost:** this instance cost $19.30 (9.65 GPU-h; Lor usage in `logs/lor_usage_*.txt`). The first attempt of this
  level, instance `9f8f8c56…`, cost $2.93 (blocked on data; see Notes). Paper total: **$22.23**, against the brief's
  $55 cap. The instance was stopped right after the copy-back and is `COMPUTE_RUN_STATE_CANCELLED`.

## Anchors
Paper values are from Table 1 (Sec. 6.2, tex 812-827). The paper's ± is a standard error (L0) over five seeds (Fig. 5
caption, *inferred* to be the same runs). Our ± is the SE over 5 seeds (`init_key` 0-4). "Final" is the last
evaluation, at step 78,000. All rows are new in this run.

| Claim | Setting | Paper | Ours | Source file | Match? |
|---|---|---|---|---|---|
| C1, LLQR arm | ResNet-18 / CIFAR-100, 200 ep, E-KFAC NGD, final eval, 5 seeds | 79.96 ± 0.10 | **79.79 ± 0.10** | `results/c1/c1_summary.json` (`llqr_final`) | Close: −0.17 pp, about 1.2 combined SE |
| C1, SGDM arm | same, SGDM (`use_preconditioner=false`, diagonal), final eval, 5 seeds | 78.97 ± 0.22 | **79.21 ± 0.11** | `results/c1/c1_summary.json` (`sgdm_final`) | Close: +0.24 pp, about 1.0 combined SE |
| C1, gain (LLQR − SGDM) | paired by `init_key`, final eval | +0.99 (from the two means) | **+0.58 ± 0.21** (paired; t = 2.8; 4/5 seeds > 0) | `results/c1/c1_summary.json` (`diff_final`, `paired_t_final`) | Partly: same sign and clearly above 0, but about 60% of the paper's size (difference 0.41 pp, about 1.3 combined SE) |
| C1, gain, best-epoch reading | paired, best of 39 evaluations per run | (not stated which) | +0.61 ± 0.19 (LLQR best 79.82 ± 0.08; SGDM best 79.21 ± 0.11) | `results/c1/c1_summary.json` (`diff_best`) | Same picture as final: best-vs-final changes LLQR by +0.03 pp only |
| C1-time (observation, not a claim in scope) | train time printed by `run.py`, runs alone on a GPU (LLQR s0-s4 on GPUs 0-4, SGDM s0 on GPU 5), H100 | ×1.32 (L40S) | ×1.18 (mean LLQR 1,493 s / SGDM s0 1,262 s); ×1.17 for the s0 pair | `results/c1/c1_summary.json` (`time_ratio_alone`) | Not compared: different GPU, node shared by 10 runs |

Per-seed final test accuracy (%) at step 78,000 (`results/c1/c1_summary.json` `per_seed`; logs
`logs/c1_{llqr,sgdm}_s<k>_20261215T143436Z.log`):

| init_key | LLQR final | SGDM final | LLQR − SGDM | LLQR best (step) | SGDM best (step) | SGDM GPU |
|---|---|---|---|---|---|---|
| 0 | 79.44 | 79.51 | −0.07 | 79.55 (76,000) | 79.51 (78,000) | 5, alone |
| 1 | 79.71 | 79.30 | +0.41 | 79.71 (78,000) | 79.30 (78,000) | 6, shared with s3 |
| 2 | 80.01 | 78.90 | +1.11 | 80.01 (78,000) | 78.90 (78,000) | 7, shared with s4 |
| 3 | 79.86 | 79.34 | +0.52 | 79.89 (74,000) | 79.34 (78,000) | 6, shared with s1 |
| 4 | 79.95 | 79.00 | +0.95 | 79.95 (78,000) | 79.00 (78,000) | 7, shared with s2 |

**Summary:** with the authors' code at the paper's stated config, both arms land within about one combined SE of
Table 1, and LLQR beats SGDM, but by **+0.58 ± 0.21 pp** rather than the paper's +0.99.

How strong this is:
- The direction holds at moderate strength: 4 of 5 seeds are positive, the paired t is 2.8, and the gap is about 2.8
  paired SEs. The brief's floor is "a gap smaller than about 2 paired SEs" cannot be shown, so this gap clears it,
  but not by much.
- The size of the paper's gain is not reproduced. Our arms differ from the paper's in opposite directions: LLQR 0.17
  lower, SGDM 0.24 higher. Each difference alone is within noise.
- With 5 init-only seeds, I cannot tell a true gain of 0.6 from one of 1.0.

## Notes
**The brief's can/cannot show lines for C1** (copied):
- *can show:* "whether the authors' code at the paper's stated config gives LLQR > SGDM at 200 epochs on CIFAR-100,
  with per-seed paired differences (final = step 78,000 and best over the 39 evaluations, both recorded); how close the
  means come to 79.96 / 78.97; the LLQR/SGDM wall-clock ratio on H100 (from the runs that had a GPU to themselves)."
- *cannot show:* "that the 5 seeds are the paper's (the seed list is not released; ours vary only init); a gap smaller
  than about 2 paired SEs (with 5 seeds, roughly ±0.3-0.5 pp at the paper's SE); the paper's x1.32 time ratio on L40S
  (different GPU, and 8 runs share one node's CPUs for tf.data); anything about best-vs-final selection beyond what the
  39-point curve shows."

**Changes the brief allows without asking, used here:**
1. `jax[cuda12]==0.5.3` instead of `jax[cuda12-local]` (Setup).
2. The smoke: both arms at `init_key=0`, `total_epochs=3 test_eval_freq=500 lr_scheduler.t_max=3`, first one at a time
   (phase A), then together in the full-wave layout (phase B).
   - Every smoke run passed, and the printed config showed the required values.
   - Peak RSS: LLQR 8.5 GB, SGDM 6.0 GB (`/usr/bin/time -v`). Ten processes need about 75 GB, far below 80% of 1.8 TB.
     The full wave's node memory peaked at about 89 GB used (`logs/monitor_full_20261215T143436Z.log`).
   - Sources: `results/smoke/smoke_parsed.json`, `logs/smoke{A,B}_*.log`.
3. The one-wave layout with two SGDM processes on GPUs 6 and 7 (`XLA_PYTHON_CLIENT_MEM_FRACTION=0.45`).
   - The brief's check is "each at most 1.4x slower than alone". I measured it over smoke steps 200→1000, after
     compilation, each window holding the same two evaluations. SGDM alone on GPU 5 took 43.0 s; the shared runs took
     54.7, 56.5, 52.9 and 55.8 s, so **1.23-1.31×**. That passes, with modest margin (log timestamps in
     `logs/smokeB_sgdm_*.log`).
   - The shorter 200-step windows are noisy (1.1-1.9×). The 200→400 window is slow in every run, alone runs too, which
     I read as warm-up (*inferred*).
   - In the full run, shared SGDM took 1,433-1,506 s of train time vs 1,262 s alone (1.14-1.19×,
     `results/c1/c1_parsed.json`).
4. Full wave vs 8 runs. Before the wave I projected T ≈ 0.45 h (LLQR alone) and S ≈ 0.67 h (shared SGDM). Then
   max(T, S) + 0.25 h ≈ 0.92 h, well under the ~2.15 h left on the instance, so all 10 runs went in one wave.
   - Actual: the wave ran 14:34:38Z → 15:00:11Z (node container clock, `logs/runsh_full_20261215T143436Z.log`), about
     25.5 min. That is faster than projected because evaluation and refit times were lower than the smoke suggested.
   - No `logs/host_clock.txt` exists. Mac-side times (status lines, instance creation) come from the Mac clock; run
     times come from the node clock.
5. `aim init` per run directory (`work/run.sh`). No run needed a retry: all 10 exited 0 on the first try.

**Deviations from the authors' setup:**
- **GPU:** H100, not L40S. This affects only timing.
- **Seeds:** `init_key` 0-4. The authors' seeds are unknown, and data order is fixed (seed 0) while augmentation is
  unseeded (L1), so seeds vary init only and run-to-run noise also comes from augmentation.
- **Shared GPUs:** four SGDM runs shared two GPUs. This should not change results numerically beyond
  nondeterminism (*inferred*). The one SGDM run that had a GPU alone (s0) scored highest of the SGDM runs (79.51), but
  one run cannot separate that from seed noise. I did not rerun anything to probe it (brief: no tuning, no reruns for
  better numbers).
- **Timing:** the time ratio ×1.18 comes from `run.py`'s own timer, which includes evaluation and Aim logging (L1:
  `run.py:895-901`). It compares five LLQR runs with one SGDM run, all alone on their GPUs, on a node whose CPUs were
  shared by 10 tf.data pipelines. GPU utilisation in the monitor was low (mostly under 35% on the single-run GPUs),
  which suggests an input-bound pipeline (*inferred*). It is an observation, not a test of the paper's ×1.32 (C1-time
  is out of scope).

**Refits and stability:**
- Every LLQR run did 157 refits (steps 0, 500, …, 78,000), taking 161-169 s in total per run.
- No `Train Loss: nan` lines in any run, and no collapse in the 39-point curves (`results/c1/c1_parsed.json`).
- The Aim repos with preconditioner stats are kept in `results/c1/runs_archive/runs.tgz` (sha256 `82c45b87…2931f2`, the
  same on both sides: `logs/runs_tgz_sha_remote.txt`).

**What failed in this level, with logs:**
1. The first unattended attempt (run of 13:10:29Z) blocked: the CIFAR-100 download redirects to `cave.cs.toronto.edu`,
   which was not on the egress list (`logs/setup_20261215T131826Z.log`, `logs/data_gcs_20261215T132301Z.log`,
   `logs/BLOCKED_20261215T134506Z.md`). Its instance `9f8f8c56…` cost $2.93 and produced no result. The human then
   added `cave.cs.toronto.edu` and raised the cap to $55 in the brief.
2. In this run, the first guard call was rejected by Lor before anything was created (`invalid_argument: Pass the tier
   as --tier, not inside resources`, in the first `logs/lor_create_*` of 13:46Z). The retry, without `tier` inside
   `--resources`, created the instance.
3. The CIFAR-100 download from Toronto ran at about 12 s/MiB and took about 34 min of instance time (13:52Z → 14:26Z,
   node clock, `logs/setup_20261215T135156Z.log`).

**Reuse:** none. `results/remote/` (empty, no `meta.json`, from the earlier attempt) was not used. The `work/` scripts
and the bundle from the earlier attempt were reused as code, after I read them and checked the bundle checksum and the
code copy; they produced no result there. New result folders: `results/smoke/` and `results/c1/`, each with a
`meta.json`.

**L3 rule:** `L3_rule.md` does not exist (the brief marks every L3 test `[ ]`), so no rule quantities apply. The
per-seed, per-evaluation curves are saved in `results/c1/c1_parsed.json` for any later rule.
