// Theme.qml — colors, fonts and sizes in one place.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    // ── EVA Nothing palette ──
    readonly property color bg:        "#000000"
    readonly property color surface:   "#0e0e0e"
    readonly property color surfaceHi: "#1a1a1a"
    readonly property color border:    "#2a2a2a"
    readonly property color text:      "#f0f0f0"
    readonly property color textDim:   "#808080"
    readonly property color accent:    Settings.accent   // EVA red by default: active / important (changed in Settings)
    readonly property color ok:        "#7fb03a"   // EVA green
    readonly property color warn:      "#e28c2f"   // orange
    readonly property color danger:    "#d71921"   // EVA red, fixed: critical states stay red whatever the accent

    // backgrounds with soft transparency (the bar and the panels)
    readonly property color glass:     Qt.rgba(0, 0, 0, 0.82)
    readonly property color glassHi:   Qt.rgba(0.06, 0.06, 0.06, 0.90)

    // ── fonts ──
    readonly property string fontDot:  "Doto"
    readonly property string fontMono: "JetBrainsMono Nerd Font"
    readonly property int fontSize: 12
    readonly property int fontSmall: 10

    // ── sizes ──
    readonly property int barHeight: 32
    readonly property int borderWidth: 1
    readonly property int pad: 12
    readonly property int gap: 8

    // ── animation: short, no bounce ──
    readonly property int animFast: 120
    readonly property int animNormal: 180

    // vinyl: ms per turn (a real 33⅓ rpm = 1800; higher = calmer)
    readonly property int vinylTurnMs: 5000
}
