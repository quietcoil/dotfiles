// Slider — barra horizontal 0..1, sin redondeos. Rueda del ratón = ±5 %.
import QtQuick
import qs

Item {
    id: root
    property real value: 0
    signal moved(real v)
    implicitHeight: 14
    implicitWidth: 160

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width; height: 4
        color: Theme.surfaceHi
        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, root.value))
            height: parent.height
            color: Theme.text
        }
    }
    Rectangle {          // tirador cuadrado
        x: (root.width - width) * Math.max(0, Math.min(1, root.value))
        anchors.verticalCenter: parent.verticalCenter
        width: 8; height: 14
        color: Theme.accent
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        function set(mx) { root.moved(Math.max(0, Math.min(1, mx / root.width))); }
        onPressed: m => set(m.x)
        onPositionChanged: m => { if (pressed) set(m.x); }
        onWheel: w => root.moved(Math.max(0, Math.min(1, root.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
