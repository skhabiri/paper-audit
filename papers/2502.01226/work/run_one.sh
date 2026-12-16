#!/usr/bin/env bash
# One (algorithm, |P|, seed) run of the authors' unchanged DiscretePriorGPBandit.py at cea169f,
# with the subspace flags of experiment_scripts/subspace.sh:36-45.
# Change vs subspace.sh: --log_dir uses subspace-ol-16-4-3-<P>/ (L1 fix 1; the plot scripts read this path),
# one algorithm per call, stdout/stderr saved to <log>.out, exit code to <log>.exit.
# Usage: run_one.sh <hp|or> <P> <seed> [output root, default experiment_output]
set -u
ALG=$1; P=$2; S=$3; ROOT=${4:-experiment_output}
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$HERE/code_cea169f"
DIR="$ROOT/subspace-ol-16-4-3-$P"
case "$ALG" in
  hp) NAME="HP-GP-TS"; FILE="hpgpts-$S"; EXTRA=(--algorithm hpts) ;;
  or) NAME="Oracle GP-TS"; FILE="ogpts-$S"; EXTRA=(--algorithm pets --delta 0.05 --oracle) ;;
  *) echo "unknown alg $ALG"; exit 2 ;;
esac
LOG="$DIR/$FILE.log"; OUT="$DIR/$FILE.out"
mkdir -p "$DIR"
# Skip a finished run: 500 data rows after the header and "Done" in stdout.
if [ -f "$LOG" ] && [ -f "$OUT" ] && grep -qx "Done" "$OUT"; then
  rows=$(awk 'f>=2{n++} /^Data:$/{f=1;next} f==1{f=2} END{print n+0}' "$LOG")
  if [ "$rows" = "500" ]; then echo "skip $LOG"; exit 0; fi
fi
export OMP_NUM_THREADS=1 MKL_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 TQDM_DISABLE=1
start=$(date -u +%s)
/usr/bin/time -l .venv_arm64/bin/python DiscretePriorGPBandit.py \
  --name "$NAME" "${EXTRA[@]}" --log_file "$FILE.log" \
  --seed "$S" --num_arms 500 --horizon 500 --sigma_y 0.25 --true_prior_index -1 --num_dims 16 \
  --spec "experiment_specfiles/subspace/overlapping/dim16_subdim4_overlaps3_P$P.yml" \
  --log_dir "$DIR/" > "$OUT" 2>&1
rc=$?
end=$(date -u +%s)
echo "exit=$rc wall_s=$((end-start)) start=$start end=$end" > "$DIR/$FILE.exit"
echo "$ALG P=$P seed=$S exit=$rc wall_s=$((end-start))"
exit $rc
