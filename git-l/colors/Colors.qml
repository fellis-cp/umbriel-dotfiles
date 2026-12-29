pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string _configHome: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")

    function _parseLucioleToml(text) {
        if (!text || !text.trim()) return null;
        const sections = {};
        let current = "";
        for (const rawLine of text.split("\n")) {
            const line = rawLine.trim();
            if (!line || line.startsWith("#")) continue;
            const sec = line.match(/^\[([a-zA-Z0-9_.-]+)\]$/);
            if (sec) {
                current = sec[1];
                if (!sections[current]) sections[current] = {};
                continue;
            }
            const kv = line.match(/^([a-zA-Z0-9_]+)\s*=\s*"([^"]+)"/);
            if (kv && current)
                sections[current][kv[1]] = kv[2];
        }
        const c = sections.colors;
        if (!c || !c.primary || !c.surface) return null;
        const out = Object.assign({}, c);
        if (!out.background) out.background = c.surface;
        if (!out.outline && c.outline_variant) out.outline = c.outline_variant;
        if (!out.inverse_on_surface && sections.dark && sections.dark.on_surface)
            out.inverse_on_surface = sections.dark.on_surface;
        return out;
    }

    function _parseGtkCss(text) {
        if (!text || !text.trim()) return null;
        const defs = {};
        for (const rawLine of text.split("\n")) {
            const m = rawLine.match(/@define-color\s+([a-zA-Z0-9_]+)\s+(#[0-9a-fA-F]{6,8})\s*;/);
            if (m) defs[m[1]] = m[2];
        }
        if (!defs.accent_color || !defs.window_bg_color) return null;
        return {
            primary: defs.accent_color,
            on_primary: defs.accent_fg_color,
            secondary: defs.accent_color,
            tertiary: defs.accent_color,
            surface: defs.window_bg_color,
            background: defs.window_bg_color,
            on_surface: defs.window_fg_color,
            error: defs.error_bg_color,
            surface_container_highest: defs.card_bg_color
        };
    }

    // Parse Noctalia's live theme files automatically, falling back to Colors.json
    readonly property var _colorsData: {
        let jsonColors = {};
        const text = colorsFile.text();
        if (text && text.trim()) {
            try {
                jsonColors = JSON.parse(text);
            } catch (e) {
                console.warn("Failed to parse colors.json:", e);
            }
        }
        const gtkColors = _parseGtkCss(gtk4File.text());
        const lucioleColors = _parseLucioleToml(lucioleFile.text());
        return Object.assign({}, jsonColors, gtkColors ?? {}, lucioleColors ?? {});
    }

    // Color properties – each bound to the parsed JSON with a fallback default
    property string background:                _colorsData.background                ?? "#141218"
    property string error:                     _colorsData.error                     ?? "#ffb4ab"
    property string error_container:           _colorsData.error_container           ?? "#93000a"
    property string inverse_on_surface:        _colorsData.inverse_on_surface        ?? "#322f35"
    property string inverse_primary:           _colorsData.inverse_primary           ?? "#65558f"
    property string inverse_surface:           _colorsData.inverse_surface           ?? "#e6e0e9"
    property string on_background:             _colorsData.on_background             ?? "#e6e0e9"
    property string on_error:                  _colorsData.on_error                  ?? "#690005"
    property string on_error_container:        _colorsData.on_error_container        ?? "#ffdad6"
    property string on_primary:                _colorsData.on_primary                ?? "#36265d"
    property string on_primary_container:      _colorsData.on_primary_container      ?? "#e9ddff"
    property string on_primary_fixed:          _colorsData.on_primary_fixed          ?? "#210f47"
    property string on_primary_fixed_variant:  _colorsData.on_primary_fixed_variant  ?? "#4d3d75"
    property string on_secondary:              _colorsData.on_secondary              ?? "#332d41"
    property string on_secondary_container:    _colorsData.on_secondary_container    ?? "#e8def8"
    property string on_secondary_fixed:        _colorsData.on_secondary_fixed        ?? "#1e192b"
    property string on_secondary_fixed_variant:_colorsData.on_secondary_fixed_variant?? "#4a4458"
    property string on_surface:                 _colorsData.on_surface                ?? "#e6e0e9"
    property string on_surface_variant:         _colorsData.on_surface_variant        ?? "#cac4cf"
    property string on_tertiary:                _colorsData.on_tertiary                ?? "#4a2532"
    property string on_tertiary_container:      _colorsData.on_tertiary_container      ?? "#ffd9e2"
    property string on_tertiary_fixed:          _colorsData.on_tertiary_fixed          ?? "#31101d"
    property string on_tertiary_fixed_variant:  _colorsData.on_tertiary_fixed_variant  ?? "#633b48"
    property string outline:                     _colorsData.outline                     ?? "#948f99"
    property string outline_variant:             _colorsData.outline_variant             ?? "#49454e"
    property string primary:                     _colorsData.primary                     ?? "#d0bcfe"
    property string primary_container:           _colorsData.primary_container           ?? "#4d3d75"
    property string primary_fixed:               _colorsData.primary_fixed               ?? "#e9ddff"
    property string primary_fixed_dim:           _colorsData.primary_fixed_dim           ?? "#d0bcfe"
    property string scrim:                        _colorsData.scrim                        ?? "#000000"
    property string secondary:                    _colorsData.secondary                    ?? "#ccc2db"
    property string secondary_container:          _colorsData.secondary_container          ?? "#4a4458"
    property string secondary_fixed:              _colorsData.secondary_fixed              ?? "#e8def8"
    property string secondary_fixed_dim:          _colorsData.secondary_fixed_dim          ?? "#ccc2db"
    property string shadow:                        _colorsData.shadow                        ?? "#000000"
    property string source_color:                  _colorsData.source_color                  ?? "#8a5cf6"
    property string surface:                       _colorsData.surface                       ?? "#141218"
    property string surface_bright:                _colorsData.surface_bright                ?? "#3b383e"
    property string surface_container:             _colorsData.surface_container             ?? "#211f24"
    property string surface_container_high:        _colorsData.surface_container_high        ?? "#2b292f"
    property string surface_container_highest:     _colorsData.surface_container_highest     ?? "#36343a"
    property string surface_container_low:         _colorsData.surface_container_low         ?? "#1d1b20"
    property string surface_container_lowest:      _colorsData.surface_container_lowest      ?? "#0f0d13"
    property string surface_dim:                   _colorsData.surface_dim                   ?? "#141218"
    property string surface_tint:                  _colorsData.surface_tint                  ?? "#d0bcfe"
    property string surface_variant:               _colorsData.surface_variant               ?? "#49454e"
    property string tertiary:                       _colorsData.tertiary                       ?? "#efb8c7"
    property string tertiary_container:             _colorsData.tertiary_container             ?? "#633b48"
    property string tertiary_fixed:                 _colorsData.tertiary_fixed                 ?? "#ffd9e2"
    property string tertiary_fixed_dim:             _colorsData.tertiary_fixed_dim             ?? "#efb8c7"

    // Semantic aliases used by the workspace disc (zesis-style naming)
    readonly property string accent:      primary
    readonly property string onAccent:    on_primary
    readonly property string surfaceHigh: surface_container_high
    readonly property string text:        on_surface
    readonly property string bg:          background

    // Return a copy of `base` with its alpha multiplied by `a` (0..1)
    function withAlpha(base, a) {
        const c = Qt.color(base)
        return Qt.rgba(c.r, c.g, c.b, c.a * a)
    }

    // Timer to debounce reloads and avoid multiple rapid updates
    Timer {
        id: reloadTimer
        interval: 100
        onTriggered: {
            colorsFile.reload()
            lucioleFile.reload()
            gtk4File.reload()
        }
    }

    // File viewers – watch for changes and trigger a debounced reload
    FileView {
        id: colorsFile
        path: Quickshell.shellPath("colors/Colors.json")
        printErrors: false
        watchChanges: true
        onFileChanged: reloadTimer.restart()
    }

    FileView {
        id: lucioleFile
        path: root._configHome + "/luciole/colors.toml"
        printErrors: false
        watchChanges: true
        onFileChanged: reloadTimer.restart()
    }

    FileView {
        id: gtk4File
        path: root._configHome + "/gtk-4.0/noctalia.css"
        printErrors: false
        watchChanges: true
        onFileChanged: reloadTimer.restart()
    }
}