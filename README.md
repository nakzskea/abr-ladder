# ABR ladder: H.264 vs AV1, scored with VMAF

Digital Media course, ÉSTIAM. Encodes a small bitrate ladder from a licensed sample and measures quality with VMAF and PSNR.

## Source

- **Big Buck Bunny** © Blender Foundation, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/), from [peach.blender.org](https://peach.blender.org/)
- File: `bbb_sunflower_1080p_30fps_normal.mp4`. The original stays untouched in `source/`. The tests run on a 20 s clip (60 s → 80 s) taken out by stream copy (`-c copy`, no re-encode).

`ffprobe` output (`probe.txt`):

```
TODO: paste probe.txt here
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

TODO: paste the contents of results.md here

![Rate vs VMAF](rate_vs_vmaf.png)

## Analysis

TODO: 3 to 5 lines (does AV1 at 2 Mb/s match H.264 at 3 or 6 Mb/s? Where does quality drop off? Is VMAF consistent with PSNR?)

## Reproduce

Requirements: ffmpeg with libx264, libsvtav1 and libvmaf (gyan.dev "full" build on Windows), plus Python 3.

```
pip install -r requirements.txt
powershell -ExecutionPolicy Bypass -File run.ps1
```

Put the source in `source/` first. Videos and logs go to `out/` (ignored by git).
