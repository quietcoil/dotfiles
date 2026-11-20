// Overview — Super+Tab: todas las ventanas de los escritorios 1, 2, 3…, con vista en directo.
// (El espacio de código va aparte: Super+D, modules/CodeView.qml.) Clic = ir a esa ventana. Esc = cerrar.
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
    WlrLayershell.namespace: "mi-shell-overview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Ui.overview ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: Ui.overview

    onVisibleChanged: if (visible) Hyprland.refreshToplevels()

    // escritorios con ventanas, en orden
    readonly property var spaces: Hyprland.workspaces.values
        .filter(w => w.id > 0 && w.toplevels.values.length > 0)
        .sort((a, b) => a.id - b.id)

    function go(t) {
        Ui.overview = false;
        Hyprland.dispatch('hl.dsp.focus({ window = "address:0x' + t.address + '" })');
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.88)
        focus: true
        Keys.onEscapePressed: Ui.overview = false
        MouseArea { anchors.fill: parent; onClicked: Ui.overview = false }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 40
            anchors.topMargin: Theme.barHeight + 24
            spacing: 18

            RowLayout {
                Label {
                    text: "WINDOWS"
                    font.family: Theme.fontDot
                    font.pixelSize: 30
                    font.weight: Font.Black
                }
                Label {
                    Layout.leftMargin: 14
                    text: win.spaces.reduce((n, w) => n + w.toplevels.values.length, 0) + " WINDOWS · " + win.spaces.length + " WORKSPACES   ·   click = go · esc = close"
                    color: Theme.textDim
                    font.pixelSize: Theme.fontSmall
                }
            }

            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: rows.implicitHeight
                clip: true

                Column {
                    id: rows
                    width: parent.width
                    spacing: 22

                    Repeater {
                        model: win.spaces
                        delegate: Column {
                            id: space
                            required property var modelData
                            width: rows.width
                            spacing: 8

                            Section {
                                width: parent.width
                                title: "workspace " + ("0" + space.modelData.id).slice(-2)
                                       + (space.modelData.focused ? "  ◂ current" : "")
                            }
                            Flow {
                                width: parent.width
                                spacing: 12
                                Repeater {
                                    model: space.modelData.toplevels.values
                                    delegate: Rectangle {
                                        id: card
                                        required property var modelData
                                        readonly property bool isActive: Hyprland.activeToplevel === modelData
                                        width: 340
                                        height: 230
                                        color: Theme.surface
                                        border.width: isActive ? 2 : Theme.borderWidth
                                        border.color: isActive ? Theme.accent : (cardArea.containsMouse ? Theme.text : Theme.border)

                                        // vista en directo de la ventana
                                        ScreencopyView {
                                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
                                            height: 186
                                            captureSource: card.modelData.wayland
                                            live: win.visible
                                            constraintSize: Qt.size(width, height)
                                        }
                                        Label {
                                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8 }
                                            text: ((card.modelData.wayland && card.modelData.wayland.appId) || "?").toUpperCase()
                                                  + "  ·  " + card.modelData.title
                                            font.pixelSize: Theme.fontSmall
                                            color: card.isActive ? Theme.text : Theme.textDim
                                        }
                                        MouseArea {
                                            id: cardArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: win.go(card.modelData)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
