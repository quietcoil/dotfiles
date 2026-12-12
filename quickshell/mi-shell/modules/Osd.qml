// Osd — on-screen display when the volume changes or mutes (media keys, wheel on the bar,
// wpctl…) and when the brightness changes (laptop brightness keys, scripts/brightness.sh).
// Bottom center, 1.5 s; takes no clicks. Not shown while the control center is open
// (it has its own slider).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.components
import qs.services

PanelWindow {
    id: win
    WlrLayershell.namespace: "mi-shell-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors.bottom: true
    margins.bottom: 110
    implicitWidth: 320
    implicitHeight: 52
    color: "transparent"
    mask: Region {}                 // clicks go through
    visible: shown

    property bool shown: false
    property bool ready: false      // don't pop up at startup (the volume "changes" when it's read)
    property string mode: "volume"  // "volume" | "brightness"
    readonly property bool bright: mode === "brightness"
    readonly property real level: bright ? Math.max(0, Ui.brightness) / 100 : Audio.volume

    function poke(m) {
        if (!ready || Ui.locked || (m === "volume" && Ui.control)) return;
        mode = m;
        shown = true;
        hide.restart();
    }
    Timer { interval: 1500; running: true; onTriggered: win.ready = true }
    Timer { id: hide; interval: 1500; onTriggered: win.shown = false }
    Connections {
        target: Audio
        function onVolumeChanged() { win.poke("volume"); }
        function onMutedChanged() { win.poke("volume"); }
        function onNameChanged() { win.poke("volume"); }
    }
    Connections {
        target: Ui
        function onBrightnessShown() { win.poke("brightness"); }
    }

    Box {
        anchors.fill: parent

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            spacing: 10

            Label {
                text: win.bright ? (win.level < 0.34 ? "󰃞" : win.level < 0.67 ? "󰃟" : "󰃠")
                                 : Audio.muted ? "󰝟" : (Audio.bluetooth ? "󰂯" : (Audio.volume < 0.34 ? "󰕿" : Audio.volume < 0.67 ? "󰖀" : "󰕾"))
                color: !win.bright && Audio.muted ? Theme.accent : Theme.text
                font.pixelSize: 18
                Layout.preferredWidth: 20
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 5
                Label {
                    Layout.fillWidth: true
                    text: win.bright ? "BRIGHTNESS" : Audio.muted ? "MUTED · " + Audio.name.toUpperCase() : Audio.name.toUpperCase()
                    color: Theme.textDim
                    font.pixelSize: Theme.fontSmall
                }
                Rectangle {               // level bar, in steps like a VU meter
                    Layout.fillWidth: true
                    implicitHeight: 6
                    color: Theme.surfaceHi
                    Rectangle {
                        width: parent.width * Math.max(0, Math.min(1, win.level))
                        height: parent.height
                        color: !win.bright && Audio.muted ? Theme.textDim : (win.level > 1.0001 ? Theme.accent : Theme.text)
                        Behavior on width { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
                    }
                    Repeater {            // a mark every 10 %
                        model: 9
                        Rectangle {
                            required property int index
                            x: parent.width * (index + 1) / 10
                            width: 1; height: parent.height
                            color: Theme.bg
                        }
                    }
                }
            }
            Label {
                text: Math.round(win.level * 100)
                font.family: Theme.fontDot
                font.weight: Font.Black
                font.pixelSize: 22
                color: !win.bright && Audio.muted ? Theme.textDim : Theme.text
                Layout.preferredWidth: 40
                horizontalAlignment: Text.AlignRight
            }
        }
    }
}
