"""Reads out/*.json (libvmaf logs) and writes results.csv, results.md, rate_vs_vmaf.png."""
import csv
import json
import subprocess
from pathlib import Path

import matplotlib.pyplot as plt

OUT = Path("out")


def probe(mp4):
    cmd = ["ffprobe", "-v", "error", "-select_streams", "v:0",
           "-show_entries", "stream=codec_name,height:format=bit_rate", "-of", "json", str(mp4)]
    return json.loads(subprocess.run(cmd, capture_output=True, text=True, check=True).stdout)


rows = []
for log in sorted(OUT.glob("*.json")):
    mp4 = OUT / f"{log.stem}.mp4"
    m = json.loads(log.read_text())["pooled_metrics"]
    p = probe(mp4)
    rows.append({
        "file": log.stem,
        "codec": p["streams"][0]["codec_name"],
        "height": p["streams"][0]["height"],
        "kbps": round(int(p["format"]["bit_rate"]) / 1000),
        "size_mb": round(mp4.stat().st_size / 1e6, 2),
        "vmaf": round(m["vmaf"]["mean"], 2),
        "psnr_y": round(m["psnr_y"]["mean"], 2),
    })
assert rows, "Aucun log VMAF dans out/ : lance run.ps1 d'abord"
rows.sort(key=lambda r: (r["codec"], r["kbps"]))

with open("results.csv", "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=rows[0].keys())
    w.writeheader()
    w.writerows(rows)

with open("results.md", "w") as f:
    f.write("| File | Codec | Height | Real bitrate (kb/s) | Size (MB) | VMAF | PSNR-Y (dB) |\n")
    f.write("|---|---|---|---|---|---|---|\n")
    for r in rows:
        f.write("| {file} | {codec} | {height}p | {kbps} | {size_mb} | {vmaf} | {psnr_y} |\n".format(**r))

fig, ax = plt.subplots(figsize=(8, 5))
for codec in sorted({r["codec"] for r in rows}):
    pts = [r for r in rows if r["codec"] == codec]
    ax.plot([r["kbps"] for r in pts], [r["vmaf"] for r in pts], marker="o", label=codec.upper())
    for r in pts:
        ax.annotate(f'{r["height"]}p', (r["kbps"], r["vmaf"]), textcoords="offset points", xytext=(6, -12))
ax.set(xlabel="Bitrate (kb/s)", ylabel="VMAF (mean)", title="Rate vs VMAF - Big Buck Bunny, 20 s")
ax.grid(alpha=0.3)
ax.legend()
fig.tight_layout()
fig.savefig("rate_vs_vmaf.png", dpi=150)
print(open("results.md").read())
