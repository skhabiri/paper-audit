"""Quick-mode arm/f identity check (L3_rule.md C4 "Pairing check").

Runs the authors' unchanged DiscretePriorGPBandit.main() with GPBlackbox wrapped so that, right after construction,
the sha256 of query_points and of f (float64 bytes, moved to CPU) is printed. Nothing else changes.
Usage (from work/code_cea169f): python ../hash_blackbox.py <DiscretePriorGPBandit.py arguments...>
Prints one line: HASH query_points=<sha> f=<sha> device=<device>
"""
import hashlib
import sys

sys.path.insert(0, ".")
import DiscretePriorGPBandit as D  # noqa: E402

_Orig = D.GPBlackbox


class HashedBlackbox(_Orig):
    def __init__(self, *a, **k):
        super().__init__(*a, **k)
        q = self.query_points.detach().cpu().contiguous().numpy().tobytes()
        f = self.f.detach().cpu().contiguous().numpy().tobytes()
        print(f"HASH query_points={hashlib.sha256(q).hexdigest()} f={hashlib.sha256(f).hexdigest()} "
              f"device={self.query_points.device}", flush=True)


D.GPBlackbox = HashedBlackbox
sys.argv = ["DiscretePriorGPBandit.py"] + sys.argv[1:]
D.main()
