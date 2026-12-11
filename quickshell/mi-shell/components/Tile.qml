// Tile — interruptor grande del centro de control: icono, nombre y estado. Rojo = encendido.
import QtQuick
import qs

Rectangle {
    id: root
    property string icon: ""
    property string label: ""
    property string sub: ""
    property bool on: false
    property bool enabled_: true          // false = no disponible (gris, sin clic)
    signal clicked()

    implicitHeight: 56
    implicitWidth: 80
    opacity: enabled_ ? 1 : 0.45
    color: on ? Theme.accent : (area.containsMouse ? Theme.surfaceHi : Theme.surface)
    border.width: Theme.borderWidth
    border.color: on ? Theme.accent : (area.containsMouse ? Theme.textDim : Theme.border)
    Behavior on color { ColorAnimation { duration: Theme.animFast } }

    // teclado: Tab llega aquí, Enter / Espacio lo pulsan; marco de foco visible
    activeFocusOnTab: true
    Keys.onReturnPressed: if (root.enabled_) root.clicked()
    Keys.onEnterPressed: if (root.enabled_) root.clicked()
    Keys.onSpacePressed: if (root.enabled_) root.clicked()
    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        visible: root.activeFocus
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
    }

    Column {
        anchors.left: parent.left
        anchors.leftMargin: 9
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Label { text: root.icon; font.pixelSize: 15 }
        Label { text: root.label; font.pixelSize: Theme.fontSmall; font.bold: true }
        Label { text: root.sub; font.pixelSize: 9; color: root.on ? Theme.text : Theme.textDim; width: root.width - 14 }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled_
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
