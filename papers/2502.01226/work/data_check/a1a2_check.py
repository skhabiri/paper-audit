# Round-2 data check: apply amendments A1 (exact 'Done' line) and A2 (numeric header compare) to L2 run files.
# Reads only file structure and header fields; no regret values.
import glob, os, re, sys
root = sys.argv[1]
n_out = n_done = n_hdr_ok = n_hdr = 0; bad = []
for out in sorted(glob.glob(f"{root}/subspace-ol-16-4-3-*/*.out")):
    n_out += 1
    lines = open(out).read().splitlines()
    if "Done" in lines: n_done += 1
    log = out[:-4] + ".log"
    if not os.path.exists(log): continue
    first = open(log).readline().removeprefix("Experiment Parameters: ").rstrip("\n")
    kv = dict(p.split("=", 1) for p in first.split(", "))
    alg = os.path.basename(out).split("-")[0]; s = int(os.path.basename(out).split("-")[1].split(".")[0])
    ok = (int(kv["Seed"]) == s and int(kv["NumArms"]) == 500 and float(kv["SigmaY"]) == 0.25
          and float(kv["LB"]) == 0 and float(kv["UB"]) == 20 and int(kv["Horizon"]) == 500
          and int(kv["TruePriorIndexArgument"]) == -1 and kv["Oracle"] == ("True" if alg == "ogpts" else "False"))
    n_hdr += 1; n_hdr_ok += ok
    if not ok: bad.append(out)
print(f"out files {n_out}; with exact 'Done' line {n_done}; headers checked {n_hdr}; A2-ok {n_hdr_ok}; bad {bad[:5]}")
