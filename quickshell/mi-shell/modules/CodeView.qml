// CodeView — side bar of the dev workspace (Config.codeWorkspace, number 5).
// Super+D: takes you to that workspace and opens the bar; when already there, opens or closes it.
//  top:     your projects (~/Projects) with branch and changes; opens Claude, a terminal or VS Code
//  bottom:  the workspace's windows, live (red = the agent is waiting for you,
//           green = done). Click = go to that window. ✕ = close it.
// It reserves its space on the left: windows are placed next to it, not under it.
// Only shown on the dev workspace; when you come back, it's as you left it.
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
    readonly property bool here: Hyprland.focusedWorkspace?.id === Config.codeWorkspace
    WlrLayershell.namespace: "mi-shell-code"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    anchors { top: true; bottom: true; left: true }
    margins { top: 8; bottom: 8; left: 8 }
    implicitWidth: 380
    exclusiveZone: implicitWidth + 4
    color: "transparent"
    visible: Ui.code && here

    onVisibleChanged: if (visible) { Projects.refresh(); Hyprland.refreshToplevels(); sel = 0; box.forceActiveFocus(); }

    readonly property var space: Hyprland.workspaces.values.find(w => w.id === Config.codeWorkspace) ?? null
    readonly property var sessions: space ? space.toplevels.values : []
    property int sel: 0                                  // selected project (keyboard)

    function go(t) {
        Hyprland.dispatch('hl.dsp.focus({ window = "address:0x' + t.address + '" })');
    }
    function open(fn, p) { fn(p); }

    Box {
        id: box
        anchors.fill: parent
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

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.pad
            spacing: 10

            // ───────────── PROJECTS ─────────────
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                RowLayout {
                    Label {
                        text: "</> CODE"
                        font.family: Theme.fontDot
                        font.pixelSize: 24
                        font.weight: Font.Black
                    }
                    Item { Layout.fillWidth: true }
                    Btn { text: "✕"; onClicked: Ui.code = false }
                }
                Label {
                    text: "↑↓ · enter claude · T terminal · E editor · esc"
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

            // ───────────── WORKSPACE WINDOWS ─────────────
            Section { Layout.fillWidth: true; title: "on this desktop · " + win.sessions.length }
            ListView {
                id: slist
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, 34 * 8)
                clip: true
                spacing: 4
                model: win.sessions
                delegate: Rectangle {
                    id: card
                    required property var modelData
                    readonly property string agent: Agents.windowKind(modelData.address)
                    readonly property bool isActive: Hyprland.activeToplevel === modelData
                    width: slist.width
                    height: 30
                    color: cardArea.containsMouse ? Theme.surfaceHi : Theme.surface
                    border.width: agent !== "" || isActive ? 2 : Theme.borderWidth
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
                    RowLayout {
                        anchors { fill: parent; leftMargin: 8; rightMargin: 4 }
                        spacing: 6
                        Label {
                            text: card.agent === "waiting" ? "●" : card.agent === "done" ? "●" : ""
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
                        Btn {
                            text: "✕"
                            danger: true
                            implicitHeight: 22
                            onClicked: if (card.modelData.wayland) card.modelData.wayland.close()
                        }
                    }
                    MouseArea {
                        id: cardArea
                        anchors { fill: parent; rightMargin: 34 }
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.go(card.modelData)
                    }
                }
                Label {
                    anchors.centerIn: parent
                    visible: slist.count === 0
                    text: "EMPTY · open Claude on a project ↑"
                    color: Theme.textDim
                    font.pixelSize: Theme.fontSmall
                }
            }
        }
    }
}
