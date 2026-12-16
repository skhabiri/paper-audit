"""Brief's L3 step rule: N = min(1000, floor(0.9 x K x W / t_seed)), rounded down to a multiple of 50,
t_seed = 21 x 500 x c_node + 2 x 500 x c_node, W = hours left on the instance - 0.25 h.
Usage: step_rule.py <smoke.json> <instance expires_at RFC3339>   (last line printed: "N K PATH")
"""
import datetime as dt, json, math, sys

s = json.load(open(sys.argv[1]))
exp = dt.datetime.fromisoformat(sys.argv[2].replace("Z", "+00:00"))
now = dt.datetime.now(dt.timezone.utc)
W_h = (exp - now).total_seconds() / 3600 - 0.25
c = s["c_node_for_step_rule_s"]; K = s["K"]
t_seed = 21 * 500 * c + 2 * 500 * c
N = min(1000, math.floor(0.9 * K * W_h * 3600 / t_seed))
N = (N // 50) * 50
loaded = s["cpu"][str(K)]["load_factor"] if s["path"] == "cpu" and str(K) in s["cpu"] else None
print(f"now {now:%FT%TZ}, expires {sys.argv[2]}, W = {W_h:.3f} h, c_node = {c*1000:.2f} ms, t_seed = {t_seed:.0f} s, K = {K}, path = {s['path']}")
print(f"N = min(1000, floor(0.9 x {K} x {W_h*3600:.0f} / {t_seed:.0f})) rounded to 50 = {N}")
if loaded:
    n_l = (min(1000, math.floor(0.9 * K * W_h * 3600 / (t_seed * loaded))) // 50) * 50
    print(f"for information only: with the (b) load factor {loaded:.2f} the same formula gives {n_l}; the wave is cut at expiry - 15 min and the analysed set is the complete prefix")
print(f"{N} {K} {s['path']}")
