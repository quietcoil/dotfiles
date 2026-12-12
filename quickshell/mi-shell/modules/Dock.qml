// Dock — at the bottom, hidden. Shows up when the mouse reaches the bottom edge.
// Pinned apps (Config.dockApps). A line under the icon = open; red = the active window.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.components

PanelWindow {
    id: dock
    WlrLayershell.namespace: "mi-shell-dock"
    WlrLayershell.layer: WlrLayer.Top
    exclusionMode: ExclusionMode.Ignore
    anchors.bottom: true
    implicitWidth: body.width + 2
    implicitHeight: 100
    color: "transparent"

    // ── what's in the dock ──
    readonly property var tops: ToplevelManager.toplevels.values
    function windowsOf(match) { return tops.filter(t => (t.appId || "").toLowerCase().includes(match)); }
    readonly property var pinned: Config.dockApps.map(a => ({
        name: a.match, entry: Config.entry(a.id), windows: windowsOf(a.match)
    }))
    readonly property var extra: {
        const ids = [];
        for (const t of tops) {
            const id = t.appId || "";
            if (id === "" || ids.includes(id)) continue;
            if (Config.dockApps.some(a => id.toLowerCase().includes(a.match))) continue;
            ids.push(id);
        }
        return ids.map(id => ({ name: id, entry: DesktopEntries.heuristicLookup(id), windows: tops.filter(t => t.appId === id) }));
    }

    // Visible while the mouse is on the edge or over the dock; hides 350 ms after it leaves.
    property bool shown: false
    readonly property bool inside: edgeHover.hovered || zoneHover.hovered || bodyHover.hovered
    onInsideChanged: {
        if (inside) { hideTimer.stop(); shown = true; }
        else hideTimer.restart();
    }
    Timer { id: hideTimer; interval: 350; onTriggered: dock.shown = false }

    // The area that takes the mouse: hidden = a 6 px strip at the bottom; shown = the dock's whole space.
    // (It's fixed and doesn't move with the animation, so the mouse doesn't "fall off" while the dock rises.)
    mask: Region { item: dock.shown ? zone : edge }

    Item {
        id: edge
        anchors.bottom: parent.bottom
        width: parent.width
        height: 6
        HoverHandler { id: edgeHover }
    }
    Item {
        id: zone
        anchors.bottom: parent.bottom
        width: parent.width
        height: body.height + 8
        HoverHandler { id: zoneHover }
    }

    Box {
        id: body
        anchors.horizontalCenter: parent.horizontalCenter
        width: apps.width + 2 * Theme.pad
        height: 60
        y: dock.shown ? dock.height - height - 8 : dock.height + 2
        Behavior on y { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }
        HoverHandler { id: bodyHover }     // the mouse over the icons counts too

        Row {
            id: apps
            anchors.centerIn: parent
            spacing: 14

            // pinned apps
            Repeater {
                model: dock.pinned
                delegate: DockItem {
                    required property var modelData
                    entry: modelData.entry
                    windows: modelData.windows
                    name: modelData.name
                }
            }
            // divider (only if there are open apps that aren't pinned)
            Rectangle {
                visible: dock.extra.length > 0
                anchors.verticalCenter: parent.verticalCenter
                width: 1
                height: 32
                color: Theme.border
            }
            // open apps that aren't pinned
            Repeater {
                model: dock.extra
                delegate: DockItem {
                    required property var modelData
                    entry: modelData.entry
                    windows: modelData.windows
                    name: modelData.name
                }
            }
        }
    }
}
