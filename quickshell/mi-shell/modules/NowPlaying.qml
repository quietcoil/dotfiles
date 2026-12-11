// NowPlaying — aviso arriba a la derecha al cambiar de canción:
// "NOW LISTENING TO" + canción + vinilo girando. Entra deslizando y se va a los 5 s.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.components
import qs.services

PanelWindow {
    id: win
    WlrLayershell.namespace: "mi-shell-nowplaying"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; right: true }
    margins { top: Theme.barHeight + 8 }
    implicitWidth: 380
    implicitHeight: 96
    color: "transparent"
    visible: card.x < implicitWidth     // implicitWidth y no width: width cambia al ocultarse (bucle de bindings)

    property bool shown: false
    property bool ready: false          // no avisar de la canción que ya sonaba al arrancar

    Timer { interval: 3000; running: true; onTriggered: win.ready = true }
    Timer { id: hide; interval: 5000; onTriggered: win.shown = false }
    Connections {
        target: Media
        function onTrackChanged() {
            if (!win.ready || Ui.music) return;
            win.shown = true;
            hide.restart();
        }
    }

    Box {
        id: card
        width: parent.width - 8
        height: parent.height
        x: win.shown ? 0 : win.width + 10
        Behavior on x { NumberAnimation { duration: Theme.animNormal * 2; easing.type: Easing.OutCubic } }

        Vinyl {
            id: disc
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            size: 72
            art: Media.art
            spinning: win.shown
        }
        Column {
            anchors { left: disc.right; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 14; rightMargin: 12 }
            spacing: 3
            Label {
                text: "NOW LISTENING TO"
                color: Theme.accent
                font.pixelSize: Theme.fontSmall
                font.letterSpacing: 1
            }
            Label {
                width: parent.width
                text: Media.title
                font.pixelSize: 14
                font.bold: true
            }
            Label {
                width: parent.width
                text: Media.artist
                color: Theme.textDim
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: { win.shown = false; Ui.toggle("music"); }
        }
    }
}
