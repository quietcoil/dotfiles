// Help — Super+H or Super+F1 (or "? KEYS" in the control center): every shortcut at a glance.
// Esc, H, Super+F1 or a click outside closes it. If you change a shortcut in hypr/hyprland.lua, change it here too.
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
    WlrLayershell.namespace: "mi-shell-help"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Ui.help ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 1220
    implicitHeight: grid.implicitHeight + 110
    color: "transparent"
    visible: Ui.help

    HyprlandFocusGrab {
        active: Ui.help
        windows: [win]
        onCleared: Ui.help = false
    }
    onVisibleChanged: if (visible) box.forceActiveFocus()

    readonly property var groups: [
        { title: "shell", keys: [
            ["Super+R", "launcher · = calc > run ? web / files : emoji # clip"],
            ["Super+A", "AI chat (Claude / local)"],
            ["Super+N", "notes + clipboard"],
            ["Super+Tab", "all windows (drag / 1-9 to move)"],
            ["Super+D", "dev workspace + projects"],
            ["Super+Esc", "control center"],
            ["Super+L", "lock"],
            ["Super+W", "wallpaper normal ⇄ ASCII"],
            ["Super+I", "settings (accent, wallpaper, dock…)"],
            ["Super+H", "this help (also Super+F1)"]
        ]},
        { title: "apps", keys: [
            ["Super+Enter", "terminal (kitty)"],
            ["Super+Q", "terminal (kitty)"],
            ["Super+E", "file manager"],
            ["Super+B", "browser"],
            ["Print", "screenshot · full screen"],
            ["Super+Shift+S", "screenshot · area"],
            ["Super+Shift+E", "screenshot · area + draw"],
            ["Super+Shift+T", "copy text from area (OCR)"],
            ["Super+Shift+P", "color picker"],
            ["Super+Shift+R", "record screen · again = stop"],
            ["Super+Shift+G", "game mode · CPU at full speed, no popups"]
        ]},
        { title: "windows", keys: [
            ["Super+C", "close"],
            ["Super+Shift+C", "kill the whole app"],
            ["Super+V", "float / tile"],
            ["Super+F", "fullscreen"],
            ["Super+M", "maximize"],
            ["Super+J", "flip split"],
            ["Super+←↑↓→", "focus"],
            ["Super+Shift+←↑↓→", "move / swap tile"],
            ["Super+drag", "move · right button: resize"],
            ["Super+G+,+.", "tab group · prev · next"]
        ]},
        { title: "workspaces", keys: [
            ["Super+1-9", "go to workspace"],
            ["Super+Shift+1-9", "send window there"],
            ["Super+Shift+D", "send window to dev (5)"],
            ["Super+wheel", "next / previous"]
        ]},
        { title: "media", keys: [
            ["Vol keys", "volume (on-screen bar)"],
            ["Light keys", "screen brightness (laptops)"],
            ["Media keys", "play · next · previous"],
            ["Bar wheel", "music: track · sound: volume"],
            ["Bar click", "sound / mic: mute"],
            ["Dock middle", "new window of that app"]
        ]}
    ]

    Box {
        id: box
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Ui.help = false
        Keys.onPressed: e => { if (e.key === Qt.Key_F1 || e.key === Qt.Key_H) { Ui.help = false; e.accepted = true; } }

        RowLayout {
            id: head
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
            Label {
                text: "KEYS"
                font.family: Theme.fontDot
                font.pixelSize: 30
                font.weight: Font.Black
            }
            Label {
                Layout.leftMargin: 12
                Layout.alignment: Qt.AlignBottom
                Layout.bottomMargin: 5
                text: "SUPER = WINDOWS KEY  ·  ESC CLOSES"
                color: Theme.textDim
                font.pixelSize: Theme.fontSmall
                font.letterSpacing: 1
            }
            Item { Layout.fillWidth: true }
            Btn { text: "✕"; onClicked: Ui.help = false }
        }

        GridLayout {
            id: grid
            anchors { left: parent.left; right: parent.right; top: head.bottom; margins: 20; topMargin: 18 }
            columns: 3
            columnSpacing: 28
            rowSpacing: 18

            Repeater {
                model: win.groups
                ColumnLayout {
                    id: group
                    required property var modelData
                    Layout.alignment: Qt.AlignTop
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: 5
                    Section { Layout.fillWidth: true; title: group.modelData.title }
                    Repeater {
                        model: group.modelData.keys
                        RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: 8
                            // the keys, each in its own box
                            Row {
                                Layout.preferredWidth: 124
                                spacing: 3
                                Repeater {
                                    model: modelData[0].split("+")
                                    Rectangle {
                                        required property string modelData
                                        visible: modelData !== ""
                                        width: k.implicitWidth + 8
                                        height: 18
                                        color: Theme.surfaceHi
                                        border.width: Theme.borderWidth
                                        border.color: modelData === "Super" ? Theme.accent : Theme.border
                                        Label { id: k; anchors.centerIn: parent; text: modelData; font.pixelSize: 9 }
                                    }
                                }
                            }
                            Label {
                                Layout.fillWidth: true
                                text: modelData[1]
                                color: Theme.textDim
                                font.pixelSize: Theme.fontSmall
                            }
                        }
                    }
                }
            }
        }
    }
}
