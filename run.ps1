# Usage : powershell -ExecutionPolicy Bypass -File run.ps1
$ErrorActionPreference = "Stop"
$src = "source\bbb_sunflower_1080p_30fps_normal.mp4"
if (-not (Test-Path $src)) { throw "Source manquante : $src" }
New-Item -ItemType Directory -Force out | Out-Null

# 1. Inspect the source
ffprobe -v error -select_streams v:0 `
  -show_entries stream=codec_name,profile,width,height,r_frame_rate,pix_fmt,bit_rate `
  -show_entries format=duration,bit_rate -of default=nw=1 $src | Out-File -Encoding utf8 probe.txt

# Reference clip: 20 s stream-copied, the original file stays untouched
ffmpeg -hide_banner -y -ss 60 -t 20 -i $src -an -c copy out\ref.mp4
if ($LASTEXITCODE) { throw "ref clip failed" }

# 2. Four H.264 rungs + 3. one AV1 file
$rungs = @(
  @{ name = "h264_1080p_6000k"; h = 1080; k = 6000; c = "libx264" },
  @{ name = "h264_1080p_3000k"; h = 1080; k = 3000; c = "libx264" },
  @{ name = "h264_720p_1500k";  h = 720;  k = 1500; c = "libx264" },
  @{ name = "h264_480p_800k";   h = 480;  k = 800;  c = "libx264" },
  @{ name = "av1_1080p_2000k";  h = 1080; k = 2000; c = "libsvtav1" }
)
foreach ($r in $rungs) {
  # SVT-AV1 rejects maxrate == target, so AV1 is plain VBR
  $codecArgs = if ($r.c -eq "libx264") { @("-preset", "medium", "-maxrate", "$($r.k)k", "-bufsize", "$($r.k * 2)k") } else { @("-preset", "8") }
  ffmpeg -hide_banner -y -i out\ref.mp4 -vf "scale=-2:$($r.h)" -c:v $r.c @codecArgs `
    -b:v "$($r.k)k" -pix_fmt yuv420p "out\$($r.name).mp4"
  if ($LASTEXITCODE) { throw "encode $($r.name) failed" }

  # 4. VMAF + PSNR vs the reference (distorted upscaled back to 1080p first)
  ffmpeg -hide_banner -y -i "out\$($r.name).mp4" -i out\ref.mp4 -lavfi `
    "[0:v]scale=1920:1080:flags=bicubic,setpts=PTS-STARTPTS[d];[1:v]setpts=PTS-STARTPTS[r];[d][r]libvmaf=feature=name=psnr:log_fmt=json:log_path=out/$($r.name).json" `
    -f null -
  if ($LASTEXITCODE) { throw "vmaf $($r.name) failed" }
}

# 5. Table + plot
py plot.py
