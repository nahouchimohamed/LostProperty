"""Encodes the trailer: build/trailer/raw.avi (from tools/record_trailer.gd) plus a low ambience bed
(game/assets/itch/threshold/AMB/AMB_02.wav, looped and faded) -> build/trailer/LostProperty_trailer.mp4
(H.264 + AAC, plays everywhere).  Run:  python -I tools/make_trailer.py
"""
import os, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "build", "trailer", "raw.avi")
AMB = os.path.join(ROOT, "game", "assets", "itch", "threshold", "AMB", "AMB_02.wav")
OUT = os.path.join(ROOT, "build", "trailer", "LostProperty_trailer.mp4")


def duration(path: str) -> float:
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path],
                         capture_output=True, text=True, check=True).stdout
    return float(out.strip())


def main() -> None:
    if not os.path.exists(RAW):
        sys.exit("record the trailer first (see tools/record_trailer.gd)")
    d = duration(RAW)
    fade_out = max(d - 3.0, 0.0)
    filt = (f"[1:a]volume=0.45,afade=t=in:d=2,afade=t=out:st={fade_out:.2f}:d=3[amb];"
            f"[0:a]volume=1.0[game];[game][amb]amix=inputs=2:duration=first:normalize=0,alimiter=limit=0.95[a]")
    cmd = ["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", RAW, "-stream_loop", "-1", "-i", AMB,
           "-filter_complex", filt, "-map", "0:v", "-map", "[a]", "-c:v", "libx264", "-preset", "slow", "-crf", "18",
           "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", "-t", f"{d:.2f}", OUT]
    subprocess.run(cmd, check=True)
    print(f"{OUT}  ({d:.1f} s, {os.path.getsize(OUT) / 1e6:.1f} MB)")


if __name__ == "__main__":
    main()
