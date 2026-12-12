// Btn — a square [ TEXT ] button. Thin border; lights up on hover.
import QtQuick
import qs

Rectangle {
    id: root
    property string text: ""
    property bool active: false          // highlighted in red
    property bool danger: false          // red text
    property int fontSize: Theme.fontSmall
    signal clicked()

    implicitWidth: lbl.implicitWidth + 16
    implicitHeight: 24
    color: area.pressed ? (active ? Qt.darker(Theme.accent, 1.3) : Theme.border)
         : active ? Theme.accent : (area.containsMouse ? Theme.surfaceHi : "transparent")
    border.width: Theme.borderWidth
    border.color: active ? Theme.accent : (area.containsMouse ? Theme.textDim : Theme.border)

    Behavior on color { ColorAnimation { duration: Theme.animFast } }

    // keyboard: Tab reaches it, Enter / Space press it; visible focus frame
    activeFocusOnTab: true
    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()
    Keys.onSpacePressed: root.clicked()
    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        visible: root.activeFocus
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
    }

    Label {
        id: lbl
        anchors.centerIn: parent
        anchors.verticalCenterOffset: area.pressed ? 1 : 0     // "sinks" when pressed
        text: root.text
        font.pixelSize: root.fontSize
        color: root.active ? Theme.text : (root.danger ? Theme.accent : Theme.text)
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
