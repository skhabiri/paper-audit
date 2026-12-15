# Brief: Layerwise LQR for Geometry-Aware Optimization of Deep Networks (2605.04230)
Status: draft by the agent, 2026-12-15; trimmed by the human to L2 only (Lor credit $68), 2026-12-15; L2 done (15:05Z, $22.27), L3 C1-holdout added by the human, 2026-12-15. Every value below is a default that runs as written.
Approve: ./audit.sh 2605.04230 --approve brief   (or run with --accept-defaults to take it unread)

Where the runs happen: on one Lor 8x H100 node per level (L2 done; L3 C1-holdout only), driven from this Mac. The Mac only orchestrates
(bundle, `lor compute instance ssh/cp`, parsing logs). Nothing trains on the Mac: the code is JAX 0.5.3 + TF
(`code/pyproject.toml`), which has no working Apple GPU (MPS/Metal) path for this code, and 200 epochs of ResNet-18 on
8 CPU cores would take days per run. A test too small to show a ~1 pp gap (fewer epochs, a subset) would be worse than
not running, so there is no local fallback; if Lor is unavailable the run blocks (see Known blockers).

All times are estimates (*inferred*), not measured. Basis: L1 "For L2" (0.7-1.5 GPU-h per 200-epoch SGDM run on an
L40S/H100-class GPU, LLQR x1.32 per Table 1), Table 1's x1.32, and 78,125 updates per run (50,000/128 x 200,
`utils.py:729-738`). The smoke step (below) measures steps/s on the node and decides the final scale.

Flags checked against the code (pinned d2c62b3; all Hydra overrides of `configs/default.yaml` or the preset):
- `experiment=resnet18-cifar100`: bs 128, lr 0.05, momentum 0.9, `polyak` SGD, 200 epochs, eval every 2000 steps, wd 5e-4
  (`configs/experiment/resnet18-cifar100.yaml:11-17`); cosine with `t_max: 200`, `eta_min: 0.0`
  (`configs/lr_scheduler/cosine_annealing.yaml:3-4`).
- `weight_decay=1e-3`: paper value (App. F.2); preset is 5e-4 (R18:15); applied via `optax.add_decayed_weights`
  (`run.py:375-376`).
- `block_structure=e-kfac` (default `diagonal`, default.yaml:56), `precond_steps=25` (default 50, :41), `precond_lr=0.005`
  (default 0.001, :43), `update_preconditioner_every=500` (default 1000, :37; refit when `step % 500 == 0`,
  `run.py:877`, so steps 0, 500, ..., 78,000), `warm_start_precond=false` (default true, :66), `divergence=ngd ema_decay=0.95`
  (default β 0.0, :69), `sam_mode=null` (:76), `damping` stays 0.0 (:68).
- `update_preconditioner_until` stays null → set to total_steps + 1 (`run.py:323-324`), and the test is `step < until`
  (`run.py:877`, exclusive), so no refit is skipped.
- `use_preconditioner=false` turns refits off (`run.py:877`) but U is still applied every step (`run.py:607, 936`, L1);
  the baseline uses `block_structure=diagonal` so the identity product is cheapest (L1 "For L2").
- `init_key=<s>` changes only the weight init (`run.py:361`); data order is fixed seed 0 (`utils.py:1036`), augmentation
  unseeded (L1). Seeds are therefore init-only.
- Evaluation: test split (`utils.py:971`) when `step % 2000 == 0 and step != 0` (`run.py:49`); training runs while
  `step < total_steps - 1` (`run.py:54`), total_steps = 78,126 (`utils.py:738`), so the last evaluation is step 78,000 and the
  last 125 updates are never evaluated (L1). Printed as `Step N | Test Accuracy: X%` (`run.py:858-859`) and
  `Training complete! Total Time Elapsed: T seconds` (`run.py:965`): the agent parses these from the logs.
- **Trap for the equal-time arm:** the cosine schedule has `cycle=True` by default (`utils.py:2219`): past `t_max` the LR
  rises again (`utils.py:2240-2245`). Changing `total_epochs` alone leaves `t_max: 200`. Every run with
  `total_epochs != 200` must also pass `lr_scheduler.t_max=<same value>`.
- Aim is always on (`run.py:21, 341`): pass `logging.aim_repo=<run dir>/aim`, one repo per run, outside `code/`.
- TF is hidden from the GPU (`run.py:11`), so one JAX process per GPU with `CUDA_VISIBLE_DEVICES=<i>` does not collide.
- `preempt_handling` stays false (default.yaml:72): it needs `SCRATCH`/`SLURM_JOBID` (`run.py:217-223`).

