// Section — título de sección estilo HUD:  // TÍTULO ───────
import QtQuick
import qs

Item {
    id: root
    property string title: ""
    implicitHeight: 18
    implicitWidth: 100

    Label {
        id: t
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: "// " + root.title.toUpperCase()
        color: Theme.textDim
        font.pixelSize: Theme.fontSmall
        font.letterSpacing: 1
    }
    Rectangle {
        anchors.left: t.right
        anchors.leftMargin: 8
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: 1
        color: Theme.border
    }
}
