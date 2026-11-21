// Field — campo de texto de una línea con el estilo del tema (y texto de ayuda cuando está vacío).
import QtQuick
import qs

Rectangle {
    id: root
    property alias input: ti
    property alias text: ti.text
    property string hint: ""
    signal submit()
    signal tab()
    implicitHeight: 28
    color: Theme.surface
    border.width: Theme.borderWidth
    border.color: ti.activeFocus ? Theme.accent : Theme.border
    TextInput {
        id: ti
        anchors.fill: parent
        anchors.leftMargin: 8; anchors.rightMargin: 8
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.text
        selectionColor: Theme.accent
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSize
        clip: true
        Keys.onReturnPressed: root.submit()
        Keys.onEnterPressed: root.submit()
        Keys.onTabPressed: root.tab()
    }
    Label { anchors.fill: parent; anchors.leftMargin: 8; visible: ti.text === "" && !ti.activeFocus; text: root.hint; color: Theme.textDim; font.pixelSize: Theme.fontSmall }
}