## Claims to reproduce (L2)
- [x] C1: "Overall, LLQR adds only a modest training-time overhead while yielding small but consistent final-performance gains" — Table 1, CIFAR-100 / SGDM / Top-1 Acc.: Base "$78.97{\pm}0.22$", E-KFAC NGD "$\mathbf{79.96}{\pm}0.10$" (Sec. 6.2, Table 1, tex 812-827) | setting: ResNet-18 / CIFAR-100, 200 epochs, paper config via L1's overrides: LLQR arm `experiment=resnet18-cifar100 sam_mode=null use_preconditioner=true block_structure=e-kfac divergence=ngd ema_decay=0.95 precond_steps=25 precond_lr=0.005 update_preconditioner_every=500 warm_start_precond=false weight_decay=1e-3 init_key=<s>`; SGDM arm `experiment=resnet18-cifar100 sam_mode=null use_preconditioner=false block_structure=diagonal weight_decay=1e-3 init_key=<s>` | scale: full (200 epochs, full 50k train, 10k test) | seeds: 5 (`init_key` 0-4) per arm, paired by init | code: pinned | est. time: smoke ~0.3 h; per run SGDM 0.7-1.5 h, LLQR 0.9-2.0 h; 10 runs on 8 GPUs in one wave: 6 GPUs run one job each, 2 GPUs run two jobs each (see Allowed) ≈ ≤2.5 h + 0.5 h setup ≈ 3 h worst case
      can show: whether the authors' code at the paper's stated config gives LLQR > SGDM at 200 epochs on CIFAR-100, with per-seed paired differences (final = step 78,000 and best over the 39 evaluations, both recorded); how close the means come to 79.96 / 78.97; the LLQR/SGDM wall-clock ratio on H100 (from the runs that had a GPU to themselves).
      cannot show: that the 5 seeds are the paper's (the seed list is not released; ours vary only init); a gap smaller than about 2 paired SEs (with 5 seeds, roughly ±0.3-0.5 pp at the paper's SE); the paper's x1.32 time ratio on L40S (different GPU, and 8 runs share one node's CPUs for tf.data); anything about best-vs-final selection beyond what the 39-point curve shows.
      # best match: this for scale, seeds and config (paper: 200 epochs, five seeds, Fig. 5 caption; App. F.2). The GPU differs: paper "NVIDIA L40S" (Fig. 5 caption). L40S only matters for the time ratio; see the GPU line.
- [ ] C1-time: "Time ... $\times 1.32$" for E-KFAC NGD vs SGDM (Table 1) | left out as a claim: timing on a different GPU (H100, not L40S), with 8 runs sharing one node's CPUs, and the code's timer includes evaluation and Aim stats (`run.py:895-901`). The agent still records the measured ratio from L2's logs as an observation, not a verdict.
      # best match: one SGDM and one LLQR run alone on one L40S (the paper's GPU), ~2-3.5 h; on Lor, edit `--cluster` in the Compute section to an L40S cluster if `lor compute clusters --table` lists one (whole node billed); otherwise RunPod L40S (~$0.9/h, about $3), which is interactive only: `./audit.sh 2605.04230 --level L2 --compute runpod --gpu "L40S"`.
- [ ] C2: "LLQR reaches $\mathbf{78.05\pm0.05}$ top-1 accuracy, compared to $77.42\pm0.12$ for the SGDM baseline" (Sec. 6.3, Table 3) | left out: needs ImageNet (ILSVRC2012, licence, ~150 GB manually staged TFDS dir, L1) and ~1,000+ GPU-h for 5 seeds x 2 arms of 100-epoch ResNet-50 (L1 "Estimated cost").
      # best match: paper setting, 5 seeds, A100 (App. F.3). Needs an ImageNet licence and staged data on the node, and ~125 node-h ≈ 125 x $16 ≈ $2,000 preemptible on Lor; choose it only interactively.
- [ ] C3: "LLQR+E-KFAC improves BLEU from $34.24\pm0.12$ to $\mathbf{34.51\pm0.05}$" (Sec. 6.5, Table 3) | left out: which split Table 3 reports (code computes valid BLEU only, `run.py:749`) and which preset produced it (constant vs annealed β; refit 1000 in the preset vs 250 in the paper) are unresolved (L1); the data prep script downloads the corpus and clones Moses and subword-nmt, which needs extra egress and a read first.
      # best match: 5 seeds x 2 arms at the paper's overrides (L1 "For L2", C3 command), ~30-80 GPU-h ≈ 1 node for 5-10 h ≈ $80-160 preemptible; select it, raise the wall clock to 12 h and the money cap by $160, and add `--egress-allow` for the IWSLT and GitHub hosts.
