// Launcher — Super+R: buscar y abrir apps. Flechas para moverse, Enter abre, Esc o clic fuera cierra.
// Las apps que más abres salen primero (cuenta guardada en el estado de Quickshell).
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
    WlrLayershell.namespace: "mi-shell-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Ui.launcher ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 560
    implicitHeight: 440
    color: "transparent"
    visible: Ui.launcher

    // clic fuera = cerrar
    HyprlandFocusGrab {
        active: Ui.launcher
        windows: [win]
        onCleared: Ui.launcher = false
    }

    // veces que se ha abierto cada app (id del .desktop → número)
    property var uses: ({})
    FileView {
        id: usesFile
        path: Quickshell.statePath("launcher-uses.json")
        atomicWrites: true
        printErrors: false
        onLoaded: { try { win.uses = JSON.parse(text()) || {}; } catch (e) { win.uses = {}; } }
    }

    property int sel: 0
    onSelChanged: list.positionViewAtIndex(sel, ListView.Contain)
    readonly property var apps: {
        const q = search.text.toLowerCase().trim();
        return DesktopEntries.applications.values
            .filter(a => !a.noDisplay)
            .filter(a => q === "" || a.name.toLowerCase().includes(q)
                         || (a.genericName || "").toLowerCase().includes(q)
                         || (a.keywords || []).some(k => k.toLowerCase().includes(q)))
            .sort((a, b) => {
                // los que empiezan por la búsqueda, primero; luego los más usados; luego A-Z
                const sa = a.name.toLowerCase().startsWith(q) ? 0 : 1;
                const sb = b.name.toLowerCase().startsWith(q) ? 0 : 1;
                return sa - sb || (uses[b.id] || 0) - (uses[a.id] || 0) || a.name.localeCompare(b.name);
            })
            .slice(0, 40);
    }
    onAppsChanged: sel = 0
    onVisibleChanged: if (visible) { search.text = ""; search.forceActiveFocus(); }

    function launch(a) {
        if (!a) return;
        a.execute();
        Ui.launcher = false;
        const u = Object.assign({}, uses);
        u[a.id] = (u[a.id] || 0) + 1;
        uses = u;
        usesFile.setText(JSON.stringify(u));
    }

    Box {
        anchors.fill: parent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.pad
            spacing: Theme.gap

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 40
                color: Theme.surface
                border.width: Theme.borderWidth
                border.color: Theme.accent
                Label { x: 12; anchors.verticalCenter: parent.verticalCenter; text: ">_"; color: Theme.accent }
                TextInput {
                    id: search
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 40; rightMargin: 12 }
                    color: Theme.text
                    font.family: Theme.fontMono
                    font.pixelSize: 15
                    selectionColor: Theme.accent
                    Keys.onEscapePressed: Ui.launcher = false
                    Keys.onDownPressed: win.sel = Math.min(win.sel + 1, win.apps.length - 1)
                    Keys.onUpPressed: win.sel = Math.max(win.sel - 1, 0)
                    Keys.onTabPressed: win.sel = (win.sel + 1) % Math.max(1, win.apps.length)
                    Keys.onReturnPressed: win.launch(win.apps[win.sel])
                    Keys.onEnterPressed: win.launch(win.apps[win.sel])
                }
            }

            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: win.apps
                currentIndex: win.sel
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    width: list.width
                    height: 36
                    color: index === win.sel ? Theme.surfaceHi : "transparent"
                    Rectangle { visible: index === win.sel; width: 2; height: parent.height; color: Theme.accent }
                    AppIcon {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        size: 22
                        icon: modelData.icon
                        fallback: modelData.name
                    }
                    Label {
                        x: 46
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 56 - (generic.text ? generic.width + 16 : 0)
                        text: modelData.name
                        elide: Text.ElideRight
                    }
                    Label {
                        id: generic
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: (modelData.genericName || "").toUpperCase()
                        width: Math.min(implicitWidth, parent.width * 0.4)
                        elide: Text.ElideRight
                        color: Theme.textDim
                        font.pixelSize: Theme.fontSmall
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: win.sel = index
                        onClicked: win.launch(modelData)
                    }
                }
            }
        }
    }
}
