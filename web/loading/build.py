"""Builds the browser loading screen into one file.

    python3 web/loading/build.py

writes
  web/shell.html                 the page the Web export uses (export preset:
                                 html/custom_html_shell); Godot fills in its
                                 $GODOT_ placeholders when it exports
  build/loading-preview.html     the same page with a pretend engine, to open
                                 in a browser while changing the design

Everything is put inside the page (fonts, icons, styles, scripts), so the
export needs no extra files. Icons come from assets/ui/icons.
"""
import base64
import pathlib
import re

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parent.parent
ICONS = ROOT / "assets" / "ui" / "icons"


def data_uri(path: pathlib.Path) -> str:
    mime = {".png": "image/png", ".woff2": "font/woff2"}[path.suffix]
    return f"data:{mime};base64," + base64.b64encode(path.read_bytes()).decode()


def build_shell() -> str:
    text = (HERE / "loading.html").read_text()
    text = text.replace("/*{{BASECSS}}*/", (HERE / "base.css").read_text())
    text = re.sub(r"\{\{font:([\w-]+)\}\}", lambda m: data_uri(HERE / f"{m[1]}.woff2"), text)
    text = re.sub(r"\{\{img:([\w-]+)\}\}", lambda m: data_uri(ICONS / f"{m[1]}.png"), text)
    text = text.replace("/*{{GLUE}}*/", (HERE / "glue.js").read_text())
    assert "{{" not in text, "unknown {{...}} placeholder left in loading.html"
    return text


def build_preview(shell: str) -> str:
    engine = (HERE / "preview-engine.js").read_text()
    preview = (shell
        .replace('<script src="$GODOT_URL"></script>', f"<script>\n{engine}</script>")
        .replace("$GODOT_CONFIG", "{}")
        .replace("$GODOT_THREADS_ENABLED", "false")
        .replace("$GODOT_PROJECT_NAME", "Hometown Pals")
        .replace("$GODOT_HEAD_INCLUDE",
                 "<style>#canvas{width:100vw;height:100vh;background:#7fc6ff}</style>"))
    assert "$GODOT_" not in preview
    return preview


if __name__ == "__main__":
    shell = build_shell()
    (HERE.parent / "shell.html").write_text(shell)
    (ROOT / "build").mkdir(exist_ok=True)
    (ROOT / "build" / "loading-preview.html").write_text(build_preview(shell))
    print(f"web/shell.html: {len(shell) // 1024} KB")
