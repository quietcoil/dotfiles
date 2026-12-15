// ControlCenter — drops down from the bar's ▾ tab (or Super+Escape).
// Audio, Bluetooth, network, system shortcuts and power.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Networking
import qs
import qs.components
import qs.services

PanelWindow {
    id: win
    WlrLayershell.namespace: "mi-shell-control"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Ui.control ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; right: true }
    margins { top: Theme.barHeight; right: 8 }
    implicitWidth: 380
    // never taller than the screen: if it doesn't fit, the content scrolls
    readonly property int maxH: (screen ? screen.height : 1080) - Theme.barHeight - 16
    implicitHeight: Math.min(content.implicitHeight + 2 * Theme.pad, maxH)
    color: "transparent"
    visible: Ui.control

    // click outside = close
    HyprlandFocusGrab {
        active: Ui.control
        windows: [win]
        onCleared: Ui.control = false
    }

    readonly property var adapter: Bluetooth.defaultAdapter
    onVisibleChanged: if (visible) { Notifs.seen(); histOpen = false; outOpen = false; Backups.refresh(); flick.contentY = 0; }
    property bool histOpen: false      // history expanded (otherwise only the last 3)
    property bool outOpen: false       // list of audio outputs expanded
    readonly property int histPeek: 3
    property string confirm: ""        // power action waiting for confirmation

    Box {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Ui.control = false

        Flickable {
            id: flick
            anchors.fill: parent
            contentHeight: content.implicitHeight + 2 * Theme.pad
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            clip: true

        ColumnLayout {
            id: content
            x: Theme.pad
            y: Theme.pad
            width: flick.width - 2 * Theme.pad
            spacing: Theme.gap

            RowLayout {
                Layout.fillWidth: true
                Label {
                    text: "CONTROL"
                    font.family: Theme.fontDot
                    font.pixelSize: 22
                    font.weight: Font.Black
                }
                Item { Layout.fillWidth: true }
                Label {
                    text: "up " + SysMon.uptime
                    visible: SysMon.uptime !== ""
                    color: Theme.textDim
                    font.pixelSize: Theme.fontSmall
                }
                Btn { text: "? KEYS"; onClicked: Ui.toggle("help") }
            }

            // ── quick toggles ──
            GridLayout {
                Layout.fillWidth: true
                columns: 3
                columnSpacing: 6
                rowSpacing: 6
                Tile {
                    Layout.fillWidth: true
                    icon: Notifs.dnd ? "󰂛" : "󰂚"
                    label: "DND"
                    sub: Notifs.dnd ? "only urgent" : "off"
                    on: Notifs.dnd
                    onClicked: Notifs.setDnd(!Notifs.dnd)
                }
                Tile {
                    Layout.fillWidth: true
                    icon: "󰅶"
                    label: "AWAKE"
                    sub: Extras.caffeine ? "no lock/sleep" : "off"
                    on: Extras.caffeine
                    onClicked: Extras.caffeine = !Extras.caffeine
                }
                Tile {
                    Layout.fillWidth: true
                    icon: "󰖔"
                    label: "NIGHT"
                    sub: Extras.nightMissing ? "not installed" : (Extras.night ? Config.nightTemp + " K" : "off")
                    on: Extras.night
                    enabled_: !Extras.nightMissing
                    onClicked: Extras.setNight(!Extras.night)
                }
                Tile {
                    Layout.fillWidth: true
                    icon: Audio.micMuted ? "󰍭" : "󰍬"
                    label: "MIC"
                    sub: Audio.micMuted ? "muted" : (Audio.recorders.length > 0 ? "in use" : "on")
                    on: Audio.micMuted
                    onClicked: Audio.toggleMic()
                }
                Tile {
                    Layout.fillWidth: true
                    icon: "󰑋"
                    label: "RECORD"
                    sub: Recorder.missing ? "need wf-recorder" : (Recorder.recording ? "● " + Recorder.fmt(Recorder.seconds) : "screen + sound")
                    on: Recorder.recording
                    enabled_: !Recorder.missing
                    onClicked: { Recorder.toggle(); if (Recorder.recording) Ui.control = false; }
                }
                Tile {
                    Layout.fillWidth: true
                    icon: Updates.updating ? "󰇚" : "󰚰"
                    label: "UPDATES"
                    sub: Updates.updating ? "running…" : Updates.checking ? "checking…"
                       : Updates.count === 0 ? "up to date" : Updates.count + " pending" + (Updates.aur.length ? " · " + Updates.aur.length + " AUR" : "")
                    on: Updates.count > 0
                    onClicked: { if (Updates.count > 0) { Updates.update(); Ui.control = false; } else Updates.check(); }
                }
                Tile {          // a wide strip: it's a "mode", not just another toggle
                    Layout.fillWidth: true
                    Layout.columnSpan: 3
                    icon: "󰊴"
                    label: "GAME MODE"
                    sub: Extras.game ? "CPU at full speed · no animations · popups · Super+Shift+G to exit" : "max FPS: CPU at full speed, no animations, blur or popups"
                    on: Extras.game
                    onClicked: Extras.setGame(!Extras.game)
                }
            }
            Label {
                Layout.fillWidth: true
                visible: Audio.recorders.length > 0
                text: "󰍬  RECORDING: " + Audio.recordingApps.toUpperCase()
                color: Theme.accent
                font.pixelSize: Theme.fontSmall
            }

            // ── AUDIO ──
            Section { Layout.fillWidth: true; title: "sound" }
            RowLayout {
                Layout.fillWidth: true
                Btn { text: Audio.muted ? "󰝟" : "󰕾"; fontSize: 14; active: Audio.muted; onClicked: Audio.toggleMute() }
                Slider {
                    Layout.fillWidth: true
                    value: Audio.volume
                    onMoved: v => Audio.setVolume(v)
                }
                Label { text: Math.round(Audio.volume * 100) + "%"; Layout.preferredWidth: 36 }
            }
            // output: one row with the current one; click = show the others
            Btn {
                Layout.fillWidth: true
                visible: Audio.sinks.length > 0
                text: (Audio.bluetooth ? "󰂯  " : "󰕾  ") + Audio.name + (Audio.sinks.length > 1 ? (win.outOpen ? "   ▴" : "   ▾") : "")
                // a selector, not a toggle: neutral (solid red is for things that are ON)
                onClicked: if (Audio.sinks.length > 1) win.outOpen = !win.outOpen
            }
            Repeater {
                model: win.outOpen ? Audio.sinks.filter(n => n !== Audio.sink) : []
                delegate: Btn {
                    required property var modelData
                    Layout.fillWidth: true
                    text: (modelData.name.startsWith("bluez") ? "󰂯  " : "󰕾  ") + Audio.shortName(modelData)
                    onClicked: { Audio.use(modelData); win.outOpen = false; }
                }
            }

            // mixer: volume of each app playing and which output it goes to (click the output = the next one)
            Repeater {
                model: Audio.streams
                delegate: Rectangle {
                    id: strm
                    required property var modelData
                    readonly property var a: modelData.audio
                    readonly property string app: Audio.appOf(modelData)
                    readonly property string media: modelData.properties["media.name"] || ""
                    // current output: the link leaving this stream towards a real output
                    // (PwNodeLinkTracker doesn't work here: for playback streams it only tracks incoming links)
                    readonly property var out: Pipewire.linkGroups.values.find(g => g.source === modelData
                                                   && g.target && g.target.isSink && !g.target.isStream)?.target ?? null
                    Layout.fillWidth: true
                    implicitHeight: 56
                    color: Theme.surface
                    border.width: Theme.borderWidth
                    border.color: Theme.border
                    ColumnLayout {
                        anchors { fill: parent; margins: 6; leftMargin: 8; rightMargin: 8 }
                        spacing: 2
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            AppIcon { size: 16; icon: Audio.iconOf(strm.modelData); fallback: strm.app }
                            Label { text: strm.app.toUpperCase(); font.pixelSize: Theme.fontSmall; font.bold: true }
                            Label {
                                Layout.fillWidth: true
                                text: strm.media !== strm.app && !/^(playback|audio stream|output)$/i.test(strm.media) ? strm.media : ""
                                color: Theme.textDim
                                font.pixelSize: 9
                                elide: Text.ElideRight
                            }
                            Btn {          // output (only when there's a choice)
                                visible: Audio.sinks.length > 1 && strm.out !== null
                                text: strm.out ? (strm.out.name.startsWith("bluez") ? "󰂯 " : "󰕾 ") + Audio.shortName(strm.out) : ""
                                fontSize: 9
                                implicitHeight: 18
                                onClicked: {
                                    const i = Audio.sinks.indexOf(strm.out);
                                    Audio.moveStream(strm.modelData, Audio.sinks[(i + 1) % Audio.sinks.length]);
                                }
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Label {
                                text: strm.a && strm.a.muted ? "󰝟" : "󰕾"
                                color: strm.a && strm.a.muted ? Theme.accent : Theme.textDim
                                font.pixelSize: 13
                                MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
                                    onClicked: if (strm.a) strm.a.muted = !strm.a.muted }
                            }
                            Slider {
                                Layout.fillWidth: true
                                value: strm.a ? strm.a.volume : 0
                                onMoved: v => { if (strm.a) { strm.a.muted = false; strm.a.volume = v; } }
                            }
                            Label {
                                text: strm.a ? Math.round(strm.a.volume * 100) + "%" : ""
                                color: Theme.textDim
                                font.pixelSize: Theme.fontSmall
                                Layout.preferredWidth: 36
                            }
                        }
                    }
                }
            }

            // ── BLUETOOTH ── (no adapter: the section isn't shown)
            RowLayout {
                Layout.fillWidth: true
                visible: win.adapter !== null
                Section { Layout.fillWidth: true; title: "bluetooth" }
                Btn {
                    visible: win.adapter !== null
                    text: win.adapter && win.adapter.discovering ? "SCANNING…" : "SCAN"
                    active: win.adapter !== null && win.adapter.discovering
                    onClicked: win.adapter.discovering = !win.adapter.discovering
                }
                Btn {
                    text: win.adapter && win.adapter.enabled ? "ON" : "OFF"
                    active: win.adapter !== null && win.adapter.enabled
                    onClicked: if (win.adapter) win.adapter.enabled = !win.adapter.enabled
                }
            }
            Repeater {
                // paired ones first; while scanning, new ones with a name too
                model: win.adapter && win.adapter.enabled
                       ? Bluetooth.devices.values.filter(d => d.paired || (win.adapter.discovering && d.name))
                                                 .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired))
                       : []
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    Rectangle { implicitWidth: 6; implicitHeight: 6; color: modelData.connected ? Theme.ok : Theme.border }
                    Label {
                        Layout.fillWidth: true
                        text: modelData.name + (modelData.batteryAvailable ? "  " + Math.round(modelData.battery * 100) + "%" : "")
                        color: modelData.connected ? Theme.text : Theme.textDim
                        font.pixelSize: Theme.fontSmall
                    }
                    Btn {
                        text: modelData.pairing ? "…" : (modelData.connected ? "DISCONNECT" : (modelData.paired ? "CONNECT" : "PAIR"))
                        onClicked: {
                            if (modelData.connected) modelData.disconnect();
                            else if (modelData.paired) modelData.connect();
                            else { modelData.trusted = true; modelData.pair(); }
                        }
                    }
                }
            }

            // ── NETWORK ── (without NetworkManager there's nothing to show: the section isn't shown)
            Section { Layout.fillWidth: true; title: "network"; visible: Networking.devices.values.length > 0 || Vpn.list.length > 0 }
            Repeater {
                model: Networking.devices.values
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    Rectangle { implicitWidth: 6; implicitHeight: 6; color: modelData.connected ? Theme.ok : Theme.border }
                    Label {
                        Layout.fillWidth: true
                        text: modelData.name + (modelData.address ? "  " + modelData.address : "")
                        font.pixelSize: Theme.fontSmall
                        color: modelData.connected ? Theme.text : Theme.textDim
                    }
                    Label {
                        text: modelData.connected ? "CONNECTED" : "—"
                        color: modelData.connected ? Theme.ok : Theme.textDim
                        font.pixelSize: Theme.fontSmall
                    }
                }
            }
            // VPN (NetworkManager WireGuard / OpenVPN)
            Repeater {
                model: Vpn.list
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    Rectangle { implicitWidth: 6; implicitHeight: 6; color: modelData.active ? Theme.ok : Theme.border }
                    Label {
                        Layout.fillWidth: true
                        text: "󰖂  " + modelData.name
                        font.pixelSize: Theme.fontSmall
                        color: modelData.active ? Theme.text : Theme.textDim
                    }
                    Btn {
                        text: Vpn.busy === modelData.name ? "…" : (modelData.active ? "DISCONNECT" : "CONNECT")
                        active: modelData.active
                        onClicked: Vpn.toggle(modelData)
                    }
                }
            }

            // ── NOTIFICATIONS: do not disturb + the latest ──
            RowLayout {
                Layout.fillWidth: true
                Section { Layout.fillWidth: true; title: "notifications · " + Notifs.history.length }
                Btn { visible: Notifs.history.length > 0; text: "CLEAR"; onClicked: Notifs.clearHistory() }
            }
            Label {
                visible: Notifs.history.length === 0
                text: Notifs.dnd ? "Do not disturb · only urgent ones will pop up" : "Nothing new"
                color: Theme.textDim
                font.pixelSize: Theme.fontSmall
            }
            // history (saved to disk): collapsed = the last 3; expanded = all of it, scrolling
            ListView {
                id: histList
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, 320)
                visible: count > 0
                clip: true
                spacing: 4
                interactive: win.histOpen
                boundsBehavior: Flickable.StopAtBounds
                model: win.histOpen ? Notifs.history : Notifs.history.slice(0, win.histPeek)
                delegate: Rectangle {
                    id: hist
                    required property var modelData
                    width: histList.width
                    implicitHeight: histCol.implicitHeight + 12
                    color: histArea.containsMouse ? Theme.surfaceHi : Theme.surface
                    border.width: Theme.borderWidth
                    border.color: modelData.critical ? Theme.accent : Theme.border
                    MouseArea { id: histArea; anchors.fill: parent; hoverEnabled: true }
                    ColumnLayout {
                        id: histCol
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6; leftMargin: 8; rightMargin: 8 }
                        spacing: 1
                        RowLayout {
                            Layout.fillWidth: true
                            Label {
                                Layout.fillWidth: true
                                text: (hist.modelData.app || "system").toUpperCase() + "  ·  " + Notifs.ago(hist.modelData.time)
                                color: hist.modelData.critical ? Theme.accent : Theme.textDim
                                font.pixelSize: 9
                            }
                            Label {
                                visible: histArea.containsMouse
                                text: "✕"
                                color: Theme.accent
                                font.pixelSize: Theme.fontSmall
                                MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: Notifs.forget(hist.modelData.key) }
                            }
                        }
                        Label { Layout.fillWidth: true; text: hist.modelData.summary; font.pixelSize: Theme.fontSmall; font.bold: true }
                        Label {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: hist.modelData.body.replace(/<[^>]*>/g, "").replace(/\s+/g, " ")
                            color: Theme.textDim
                            font.pixelSize: Theme.fontSmall
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }
                    }
                }
            }
            Btn {
                Layout.fillWidth: true
                visible: Notifs.history.length > win.histPeek
                text: win.histOpen ? "SHOW LESS" : "SHOW " + (Notifs.history.length - win.histPeek) + " MORE"
                onClicked: { win.histOpen = !win.histOpen; histList.positionViewAtBeginning(); }
            }

            // ── SYSTEM ──
            Section { Layout.fillWidth: true; title: "system" }
            // backups (btrbk): when the last one ran, how many, free space and the next one. Click = open the folder
            Rectangle {
                Layout.fillWidth: true
                visible: Backups.enabled
                implicitHeight: 46
                color: bkArea.containsMouse ? Theme.surfaceHi : Theme.surface
                border.width: Theme.borderWidth
                border.color: Backups.problem ? Theme.accent : (bkArea.containsMouse ? Theme.textDim : Theme.border)
                // status strip: green = all good, red = take a look
                Rectangle { width: 3; height: parent.height; color: Backups.problem ? Theme.accent : Theme.ok }
                RowLayout {
                    anchors { fill: parent; leftMargin: 12; rightMargin: 10 }
                    spacing: 10
                    Label { text: "󰁯"; font.pixelSize: 20; color: Backups.problem ? Theme.accent : Theme.ok }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Label {
                            text: !Backups.checked ? "BACKUP · …"
                                : Backups.failed ? "BACKUP FAILED"
                                : !Backups.ok ? "BACKUP DISK NOT MOUNTED"
                                : "BACKUP · " + Backups.ago(Backups.last).toUpperCase()
                            color: Backups.problem ? Theme.accent : Theme.text
                            font.pixelSize: Theme.fontSmall + 1
                            font.bold: true
                        }
                        Label {
                            Layout.fillWidth: true
                            visible: Backups.ok
                            text: Backups.count + " snapshots · " + Backups.free + " free"
                                + (Backups.next ? " · next " + Qt.formatDateTime(Backups.next, Backups.next.getTime() - Date.now() < 86400000 ? "HH:mm" : "ddd HH:mm") : "")
                            color: Theme.textDim
                            font.pixelSize: 10
                            elide: Text.ElideRight
                        }
                    }
                    Label { text: "›"; color: Theme.textDim; font.pixelSize: 16 }
                }
                MouseArea {
                    id: bkArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { Ui.control = false; Quickshell.execDetached(["xdg-open", Backups.target]); }
                }
            }
            GridLayout {
                Layout.fillWidth: true
                columns: 3
                columnSpacing: 6
                rowSpacing: 6
                Btn { Layout.fillWidth: true; text: "SETTINGS";   onClicked: Ui.toggle("settings") }
                Btn { Layout.fillWidth: true; text: "SYSTEM";     onClicked: { Ui.control = false; Quickshell.execDetached(["systemsettings"]); } }
                Btn { Layout.fillWidth: true; text: "AUDIO";     onClicked: { Ui.control = false; Quickshell.execDetached(["pavucontrol"]); } }
                Btn { Layout.fillWidth: true; text: "MONITOR";   onClicked: { Ui.control = false; Config.openMonitor(); } }
                Btn { Layout.fillWidth: true; text: "NOTES";     onClicked: { Ui.control = false; Ui.notes = true; } }
                Btn { Layout.fillWidth: true; text: "AI";        onClicked: { Ui.control = false; Ui.chat = true; } }
            }
            // power with confirmation: the first click arms it, the second runs it
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [
                        { key: "lock",     label: "LOCK" },
                        { key: "logout",   label: "LOG OUT" },
                        { key: "reboot",   label: "REBOOT" },
                        { key: "poweroff", label: "SHUT DOWN" }
                    ]
                    delegate: Btn {
                        required property var modelData
                        Layout.fillWidth: true
                        text: win.confirm === modelData.key ? "SURE?" : modelData.label
                        danger: modelData.key !== "lock"
                        active: win.confirm === modelData.key
                        onClicked: {
                            if (modelData.key === "lock") { Ui.closeAll(); Ui.locked = true; return; }   // locking needs no confirmation
                            if (win.confirm !== modelData.key) { win.confirm = modelData.key; disarm.restart(); return; }
                            if (modelData.key === "logout") Hyprland.dispatch("hl.dsp.exit()");
                            else Quickshell.execDetached(["systemctl", modelData.key]);
                        }
                    }
                }
            }
            Timer { id: disarm; interval: 3000; onTriggered: win.confirm = "" }
        }
        }
    }
}
