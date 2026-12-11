// Overview — Super+Tab: todas las ventanas de los escritorios 1, 2, 3…, con vista en directo.
// (El espacio de código va aparte: Super+D, modules/CodeView.qml.)
// Clic / flechas + Enter = ir a esa ventana · arrastrar a un escritorio (fila de arriba o su sección)
// = mandarla allí · ratón encima (o seleccionada) + 1-9 = mandarla a ese escritorio · Esc = cerrar.
// También salen las ventanas de escritorios especiales (scratch…), para poder sacarlas de ahí.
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
    WlrLayershell.namespace: "mi-shell-overview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Ui.overview ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: Ui.overview

    onVisibleChanged: {
        if (!visible) return;
        Hyprland.refreshToplevels();
        filter = "";
        sel = Math.max(0, wins.indexOf(Hyprland.activeToplevel));   // empieza en la ventana activa
        overlay.forceActiveFocus();
    }

    // escribir filtra por título o app (los números siguen siendo "mover a escritorio")
    property string filter: ""
    function matches(t) {
        if (filter === "") return true;
        const q = filter.toLowerCase();
        return (t.title || "").toLowerCase().includes(q) || ((t.wayland && t.wayland.appId) || "").toLowerCase().includes(q);
    }
    onFilterChanged: sel = 0

    // escritorios con ventanas, en orden: 1, 2, 3… y al final los especiales (id < 0)
    readonly property var spaces: Hyprland.workspaces.values
        .filter(w => w.id !== 0 && w.toplevels.values.some(t => win.matches(t)))
        .sort((a, b) => (a.id < 0) - (b.id < 0) || a.id - b.id)
    // todas las ventanas en el orden en que se ven, para moverse con el teclado
    readonly property var wins: spaces.reduce((all, w) => all.concat(w.toplevels.values.filter(t => win.matches(t))), [])
    property int sel: 0
    readonly property var selected: wins.length ? wins[Math.min(sel, wins.length - 1)] : null
    function spaceTitle(w) {
        return w.id > 0 ? "workspace " + ("0" + w.id).slice(-2)
                        : w.name.replace(/^special:/, "") + " (oculto)";
    }

    // tamaño de las tarjetas: más grandes cuantas menos ventanas hay (16:9 + título)
    readonly property int cardW: wins.length <= 2 ? 560 : wins.length <= 6 ? 440 : 340
    readonly property int cardH: Math.round((cardW - 12) * 9 / 16) + 44

    property var dragging: null   // ventana que se está arrastrando
    property var hovered: null    // ventana bajo el ratón (para 1-9)

    function go(t) {
        Ui.overview = false;
        Hyprland.dispatch('hl.dsp.focus({ window = "address:0x' + t.address + '" })');
    }

    function windowsIn(id) {
        const w = Hyprland.workspaces.values.find(w => w.id === id);
        return w ? w.toplevels.values.length : 0;
    }

    // Hyprland (API Lua) solo mueve la ventana ACTIVA y la sigue: así que, en un solo lote,
    // se enfoca la ventana, se mueve y se vuelve al escritorio en el que estabas.
    property var queue: []
    function moveTo(t, ws) {
        if (!t || (t.workspace && t.workspace.id === ws)) return;
        const back = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : ws;
        queue.push("dispatch hl.dsp.focus({ window = \"address:0x" + t.address + "\" }) ; "
                 + "dispatch hl.dsp.window.move({ workspace = " + ws + " }) ; "
                 + "dispatch hl.dsp.focus({ workspace = " + back + " })");
        runQueue();
    }
    function runQueue() {
        if (mover.running || queue.length === 0) return;
        mover.command = ["hyprctl", "--batch", queue.shift()];
        mover.running = true;
    }
    Process {
        id: mover
        onExited: {
            Hyprland.refreshWorkspaces();
            Hyprland.refreshToplevels();
            win.runQueue();
        }
    }

    Rectangle {
        id: overlay
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.88)
        focus: true
        Keys.onEscapePressed: { if (win.filter !== "") win.filter = ""; else Ui.overview = false; }
        Keys.onPressed: event => {
            const n = win.wins.length;
            if (event.key === Qt.Key_Backspace) {
                win.filter = win.filter.slice(0, -1);
            } else if (event.text.length === 1 && event.text >= " " && !/[0-9]/.test(event.text) && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
                win.filter += event.text;
            } else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9) {
                win.moveTo(win.hovered || win.selected, event.key - Qt.Key_0);
            } else if (n && (event.key === Qt.Key_Right || event.key === Qt.Key_Down || event.key === Qt.Key_Tab)) {
                win.sel = (win.sel + 1) % n;
            } else if (n && (event.key === Qt.Key_Left || event.key === Qt.Key_Up || event.key === Qt.Key_Backtab)) {
                win.sel = (win.sel - 1 + n) % n;
            } else if (win.selected && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
                win.go(win.selected);
            } else return;
            event.accepted = true;
        }
        MouseArea { anchors.fill: parent; onClicked: Ui.overview = false }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 40
            anchors.topMargin: Theme.barHeight + 24
            spacing: 18

            RowLayout {
                Label {
                    text: "WINDOWS"
                    font.family: Theme.fontDot
                    font.pixelSize: 30
                    font.weight: Font.Black
                }
                Rectangle {          // lo que has escrito para filtrar
                    Layout.leftMargin: 14
                    visible: win.filter !== ""
                    implicitWidth: filterLbl.implicitWidth + 16
                    implicitHeight: 26
                    color: Theme.surface
                    border.width: Theme.borderWidth
                    border.color: Theme.accent
                    Label {
                        id: filterLbl
                        anchors.centerIn: parent
                        text: "/ " + win.filter + "▌  · " + win.wins.length + (win.wins.length === 1 ? " match" : " matches")
                        font.pixelSize: Theme.fontSmall
                    }
                }
                Label {
                    Layout.leftMargin: 14
                    text: win.spaces.reduce((n, w) => n + w.toplevels.values.length, 0) + " WINDOWS · " + win.spaces.length + " WORKSPACES   ·   type to filter · click / arrows + enter = go · drag / 1-9 = move · esc = close"
                    color: Theme.textDim
                    font.pixelSize: Theme.fontSmall
                }
            }

            // escritorios 1-9 como destinos (también los vacíos). Clic = ir a ese escritorio.
            Row {
                spacing: 8
                Repeater {
                    model: 9
                    delegate: Rectangle {
                        id: chip
                        required property int index
                        readonly property int wsId: index + 1
                        readonly property int count: win.windowsIn(wsId)
                        readonly property bool current: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === wsId
                        width: 64
                        height: 44
                        color: chipDrop.containsDrag ? Theme.accent : Theme.surface
                        border.width: current ? 2 : Theme.borderWidth
                        border.color: current ? Theme.accent : (chipArea.containsMouse ? Theme.text : Theme.border)

                        Label {
                            anchors.centerIn: parent
                            text: ("0" + chip.wsId).slice(-2) + (chip.count > 0 ? "  ·" + chip.count : "")
                            color: chipDrop.containsDrag ? Theme.surface : (chip.count > 0 ? Theme.text : Theme.textDim)
                            font.pixelSize: Theme.fontSmall
                        }
                        MouseArea {
                            id: chipArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Ui.overview = false;
                                Hyprland.dispatch("hl.dsp.focus({ workspace = " + chip.wsId + " })");
                            }
                        }
                        DropArea {
                            id: chipDrop
                            anchors.fill: parent
                            keys: ["mi-shell-window"]
                            onDropped: win.moveTo(win.dragging, chip.wsId)
                        }
                    }
                }
            }

            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: rows.implicitHeight
                clip: true

                Column {
                    id: rows
                    width: parent.width
                    spacing: 22

                    Repeater {
                        model: win.spaces
                        delegate: Item {
                            id: space
                            required property var modelData
                            width: rows.width
                            height: spaceCol.implicitHeight

                            // soltar en la sección de un escritorio = mandarla allí
                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: -6
                                color: "transparent"
                                border.width: 1
                                border.color: Theme.accent
                                visible: spaceDrop.containsDrag
                            }
                            DropArea {
                                id: spaceDrop
                                anchors.fill: parent
                                keys: ["mi-shell-window"]
                                onDropped: win.moveTo(win.dragging, space.modelData.id)
                            }

                            Column {
                                id: spaceCol
                                width: parent.width
                                spacing: 8

                                Section {
                                    width: parent.width
                                    title: win.spaceTitle(space.modelData)
                                           + (space.modelData.focused ? "  ◂ current" : "")
                                }
                                Flow {
                                    width: parent.width
                                    spacing: 12
                                    Repeater {
                                        model: space.modelData.toplevels.values.filter(t => win.matches(t))
                                        delegate: Rectangle {
                                            id: card
                                            required property var modelData
                                            readonly property bool isActive: Hyprland.activeToplevel === modelData
                                            readonly property bool isSel: win.selected === modelData
                                            width: win.cardW
                                            height: win.cardH
                                            color: Theme.surface
                                            opacity: win.dragging === modelData ? 0.35 : 1
                                            border.width: isActive || isSel ? 2 : Theme.borderWidth
                                            border.color: isSel ? Theme.text : (isActive ? Theme.accent : (cardArea.containsMouse ? Theme.text : Theme.border))

                                            // vista en directo de la ventana
                                            ScreencopyView {
                                                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
                                                height: win.cardH - 44
                                                captureSource: card.modelData.wayland
                                                live: win.visible
                                                constraintSize: Qt.size(width, height)
                                            }
                                            Label {
                                                id: cardTitle
                                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8 }
                                                text: ((card.modelData.wayland && card.modelData.wayland.appId) || "?").toUpperCase()
                                                      + "  ·  " + card.modelData.title
                                                elide: Text.ElideRight
                                                font.pixelSize: Theme.fontSmall
                                                color: card.isActive ? Theme.text : Theme.textDim
                                            }
                                            MouseArea {
                                                id: cardArea
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                preventStealing: true   // que el Flickable no se quede el arrastre
                                                cursorShape: moved ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                                property point pressPos
                                                property bool moved: false

                                                onContainsMouseChanged: {
                                                    if (containsMouse) win.hovered = card.modelData;
                                                    else if (win.hovered === card.modelData) win.hovered = null;
                                                }
                                                onPressed: mouse => { pressPos = Qt.point(mouse.x, mouse.y); moved = false; }
                                                onPositionChanged: mouse => {
                                                    if (!pressed) return;
                                                    if (!moved && Math.hypot(mouse.x - pressPos.x, mouse.y - pressPos.y) > 12) {
                                                        moved = true;
                                                        ghostLabel.text = cardTitle.text;
                                                        win.dragging = card.modelData;
                                                    }
                                                    if (moved) {
                                                        const p = mapToItem(overlay, mouse.x, mouse.y);
                                                        ghost.x = p.x - ghost.width / 2;
                                                        ghost.y = p.y - ghost.height / 2;
                                                    }
                                                }
                                                onReleased: {
                                                    if (moved) ghost.Drag.drop();
                                                    win.dragging = null;
                                                }
                                                onClicked: if (!moved) win.go(card.modelData)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // lo que se ve bajo el cursor al arrastrar una ventana
        Rectangle {
            id: ghost
            width: 240
            height: 44
            z: 100
            visible: win.dragging !== null
            color: Theme.surface
            border.width: 2
            border.color: Theme.accent
            Drag.active: win.dragging !== null
            Drag.keys: ["mi-shell-window"]
            Drag.hotSpot: Qt.point(width / 2, height / 2)

            Label {
                id: ghostLabel
                anchors.fill: parent
                anchors.margins: 10
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                font.pixelSize: Theme.fontSmall
            }
        }
    }
}
