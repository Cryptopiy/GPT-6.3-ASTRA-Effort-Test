"""Optional fixed-step, profile-isolated game capture for the source project.
Godot MovieWriter takes its initial size from Window Override, not necessarily
from --resolution. A temporary override is removed after the engine shuts down.
"""
import argparse
import json
import os
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CFG = ROOT / "override.cfg"
def encode(movie, target, duration, ffmpeg):
    if target.exists():
        raise FileExistsError(target)
    subprocess.run([
        ffmpeg, "-v", "error", "-nostdin", "-n", "-i", str(movie),
        "-map", "0:v:0", "-map", "0:a:0", "-vf",
        "scale=in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p",
        "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
        "-c:v", "libx264", "-threads", "2", "-preset", "fast", "-crf", "17",
        "-c:a", "aac", "-b:a", "192k", "-af",
        f"afade=t=in:d=0.25,afade=t=out:st={duration-1.12:.3f}:d=0.90",
        "-metadata", "title=LINEFALL • Долина ветров", "-movflags", "+faststart", str(target)
    ], check=True)

def confirm(movie, size, frames):
    if not shutil.which("ffprobe"):
        return
    report = json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-show_streams", "-of", "json", str(movie)
    ]))
    video = next(s for s in report["streams"] if s["codec_type"] == "video")
    sound = next(s for s in report["streams"] if s["codec_type"] == "audio")
    print(movie.name, video["width"], video["height"], video["nb_frames"], video["avg_frame_rate"], sound["codec_name"])
    if (video["width"], video["height"]) != size or int(video["nb_frames"]) != frames or video["avg_frame_rate"] != "30/1":
        raise RuntimeError("Check the engine's MovieWriter settings")
    if sound["channels"] != 2:
        raise RuntimeError("Expected stereo")

def capture(opts):
    size = (1280, 720) if opts.hd else (1920, 1080)
    w, h = size
    out = opts.out.resolve()
    out.parent.mkdir(parents=True, exist_ok=True)
    if out.suffix.lower() != ".avi":
        raise ValueError("Specify a new .avi file")
    frames = 75 if opts.title else 1215
    if not opts.encode_only:
        if out.exists():
            raise FileExistsError(out)
        if CFG.exists():
            raise FileExistsError(f"Close the editor. Existing settings left untouched at {CFG}")
        stamp = (f"[display]\nwindow/size/window_width_override={w}\n"
                 f"window/size/window_height_override={h}\n").encode("ascii")
        ext = ["from=0", "to=0"] if opts.title else []
        if opts.msaa:
            ext.append("--msaa")
        command = [
            opts.godot, "--path", str(ROOT), "--windowed", "--resolution", f"{w}x{h}",
            "--rendering-method", opts.method, "--disable-vsync", "--fixed-fps", "30",
            "--write-movie", str(out), "--quit-after", str(frames+60),
            "--script", "res://tools/checks/footage.gd", "--", "--slow-motion", *ext
        ]
        with CFG.open("xb") as f:
            f.write(stamp)
        try:
            subprocess.run(command, cwd=ROOT, check=True)
        finally:
            if CFG.is_file() and CFG.read_bytes() == stamp:
                CFG.unlink()
    confirm(out, size, frames)
    if opts.mp4:
        target = out.with_suffix(".mp4")
        encode(out, target, frames/30, opts.ffmpeg)
        confirm(target, size, frames)

if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--godot", default=os.getenv("GODOT", "godot"))
    cli.add_argument("--out", type=Path, required=True)
    cli.add_argument("--method", default="gl_compatibility", choices=["gl_compatibility", "forward_plus"])
    cli.add_argument("--title", action="store_true", help="render the opening shot only")
    cli.add_argument("--hd", action="store_true", help="1280 × 720 instead of 1920 × 1080")
    cli.add_argument("--msaa", action="store_true")
    cli.add_argument("--mp4", action="store_true", help="also create an H.264 + AAC copy")
    cli.add_argument("--ffmpeg", default="ffmpeg")
    cli.add_argument("--encode-only", action="store_true")
    capture(cli.parse_args())
