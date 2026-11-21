// ChatPanel — chat rápido con IA, en el centro del borde izquierdo.
// Pestaña siempre visible en el borde; clic o Super+A para abrir. Esc para cerrar.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.components
import qs.services

Scope {
    // ── pestaña del borde ──
    PanelWindow {
        WlrLayershell.namespace: "mi-shell-tab"
        exclusionMode: ExclusionMode.Ignore
        anchors.left: true
        implicitWidth: tabArea.containsMouse ? 26 : 6
        implicitHeight: 90
        color: "transparent"
        visible: !Ui.chat

        Rectangle {
            anchors.fill: parent
            color: tabArea.containsMouse ? Theme.glassHi : Theme.glass
            border.width: Theme.borderWidth
            border.color: Theme.border
            Rectangle { anchors.left: parent.left; width: 2; height: parent.height; color: Theme.accent }
            Label {
                anchors.centerIn: parent
                visible: tabArea.containsMouse
                text: "AI"
                rotation: -90
                font.pixelSize: Theme.fontSmall
            }
        }
        MouseArea {
            id: tabArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Ui.toggle("chat")
        }
    }

    // ── el panel ──
    PanelWindow {
        id: win
        WlrLayershell.namespace: "mi-shell-chat"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: Ui.chat ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        anchors.left: true
        margins.left: 8
        implicitWidth: 460
        implicitHeight: 640
        color: "transparent"
        visible: Ui.chat

        onVisibleChanged: if (visible) input.forceActiveFocus()

        Box {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: Ui.chat = false

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.pad
                spacing: Theme.gap

                // cabecera
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Label {
                        text: "AI"
                        font.family: Theme.fontDot
                        font.pixelSize: 22
                        font.weight: Font.Black
                    }
                    Item { Layout.fillWidth: true }
                    Btn { text: "CLAUDE"; active: Chat.provider === "claude"; onClicked: Chat.setProvider("claude") }
                    Btn { text: "LOCAL"; active: Chat.provider === "local"; onClicked: Chat.setProvider("local") }
                    Btn { text: "NEW"; onClicked: Chat.reset() }
                    Btn { text: "✕"; onClicked: Ui.chat = false }
                }
                Section {
                    Layout.fillWidth: true
                    title: Chat.provider === "claude" ? "claude + web · " + (Chat.sessionId ? "session " + Chat.sessionId.slice(0, 8) : "new session")
                                                      : "ollama · " + Config.localModel + (Chat.loaded ? " · in VRAM" : "")
                }

                // mensajes
                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 12
                    model: Chat.messages
                    onCountChanged: Qt.callLater(() => list.positionViewAtEnd())

                    delegate: Column {
                        required property var modelData
                        width: list.width
                        spacing: 3
                        Label {
                            text: modelData.role === "user" ? "> YOU"
                                : modelData.role === "error" ? "! ERROR"
                                : "> " + (Chat.provider === "claude" ? "CLAUDE" : "LOCAL")
                            color: modelData.role === "user" ? Theme.textDim : (modelData.role === "error" ? Theme.accent : Theme.ok)
                            font.pixelSize: Theme.fontSmall
                        }
                        TextEdit {
                            width: parent.width
                            text: modelData.text
                            textFormat: modelData.role === "assistant" ? TextEdit.MarkdownText : TextEdit.PlainText
                            readOnly: true
                            selectByMouse: true
                            wrapMode: TextEdit.Wrap
                            color: Theme.text
                            selectionColor: Theme.accent
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize
                        }
                    }

                    // respuesta local escribiéndose
                    footer: Column {
                        width: list.width
                        visible: Chat.live !== ""
                        height: visible ? implicitHeight + 12 : 0
                        topPadding: 12
                        spacing: 3
                        Label { text: "> LOCAL"; color: Theme.ok; font.pixelSize: Theme.fontSmall }
                        TextEdit {
                            width: parent.width
                            text: Chat.live + " ▌"
                            textFormat: TextEdit.MarkdownText
                            readOnly: true
                            wrapMode: TextEdit.Wrap
                            color: Theme.text
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize
                            onTextChanged: Qt.callLater(() => list.positionViewAtEnd())
                        }
                    }

                    Label {
                        anchors.centerIn: parent
                        visible: list.count === 0 && Chat.live === ""
                        horizontalAlignment: Text.AlignHCenter
                        text: "ASK ANYTHING\nEnter send · Shift+Enter new line · Esc close"
                        color: Theme.textDim
                        font.pixelSize: Theme.fontSmall
                    }
                }

                // "pensando…"
                Label {
                    visible: Chat.busy && Chat.live === ""
                    text: "▌ thinking" + ".".repeat(dots.n)
                    color: Theme.accent
                    font.pixelSize: Theme.fontSmall
                    Timer { id: dots; property int n: 0; interval: 350; repeat: true; running: Chat.busy; onTriggered: n = (n + 1) % 4 }
                }

                // entrada
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Math.min(120, input.contentHeight + 16)
                    color: Theme.surface
                    border.width: Theme.borderWidth
                    border.color: input.activeFocus ? Theme.accent : Theme.border

                    Label {
                        x: 8; y: 8
                        text: ">"
                        color: Theme.accent
                    }
                    TextEdit {
                        id: input
                        anchors.fill: parent
                        anchors.margins: 8
                        anchors.leftMargin: 22
                        color: Theme.text
                        selectionColor: Theme.accent
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSize
                        wrapMode: TextEdit.Wrap
                        // Enter envía; Shift+Enter = salto de línea
                        Keys.onReturnPressed: e => {
                            if (e.modifiers & Qt.ShiftModifier) { e.accepted = false; return; }
                            Chat.send(text);
                            text = "";
                        }
                        Keys.onEscapePressed: Ui.chat = false
                    }
                }
            }
        }
    }
}
