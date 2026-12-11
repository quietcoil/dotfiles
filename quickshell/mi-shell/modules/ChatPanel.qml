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
                    Btn { text: "STOP"; visible: Chat.busy; danger: true; onClicked: Chat.stop() }
                    Btn { text: "NEW"; onClicked: { Chat.reset(); input.forceActiveFocus(); } }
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
                        id: msg
                        required property var modelData
                        width: list.width
                        spacing: 3
                        property bool copied: false
                        HoverHandler { id: msgHover }
                        Item {
                            width: parent.width
                            height: who.implicitHeight
                            Label {
                                id: who
                                text: msg.modelData.role === "user" ? "> YOU"
                                    : msg.modelData.role === "error" ? "! ERROR"
                                    : "> " + (Chat.provider === "claude" ? "CLAUDE" : "LOCAL")
                                color: msg.modelData.role === "user" ? Theme.textDim : (msg.modelData.role === "error" ? Theme.accent : Theme.ok)
                                font.pixelSize: Theme.fontSmall
                            }
                            Label {        // copiar el mensaje (texto tal cual, con su markdown)
                                anchors.right: parent.right
                                visible: msgHover.hovered || msg.copied
                                text: msg.copied ? "COPIED" : "COPY"
                                color: copyArea.containsMouse || msg.copied ? Theme.accent : Theme.textDim
                                font.pixelSize: Theme.fontSmall
                                MouseArea {
                                    id: copyArea
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: { Quickshell.execDetached(["wl-copy", "--", msg.modelData.text]); msg.copied = true; copiedTimer.restart(); }
                                }
                                Timer { id: copiedTimer; interval: 1200; onTriggered: msg.copied = false }
                            }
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
                        text: "ASK ANYTHING\nEnter send · Shift+Enter new line · ↑ last question\nEsc stop / close"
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
                        property int back: 0            // ↑ / ↓: preguntas anteriores
                        Keys.onReturnPressed: e => {
                            if (e.modifiers & Qt.ShiftModifier) { e.accepted = false; return; }
                            if (Chat.busy) return;
                            Chat.send(text);
                            text = ""; back = 0;
                        }
                        Keys.onUpPressed: e => {
                            const a = Chat.asked;
                            if ((text !== "" && back === 0) || cursorRectangle.y > 2 || back >= a.length) { e.accepted = false; return; }
                            back++; text = a[a.length - back]; cursorPosition = text.length;
                        }
                        Keys.onDownPressed: e => {
                            if (back === 0) { e.accepted = false; return; }
                            const a = Chat.asked;
                            back--; text = back === 0 ? "" : a[a.length - back]; cursorPosition = text.length;
                        }
                        Keys.onEscapePressed: { if (Chat.busy) Chat.stop(); else Ui.chat = false; }
                    }
                }
            }
        }
    }
}
