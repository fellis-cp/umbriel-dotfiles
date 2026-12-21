#!/usr/bin/env python3
"""Open rofi listing only windows on the currently focused umbriel workspace."""

import json
import os
import subprocess
import sys
from pathlib import Path

APP_DIRS = [
    Path.home() / ".local/share/applications",
    Path.home() / ".local/share/flatpak/exports/share/applications",
    Path("/usr/local/share/applications"),
    Path("/usr/share/applications"),
    Path("/var/lib/flatpak/exports/share/applications"),
]


def run_json(cmd: list[str]) -> list[dict]:
    out = subprocess.check_output(cmd, text=True)
    return json.loads(out)


def build_icon_map() -> dict[str, str]:
    """Map desktop-id, StartupWMClass, and Name (lowercased) to Icon= value."""
    icons: dict[str, str] = {}
    for app_dir in APP_DIRS:
        if not app_dir.is_dir():
            continue
        for desktop_file in app_dir.glob("*.desktop"):
            stem = desktop_file.stem.lower()
            name = None
            wm_class = None
            icon = None
            in_main = False
            try:
                with desktop_file.open(encoding="utf-8", errors="ignore") as f:
                    for raw in f:
                        line = raw.strip()
                        if not line or line.startswith("#"):
                            continue
                        if line.startswith("["):
                            in_main = line == "[Desktop Entry]"
                            continue
                        if not in_main or "=" not in line:
                            continue
                        key, val = line.split("=", 1)
                        if key == "Icon":
                            icon = val
                        elif key == "Name":
                            name = val
                        elif key == "StartupWMClass":
                            wm_class = val
            except OSError:
                continue

            if not icon:
                continue
            icons.setdefault(stem, icon)
            if wm_class:
                icons.setdefault(wm_class.lower(), icon)
            if name:
                icons.setdefault(name.lower(), icon)
    return icons


def resolve_icon(app_id: str, icon_map: dict[str, str]) -> str:
    key = app_id.lower()
    if key in icon_map:
        return icon_map[key]
    if "." in key:
        short = key.rsplit(".", 1)[-1]
        if short in icon_map:
            return icon_map[short]
    return app_id


def main() -> int:
    workspaces = run_json(["umbriel", "workspaces", "--json"])
    focused_ws = next((w["id"] for w in workspaces if w.get("focused")), None)
    if not focused_ws:
        return 1

    windows = [
        w
        for w in run_json(["umbriel", "windows", "--json"])
        if w.get("workspace") == focused_ws
    ]
    if not windows:
        return 0

    icon_map = build_icon_map()
    lines = []
    for w in windows:
        app_id = w.get("app_id") or "window"
        title = (w.get("title") or "").replace("\n", " ")
        label = f"{app_id} — {title}" if title else app_id
        icon = resolve_icon(app_id, icon_map)
        lines.append(f"{label}\0icon\x1f{icon}")

    proc = subprocess.run(
        ["rofi", "-dmenu", "-i", "-p", "Windows", "-show-icons", "-format", "i"],
        input="\n".join(lines) + "\n",
        text=True,
        capture_output=True,
    )
    if proc.returncode != 0:
        return 0

    idx_str = proc.stdout.strip()
    if not idx_str.isdigit():
        return 1

    idx = int(idx_str)
    if 0 <= idx < len(windows):
        subprocess.run(
            ["umbriel", "msg", "window-focus", windows[idx]["id"]],
            check=False,
        )
    return 0


if __name__ == "__main__":
    sys.exit(main())