- [ ] C4: "adding LLQR reduces best validation perplexity from $29.71$ to $29.35$ with AdamW and from $29.61$ to $29.40$ with Muon" (Sec. 6.6, Table 5) | left out: the code is not released (no Muon, no BF16, no matching preset; L1 `code_elsewhere`).
      # best match: none until the authors release the GPT-3 Small/WikiText-103 code.
- [ ] C5: "LLQR consistently accelerates the onset of grokking" (Sec. 6.4, Fig. 2) | left out: the reported LLQR settings (K-FAC key, per-task EMA in [0.65, 0.8], inner LR 0.01) are not in the repo (L1); running it would mean guessing them.
      # best match: the authors' per-task settings, if released; then 5 tasks x 10 seeds x 2 arms of a small Transformer, a few node-hours.

## Claims to test (L3)
- [x] C1-holdout: selected by the human after L2 (L2 measured the test-set gain at +0.58 ± 0.21 pp, paired, `L2_reproduce.md`): the +0.99 pp gain of Table 1 | why it may not hold: `data_leakage` (CIFAR has no validation split, every LLQR knob was swept on test accuracy and the reported value is the best cell of every sweep, App. E Tables 6-8; L1 confirmed eval is on the test split, `utils.py:971`), `unequal_tuning` | test idea: train both arms of L2's paper config on `train[:45000]` and evaluate on the 5,000 held-out train images `train[45000:]` (never seen by the authors' selection) every 2000 steps, plus a final evaluation of the final weights on both the held-out set and the test set after the loop; compare the LLQR-minus-SGDM paired gap on the held-out set with the gap on the test set. No knob is re-selected. Needs a changed copy of `lqr_optimizer/_src/utils/utils.py` (split strings at :971) and `run.py` (final evaluation after the loop) in `work/code_holdout/`, with `work/code_holdout.diff` and a note; the agent checks the printed dataset size is 45,000 (351.5625 steps/epoch, 70,313 total steps) | scale: full 200 epochs on 45k, 5 seeds (`init_key` 0-4) x 2 arms = 10 runs | code: pinned (changed copy for the split only) | est. time: ~0.9 x the L2 run times, 0.6-1.8 h each
      can show: whether LLQR still beats SGDM, at the final epoch, on data the hyperparameter search never touched, and whether the gap shrinks relative to the test-set gap on the same models (a direct size of any selection effect).
      cannot show: a held-out gap precisely: on 5,000 images the paired gap carries roughly ±0.3-0.6 pp of evaluation noise on top of seed noise (*inferred*), so it can separate "about 1 pp" from "about 0", not 1.0 from 0.6; results at 50k train size (45k gives somewhat lower accuracy for both arms).
      # best match: this (L1's suggested held-out check); a larger hold-out (10k) would cut evaluation noise but trains on 40k. Change `train[:45000]` to `train[:40000]` in this line to choose it.
