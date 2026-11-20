// Notifications — servidor de notificaciones propio. Avisos arriba a la derecha,
// desaparecen a los 6 s (los urgentes se quedan). Clic = cerrar.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import qs
import qs.components

Scope {
    id: root
    property var items: []      // notificaciones visibles

    NotificationServer {
        keepOnReload: false
        bodySupported: true
        actionsSupported: false
        imageSupported: false
        onNotification: n => {
            n.tracked = true;
            root.items = [n].concat(root.items).slice(0, 5);
            n.closed.connect(() => root.items = root.items.filter(x => x !== n));
        }
    }

    PanelWindow {
        WlrLayershell.namespace: "mi-shell-notifications"
        WlrLayershell.layer: WlrLayer.Overlay
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; right: true }
        margins { top: Theme.barHeight + 8; right: 8 }
        implicitWidth: 360
        implicitHeight: Math.max(1, col.implicitHeight)
        color: "transparent"
        visible: root.items.length > 0

        Column {
            id: col
            width: parent.width
            spacing: 8

            Repeater {
                model: root.items
                delegate: Box {
                    id: card
                    required property var modelData
                    readonly property bool critical: modelData.urgency === NotificationUrgency.Critical
                    width: col.width
                    height: body.implicitHeight + 20
                    border.color: critical ? Theme.accent : Theme.border

                    Column {
                        id: body
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                        spacing: 3
                        Label {
                            width: parent.width
                            text: (card.modelData.appName || "SYSTEM").toUpperCase()
                            color: card.critical ? Theme.accent : Theme.textDim
                            font.pixelSize: Theme.fontSmall
                        }
                        Label {
                            width: parent.width
                            text: card.modelData.summary
                            font.bold: true
                        }
                        Text {
                            width: parent.width
                            visible: text !== ""
                            text: card.modelData.body
                            textFormat: Text.StyledText
                            wrapMode: Text.Wrap
                            maximumLineCount: 4
                            elide: Text.ElideRight
                            color: Theme.text
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSmall
                        }
                    }
                    MouseArea { anchors.fill: parent; onClicked: card.modelData.dismiss() }
                    Timer {
                        running: !card.critical
                        interval: 6000
                        onTriggered: card.modelData.expire()
                    }
                }
            }
        }
    }
}
