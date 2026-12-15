"""Data check scratch (round 1): reachability of every branch of the C1-holdout rule (L3_rule.md Parts A and B).

Read-only. Prints only which branches were reached, never a verdict on real data.
Inputs: results/c1/c1_parsed.json (L2) for unit counts and, permuted with seed 0, as stand-in accuracies;
everything else synthetic. Run: python3 -I work/data_check/reach.py <paper dir>
"""
import json, math, random, statistics as st, sys

T = {5: 2.132, 4: 2.353}  # t_{0.95, n-1}, as in L3_rule.md:136-137


def part_a(h_l, h_s, flags_l, flags_s, checks_ok=True, complete=None):
    n = len(h_l) if complete is None else complete
    if n < 4 or not checks_ok:
        return "A1", None
    g = [a - b for a, b in zip(h_l, h_s)]
    wins = sum(x > 0 for x in g); losses = sum(x < 0 for x in g); ties = sum(x == 0 for x in g)
    if (n == 5 and ties >= 3) or (n == 4 and ties >= 2):
        return "A2", None
    G = st.mean(g)
    se_seed = st.stdev(g) / math.sqrt(n)
    m = len(flags_l[0])
    d = [st.mean(flags_l[s][i] - flags_s[s][i] for s in range(n)) * 100 for i in range(m)]
    se_img = st.stdev(d) / math.sqrt(m)
    se = math.sqrt(se_seed ** 2 + se_img ** 2)
    t = T[n]

    def decide(se_):
        lo, hi = G - t * se_, G + t * se_
        if lo > 0 and wins >= losses:
            return "A3", lo, hi
        if hi < 0 and losses >= wins:
            return "A4", lo, hi
        return "A5", lo, hi

    out, lo, hi = decide(se)
    strength = None
    if out in ("A3", "A4"):
        near = lo if out == "A3" else hi
        weak = abs(near) < 0.2 or decide(se_seed)[0] != out
        strength = "weak" if weak else "moderate"
    D = G - 0.99
    se_b = math.sqrt(se ** 2 + 0.24 ** 2)
    lo_b, hi_b = D - t * se_b, D + t * se_b
    if lo_b <= 0 <= hi_b:
        b = "B2"
    elif hi_b < 0:
        b = "B3"
    else:
        b = "B4"
    return out, (strength, b)


def flags_for(acc, m, rng):
    k = round(acc / 100 * m)
    f = [1] * k + [0] * (m - k)
    rng.shuffle(f)
    return f


def main(paper):
    runs = json.load(open(f"{paper}/results/c1/c1_parsed.json"))
    by_arm = {}
    for r in runs:
        by_arm.setdefault(("llqr" if r["refits"] > 0 else "sgdm"), []).append(r)
    print("units: runs", len(runs), {k: sorted(x["seed"] for x in v) for k, v in by_arm.items()})
    print("units: complete pairs (same seed in both arms):",
          len(set(x["seed"] for x in by_arm["llqr"]) & set(x["seed"] for x in by_arm["sgdm"])))

    reached = set()
    rng = random.Random(0)
    m = 5000
    # 1) L2 final accuracies, all 10 values permuted across arms and seeds (seed 0), as stand-ins.
    vals = [r["final_acc"] for r in runs]
    perm = vals[:]
    random.Random(0).shuffle(perm)
    for n in (5, 4):
        hl, hs = perm[:n], perm[5:5 + n]
        fl = [flags_for(a, m, rng) for a in hl]; fs = [flags_for(a, m, rng) for a in hs]
        hl = [sum(f) / m * 100 for f in fl]; hs = [sum(f) / m * 100 for f in fs]
        a, extra = part_a(hl, hs, fl, fs)
        reached.add(a); reached.update(x for x in (extra or ()) if x)
    # 2) synthetic: shift the LLQR arm by delta pp, base accuracy 77, seed noise 0.2 pp.
    for n in (5, 4):
        for delta in [-2.0, -1.0, -0.6, -0.3, 0.0, 0.3, 0.6, 0.8, 1.0, 1.5, 2.0, 2.5, 3.0]:
            for rep in range(3):
                hs = [77 + rng.gauss(0, 0.2) for _ in range(n)]
                hl = [x + delta + rng.gauss(0, 0.2) for x in hs]
                fl = [flags_for(a, m, rng) for a in hl]; fs = [flags_for(a, m, rng) for a in hs]
                hl = [sum(f) / m * 100 for f in fl]; hs = [sum(f) / m * 100 for f in fs]
                a, extra = part_a(hl, hs, fl, fs)
                reached.add(a); reached.update(x for x in (extra or ()) if x)
        # ties: identical flags in >= 3 of 5 (>= 2 of 4) pairs
        k = 3 if n == 5 else 2
        fs = [flags_for(77, m, rng) for _ in range(n)]
        fl = [f[:] if i < k else flags_for(78, m, rng) for i, f in enumerate(fs)]
        hl = [sum(f) / m * 100 for f in fl]; hs = [sum(f) / m * 100 for f in fs]
        reached.add(part_a(hl, hs, fl, fs)[0])
    # 3) A1: a failed check, and only 3 complete pairs
    reached.add(part_a([1], [1], [[1]], [[1]], checks_ok=False)[0])
    reached.add(part_a([1] * 3, [1] * 3, [[1]] * 3, [[1]] * 3, complete=3)[0])
    want = {"A1", "A2", "A3", "A4", "A5", "weak", "moderate", "B2", "B3", "B4"}
    print("branches reached:", sorted(reached & want))
    print("branches not reached:", sorted(want - reached))


if __name__ == "__main__":
    main(sys.argv[1])
