// NotesPanel — borde derecho: el vault de notas (services/Notes.qml) + historial del portapapeles.
// Pestaña en el borde; clic o Super+N. Esc cierra. Las notas se guardan solas.
// Arriba: buscar (nombre o contenido) y la lista; Enter en la búsqueda abre la primera o, si no
// hay ninguna, crea una con ese nombre. Doble clic en el título de la nota = renombrar.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.components
import qs.services

Scope {
    id: root
    // ── pestaña del borde ──
    PanelWindow {
        WlrLayershell.namespace: "mi-shell-tab"
        exclusionMode: ExclusionMode.Ignore
        anchors.right: true
        implicitWidth: tabArea.containsMouse ? 26 : 6
        implicitHeight: 90
        color: "transparent"
        visible: !Ui.notes

        Rectangle {
            anchors.fill: parent
            color: tabArea.containsMouse ? Theme.glassHi : Theme.glass
            border.width: Theme.borderWidth
            border.color: Theme.border
            Rectangle { anchors.right: parent.right; width: 2; height: parent.height; color: Theme.accent }
            Label {
                anchors.centerIn: parent
                visible: tabArea.containsMouse
                text: "NOTES"
                rotation: 90
                font.pixelSize: Theme.fontSmall
            }
        }
        MouseArea {
            id: tabArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Ui.toggle("notes")
        }
    }

    // ── la nota abierta ──
    property bool loading: false
    FileView {
        id: file
        path: Notes.current !== "" ? Notes.path(Notes.current) : ""
        atomicWrites: true
        blockWrites: true                                   // guardar antes de renombrar o cambiar de nota
        printErrors: false
        watchChanges: true                                  // si la editas fuera (Obsidian, Kate…)
        onFileChanged: if (!saveTimer.running) reload()
        onLoaded: { if (!saveTimer.running) root.put(file.text()); }
        onLoadFailed: root.put("")
    }
    property string firstText: ""            // si el archivo carga antes de que exista el editor
    property bool editorReady: false
    function put(t) {
        if (!editorReady) { firstText = t; return; }
        loading = true; editor.text = t; loading = false;
    }
    function flush() { if (saveTimer.running) { saveTimer.stop(); file.setText(editor.text); } }
    Timer {          // guardar 600 ms después de dejar de escribir
        id: saveTimer
        interval: 600
        onTriggered: file.setText(editor.text)
    }

    // ── el panel ──
    PanelWindow {
        id: win
        WlrLayershell.namespace: "mi-shell-notes"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: Ui.notes ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        anchors { right: true; top: true; bottom: true }
        margins { right: 8; top: Theme.barHeight + 8; bottom: 8 }
        implicitWidth: 440
        color: "transparent"
        visible: Ui.notes

        onVisibleChanged: if (visible) { Clip.refresh(); Notes.refresh(); editor.forceActiveFocus(); } else root.flush()

        Box {
            anchors.fill: parent

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.pad
                spacing: Theme.gap

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        text: "NOTES"
                        font.family: Theme.fontDot
                        font.pixelSize: 22
                        font.weight: Font.Black
                    }
                    Item { Layout.fillWidth: true }
                    Label {
                        text: saveTimer.running ? "· unsaved" : "· saved"
                        color: saveTimer.running ? Theme.warn : Theme.textDim
                        font.pixelSize: Theme.fontSmall
                    }
                    Btn { text: "+ NEW"; onClicked: { root.flush(); Notes.create(search.text); search.text = ""; editor.forceActiveFocus(); } }
                    Btn { text: "✕"; onClicked: Ui.notes = false }
                }
                // buscar
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 28
                    color: Theme.surface
                    border.width: Theme.borderWidth
                    border.color: search.activeFocus ? Theme.accent : Theme.border
                    Label { x: 8; anchors.verticalCenter: parent.verticalCenter; text: "/"; color: Theme.accent }
                    TextInput {
                        id: search
                        anchors.fill: parent
                        anchors.leftMargin: 22
                        anchors.rightMargin: 8
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.text
                        selectionColor: Theme.accent
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSize
                        clip: true
                        onTextChanged: Notes.query = text
                        Keys.onReturnPressed: {
                            root.flush();
                            if (Notes.shown.length > 0) Notes.open(Notes.shown[0].name);
                            else Notes.create(text);
                            text = "";
                            editor.forceActiveFocus();
                        }
                        Keys.onEscapePressed: { if (text !== "") text = ""; else editor.forceActiveFocus(); }
                        Keys.onDownPressed: notes.forceActiveFocus()
                    }
                    Label {
                        anchors.fill: parent
                        anchors.leftMargin: 22
                        visible: search.text === ""
                        text: "search " + Notes.list.length + " notes · Enter open / create"
                        color: Theme.textDim
                        font.pixelSize: Theme.fontSmall
                    }
                }

                // lista del vault
                ListView {
                    id: notes
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(contentHeight, 26 * 5 + 4 * 4)
                    clip: true
                    spacing: 4
                    model: Notes.shown
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool open: modelData.name === Notes.current
                        width: notes.width
                        height: 26
                        color: open ? Theme.surfaceHi : (nrow.containsMouse ? Theme.surfaceHi : Theme.surface)
                        border.width: Theme.borderWidth
                        border.color: open ? Theme.accent : ((nrow.containsMouse || (ListView.isCurrentItem && notes.activeFocus)) ? Theme.textDim : Theme.border)
                        Label {
                            anchors { left: parent.left; right: when.left; leftMargin: 8; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            text: modelData.name
                            color: open ? Theme.text : Theme.textDim
                            font.pixelSize: Theme.fontSmall
                        }
                        Label {
                            id: when
                            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            text: Qt.formatDateTime(new Date(modelData.mtime * 1000), "dd MMM").toUpperCase()
                            color: Theme.textDim
                            font.pixelSize: Theme.fontSmall
                        }
                        MouseArea {
                            id: nrow
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { root.flush(); Notes.open(modelData.name); editor.forceActiveFocus(); }
                        }
                    }
                    Keys.onReturnPressed: { if (currentIndex >= 0) { root.flush(); Notes.open(Notes.shown[currentIndex].name); editor.forceActiveFocus(); } }
                    Keys.onUpPressed: { if (currentIndex <= 0) search.forceActiveFocus(); else decrementCurrentIndex(); }
                    Keys.onEscapePressed: Ui.notes = false
                    Label {
                        anchors.centerIn: parent
                        visible: notes.count === 0 && search.text !== ""
                        text: "NO MATCH · Enter creates \"" + search.text + "\""
                        color: Theme.textDim
                        font.pixelSize: Theme.fontSmall
                    }
                }

                // título de la nota: doble clic para renombrar · DEL la manda a la papelera
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Label { text: "//"; color: Theme.accent; font.pixelSize: Theme.fontSmall }
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: 22
                        Label {
                            anchors.fill: parent
                            visible: !title.visible
                            text: Notes.current.toUpperCase()
                            font.letterSpacing: 1
                            MouseArea { anchors.fill: parent; onDoubleClicked: { title.text = Notes.current; title.visible = true; title.forceActiveFocus(); title.selectAll(); } }
                        }
                        TextInput {
                            id: title
                            anchors.fill: parent
                            visible: false
                            verticalAlignment: TextInput.AlignVCenter
                            color: Theme.text
                            selectionColor: Theme.accent
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize
                            function done(ok) { if (ok) { root.flush(); Notes.rename(Notes.current, text); } visible = false; editor.forceActiveFocus(); }
                            Keys.onReturnPressed: done(true)
                            Keys.onEscapePressed: done(false)
                            onActiveFocusChanged: if (!activeFocus && visible) done(true)
                        }
                    }
                    Btn {
                        property bool sure: false
                        text: sure ? "SURE?" : "DEL"
                        danger: true
                        visible: Notes.current !== ""
                        onClicked: { if (sure) { saveTimer.stop(); Notes.trash(Notes.current); sure = false; } else { sure = true; unsure.restart(); } }
                        Timer { id: unsure; interval: 3000; onTriggered: parent.sure = false }
                    }
                }

                // editor de la nota
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: Theme.surface
                    border.width: Theme.borderWidth
                    border.color: editor.activeFocus ? Theme.accent : Theme.border

                    Flickable {
                        id: flick
                        anchors.fill: parent
                        anchors.margins: 8
                        clip: true
                        contentHeight: editor.contentHeight
                        boundsBehavior: Flickable.StopAtBounds
                        function follow(r) {   // que el cursor no se salga de la vista
                            if (r.y < contentY) contentY = r.y;
                            else if (r.y + r.height > contentY + height) contentY = r.y + r.height - height;
                        }
                        TextEdit {
                            id: editor
                            width: flick.width
                            color: Theme.text
                            selectionColor: Theme.accent
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize
                            wrapMode: TextEdit.Wrap
                            selectByMouse: true
                            readOnly: Notes.current === ""
                            onTextChanged: if (!root.loading && Notes.current !== "") saveTimer.restart()
                            onCursorRectangleChanged: flick.follow(cursorRectangle)
                            Keys.onEscapePressed: Ui.notes = false
                            Component.onCompleted: { root.editorReady = true; root.put(root.firstText); }
                        }
                    }
                }

                // portapapeles: buscar + lista (las imágenes, con miniatura)
                RowLayout {
                    Layout.fillWidth: true
                    Section { Layout.fillWidth: true; title: "clipboard · " + (Clip.query ? Clip.shown.length + "/" : "") + Clip.entries.length }
                    Btn { text: "CLEAR ALL"; danger: true; onClicked: Clip.clear() }
                }
                Field {
                    id: clipSearch
                    Layout.fillWidth: true
                    hint: "search clipboard · Enter copies the first"
                    input.onTextChanged: Clip.query = input.text
                    onSubmit: if (Clip.shown.length) { Clip.copy(Clip.shown[0].id); input.text = ""; Ui.notes = false; }
                }
                ListView {
                    id: clips
                    Layout.fillWidth: true
                    Layout.preferredHeight: 230
                    clip: true
                    spacing: 4
                    model: Clip.shown
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Rectangle {
                        id: clipRow
                        required property var modelData
                        // imágenes: cliphist las lista como "[[ binary data 472 KiB png 903x746 ]]"
                        readonly property var img: modelData.image ? modelData.text.match(/^\[\[ binary data ([\d.]+ \w+) (\w+) (\d+x\d+) \]\]$/) : null
                        width: clips.width
                        height: modelData.image ? 64 : 30
                        color: row.containsMouse ? Theme.surfaceHi : Theme.surface
                        border.width: Theme.borderWidth
                        border.color: row.containsMouse ? Theme.textDim : Theme.border
                        Image {
                            id: thumbImg
                            visible: clipRow.modelData.image
                            x: 4; y: 4
                            width: 96; height: parent.height - 8
                            source: clipRow.modelData.image ? Clip.thumb(clipRow.modelData.id) : ""
                            sourceSize: Qt.size(192, 112)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: false
                        }
                        Label {
                            anchors.left: clipRow.modelData.image ? thumbImg.right : parent.left
                            anchors.right: del.left
                            anchors.margins: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: clipRow.img ? "IMAGE · " + clipRow.img[2].toUpperCase() + "\n" + clipRow.img[3].replace("x", "×") + " · " + clipRow.img[1]
                                              : clipRow.modelData.text.replace(/\s+/g, " ")
                            elide: clipRow.img ? Text.ElideNone : Text.ElideRight
                            color: clipRow.img ? Theme.textDim : Theme.text
                            font.pixelSize: Theme.fontSmall
                        }
                        MouseArea {
                            id: row
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { Clip.copy(clipRow.modelData.id); Ui.notes = false; }
                        }
                        Label {
                            id: del
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            visible: row.containsMouse
                            text: "✕"
                            color: Theme.accent
                            MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: Clip.remove(clipRow.modelData.id) }
                        }
                    }
                    Label {
                        anchors.centerIn: parent
                        visible: clips.count === 0
                        text: Clip.query ? "NO MATCH" : "NOTHING COPIED YET"
                        color: Theme.textDim
                        font.pixelSize: Theme.fontSmall
                    }
                }
            }
        }
    }
}
