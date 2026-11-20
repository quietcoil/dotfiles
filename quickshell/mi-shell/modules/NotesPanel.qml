// NotesPanel — borde derecho: notas rápidas + historial del portapapeles (como en macOS).
// Pestaña en el borde; clic o Super+N. Esc cierra. Las notas se guardan solas.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.components
import qs.services

Scope {
    // ── pestaña del borde ──
    PanelWindow {
        WlrLayershell.namespace: "mi-shell-tab"
        exclusionMode: ExclusionMode.Ignore
        anchors.right: true
        implicitWidth: tabArea.containsMouse ? 26 : 6
        implicitHeight: 90
        color: "transparent"
        visible: !Ui.notes

        Rectangle {
            anchors.fill: parent
            color: tabArea.containsMouse ? Theme.glassHi : Theme.glass
            border.width: Theme.borderWidth
            border.color: Theme.border
            Rectangle { anchors.right: parent.right; width: 2; height: parent.height; color: Theme.accent }
            Label {
                anchors.centerIn: parent
                visible: tabArea.containsMouse
                text: "NOTES"
                rotation: 90
                font.pixelSize: Theme.fontSmall
            }
        }
        MouseArea {
            id: tabArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Ui.toggle("notes")
        }
    }

    // ── archivo de notas ──
    FileView {
        id: file
        path: Config.notesFile
        atomicWrites: true
        printErrors: false
        onLoaded: if (!editor.activeFocus) editor.text = file.text()
    }
    Timer {          // guardar 600 ms después de dejar de escribir
        id: saveTimer
        interval: 600
        onTriggered: file.setText(editor.text)
    }

    // ── el panel ──
    PanelWindow {
        id: win
        WlrLayershell.namespace: "mi-shell-notes"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: Ui.notes ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        anchors { right: true; top: true; bottom: true }
        margins { right: 8; top: Theme.barHeight + 8; bottom: 8 }
        implicitWidth: 400
        color: "transparent"
        visible: Ui.notes

        onVisibleChanged: if (visible) { Clip.refresh(); editor.forceActiveFocus(); }

        Box {
            anchors.fill: parent

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.pad
                spacing: Theme.gap

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        text: "NOTES"
                        font.family: Theme.fontDot
                        font.pixelSize: 22
                        font.weight: Font.Black
                    }
                    Item { Layout.fillWidth: true }
                    Label {
                        text: saveTimer.running ? "· unsaved" : "· saved"
                        color: saveTimer.running ? Theme.warn : Theme.textDim
                        font.pixelSize: Theme.fontSmall
                    }
                    Btn { text: "✕"; onClicked: Ui.notes = false }
                }
                Section { Layout.fillWidth: true; title: Config.notesFile.replace(Config.home, "~") }

                // editor de notas
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: parent.height * 0.5
                    color: Theme.surface
                    border.width: Theme.borderWidth
                    border.color: editor.activeFocus ? Theme.accent : Theme.border

                    Flickable {
                        id: flick
                        anchors.fill: parent
                        anchors.margins: 8
                        clip: true
                        contentHeight: editor.contentHeight
                        boundsBehavior: Flickable.StopAtBounds
                        function follow(r) {   // que el cursor no se salga de la vista
                            if (r.y < contentY) contentY = r.y;
                            else if (r.y + r.height > contentY + height) contentY = r.y + r.height - height;
                        }
                        TextEdit {
                            id: editor
                            width: flick.width
                            color: Theme.text
                            selectionColor: Theme.accent
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize
                            wrapMode: TextEdit.Wrap
                            selectByMouse: true
                            onTextChanged: if (activeFocus) saveTimer.restart()
                            onCursorRectangleChanged: flick.follow(cursorRectangle)
                            Keys.onEscapePressed: Ui.notes = false
                        }
                    }
                }

                // portapapeles
                RowLayout {
                    Layout.fillWidth: true
                    Section { Layout.fillWidth: true; title: "clipboard · " + Clip.entries.length }
                    Btn { text: "CLEAR ALL"; danger: true; onClicked: Clip.clear() }
                }
                ListView {
                    id: clips
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    model: Clip.entries
                    delegate: Rectangle {
                        required property var modelData
                        width: clips.width
                        height: 30
                        color: row.containsMouse ? Theme.surfaceHi : Theme.surface
                        border.width: Theme.borderWidth
                        border.color: row.containsMouse ? Theme.textDim : Theme.border
                        Label {
                            anchors.left: parent.left
                            anchors.right: del.left
                            anchors.margins: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.text.replace(/\s+/g, " ")
                            font.pixelSize: Theme.fontSmall
                        }
                        MouseArea {
                            id: row
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { Clip.copy(modelData.id); Ui.notes = false; }
                        }
                        Label {
                            id: del
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            visible: row.containsMouse
                            text: "✕"
                            color: Theme.accent
                            MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: Clip.remove(modelData.id) }
                        }
                    }
                    Label {
                        anchors.centerIn: parent
                        visible: clips.count === 0
                        text: "NOTHING COPIED YET"
                        color: Theme.textDim
                        font.pixelSize: Theme.fontSmall
                    }
                }
            }
        }
    }
}
