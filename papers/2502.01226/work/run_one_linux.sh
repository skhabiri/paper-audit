#!/usr/bin/env bash
# L3 copy of work/run_one.sh for the Lor x86 Linux node (L3_rule.md amendment A3).
# One (algorithm, |P|, seed) run of the authors' unchanged DiscretePriorGPBandit.py at cea169f, with the subspace
# flags of experiment_scripts/subspace.sh:36-45 (same flags as run_one.sh; --log_dir under <root>/subspace-ol-16-4-3-<P>/).
# Differences from run_one.sh, and only these (A3):
#   (i)   interpreter: $PY, default the node's uv environment work/code_cea169f/.venv_linux/bin/python
#   (ii)  resource report: GNU `/usr/bin/time -v` if present (checked with `/usr/bin/time -v true`), omitted otherwise;
#         wall time stays in the .exit file
#   (iii) A4: writes <alg>-<s>.device just before the run (CUDA_VISIBLE_DEVICES value or "unset", and
#         torch.cuda.is_available() printed by the run's interpreter in the same environment)
#         A5: a run that dies without a Python traceback with exit 137 is retried once; before the retry the first
#         attempt's .out/.exit/.log/.device are renamed to <name>.try1 (never overwritten)
#   plus a device argument (cpu: CUDA_VISIBLE_DEVICES= empty, the rule's CPU path; cuda: CUDA_VISIBLE_DEVICES=<gpu>)
#   and an optional HORIZON env (default 500; only the smoke's throughput runs (b) use 100, never analysed runs).
#   A run whose files exist without a finished result (wave stop or preemption, no .exit or exit 143) is a resume,
#   not a retry (data check D2.1): its partial files are moved to <name>.stop<k> and the resume is printed.
# Usage: run_one_linux.sh <hp|or> <P> <seed> <root> <cpu|cuda> [gpu index]
set -u
ALG=$1; P=$2; S=$3; ROOT=$4; DEV=$5; GPU=${6:-0}
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$HERE/code_cea169f"
PY=${PY:-$HERE/code_cea169f/.venv_linux/bin/python}
H=${HORIZON:-500}
DIR="$ROOT/subspace-ol-16-4-3-$P"
case "$ALG" in
  hp) NAME="HP-GP-TS"; FILE="hpgpts-$S"; EXTRA=(--algorithm hpts) ;;
  or) NAME="Oracle GP-TS"; FILE="ogpts-$S"; EXTRA=(--algorithm pets --delta 0.05 --oracle) ;;
  *) echo "unknown alg $ALG"; exit 2 ;;
esac
B="$DIR/$FILE"; LOG="$B.log"; OUT="$B.out"
mkdir -p "$DIR"
# Skip a finished run: 500 data rows (or $H) after the header and a line that is exactly "Done" in stdout.
if [ -f "$LOG" ] && [ -f "$OUT" ] && grep -qx "Done" "$OUT"; then
  rows=$(awk 'f>=2{n++} /^Data:$/{f=1;next} f==1{f=2} END{print n+0}' "$LOG")
  if [ "$rows" = "$H" ]; then echo "skip $LOG"; exit 0; fi
fi
# Resume (not a retry): partial files from a stopped wave.
if [ -f "$LOG" ] || [ -f "$OUT" ]; then
  k=1; while [ -e "$B.out.stop$k" ] || [ -e "$B.log.stop$k" ]; do k=$((k+1)); done
  for e in out exit log device; do [ -f "$B.$e" ] && mv "$B.$e" "$B.$e.stop$k"; done
  echo "resume $B (partial files -> .stop$k)"
fi
export OMP_NUM_THREADS=1 MKL_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 TQDM_DISABLE=1
if [ "$DEV" = cpu ]; then export CUDA_VISIBLE_DEVICES=; else export CUDA_VISIBLE_DEVICES=$GPU; fi
TIMEV=()
/usr/bin/time -v true > /dev/null 2>&1 && TIMEV=(/usr/bin/time -v)

attempt() {
  { echo "CUDA_VISIBLE_DEVICES=${CUDA_VISIBLE_DEVICES-unset}"
    echo "cuda_available=$("$PY" -c 'import torch; print(torch.cuda.is_available())' 2>&1 | tail -1)"; } > "$B.device"
  local start end
  start=$(date -u +%s)
  "${TIMEV[@]+"${TIMEV[@]}"}" "$PY" DiscretePriorGPBandit.py \
    --name "$NAME" "${EXTRA[@]}" --log_file "$FILE.log" \
    --seed "$S" --num_arms 500 --horizon "$H" --sigma_y 0.25 --true_prior_index -1 --num_dims 16 \
    --spec "experiment_specfiles/subspace/overlapping/dim16_subdim4_overlaps3_P$P.yml" \
    --log_dir "$DIR/" > "$OUT" 2>&1
  rc=$?
  end=$(date -u +%s)
  echo "exit=$rc wall_s=$((end-start)) start=$start end=$end" > "$B.exit"
}
attempt
if [ "$rc" = 137 ] && ! grep -q "Traceback (most recent call last)" "$OUT"; then
  echo "$ALG P=$P seed=$S killed (exit 137, no traceback): retry once (A5)"
  for e in out exit log device; do [ -f "$B.$e" ] && mv "$B.$e" "$B.$e.try1"; done
  attempt
fi
echo "$ALG P=$P seed=$S dev=$DEV exit=$rc $(cat "$B.exit")"
exit $rc
