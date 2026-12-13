// BatteryGlyph — a small dot-matrix battery: 5 square cells in a thin outline, plus the terminal.
// One cell = 20 %. Normal: white cells · low (level 1): amber · critical (level 2): red and the last
// cell blinks · charging: green and the next cell pulses as if it were filling.
// No animation in game mode. Pixel-exact at scale 1 (integer sizes only).
import QtQuick
import qs
import qs.services

Item {
    id: root
    property int percent: 0
    property int level: 0          // 0 ok · 1 low · 2 critical (same scale as SysMon)
    property bool charging: false

    readonly property int cells: 5
    readonly property int lit: percent <= 0 ? 0 : Math.min(cells, Math.ceil(percent / 20))
    readonly property color tint: level > 0 ? SysMon.color(level) : (charging ? Theme.ok : Theme.text)

    implicitWidth: body.width + 2
    implicitHeight: body.height

    Rectangle {
        id: body
        width: 2 * 2 + root.cells * 3 + (root.cells - 1)       // border + padding, cells, gaps
        height: 9
        color: "transparent"
        border.width: 1
        border.color: root.level > 0 ? root.tint : Theme.textDim
        Behavior on border.color { ColorAnimation { duration: Theme.animNormal } }

        Row {
            x: 2; y: 2
            spacing: 1
            Repeater {
                model: root.cells
                Rectangle {
                    id: cell
                    required property int index
                    // the cell that moves: the last one when critical, the next one while charging
                    readonly property bool pulse: !Extras.game
                        && ((root.level === 2 && !root.charging && index === root.lit - 1)
                            || (root.charging && index === root.lit && root.lit < root.cells))
                    width: 3; height: 5
                    color: index < root.lit || (pulse && root.charging) ? root.tint : Theme.border
                    Behavior on color { ColorAnimation { duration: Theme.animNormal } }
                    onPulseChanged: if (!pulse) opacity = 1
                    SequentialAnimation on opacity {
                        running: cell.pulse
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.2; duration: 700; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1;   duration: 700; easing.type: Easing.InOutSine }
                    }
                }
            }
        }
    }
    // terminal (the battery's "nub")
    Rectangle {
        x: body.width
        anchors.verticalCenter: body.verticalCenter
        width: 2; height: 3
        color: body.border.color
    }
}
