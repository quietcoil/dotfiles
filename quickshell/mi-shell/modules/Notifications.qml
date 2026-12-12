// Notifications — popups at the top right (the data lives in services/Notifs.qml).
// They go away after 6 s (urgent ones stay); with the mouse over them, they wait.
// Click = the app's main action (if any) and close · ✕ = close · buttons = its actions.
// With "do not disturb" (control center) only urgent ones show.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import qs
import qs.components
import qs.services

PanelWindow {
    id: win
    WlrLayershell.namespace: "mi-shell-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; right: true }
    margins { top: Theme.barHeight + 8; right: 8 }
    implicitWidth: 380
    implicitHeight: Math.max(1, col.implicitHeight)
    color: "transparent"
    visible: Notifs.popups.length > 0 && !Ui.control && !Ui.locked

    Column {
        id: col
        width: parent.width
        spacing: 8

        Repeater {
            model: Notifs.popups
            delegate: Box {
                id: card
                required property var modelData
                readonly property bool critical: modelData.urgency === NotificationUrgency.Critical
                readonly property var mainAction: modelData.actions.find(a => a.identifier === "default") ?? null
                readonly property var buttons: modelData.actions.filter(a => a.identifier !== "default")
                readonly property string pic: modelData.image || ""
                // agent card (scripts/claude-notify.sh): "waiting" | "done" | ""
                readonly property string agent: (modelData.hints && modelData.hints["x-mi-shell-agent"]) || ""
                readonly property string meta: (modelData.hints && modelData.hints["x-mi-shell-meta"]) || ""
                readonly property color tone: agent === "done" ? Theme.ok : (agent === "waiting" || critical ? Theme.accent : Theme.border)
                width: col.width
                height: body.implicitHeight + 22
                border.color: agent !== "" || critical ? tone : (hover.hovered ? Theme.textDim : Theme.border)

                // status strip on the left (agents: green = finished, red = needs you)
                Rectangle {
                    visible: card.agent !== "" || card.critical
                    anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                    width: 3
                    color: card.tone
                    SequentialAnimation on opacity {        // "needs you": a slow pulse
                        running: card.agent === "waiting" && card.critical
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.3; duration: 700; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1.0; duration: 700; easing.type: Easing.InOutSine }
                    }
                }

                // slides in from the right
                transform: Translate { id: slide; x: 40 }
                opacity: 0
                Component.onCompleted: enter.start()
                // leaving: slides right and fades; then whatever applies (close / expire)
                property var after: null
                function leave(fn) {
                    if (exit.running) return;
                    after = fn;
                    exit.start();
                }
                ParallelAnimation {
                    id: exit
                    NumberAnimation { target: slide; property: "x"; to: 60; duration: Theme.animFast; easing.type: Easing.InCubic }
                    NumberAnimation { target: card; property: "opacity"; to: 0; duration: Theme.animFast }
                    // if the notification was closed or replaced (-r) meanwhile, leave it alone
                    onFinished: if (card.after && Notifs.popups.includes(card.modelData)) card.after()
                }
                ParallelAnimation {
                    id: enter
                    NumberAnimation { target: slide; property: "x"; to: 0; duration: Theme.animNormal; easing.type: Easing.OutCubic }
                    NumberAnimation { target: card; property: "opacity"; to: 1; duration: Theme.animFast }
                }

                HoverHandler { id: hover }
                MouseArea {           // under ✕ and the buttons: they keep their own clicks
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: card.leave(() => {
                        if (card.mainAction) card.mainAction.invoke();
                        card.modelData.dismiss();
                    })
                }

                // time-left bar (not on urgent ones)
                Rectangle {
                    visible: !card.critical
                    anchors { left: parent.left; bottom: parent.bottom; margins: 1 }
                    height: 2
                    color: Theme.textDim
                    opacity: 0.6
                    NumberAnimation on width {
                        id: life
                        from: card.width - 2; to: 0
                        duration: 6000
                        running: !card.critical
                        paused: running && hover.hovered
                        onFinished: card.leave(() => card.modelData.expire())
                    }
                }

                RowLayout {
                    id: body
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 11 }
                    spacing: 10

                    // the app's icon, or the image it sends (cover art, screenshot, avatar…)
                    Item {
                        Layout.alignment: Qt.AlignTop
                        implicitWidth: 36
                        implicitHeight: 36
                        visible: card.pic !== "" || card.modelData.appIcon !== ""
                        Image {
                            anchors.fill: parent
                            visible: card.pic !== ""
                            source: card.pic
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            sourceSize: Qt.size(72, 72)
                        }
                        AppIcon {
                            anchors.fill: parent
                            visible: card.pic === ""
                            size: 36
                            icon: card.modelData.appIcon
                            fallback: card.modelData.appName || "?"
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3
                        RowLayout {
                            Layout.fillWidth: true
                            Rectangle {          // agent status badge
                                visible: card.agent !== ""
                                implicitWidth: badge.implicitWidth + 10
                                implicitHeight: 15
                                color: card.tone
                                Label {
                                    id: badge
                                    anchors.centerIn: parent
                                    text: card.agent === "done" ? "✓ DONE" : "● NEEDS YOU"
                                    color: Theme.bg
                                    font.pixelSize: 9
                                    font.bold: true
                                    font.letterSpacing: 1
                                }
                            }
                            Label {
                                Layout.fillWidth: true
                                text: (card.modelData.appName || "SYSTEM").toUpperCase()
                                color: card.agent === "" && card.critical ? Theme.accent : Theme.textDim
                                font.pixelSize: Theme.fontSmall
                                font.letterSpacing: 1
                            }
                            Label {
                                text: "✕"
                                color: closeArea.containsMouse ? Theme.accent : Theme.textDim
                                font.pixelSize: Theme.fontSmall
                                MouseArea {
                                    id: closeArea
                                    anchors.fill: parent
                                    anchors.margins: -6
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: card.leave(() => card.modelData.dismiss())
                                }
                            }
                        }
                        Label {
                            Layout.fillWidth: true
                            text: card.agent !== "" ? card.modelData.summary.replace(/^(DONE|NEEDS YOU|WAITING) · /, "") : card.modelData.summary
                            font.bold: true
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: card.modelData.body.replace(/\n/g, "<br>")      // StyledText ignores \n
                            textFormat: Text.StyledText
                            wrapMode: Text.Wrap
                            maximumLineCount: hover.hovered ? 12 : 4
                            elide: Text.ElideRight
                            color: Theme.text
                            linkColor: Theme.accent
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSmall
                        }
                        Label {                 // where the agent is and how long it took
                            Layout.fillWidth: true
                            visible: card.meta !== ""
                            text: "▸ " + card.meta.toUpperCase()
                            color: card.tone
                            font.pixelSize: 9
                            font.letterSpacing: 1
                        }
                        // the app's actions (Reply, Open…)
                        Flow {
                            Layout.fillWidth: true
                            Layout.topMargin: 4
                            visible: card.buttons.length > 0
                            spacing: 6
                            Repeater {
                                model: card.buttons
                                Btn {
                                    required property var modelData
                                    text: modelData.text.toUpperCase()
                                    onClicked: { const a = modelData; card.leave(() => { a.invoke(); card.modelData.dismiss(); }); }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
