// Theme.qml — colores, fuentes y medidas en un único sitio.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    // ── paleta EVA Nothing ──
    readonly property color bg:        "#000000"
    readonly property color surface:   "#0e0e0e"
    readonly property color surfaceHi: "#1a1a1a"
    readonly property color border:    "#2a2a2a"
    readonly property color text:      "#f0f0f0"
    readonly property color textDim:   "#808080"
    readonly property color accent:    Settings.accent   // rojo EVA por defecto: activo / importante (se cambia en Ajustes)
    readonly property color ok:        "#7fb03a"   // verde EVA
    readonly property color warn:      "#e28c2f"   // naranja

    // fondos con transparencia suave (la barra y los paneles)
    readonly property color glass:     Qt.rgba(0, 0, 0, 0.82)
    readonly property color glassHi:   Qt.rgba(0.06, 0.06, 0.06, 0.90)

    // ── fuentes ──
    readonly property string fontDot:  "Doto"
    readonly property string fontMono: "JetBrainsMono Nerd Font"
    readonly property int fontSize: 12
    readonly property int fontSmall: 10

    // ── medidas ──
    readonly property int barHeight: 32
    readonly property int borderWidth: 1
    readonly property int pad: 12
    readonly property int gap: 8

    // ── animación: corta y sin rebotes ──
    readonly property int animFast: 120
    readonly property int animNormal: 180

    // vinilo: ms por vuelta (33⅓ rpm reales = 1800; más alto = más tranquilo)
    readonly property int vinylTurnMs: 5000
}
