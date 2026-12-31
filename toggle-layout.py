#!/usr/bin/env python3
"""Toggle the active umbriel workspace layout and show a Noctalia OSD."""

import json
import subprocess
import sys

LAYOUT_LABELS = {
    "stacking": "Stacking",
    "scrolling": "Scrolling",
}

LAYOUT_ICONS = {
    "stacking": "window-stack",
    "scrolling": "view-column",
}


def main() -> int:
    modes = sys.argv[1:] or ["stacking", "scrolling"]
    subprocess.run(
        ["umbriel", "msg", "workspace-set-layout", "toggle", *modes],
        check=True,
    )

    out = subprocess.check_output(["umbriel", "workspaces", "--json"], text=True)
    workspaces = json.loads(out)
    focused = next((w for w in workspaces if w.get("focused")), None)
    if not focused:
        return 0

    layout = focused.get("layout") or focused.get("layout_mode") or ""
    if isinstance(layout, dict):
        layout = layout.get("mode") or ""
    layout = str(layout).lower()

    label = LAYOUT_LABELS.get(layout, layout.title() or "Layout")
    icon = LAYOUT_ICONS.get(layout, "view-grid")

    subprocess.run(
        ["noctalia", "msg", "osd-show", icon, f"Layout: {label}"],
        check=False,
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