- [ ] C1-equal-time: left out by the human (budget; L2 only this time). Kept as a later test: same claim | why it may not hold: `unstated_cost`: Table 1 compares at equal epochs while LLQR costs "$\times 1.32$" wall-clock; no equal-time baseline exists (L0, L1) | test idea: SGDM arm of L2 with `total_epochs=264 lr_scheduler.t_max=264` (264 = 200 x 1.32, the paper's own ratio; `t_max` must change too, see the trap above), compared at its final evaluation with L2's 200-epoch LLQR runs at the same `init_key` | scale: full CIFAR-100, 5 seeds (`init_key` 0-4) | code: pinned | est. time: ~1.32 x SGDM ≈ 0.9-2.0 h each
      can show: whether LLQR's gain survives when SGDM gets the paper's stated extra wall-clock as extra epochs.
      cannot show: equal time on the paper's L40S, or with the ratio measured on our H100 node (the agent records the measured ratio from L2 next to the result); whether a retuned SGDM (lr, wd) would close the gap.
      # best match: also run SGDM at 200 x (ratio measured in L2) epochs if it differs from 1.32 by more than 0.1; adds 5 runs (~2 h, ~$32); choose it by adding "and at the measured ratio" here.
- [ ] C1-baseline-tuning: same claim | left out: `unequal_tuning` would need an SGDM sweep (lr x wd, 3 seeds each) comparable to LLQR's five swept knobs; at least 9 settings x 3 seeds x ~1.2 h ≈ 32 GPU-h ≈ 4-5 node-h, which does not fit next to the two tests above in the wall clock.
      # best match: lr {0.025, 0.05, 0.1} x wd {5e-4, 1e-3, 2e-3}, 3 seeds each, selected on the 45k/5k hold-out; about $80 on Lor preemptible and one more 8 h level run.
- [ ] C2, C3, C4, C5: left out for the reasons in the L2 section (no data, unresolved setup, or no code).

## Code
- pinned: d2c62b344ff067fc0e4f6d10f389d1d7e0f6e246 (2026-05-27)   paper-era: same as pinned (last pre-paper commit 402bca0, 2026-04-29, for reference)   paper date: 2026-05-05
- later commits that change a selected claim's code: none (57c9173 refactors the E-KFAC pullback without changing the formulas; fa9c43f is SAM-only; the rest are docs; L1 "Code version")

## Compute
- target: lor          # unattended options: local | ssh <host> | lor (colab, runpod, aws, azure, gcp: interactive only)
- machine: this Mac (Darwin arm64, 8 cores, 16 GB, Apple GPU) only orchestrates; runs go to one Lor 8x H100 80GB node, preemptible, the asia-south-1 cluster used in the 2026-12-15 smoke test (`compute/lor.md`; the agent reads its name from `lor compute clusters --table`), one instance per level: L2 `--hours 3` (done, two instances, $22.27), L3 `--hours 1.25`, image `ghcr.io/skhabiri/paper-audit:v0.8` by digest, `--egress-allow www.cs.toronto.edu --egress-allow cave.cs.toronto.edu --egress-allow storage.googleapis.com` (www redirects to cave; added by the human 2026-12-15 after the first attempt blocked) (CIFAR-100 via TFDS; PyPI for the JAX CUDA wheels is open by default)
- GPU: NVIDIA H100 80GB, 8 per node, one run per GPU   # best match: NVIDIA L40S (Fig. 5 caption, App. F.2), matters only for the time ratio; on Lor if a cluster lists L40S (change the cluster in the machine line), else RunPod L40S ~$0.9/h (interactive only)
- money cap (compute): $45       # paper total across levels (the guard sums the ledger): L2 spent $22.27; L3 1 node x $16/h x 1.25 h = $20 worst case; $42.27 + margin. Lor credit left ≈ $45.8 on 2026-12-15, so the cap is also the credit. L2's wave of 10 x 200-epoch runs took 26 min; L3 (45k train) is expected about the same, plus ~10 min setup and a ~5 min smoke: ≈ $12-15 expected. No replacement instance: a preemption blocks.
- agent cap (tokens): $0        # $0 = free: Claude plan only, no API billing; $<n> allows API spending up to n per level run
- wall clock: 4 h               # per level run; options: 1 | 4 | 8 | 12. L2 is one wave of ≤2.5 h plus ~0.5 h setup and smoke, inside the instance's 3 h; fewer epochs cannot show a final-epoch gap under a 200-epoch cosine schedule.

## Known blockers
- **Lor approval card.** Each instance needs the human's approval in the Lor app, even with `--accept-defaults`; the guard waits. If it is declined or not answered before the wall clock ends, the agent writes `BLOCKED.md` and stops.
- **Price or cluster differs.** The guard reads the live price; if 1 node x 3 h no longer fits the cap (price above $2.00/GPU-h preemptible plus committed spend), it exits 3 and the agent blocks. It does not shorten `--hours` to fit.
- **`lor` not signed in on the Mac** (`lor` missing or auth error): block; the human runs `lor login`.
- **Image digest.** If the agent cannot read the v0.8 digest (`docker buildx imagetools inspect`, `crane digest` or the GHCR registry API), it uses the tag `:v0.8` and records the digest the instance reports.
- **CIFAR-100 download** (TFDS from www.cs.toronto.edu, ~160 MB) blocked by egress: the agent may retry once with `--internet` on a new instance only if the guard allows it within the cap; else block.
- **JAX CUDA.** `jax[cuda12-local]` (`code/pyproject.toml:13`) needs system CUDA 12; the image may not have it. Covered under "Allowed" (switch to `jax[cuda12]`).
- **Preemption.** A preempted node loses the runs in progress. `run.sh` skips runs whose final log line `Training complete!` exists in `results/`, and the agent copies each finished run's log back as soon as it ends. The cap has no room for a replacement instance: after a preemption the agent writes `BLOCKED.md` with what finished and stops.
- **Silent refit failures.** NaN→1.0 in the inner solve (`preconditioner.py:1798, 1819`) can hide a diverged refit; the agent keeps the Aim preconditioner stats and reports any run whose test accuracy collapses, without rerunning it to get a better number.
- **Memory.** Host RAM: each process holds TF + the cached CIFAR set + JAX (~3-6 GB, *inferred*); 8 at once ≈ 25-50 GB, far below an H100 node's RAM, but the agent measures the first smoke run's peak RSS (`/usr/bin/time -v`) before starting 8 side by side. GPU: one process per GPU, JAX preallocates 75% of its own GPU only. The Mac runs nothing heavy.

## Allowed without asking
- Use `jax[cuda12]==0.5.3` (pip CUDA wheels) instead of `jax[cuda12-local]` in `work/pyproject.toml` when the image has no system CUDA 12; note it in the level file.
- Run the smoke first: both L2 arms at `init_key=0` with `total_epochs=3 test_eval_freq=500` (refits at steps 0, 500, 1000; evals at 500, 1000), one at a time, then together, to measure steps/s and peak memory and check the printed config shows `block_structure: e-kfac`, `warm_start_precond: false`, `precond_steps: 25`, `weight_decay: 0.001`.
- The 10 runs go in one wave: LLQR seeds 0-4 alone on GPUs 0-4, SGDM seed 0 alone on GPU 5, SGDM seeds 1 and 3 together on GPU 6, SGDM seeds 2 and 4 together on GPU 7 (two processes per GPU, `XLA_PYTHON_CLIENT_MEM_FRACTION=0.45` for every process on a shared GPU). Check this in the smoke: two SGDM processes on one GPU, each at most 1.4x slower than alone. Time ratios come only from runs that had a GPU to themselves.
- After the smoke, with T = projected time of one 200-epoch LLQR run alone and S = projected time of one shared SGDM run: run the full wave when max(T, S) + 0.25 h fits in the hours left on the instance. Otherwise drop seed 4 of both arms (8 runs, one per GPU) if T + 0.25 h fits; otherwise block.
- No replacement instance (the cap leaves no room): after a preemption or an instance failure, block.
- **L3 data, shipped from the Mac** (L2's node download from Toronto took 34 min of a paid node): download
  `https://www.cs.toronto.edu/~kriz/cifar-100-binary.tar.gz` (~161 MB) on this Mac, outside `code/`, check its sha256 is
  `58a81ae192c23a4be8b1804d68e518ed807d710a4eb253b1f2a199162a40d8ec` (L2's, `L2_reproduce.md` Data), and send it to the node
  with `lor compute instance cp`, checking the sha256 there too. Put it where TFDS finds it without downloading (its
  `downloads/` or `manual_dir`); confirm the printed sizes 45,000 / 5,000 / 10,000 before training. If TFDS still insists on
  downloading, let it (the egress hosts stay allowed) only if the 1.25 h still fits by the step rule below.
- **L3 layout and step rule:** the 10 held-out runs (5 seeds x 2 arms, changed copy `work/code_holdout/`) use L2's layout
  (LLQR alone on GPUs 0-4, SGDM s0 alone on GPU 5, SGDM s1+s3 on GPU 6, s2+s4 on GPU 7). Smoke: one LLQR and one SGDM held-out
  run for ~1,000 steps together, checking the dataset sizes and the final-evaluation code path (run it with `total_epochs=3`
  once so the after-loop evaluation prints). Then run the full wave when max(T, S) + 0.25 h fits in the hours left, with T, S
  projected from the smoke; otherwise drop seed 4 of both arms if that fits; otherwise block.
- Initialise an Aim repo (`aim init`) in the run directory if Aim refuses a missing one.
- Retry a run once that died without a Python error (exit 137, `Killed`, preemption); record it.

## Not allowed
- Editing this brief, L3_rule.md or anything outside papers/2605.04230/; paid compute beyond the money cap, or started other than through `compute/lor-guard.sh`; tuning the authors' method until it matches.
- Editing `code/`; changing any LLQR or SGDM hyperparameter beyond the values written above; picking best-epoch over final-epoch (both are recorded, the L3 rule decides which counts); dropping a finished seed from the summary; running C2-C5; raising the wall clock or `--hours` per instance.
