# ABR ladder: H.264 vs AV1, scored with VMAF

Digital Media course, ÉSTIAM. Encodes a small bitrate ladder from a licensed sample and measures quality with VMAF and PSNR.

## Source

- **Big Buck Bunny** © Blender Foundation, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/), from [peach.blender.org](https://peach.blender.org/)
- File: `bbb_sunflower_1080p_30fps_normal.mp4`. The original stays untouched in `source/`. The tests run on a 20 s clip (60 s → 80 s) taken out by stream copy (`-c copy`, no re-encode).

`ffprobe` output (`probe.txt`):

```
codec_name=h264
profile=High
width=1920
height=1080
pix_fmt=yuv420p
r_frame_rate=30/1
bit_rate=2998715
duration=634.600000
bit_rate=3481058
```

## Encodes

| File | Codec | Resolution | Target bitrate |
|---|---|---|---|
| h264_1080p_6000k | libx264, preset medium | 1920×1080 | 6 Mb/s |
| h264_1080p_3000k | libx264, preset medium | 1920×1080 | 3 Mb/s |
| h264_720p_1500k | libx264, preset medium | 1280×720 | 1.5 Mb/s |
| h264_480p_800k | libx264, preset medium | 854×480 | 0.8 Mb/s |
| av1_1080p_2000k | libsvtav1, preset 8 | 1920×1080 | 2 Mb/s |

H.264 uses `-b:v X -maxrate X -bufsize 2X` (VBV capped at the target, as in a streaming ladder). AV1 uses plain VBR at `-b:v 2000k`, because SVT-AV1 refuses a maxrate equal to the target.

Example:

```
ffmpeg -i out/ref.mp4 -vf scale=-2:720 -c:v libx264 -preset medium -b:v 1500k -maxrate 1500k -bufsize 3000k -pix_fmt yuv420p out/h264_720p_1500k.mp4
```

## Scoring

Each file is scaled back up to 1080p (bicubic) and then compared with the reference using `libvmaf` (default model vmaf_v0.6.1, plus the `psnr` feature):

```
ffmpeg -i out/X.mp4 -i out/ref.mp4 -lavfi "[0:v]scale=1920:1080:flags=bicubic,setpts=PTS-STARTPTS[d];[1:v]setpts=PTS-STARTPTS[r];[d][r]libvmaf=feature=name=psnr:log_fmt=json:log_path=out/X.json" -f null -
```

## Results

| File | Codec | Height | Real bitrate (kb/s) | Size (MB) | VMAF | PSNR-Y (dB) |
|---|---|---|---|---|---|---|
| av1_1080p_2000k | av1 | 1080p | 1790 | 4.5 | 95.46 | 47.67 |
| h264_480p_800k | h264 | 480p | 807 | 2.02 | 85.94 | 40.66 |
| h264_720p_1500k | h264 | 720p | 1478 | 3.71 | 92.73 | 43.89 |
| h264_1080p_3000k | h264 | 1080p | 2867 | 7.19 | 97.13 | 49.79 |
| h264_1080p_6000k | h264 | 1080p | 5651 | 14.17 | 98.19 | 52.84 |  



![Rate vs VMAF](rate_vs_vmaf.png)

## Analysis

- **AV1 vs H.264 at 1080p**: AV1 at 1790 kb/s reaches VMAF 95.46, against 97.13 for H.264 at 2867 kb/s. AV1 uses 38 % less bitrate for a 1.7-point loss. Compared with the H.264 720p rung (1478 kb/s, VMAF 92.73), AV1 uses 21 % more bitrate and scores 2.7 points higher, at full 1080p resolution.
- **Top of the ladder**: going from 3 to 6 Mb/s in H.264 1080p doubles the bitrate (2867 → 5651 kb/s, 7.2 → 14.2 MB) for only +1.06 VMAF (97.13 → 98.19). Returns diminish fast above ~97.
- **Bottom of the ladder**: the 480p rung drops to VMAF 85.94, a 6.8-point step down from 720p, the biggest gap between two neighbouring rungs.
- **PSNR** ranks the five files in the same order as VMAF (40.66 → 52.84 dB).
- **Rate control**: the H.264 rungs land within 6 % of their targets, while AV1 undershoots by about 10 % (1790 kb/s for a 2000 kb/s target).
- **Limits**: one 20 s clip of animated content, one run per encode, AV1 in uncapped VBR with preset 8 (speed-oriented) vs H.264 in VBV-capped mode with preset medium. There is no H.264 1080p rung at 2 Mb/s, so AV1 and H.264 are never compared at the same bitrate and resolution.

## Reproduce

Requirements: ffmpeg with libx264, libsvtav1 and libvmaf (gyan.dev "full" build on Windows), plus Python 3.

```
pip install -r requirements.txt
powershell -ExecutionPolicy Bypass -File run.ps1
```

Put the source in `source/` first. Videos and logs go to `out/` (ignored by git).
