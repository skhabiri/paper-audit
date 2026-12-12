# Changes relative to the authors' code (`code/` is never edited)

## `nn_run.py` (wraps `code/Neural Network/BDC_final.ipynb`, cells 0-9 executed as written)
- `DEVICE` is set from `--device` (the authors' run printed `cpu`). Source patch, asserted to match once.
- `RESULTS_DIR` points to `papers/2604.17560/results/<run>/`. Source patch, asserted to match once.
- `display` (IPython) is replaced by `print`.
- Cell 10 (the 3-batch-size sweep driver) is replaced by a loop that calls the authors'
  `run_dataset_variant_sweep(cfg, method_grid, seeds=[s])` once per seed, at batch size 4096 only, and renames
  the combined CSVs per seed. Each seed's run calls `set_seed(seed)` and builds the init and loaders from the seed
  alone, so a per-seed call is equivalent to the authors' loop over seeds (*inferred* from cell 8; checked against
  the authors' seed-0 log lines).
- Cell 11 (debug run, disabled by the authors) is not run.
- `--paper-fashion`: FashionMNIST at the paper-text settings (tex:1635-1636): epochs 100, SGD lr 8e-2, inner lr 1e-2,
  rho 1e-3, 50 inner iterations, batch 4096. **None of these values is in the authors' code**; this is a
  reconstruction, not a reproduction.
- `--epochs`, `--no-clarke`: used only for the timing probe, never for the anchors.
- Data: torchvision downloads into `work/data/` (the authors' `./data`, relative to the working directory).

## `sdl_run.py` (wraps `code/SDL/SDL_final.ipynb`, cells 4 and 6 executed as written)
- `np.random.seed(seed)` set before cell 4. The authors set no seed, so their exact runs cannot be recreated.
- Cell 1's imports of kagglehub, cv2 and torch are not needed for the synthetic part and are skipped.
- Cells 9-12 (plots, commented-out `to_csv`) are replaced by the same statistics (mean, mean +/- 2*np.std ddof=0)
  written to CSV, with the rec-error columns named `rec_errors_*` (the authors' cell 12 mislabels them
  `sparsities_*`).
- `--max-iter`: quick test only.
- BSDS500 cells (13+) are not run (A3 skipped by the user).

## `l3_c4_sgd.py` (L3, C4; rule in `L3_test.md`)
- Loads cells 0-9 of the NN notebook with the same two L2 patches (`nn_run.load_source`); nothing else is patched.
- Its own SGD loop copies the authors' `full_sgd` branch of `train_method_one_run` (same `set_seed`, init,
  `make_loaders`, plain `torch.optim.SGD(lr)`), but leaves out the Clarke diagnostics and the per-epoch train-set
  evaluation (neither touches the SGD path). Only the step size changes.
- Tuning uses a 45k/5k train/validation split of the CIFAR10 training set (`torch.randperm`, seed 12345). The test
  set is never used for tuning.
- SBDC is not rerun: its numbers come from the L2 runs in `results/cifar10_bs4096_cpu/`.
