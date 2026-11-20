// CodeView — Super+D: el espacio de código, aparte de los escritorios 1, 2, 3…
//  izquierda: tus proyectos (~/Projects) con rama y cambios; abre Claude, terminal o VS Code
//  derecha:   las sesiones del espacio de código, en directo (rojo = el agente te espera,
//             verde = terminó). Clic = ir a esa ventana. ✕ = cerrarla.
// Las ventanas viven en el escritorio especial "code" (Super+Shift+D lleva ahí la actual).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.components
import qs.services

PanelWindow {
    id: win
    WlrLayershell.namespace: "mi-shell-code"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Ui.code ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: Ui.code

    onVisibleChanged: if (visible) { Projects.refresh(); Hyprland.refreshToplevels(); sel = 0; }

    readonly property var space: Hyprland.workspaces.values.find(w => w.name === "special:code") ?? null
    readonly property var sessions: space ? space.toplevels.values : []
    property int sel: 0                                  // proyecto seleccionado (teclado)

    function go(t) {
        Ui.code = false;
        Hyprland.dispatch('hl.dsp.focus({ window = "address:0x' + t.address + '" })');
    }
    function open(fn, p) { Ui.code = false; fn(p); }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.9)
        focus: true
        Keys.onEscapePressed: Ui.code = false
        Keys.onUpPressed: win.sel = Math.max(0, win.sel - 1)
        Keys.onDownPressed: win.sel = Math.min(Projects.list.length - 1, win.sel + 1)
        Keys.onReturnPressed: if (Projects.list[win.sel]) win.open(Projects.claude, Projects.list[win.sel])
        Keys.onPressed: e => {
            const p = Projects.list[win.sel];
            if (!p) return;
            if (e.key === Qt.Key_T) win.open(Projects.terminal, p);
            else if (e.key === Qt.Key_E) win.open(Projects.editor, p);
        }
        MouseArea { anchors.fill: parent; onClicked: Ui.code = false }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 40
            anchors.topMargin: Theme.barHeight + 24
            spacing: 32

            // ───────────── PROYECTOS ─────────────
            ColumnLayout {
                Layout.preferredWidth: 400
                Layout.fillHeight: true
                spacing: 10

                RowLayout {
                    Label {
                        text: "</> CODE"
                        font.family: Theme.fontDot
                        font.pixelSize: 30
                        font.weight: Font.Black
                    }
                    Item { Layout.fillWidth: true }
                    Btn { text: "SHOW SPACE"; onClicked: { Ui.code = false; Projects.toggleSpace(); } }
                }
                Label {
                    text: "↑↓ select · enter claude · T terminal · E editor · esc close"
                    color: Theme.textDim
                    font.pixelSize: Theme.fontSmall
                }
                Section { Layout.fillWidth: true; title: "projects · " + Config.projectsDir.replace(Config.home, "~") }

                ListView {
                    id: plist
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 6
                    model: Projects.list
                    currentIndex: win.sel
                    delegate: Rectangle {
                        id: proj
                        required property var modelData
                        required property int index
                        readonly property bool current: index === win.sel
                        width: plist.width
                        height: 74
                        color: current ? Theme.surfaceHi : Theme.surface
                        border.width: Theme.borderWidth
                        border.color: current ? Theme.accent : Theme.border
                        Rectangle { visible: proj.current; width: 2; height: parent.height; color: Theme.accent }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: win.sel = proj.index
                        }
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 6
                            RowLayout {
                                Layout.fillWidth: true
                                Label { text: proj.modelData.name; font.bold: true; font.pixelSize: 14 }
                                Item { Layout.fillWidth: true }
                                Label {
                                    text: proj.modelData.branch === "-" ? "no git"
                                        : " " + proj.modelData.branch
                                    color: Theme.textDim
                                    font.pixelSize: Theme.fontSmall
                                }
                                Label {
                                    visible: proj.modelData.changes > 0
                                    text: "●" + proj.modelData.changes
                                    color: Theme.warn
                                    font.pixelSize: Theme.fontSmall
                                }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                Label {
                                    Layout.fillWidth: true
                                    text: proj.modelData.last === "-" ? "" : proj.modelData.last
                                    color: Theme.textDim
                                    font.pixelSize: Theme.fontSmall
                                }
                                Btn { text: "CLAUDE"; active: proj.current; onClicked: win.open(Projects.claude, proj.modelData) }
                                Btn { text: ">_";     onClicked: win.open(Projects.terminal, proj.modelData) }
                                Btn { text: "EDITOR"; onClicked: win.open(Projects.editor, proj.modelData) }
                            }
                        }
                    }
                    Label {
                        anchors.centerIn: parent
                        visible: plist.count === 0
                        text: "NO PROJECTS IN " + Config.projectsDir.replace(Config.home, "~")
                        color: Theme.textDim
                        font.pixelSize: Theme.fontSmall
                    }
                }
            }

            // ───────────── SESIONES ─────────────
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                Label {
                    text: win.sessions.length + " SESSIONS IN CODE SPACE"
                    color: Theme.textDim
                    font.pixelSize: Theme.fontSmall
                    font.letterSpacing: 1
                    Layout.topMargin: 14
                }
                Section { Layout.fillWidth: true; title: "sessions" }

                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: flow.implicitHeight
                    clip: true

                    Flow {
                        id: flow
                        width: parent.width
                        spacing: 12

                        Repeater {
                            model: win.sessions
                            delegate: Rectangle {
                                id: card
                                required property var modelData
                                readonly property string agent: Agents.windowKind(modelData.address)
                                readonly property bool isActive: Hyprland.activeToplevel === modelData
                                width: 400
                                height: 262
                                color: Theme.surface
                                border.width: agent !== "" ? 2 : (isActive ? 2 : Theme.borderWidth)
                                border.color: agent === "waiting" ? Theme.accent
                                            : agent === "done" ? Theme.ok
                                            : isActive ? Theme.text
                                            : (cardArea.containsMouse ? Theme.textDim : Theme.border)
                                SequentialAnimation on opacity {
                                    running: card.agent === "waiting"
                                    loops: Animation.Infinite
                                    onRunningChanged: if (!running) card.opacity = 1
                                    NumberAnimation { to: 0.5; duration: 600; easing.type: Easing.InOutSine }
                                    NumberAnimation { to: 1.0; duration: 600; easing.type: Easing.InOutSine }
                                }

                                ScreencopyView {
                                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
                                    height: 218
                                    captureSource: card.modelData.wayland
                                    live: win.visible
                                    constraintSize: Qt.size(width, height)
                                }
                                RowLayout {
                                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8 }
                                    Label {
                                        text: card.agent === "waiting" ? "● NEEDS YOU"
                                            : card.agent === "done" ? "● DONE" : ""
                                        visible: text !== ""
                                        color: card.agent === "waiting" ? Theme.accent : Theme.ok
                                        font.pixelSize: Theme.fontSmall
                                    }
                                    Label {
                                        Layout.fillWidth: true
                                        text: card.modelData.title
                                        color: card.isActive ? Theme.text : Theme.textDim
                                        font.pixelSize: Theme.fontSmall
                                    }
                                }
                                MouseArea {
                                    id: cardArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.go(card.modelData)
                                }
                                Btn {
                                    anchors { top: parent.top; right: parent.right; margins: 10 }
                                    text: "✕"
                                    danger: true
                                    onClicked: if (card.modelData.wayland) card.modelData.wayland.close()
                                }
                            }
                        }
                    }

                    Label {
                        anchors.centerIn: parent
                        visible: win.sessions.length === 0
                        horizontalAlignment: Text.AlignHCenter
                        text: "NO SESSIONS YET\nopen Claude on a project →  it lands here, outside workspaces 1–9"
                        color: Theme.textDim
                        font.pixelSize: Theme.fontSmall
                    }
                }
            }
        }
    }
}
