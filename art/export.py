"""Reproduce the self-contained release with Godot 4.7.2 web templates."""
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
WEB = ROOT / "web"


def godot(*args):
    subprocess.run(["godot", "--headless", *args], cwd=ROOT, check=True)


def enable_native_loops():
    # All forward loops in this project span entire buffers. Let Web Audio
    # repeat these without waiting on the main thread's 'ended' callback.
    script = WEB / "index.js"
    source = script.read_text()
    assign = "this._source.buffer=this.getSample().getAudioBuffer();"
    if source.count(assign) != 2:
        print("Template changed. Keeping Godot's default loop handling.")
        return
    script.write_text(source.replace(
        assign, assign + 'this._source.loop=this.getSample().loopMode==="forward";'
    ))


if __name__ == "__main__":
    WEB.mkdir(exist_ok=True)
    (WEB / ".gdignore").touch()
    godot("--import")
    godot("--export-release", "Web", "web/index.html")
    godot("--script", "art/notices.gd")
    enable_native_loops()
