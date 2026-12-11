// SettingsPanel — Super+I (o SETTINGS en el centro de control): ajustes del shell sin tocar código.
// Todo se aplica al momento y se guarda solo (Settings.qml). Esc o clic fuera para cerrar.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.components
import qs.services

PanelWindow {
    id: win
    WlrLayershell.namespace: "mi-shell-settings"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Ui.settings ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 760
    implicitHeight: Math.min(980, content.implicitHeight + 2 * 20)
    color: "transparent"
    visible: Ui.settings

    HyprlandFocusGrab {
        active: Ui.settings
        windows: [win]
        onCleared: Ui.settings = false
    }
    onVisibleChanged: if (visible) { walls.running = true; box.forceActiveFocus(); addQuery.text = ""; }

    // fondos disponibles (sin las versiones ASCII, que van con Super+W)
    property var wallpapers: []
    Process {
        id: walls
        // carpetas: la de los dotfiles (dotfiles/wallpapers, junto al shell), ~/.local/share/wallpapers y
        // ~/Pictures/Wallpapers. Si el mismo nombre está en varias, solo una vez
        command: ["sh", "-c", 'for d in "$(readlink -f "$1/../../wallpapers")" "$HOME/.local/share/wallpapers" "$(xdg-user-dir PICTURES 2>/dev/null || echo $HOME/Pictures)/Wallpapers"; do ' +
                  '[ -d "$d" ] && find "$d" -maxdepth 1 -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \\) ! -iname "*ascii*"; done | awk -F/ \'!seen[$NF]++\'',
                  "sh", Quickshell.shellDir]
        stdout: StdioCollector { onStreamFinished: win.wallpapers = text.split("\n").filter(l => l !== "") }
    }

    // apps para añadir al dock
    readonly property var addable: {
        const q = addQuery.text.trim().toLowerCase();
        if (q === "") return [];
        return DesktopEntries.applications.values
            .filter(a => !a.noDisplay && !Settings.dockApps.includes(a.id) && a.name.toLowerCase().includes(q))
            .slice(0, 6);
    }

    component Head: Label {
        Layout.topMargin: 6
        font.pixelSize: Theme.fontSmall
        color: Theme.textDim
        font.letterSpacing: 1
    }
    component Toggle: RowLayout {
        id: tg
        property string text: ""
        property string hint: ""
        property bool checked: false
        signal toggled()
        Layout.fillWidth: true
        spacing: 10
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Label { text: tg.text; font.pixelSize: Theme.fontSize }
            Label { text: tg.hint; visible: tg.hint !== ""; color: Theme.textDim; font.pixelSize: Theme.fontSmall }
        }
        Item { Layout.fillWidth: true }          // empuja el interruptor a la derecha: todos alineados
        Btn { text: tg.checked ? "ON" : "OFF"; active: tg.checked; implicitWidth: 52; onClicked: tg.toggled() }
    }

    Box {
        id: box
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Ui.settings = false

        Flickable {
            anchors.fill: parent
            anchors.margins: 20
            contentHeight: content.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: content
                width: parent.width
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        text: "SETTINGS"
                        font.family: Theme.fontDot
                        font.pixelSize: 30
                        font.weight: Font.Black
                    }
                    Label {
                        Layout.leftMargin: 12
                        Layout.alignment: Qt.AlignBottom
                        Layout.bottomMargin: 5
                        text: "CHANGES APPLY AND SAVE INSTANTLY"
                        color: Theme.textDim
                        font.pixelSize: Theme.fontSmall
                        font.letterSpacing: 1
                    }
                    Item { Layout.fillWidth: true }
                    Btn { text: "RESET ALL"; danger: true; onClicked: Settings.reset() }
                    Btn { text: "✕"; onClicked: Ui.settings = false }
                }

                // ── acento ──
                Section { Layout.fillWidth: true; title: "accent color" }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: Settings.accents
                        Rectangle {
                            id: sw
                            required property var modelData
                            readonly property bool current: Settings.accent.toLowerCase() === modelData.color
                            Layout.fillWidth: true
                            implicitHeight: 58
                            color: Theme.surface
                            border.width: current ? 2 : Theme.borderWidth
                            border.color: current ? modelData.color : (swArea.containsMouse ? Theme.textDim : Theme.border)
                            Rectangle { x: 8; y: 8; width: parent.width - 16; height: 22; color: sw.modelData.color }
                            Label {
                                x: 8; y: 36
                                text: (sw.current ? "● " : "") + sw.modelData.name
                                font.pixelSize: 9
                                font.letterSpacing: 1
                                color: sw.current ? Theme.text : Theme.textDim
                            }
                            MouseArea { id: swArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Settings.accent = sw.modelData.color }
                        }
                    }
                }

                // ── fondo ──
                Section { Layout.fillWidth: true; title: "wallpaper · " + win.wallpapers.length }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: win.wallpapers
                        Rectangle {
                            id: wp
                            required property string modelData
                            readonly property bool current: Settings.wallpaper === modelData
                            width: 168; height: 112
                            color: Theme.surface
                            border.width: current ? 2 : Theme.borderWidth
                            border.color: current ? Theme.accent : (wpArea.containsMouse ? Theme.textDim : Theme.border)
                            Image {
                                anchors.fill: parent
                                anchors.margins: 4
                                anchors.bottomMargin: 20
                                source: "file://" + wp.modelData
                                sourceSize: Qt.size(320, 180)
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                            Label {
                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 4 }
                                text: (wp.current ? "● " : "") + wp.modelData.split("/").pop()
                                font.pixelSize: 9
                                color: wp.current ? Theme.text : Theme.textDim
                            }
                            MouseArea { id: wpArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Settings.wallpaper = wp.modelData }
                        }
                    }
                }
                Label {
                    text: "Add images to dotfiles/wallpapers, ~/.local/share/wallpapers or ~/Pictures/Wallpapers · Super+W switches to the ASCII version"
                    color: Theme.textDim
                    font.pixelSize: Theme.fontSmall
                }

                // ── dock ──
                Section { Layout.fillWidth: true; title: "dock apps" }
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: Settings.dockApps
                        Rectangle {
                            id: chip
                            required property string modelData
                            required property int index
                            readonly property var entry: Config.entry(modelData)
                            width: chipRow.implicitWidth + 16
                            height: 34
                            color: Theme.surface
                            border.width: Theme.borderWidth
                            border.color: Theme.border
                            Row {
                                id: chipRow
                                anchors.centerIn: parent
                                spacing: 8
                                Label {      // mover a la izquierda
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: chip.index > 0
                                    text: "‹"
                                    color: Theme.textDim
                                    MouseArea { anchors.fill: parent; anchors.margins: -5; cursorShape: Qt.PointingHandCursor
                                        onClicked: { const l = Settings.dockApps.slice(); [l[chip.index - 1], l[chip.index]] = [l[chip.index], l[chip.index - 1]]; Settings.dockApps = l; } }
                                }
                                AppIcon { anchors.verticalCenter: parent.verticalCenter; size: 18; icon: chip.entry ? chip.entry.icon : ""; fallback: chip.modelData }
                                Label { anchors.verticalCenter: parent.verticalCenter; text: chip.entry ? chip.entry.name : chip.modelData; font.pixelSize: Theme.fontSmall }
                                Label {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "✕"
                                    color: rmArea.containsMouse ? Theme.accent : Theme.textDim
                                    font.pixelSize: Theme.fontSmall
                                    MouseArea { id: rmArea; anchors.fill: parent; anchors.margins: -5; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: Settings.dockApps = Settings.dockApps.filter(x => x !== chip.modelData) }
                                }
                            }
                        }
                    }
                }
                Field {
                    id: addQuery
                    Layout.fillWidth: true
                    hint: "+ add an app to the dock: type its name"
                    onSubmit: if (win.addable.length) { Settings.dockApps = Settings.dockApps.concat([win.addable[0].id]); input.text = ""; }
                }
                Repeater {
                    model: win.addable
                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 30
                        color: addArea.containsMouse ? Theme.surfaceHi : Theme.surface
                        border.width: Theme.borderWidth
                        border.color: Theme.border
                        AppIcon { x: 8; anchors.verticalCenter: parent.verticalCenter; size: 18; icon: modelData.icon; fallback: modelData.name }
                        Label { x: 34; anchors.verticalCenter: parent.verticalCenter; text: modelData.name; font.pixelSize: Theme.fontSmall }
                        Label { anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; text: "+ ADD"; color: Theme.accent; font.pixelSize: Theme.fontSmall }
                        MouseArea { id: addArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { Settings.dockApps = Settings.dockApps.concat([modelData.id]); addQuery.text = ""; } }
                    }
                }

                // ── barra ──
                Section { Layout.fillWidth: true; title: "bar" }
                Toggle {
                    Layout.fillWidth: true
                    text: "Clock seconds"
                    hint: "Off = the bar redraws once a minute instead of every second"
                    checked: Settings.clockSeconds
                    onToggled: Settings.clockSeconds = !Settings.clockSeconds
                }
                Toggle {
                    Layout.fillWidth: true
                    text: "CPU · GPU · RAM sensors"
                    hint: "Temperatures and usage on the right side of the bar"
                    checked: Settings.showSensors
                    onToggled: Settings.showSensors = !Settings.showSensors
                }

                // ── notificaciones: cuánto se guarda el historial ──
                Section { Layout.fillWidth: true; title: "notification history · kept " + Settings.notifDays + (Settings.notifDays === 1 ? " day" : " days") }
                RowLayout {
                    spacing: 6
                    Repeater {
                        model: [1, 3, 7, 30]
                        Btn {
                            required property int modelData
                            text: modelData + (modelData === 1 ? " DAY" : " DAYS")
                            active: Settings.notifDays === modelData
                            onClicked: Settings.notifDays = modelData
                        }
                    }
                    Label { text: Notifs.history.length + " saved"; color: Theme.textDim; font.pixelSize: Theme.fontSmall; Layout.leftMargin: 6 }
                }

                // ── luz nocturna ──
                Section { Layout.fillWidth: true; title: "night light · " + Settings.nightTemp + " K" }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Label { text: "WARM"; color: Theme.warn; font.pixelSize: Theme.fontSmall }
                    Slider {
                        Layout.fillWidth: true
                        // 2500 K (muy cálido) … 6000 K (casi neutro)
                        value: (Settings.nightTemp - 2500) / 3500
                        onMoved: v => Settings.nightTemp = Math.round((2500 + v * 3500) / 100) * 100
                    }
                    Label { text: "COOL"; color: Theme.textDim; font.pixelSize: Theme.fontSmall }
                    Btn { text: Extras.night ? "ON" : "OFF"; active: Extras.night; enabled: !Extras.nightMissing; onClicked: Extras.setNight(!Extras.night) }
                }

                // ── tiempo ──
                Section { Layout.fillWidth: true; title: "weather" }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Field {
                        id: place
                        Layout.fillWidth: true
                        hint: Settings.weatherLocation === "" ? "city (empty = from your IP" + (Weather.place ? ": " + Weather.place : "") + ") · Enter saves"
                                                              : Settings.weatherLocation + " · type another city, Enter saves"
                        onSubmit: { Settings.weatherLocation = input.text.trim(); input.text = ""; weatherDelay.restart(); }
                    }
                    Btn { text: "AUTO"; visible: Settings.weatherLocation !== ""; onClicked: { Settings.weatherLocation = ""; weatherDelay.restart(); } }
                    Label {
                        visible: Weather.ok
                        text: Weather.icon + " " + Weather.temp + "° " + Weather.place.toUpperCase()
                        color: Theme.textDim
                        font.pixelSize: Theme.fontSmall
                    }
                }
                Timer { id: weatherDelay; interval: 200; onTriggered: Weather.refresh() }
            }
        }
    }
}
