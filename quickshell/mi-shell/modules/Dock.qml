// Dock — abajo, oculto. Aparece al llevar el ratón al borde inferior.
// Apps fijas (Config.dockApps). Línea bajo el icono = abierta; roja = la ventana activa.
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

    // ── qué hay en el dock ──
    readonly property var tops: ToplevelManager.toplevels.values
    function windowsOf(match) { return tops.filter(t => (t.appId || "").toLowerCase().includes(match)); }
    readonly property var pinned: Config.dockApps.map(a => ({
        name: a.match, entry: DesktopEntries.byId(a.id), windows: windowsOf(a.match)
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

    // Visible mientras el ratón esté en el borde o sobre el dock; se esconde 350 ms después de salir.
    property bool shown: false
    readonly property bool inside: edgeHover.hovered || zoneHover.hovered || bodyHover.hovered
    onInsideChanged: {
        if (inside) { hideTimer.stop(); shown = true; }
        else hideTimer.restart();
    }
    Timer { id: hideTimer; interval: 350; onTriggered: dock.shown = false }

    // Zona que recibe el ratón: oculto = una franja de 6 px abajo; visible = todo el hueco del dock.
    // (Es fija, no se mueve con la animación: así el ratón no "se cae" mientras el dock sube.)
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
        HoverHandler { id: bodyHover }     // también cuenta el ratón sobre los iconos

        Row {
            id: apps
            anchors.centerIn: parent
            spacing: 14

            // apps fijas
            Repeater {
                model: dock.pinned
                delegate: DockItem {
                    required property var modelData
                    entry: modelData.entry
                    windows: modelData.windows
                    name: modelData.name
                }
            }
            // separador (solo si hay apps abiertas que no están fijadas)
            Rectangle {
                visible: dock.extra.length > 0
                anchors.verticalCenter: parent.verticalCenter
                width: 1
                height: 32
                color: Theme.border
            }
            // apps abiertas no fijadas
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
