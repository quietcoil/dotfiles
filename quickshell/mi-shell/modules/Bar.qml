// Bar — the top bar. Everything vertically centered on the same line.
//  left:    workspaces + active window
//  center:  time and date
//  right:   music (vinyl + spectrum) │ audio output │ CPU · GPU · RAM │ control tab
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower
import qs
import qs.components
import qs.services

PanelWindow {
    id: bar
    WlrLayershell.namespace: "mi-shell-bar"
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight
    color: "transparent"

    readonly property int itemH: 20          // common height of the bar's items

    // without seconds (Settings) the bar only redraws once a minute
    SystemClock { id: clock; precision: Settings.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes }

    // caffeine (control center): while it's on, no locking and no screen off
    IdleInhibitor { window: bar; enabled: Extras.caffeine }

    // background + bottom border with a red stretch
    Rectangle {
        anchors.fill: parent
        color: Theme.glass
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: Theme.borderWidth
            color: Theme.border
            Rectangle { width: 48; height: parent.height; color: Theme.accent }
        }
    }

    // ─────────────── LEFT ───────────────
    // red box on the active workspace: slides from one to the next instead of jumping
    Rectangle {
        id: wsHighlight
        readonly property int idx: (Hyprland.focusedWorkspace?.id ?? 0) - 1
        readonly property var target: idx >= 0 && idx < wsRep.count ? wsRep.itemAt(idx) : null
        visible: target !== null && target.visible
        x: leftRow.x + (target ? target.x : 0)
        y: leftRow.y + (target ? target.y : 0)
        width: 26
        height: bar.itemH
        color: Theme.accent
        Behavior on x { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }
    }
    RowLayout {
        id: leftRow
        anchors { left: parent.left; leftMargin: Theme.pad; verticalCenter: parent.verticalCenter }
        spacing: 4

        // dev workspace (Super+D): number of windows; red if an agent is waiting for you
        Rectangle {
            id: codeBtn
            readonly property var space: Hyprland.workspaces.values.find(w => w.id === Config.codeWorkspace) ?? null
            readonly property int count: space ? space.toplevels.values.length : 0
            readonly property bool here: Hyprland.focusedWorkspace?.id === Config.codeWorkspace
            readonly property string agent: Agents.kind(String(Config.codeWorkspace))
            Layout.alignment: Qt.AlignVCenter
            Layout.rightMargin: 6
            implicitWidth: codeRow.implicitWidth + 12
            implicitHeight: bar.itemH
            color: here ? Theme.accent : (codeArea.containsMouse ? Theme.surfaceHi : "transparent")
            border.width: agent !== "" ? 2 : Theme.borderWidth
            border.color: agent === "waiting" ? Theme.accent : agent === "done" ? Theme.ok
                        : (count > 0 ? Theme.textDim : Theme.border)
            SequentialAnimation on opacity {
                running: codeBtn.agent === "waiting"
                loops: Animation.Infinite
                onRunningChanged: if (!running) codeBtn.opacity = 1
                NumberAnimation { to: 0.35; duration: 600; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0;  duration: 600; easing.type: Easing.InOutSine }
            }
            Row {
                id: codeRow
                anchors.centerIn: parent
                spacing: 5
                Label { text: "</>"; font.pixelSize: Theme.fontSmall; font.bold: true; color: codeBtn.count > 0 || codeBtn.here ? Theme.text : Theme.textDim }
                Label { visible: codeBtn.count > 0; text: codeBtn.count; font.pixelSize: Theme.fontSmall; color: codeBtn.here ? Theme.text : Theme.textDim }
            }
            MouseArea {
                id: codeArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Projects.dev()
            }
        }

        Repeater {
            id: wsRep
            model: Math.max(5, ...Hyprland.workspaces.values.filter(w => w.id > 0).map(w => w.id))
            delegate: Rectangle {
                id: wsBtn
                required property int index
                readonly property int wsId: index + 1
                readonly property var ws: Hyprland.workspaces.values.find(w => w.id === wsId) ?? null
                readonly property bool focused: Hyprland.focusedWorkspace !== null && Hyprland.focusedWorkspace.id === wsId
                readonly property int count: ws ? ws.toplevels.values.length : 0
                readonly property string agent: Agents.kind(String(wsId))   // "waiting" | "done" | ""
                visible: wsId <= 5 || count > 0 || agent !== ""
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 26
                implicitHeight: bar.itemH
                color: focused ? "transparent" : (wsArea.containsMouse ? Theme.surfaceHi : "transparent")   // the red comes from wsHighlight
                border.color: focused ? Theme.accent
                            : agent === "waiting" ? Theme.accent
                            : agent === "done" ? Theme.ok
                            : (count > 0 ? Theme.textDim : Theme.border)
                border.width: agent !== "" && !focused ? 2 : Theme.borderWidth

                // agent waiting for you: the red border blinks; done: a green corner
                SequentialAnimation on opacity {
                    running: wsBtn.agent === "waiting" && !wsBtn.focused
                    loops: Animation.Infinite
                    onRunningChanged: if (!running) wsBtn.opacity = 1
                    NumberAnimation { to: 0.35; duration: 600; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0;  duration: 600; easing.type: Easing.InOutSine }
                }
                Rectangle {
                    visible: wsBtn.agent === "done" && !wsBtn.focused
                    anchors { top: parent.top; right: parent.right }
                    width: 5; height: 5
                    color: Theme.ok
                }

                Label {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -1
                    text: ("0" + wsBtn.wsId).slice(-2)
                    font.pixelSize: Theme.fontSmall
                    color: wsBtn.focused || wsBtn.count > 0 ? Theme.text : Theme.textDim
                }
                Row {            // one dot per window (max. 4)
                    anchors { bottom: parent.bottom; bottomMargin: 2; horizontalCenter: parent.horizontalCenter }
                    spacing: 2
                    Repeater {
                        model: Math.min(wsBtn.count, 4)
                        Rectangle { width: 2; height: 2; color: Theme.text }
                    }
                }
                MouseArea {
                    id: wsArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsBtn.wsId + " })")
                }
            }
        }
        AppIcon {              // the active app's icon
            Layout.alignment: Qt.AlignVCenter
            Layout.leftMargin: 8
            visible: Hyprland.activeToplevel !== null && icon !== ""
            size: 14
            icon: {
                const t = ToplevelManager.activeToplevel;
                const e = t ? DesktopEntries.heuristicLookup(t.appId) : null;
                return e ? e.icon : "";
            }
            fallback: ""
        }
        Label {
            Layout.alignment: Qt.AlignVCenter
            Layout.leftMargin: 2
            Layout.maximumWidth: 340
            text: Hyprland.activeToplevel ? "› " + Hyprland.activeToplevel.title : ""
            color: Theme.textDim
            font.pixelSize: Theme.fontSmall
        }
    }

    // ─────────────── CENTER: time and date (click = calendar) ───────────────
    Rectangle {
        anchors.centerIn: parent
        width: clockRow.implicitWidth + 16
        height: bar.itemH + 4
        color: Ui.calendar ? Theme.surfaceHi : (clockArea.containsMouse ? Theme.surface : "transparent")
        border.width: Ui.calendar ? Theme.borderWidth : 0
        border.color: Theme.accent
        MouseArea {
            id: clockArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Ui.toggle("calendar")
        }
    }
    RowLayout {
        id: clockRow
        anchors.centerIn: parent
        spacing: 10
        Label {
            Layout.alignment: Qt.AlignVCenter
            text: Qt.formatDateTime(clock.date, "ddd dd MMM").toUpperCase()
            color: Theme.textDim
            font.pixelSize: Theme.fontSmall
        }
        Label {
            Layout.alignment: Qt.AlignVCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            font.family: Theme.fontDot
            font.pixelSize: 20
            font.weight: Font.Black
        }
        Label {
            Layout.alignment: Qt.AlignVCenter
            visible: Settings.clockSeconds
            text: Qt.formatDateTime(clock.date, "ss")
            color: clock.date.getSeconds() % 2 ? Theme.accent : Theme.textDim
            font.pixelSize: Theme.fontSmall
        }
        Label {                 // weather (wttr.in): icon + temperature
            Layout.alignment: Qt.AlignVCenter
            visible: Weather.ok
            text: Weather.icon + " " + Weather.temp + "°"
            color: Theme.textDim
            font.pixelSize: Theme.fontSmall
        }
    }

    // ─────────────── RIGHT ───────────────
    RowLayout {
        anchors { right: parent.right; rightMargin: Theme.pad; verticalCenter: parent.verticalCenter }
        spacing: 12

        // music: spectrum · vinyl · song.  Click = music panel, wheel = next / previous
        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: musicRow.implicitWidth
            implicitHeight: bar.itemH
            RowLayout {
                id: musicRow
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                Row {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredHeight: 14
                    spacing: 2
                    visible: Media.playing && Media.bars.length > 0
                    Repeater {
                        // fixed model: the bars are created once and only their height changes
                        // (with model: Media.bars they were destroyed and recreated 30 times a second)
                        model: Media.barCount
                        Rectangle {
                            required property int index
                            anchors.bottom: parent.bottom
                            width: 2
                            height: Math.max(1, 14 * (Media.bars[index] || 0))
                            color: index % 4 === 0 ? Theme.accent : Theme.text
                        }
                    }
                }
                Vinyl {
                    Layout.alignment: Qt.AlignVCenter
                    size: 18
                    art: Media.art
                    // turns in steps, with each spectrum frame (see Media.frame)
                    rotation: (Media.frame * 360 * 1000 / (Media.barFps * Theme.vinylTurnMs)) % 360
                }
                Label {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.maximumWidth: 240
                    text: Media.player ? ((Media.playing ? "" : "❚❚ ") + (Media.artist ? Media.artist + " — " : "") + Media.title)
                                       : "MUSIC"
                    color: Media.playing ? Theme.text : Theme.textDim
                    font.pixelSize: Theme.fontSmall
                }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Ui.toggle("music")
                onWheel: w => { if (!Media.player) return; if (w.angleDelta.y < 0) Media.player.next(); else Media.player.previous(); }
            }
        }

        Sep {}

        // audio output.  Wheel = volume, click = mute
        // With Bluetooth headphones: their battery as a small dot-matrix glyph after the volume
        // (components/BatteryGlyph.qml); hover shows the %. Amber ≤ 20 %, red ≤ 10 % (the % stays
        // visible and one warning goes out); green while charging.
        Item {
            id: audioItem
            readonly property bool hasBat: Audio.btBattery >= 0
            readonly property int batLvl: !hasBat || Audio.btCharging ? 0 : (Audio.btBattery <= 10 ? 2 : (Audio.btBattery <= 20 ? 1 : 0))
            onBatLvlChanged: if (batLvl === 2) Quickshell.execDetached(["notify-send", "-a", "Battery", "-u", "critical", "-i", "battery-caution",
                                                                     "Headphones low · " + Audio.btBattery + "%", "Charge them soon"])
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: audioRow.implicitWidth
            implicitHeight: bar.itemH
            HoverHandler { id: audioHover }
            RowLayout {
                id: audioRow
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Label {
                    Layout.alignment: Qt.AlignVCenter
                    text: Audio.muted ? "󰝟" : (Audio.bluetooth ? "󰂯" : "󰕾")
                    color: Audio.bluetooth ? Theme.accent : Theme.text
                    font.pixelSize: 13
                }
                Label {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.maximumWidth: 140
                    text: Audio.name.toUpperCase()
                    color: Audio.muted ? Theme.textDim : Theme.text
                    font.pixelSize: Theme.fontSmall
                }
                Label {
                    Layout.alignment: Qt.AlignVCenter
                    text: Math.round(Audio.volume * 100) + "%"
                    color: Theme.textDim
                    font.pixelSize: Theme.fontSmall
                }
                BatteryGlyph {
                    visible: audioItem.hasBat
                    Layout.alignment: Qt.AlignVCenter
                    Layout.leftMargin: 4
                    percent: Audio.btBattery
                    level: audioItem.batLvl
                    charging: Audio.btCharging
                }
                Label {
                    visible: audioItem.hasBat && (audioHover.hovered || audioItem.batLvl > 0 || Audio.btCharging)
                    Layout.alignment: Qt.AlignVCenter
                    Layout.leftMargin: -2
                    text: Audio.btBattery + "%"
                    color: audioItem.batLvl > 0 ? SysMon.color(audioItem.batLvl) : (Audio.btCharging ? Theme.ok : Theme.textDim)
                    font.pixelSize: 9
                }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Audio.toggleMute()
                onWheel: w => Audio.setVolume(Math.max(0, Math.min(1, Audio.volume + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
            }
        }

        Sep { visible: Settings.showSensors }

        // sensors, compact: "CPU 45°" with a usage line under it (green / amber / red).
        // Hover shows the % and the state; anything HIGH/CRIT always shows it.
        // Click = system monitor. Can be hidden in Settings.
        RowLayout {
            id: sensors
            visible: Settings.showSensors
            Layout.alignment: Qt.AlignVCenter
            spacing: 12
            readonly property bool open: sensHover.hovered
            HoverHandler { id: sensHover }
            TapHandler { onTapped: Config.openMonitor() }
            Repeater {
                model: [
                    { name: "CPU", main: SysMon.cpuTemp + "°", use: SysMon.cpuUse, lvl: SysMon.cpuLevel },
                    { name: "GPU", main: SysMon.gpuTemp + "°", use: SysMon.gpuUse, lvl: SysMon.gpuLevel },
                    { name: "RAM", main: (SysMon.ramUsedMb / 1024).toFixed(1) + "G", use: SysMon.ramUse, lvl: SysMon.ramLevel }
                ]
                Item {
                    id: sens
                    required property var modelData
                    readonly property bool detail: sensors.open || modelData.lvl > 0
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: sensRow.implicitWidth
                    implicitHeight: bar.itemH
                    Row {
                        id: sensRow
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: -1
                        spacing: 4
                        Label { text: sens.modelData.name; color: Theme.textDim; font.pixelSize: 9; anchors.baseline: val.baseline }
                        Label {
                            id: val
                            text: sens.modelData.main
                            color: sens.modelData.lvl === 0 ? Theme.text : SysMon.color(sens.modelData.lvl)
                            font.pixelSize: Theme.fontSmall
                        }
                        Label {
                            visible: sens.detail
                            anchors.baseline: val.baseline
                            text: sens.modelData.use + "%" + (sens.modelData.lvl > 0 ? " " + SysMon.word(sens.modelData.lvl) : "")
                            color: sens.modelData.lvl === 0 ? Theme.textDim : SysMon.color(sens.modelData.lvl)
                            font.pixelSize: 9
                        }
                    }
                    // usage line (faint background + fill in the state's color)
                    Rectangle {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 3 }
                        height: 2
                        color: Theme.border
                        Rectangle {
                            height: parent.height
                            width: parent.width * Math.min(1, sens.modelData.use / 100)
                            color: SysMon.color(sens.modelData.lvl)
                            Behavior on width { NumberAnimation { duration: Theme.animFast } }
                        }
                    }
                }
            }
        }

        // battery (laptops only): "BAT 76%" with a charge line, like the sensors.
        // Amber ≤ 20 %, red ≤ 10 % (and one warning); 󱐋 = charging. Hover shows the time left.
        Item {
            id: bat
            readonly property var dev: UPower.displayDevice
            readonly property bool present: dev !== null && dev.isLaptopBattery && dev.isPresent
            readonly property int pct: !present ? 0 : Math.round(dev.energyCapacity > 0 ? 100 * dev.energy / dev.energyCapacity
                                                                                     : (dev.percentage <= 1 ? dev.percentage * 100 : dev.percentage))
            readonly property bool charging: present && (dev.state === UPowerDeviceState.Charging || dev.state === UPowerDeviceState.FullyCharged
                                                         || dev.state === UPowerDeviceState.PendingCharge)
            // no battery (a desktop PC): the level is always 0, so no warnings
            readonly property int lvl: !present || charging || !dev.ready ? 0 : (pct <= 10 ? 2 : (pct <= 20 ? 1 : 0))
            readonly property int secs: !present ? 0 : (charging ? dev.timeToFull : dev.timeToEmpty)
            visible: present
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: batRow.implicitWidth
            implicitHeight: bar.itemH
            HoverHandler { id: batHover }
            onLvlChanged: if (present && lvl === 2) Quickshell.execDetached(["notify-send", "-a", "Battery", "-u", "critical", "-i", "battery-caution",
                                                                   "Battery low · " + pct + "%", "Plug in the charger"])
            Row {
                id: batRow
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -1
                spacing: 4
                Label { text: bat.charging ? "󱐋" : "BAT"; color: bat.charging ? Theme.ok : Theme.textDim; font.pixelSize: 9; anchors.baseline: batVal.baseline }
                Label {
                    id: batVal
                    text: bat.pct + "%"
                    color: bat.lvl === 0 ? Theme.text : SysMon.color(bat.lvl)
                    font.pixelSize: Theme.fontSmall
                }
                Label {
                    visible: batHover.hovered && bat.secs > 0
                    anchors.baseline: batVal.baseline
                    text: Math.floor(bat.secs / 3600) + "h " + Math.floor(bat.secs % 3600 / 60) + "m" + (bat.charging ? " to full" : " left")
                    color: Theme.textDim
                    font.pixelSize: 9
                }
            }
            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 3 }
                height: 2
                color: Theme.border
                Rectangle {
                    height: parent.height
                    width: parent.width * Math.min(1, bat.pct / 100)
                    color: bat.lvl === 0 ? (bat.charging ? Theme.ok : Theme.text) : SysMon.color(bat.lvl)
                    Behavior on width { NumberAnimation { duration: Theme.animFast } }
                }
            }
        }

        Sep {}

        // recording the screen: ● REC 0:12 (click = stop)
        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            visible: Recorder.recording
            implicitWidth: recRow.implicitWidth + 12
            implicitHeight: bar.itemH
            color: Theme.accent
            Row {
                id: recRow
                anchors.centerIn: parent
                spacing: 5
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 7; height: 7; radius: 4
                    color: Theme.text
                    SequentialAnimation on opacity {
                        running: Recorder.recording
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.2; duration: 500 }
                        NumberAnimation { to: 1; duration: 500 }
                    }
                }
                Label { text: "REC " + Recorder.fmt(Recorder.seconds); font.pixelSize: Theme.fontSmall; font.bold: true }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Recorder.stop() }
        }
        // pending updates (click = update in a terminal)
        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            visible: Updates.count > 0 || Updates.updating
            implicitWidth: updRow.implicitWidth + 12
            implicitHeight: bar.itemH
            color: updArea.containsMouse ? Theme.surfaceHi : "transparent"
            border.width: Theme.borderWidth
            border.color: Updates.count >= 50 ? Theme.warn : Theme.border
            Row {
                id: updRow
                anchors.centerIn: parent
                spacing: 5
                Label { text: Updates.updating ? "󰇚" : "󰚰"; font.pixelSize: 12; color: Updates.count >= 50 ? Theme.warn : Theme.text }
                Label { text: Updates.updating ? "UPDATING" : Updates.count; font.pixelSize: Theme.fontSmall }
            }
            MouseArea { id: updArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Updates.update() }
        }

        // status: microphone (red = an app is recording you; click = mute), caffeine, night light
        Row {
            Layout.alignment: Qt.AlignVCenter
            spacing: 8
            visible: Audio.recorders.length > 0 || Audio.micMuted || Extras.caffeine || Extras.night || Extras.game || Backups.problem   // not micBox.visible: it depends on this same Row
            Rectangle {
                id: micBox
                readonly property bool rec: Audio.recorders.length > 0
                visible: rec || Audio.micMuted
                anchors.verticalCenter: parent.verticalCenter
                width: micRow.implicitWidth + 10
                height: bar.itemH
                color: rec && !Audio.micMuted ? Theme.accent : "transparent"
                border.width: Theme.borderWidth
                border.color: rec && !Audio.micMuted ? Theme.accent : Theme.border
                Row {
                    id: micRow
                    anchors.centerIn: parent
                    spacing: 4
                    Label { text: Audio.micMuted ? "󰍭" : "󰍬"; font.pixelSize: 12; color: Audio.micMuted ? Theme.textDim : Theme.text }
                    Label { visible: micBox.rec; text: Audio.micMuted ? "MUTED" : "REC"; font.pixelSize: Theme.fontSmall; font.bold: true }
                }
                MouseArea {
                    id: micArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Audio.toggleMic()
                }
            }
            Label { visible: Extras.caffeine; anchors.verticalCenter: parent.verticalCenter; text: "󰅶"; color: Theme.warn; font.pixelSize: 13 }
            Label { visible: Extras.night; anchors.verticalCenter: parent.verticalCenter; text: "󰖔"; color: Theme.warn; font.pixelSize: 13 }
            Label {           // backups with problems (click = control center)
                visible: Backups.problem
                anchors.verticalCenter: parent.verticalCenter
                text: "󰁯!"
                color: Theme.accent
                font.pixelSize: 13
                MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: Ui.toggle("control") }
            }
            Label {           // game mode (click = leave it)
                visible: Extras.game
                anchors.verticalCenter: parent.verticalCenter
                text: "󰊴"
                color: Theme.accent
                font.pixelSize: 15
                MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: Extras.setGame(false) }
            }
        }

        // control center tab
        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 26
            implicitHeight: bar.itemH
            color: Ui.control ? Theme.accent : (tabArea.containsMouse ? Theme.surfaceHi : "transparent")
            border.width: Theme.borderWidth
            border.color: Ui.control ? Theme.accent : Theme.border
            Label { anchors.centerIn: parent; text: Ui.control ? "▴" : (Notifs.dnd ? "󰂛" : "▾"); color: Notifs.dnd && !Ui.control ? Theme.textDim : Theme.text; font.pixelSize: Theme.fontSmall }
            Rectangle {              // unseen notifications
                visible: Notifs.unread > 0 && !Ui.control
                anchors { top: parent.top; right: parent.right; margins: 2 }
                width: 5; height: 5
                color: Theme.accent
            }
            MouseArea {
                id: tabArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Ui.toggle("control")
            }
        }
    }
}
