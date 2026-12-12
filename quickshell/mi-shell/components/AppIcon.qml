// AppIcon — an app icon in the palette's style.
// From the YAMIS-Nothing theme: as it is. From another theme (missing in YAMIS): turned black and white.
// With no icon at all, the initial in dot-matrix.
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
    // a color icon from another theme -> gray, with more contrast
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
