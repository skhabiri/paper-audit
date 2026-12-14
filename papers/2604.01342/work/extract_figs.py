"""Read the plotted series out of the paper's vector figures (Fig. 1 and Fig. 2).

Method: every data series is a solid polyline (width >= 2) in the PDF. The y axis is
calibrated from the labelled major ticks (positions read from the PDF, labels read by eye
from the rendered figure); the x axis from the first point (N = 2^10) and the spacing of
consecutive points (one point per doubling of N). Checked against the red reference lines
(86.4 s, 80 GiB) and the dashed max lines (246.67 s, 47.31 GiB).
Usage: uv run python extract_figs.py <paper/src/figures> <out_dir>
"""
import csv, math, sys
import pymupdf as fitz

FIGS = {
    # file: list of (panel x-range, quantity, [(y_px, value), (y_px, value)])
    "ablation_performance_comparison.pdf": [
        ((0, 520), "epoch_time_s", [(356.7, 0.01), (61.0, 100.0)]),
        ((520, 1020), "peak_mem_gib", [(402.8, 0.1), (65.5, 100.0)]),
    ],
    "single_hub_and_spoke_performance_summary.pdf": [
        ((0, 520), "epoch_time_s", [(325.8, 0.01), (49.5, 100.0)]),
        ((520, 1020), "peak_mem_gib", [(325.4, 0.01), (78.1, 10.0)]),
    ],
}
NAMES = {
    "ablation_performance_comparison.pdf": {
        (0.282, 0.471, 0.816): "naive", (0.934, 0.521, 0.29): "sequential_cpu",
        (0.416, 0.801, 0.392): "sequential_gpu", (0.84, 0.373, 0.373): "scan_autograd",
        (0.0, 0.0, 0.0): "scan_manual"},
    "single_hub_and_spoke_performance_summary.pdf": {
        (0.282, 0.471, 0.816): "M125", (0.934, 0.521, 0.29): "M250",
        (0.416, 0.801, 0.392): "M500", (0.84, 0.373, 0.373): "M1000",
        (0.584, 0.424, 0.705): "M2000"},
}

def main(fig_dir, out_dir):
    for fname, panels in FIGS.items():
        page = fitz.open(f"{fig_dir}/{fname}")[0]
        rows = []
        for (x_lo, x_hi), qty, ((y1, v1), (y2, v2)) in panels:
            px_per_dec = (y1 - y2) / (math.log10(v2) - math.log10(v1))
            series = []
            for d in page.get_drawings():
                c = d.get("color")
                if c is None or (d.get("width") or 0) < 1.9 or d.get("dashes") not in (None, "[] 0"):
                    continue
                pts = []
                for it in d["items"]:
                    if it[0] == "l":
                        if not pts: pts.append(it[1])
                        pts.append(it[2])
                if len(pts) < 3 or not (x_lo <= pts[0].x < x_hi):
                    continue
                key = tuple(round(v, 3) for v in c)
                name = next((n for k, n in NAMES[fname].items() if max(abs(a - b) for a, b in zip(k, key)) < 0.01), None)
                if name: series.append((name, pts))
            x0 = min(p[0].x for _, p in series)
            dx = series[0][1][1].x - series[0][1][0].x
            for name, pts in series:
                for p in pts:
                    if abs((p.x - x0) / dx - round((p.x - x0) / dx)) > 0.05: continue  # skip the end-of-run cross markers
                    log2n = 10 + (p.x - x0) / dx
                    val = 10 ** (math.log10(v1) + (y1 - p.y) / px_per_dec)
                    rows.append((name, qty, round(log2n, 2), f"{val:.4g}"))
        out = f"{out_dir}/paper_{fname.replace('.pdf', '.csv')}"
        with open(out, "w", newline="") as f:
            w = csv.writer(f); w.writerow(["series", "quantity", "log2_N", "value"]); w.writerows(rows)
        print("wrote", out, len(rows), "points")

if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
