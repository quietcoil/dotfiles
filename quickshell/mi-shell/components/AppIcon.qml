// AppIcon — icono de app en el estilo de la paleta.
// Del tema YAMIS-Nothing: tal cual. De otro tema (no existe en YAMIS): pasado a blanco y negro.
// Si no hay icono, la inicial en matriz de puntos.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs

Item {
    id: root
    property string icon: ""
    property string fallback: "?"
    property int size: 28
    implicitWidth: size
    implicitHeight: size

    readonly property string path: icon === "" ? "" : (icon.startsWith("/") ? "file://" + icon : Quickshell.iconPath(icon, true))
    readonly property bool themed: path.includes("/YAMIS-Nothing/")

    IconImage {
        id: img
        anchors.fill: parent
        source: root.path
        visible: root.path !== "" && root.themed
        asynchronous: true
    }
    // icono de color de otro tema -> gris y con más contraste
    MultiEffect {
        anchors.fill: parent
        source: img
        visible: root.path !== "" && !root.themed
        saturation: -1.0
        contrast: 0.35
        brightness: 0.1
    }
    Label {
        anchors.centerIn: parent
        visible: root.path === ""
        text: root.fallback.charAt(0).toUpperCase()
        font.family: Theme.fontDot
        font.pixelSize: root.size * 0.8
        font.weight: Font.Black
    }
}
