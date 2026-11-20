// Vinyl — disco de vinilo retro: surcos, brillo, y la carátula como etiqueta central.
// Gira mientras "spinning" sea true. Velocidad: Theme.vinylTurnMs (ms por vuelta).
import QtQuick
import Quickshell.Widgets
import qs

Item {
    id: root
    property string art: ""           // URL de la carátula
    property bool spinning: false
    property int size: 120
    implicitWidth: size
    implicitHeight: size

    Item {
        id: disc
        anchors.fill: parent

        // el disco
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "#050505"
            border.width: 1
            border.color: Theme.border
        }
        // surcos
        Repeater {
            model: 7
            Rectangle {
                required property int index
                anchors.centerIn: parent
                width: root.size * (0.92 - index * 0.07)
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 1
                border.color: index % 2 ? "#141414" : "#1c1c1c"
            }
        }
        // reflejo (dos cuñas de luz que giran con el disco)
        Rectangle {
            anchors.centerIn: parent
            width: root.size * 0.9
            height: 2
            rotation: 35
            color: "#ffffff"
            opacity: 0.06
        }
        Rectangle {
            anchors.centerIn: parent
            width: root.size * 0.9
            height: 2
            rotation: -55
            color: "#ffffff"
            opacity: 0.04
        }
        // etiqueta: carátula recortada en círculo, con anillo rojo
        ClippingRectangle {
            anchors.centerIn: parent
            width: root.size * 0.38
            height: width
            radius: width / 2
            color: Theme.accent
            Image {
                anchors.fill: parent
                source: root.art
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: root.art !== ""
            }
        }
        Rectangle {
            anchors.centerIn: parent
            width: root.size * 0.38 + 4
            height: width
            radius: width / 2
            color: "transparent"
            border.width: 2
            border.color: Theme.accent
        }
        // agujero central
        Rectangle {
            anchors.centerIn: parent
            width: Math.max(4, root.size * 0.04)
            height: width
            radius: width / 2
            color: Theme.bg
        }

        RotationAnimation on rotation {
            running: root.spinning
            loops: Animation.Infinite
            from: disc.rotation
            to: disc.rotation + 360
            duration: Theme.vinylTurnMs
        }
    }
}
