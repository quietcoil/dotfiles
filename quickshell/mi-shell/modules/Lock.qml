// Lock — pantalla de bloqueo propia (protocolo de bloqueo de Wayland + contraseña por PAM).
// Se activa con Super+L, el botón LOCK del centro de control, hypridle (inactividad / antes
// de suspender) o:  qs -c mi-shell ipc call ui lock
// Fondo: el EVA-01 en ASCII, oscurecido. Reloj en Doto. Enter = desbloquear, Esc = borrar.
//  · contraseña mal: el campo tiembla y se pone rojo; los mensajes de PAM se enseñan tal cual
//    (p. ej. faillock: "account locked… N minutes left")
//  · lo escrito se borra solo tras 30 s sin teclear (que nadie lo termine por ti)
//  · abajo: la canción con ⏮ ❚❚ ⏭, y las notificaciones que han llegado mientras tanto
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs
import qs.components
import qs.services

Scope {
    id: root
    property string pending: ""        // la contraseña, solo mientras PAM la pide
    property bool busy: false
    property string error: ""
    property string pamInfo: ""        // último mensaje de PAM que no es la pregunta de la contraseña
    property int fails: 0
    signal failed()                    // para el temblor del campo

    // notificaciones llegadas con la pantalla bloqueada
    property int notifMark: 0
    readonly property int notifNew: Notifs.history.filter(h => h.key > notifMark).length
    Connections {
        target: Ui
        function onLockedChanged() {
            if (Ui.locked) {
                root.notifMark = Notifs.history.length ? Notifs.history[0].key : 0;
                root.error = ""; root.pamInfo = "";
            }
        }
    }

    function tryUnlock(pw) {
        if (busy || pw === "") return;
        pending = pw;
        busy = true;
        error = "";
        pamInfo = "";
        pam.start();
    }

    PamContext {
        id: pam
        config: "login"
        onPamMessage: {
            if (responseRequired) { respond(root.pending); root.pending = ""; }
            else if (message.trim() !== "") root.pamInfo = message.trim();
        }
        onCompleted: result => {
            root.busy = false;
            root.pending = "";
            if (result === PamResult.Success) {
                root.fails = 0; root.error = ""; root.pamInfo = "";
                Ui.locked = false;
            } else {
                root.fails++;
                root.error = root.pamInfo !== "" ? root.pamInfo.toUpperCase() : "WRONG PASSWORD";
                root.failed();
            }
        }
        onError: () => { root.busy = false; root.pending = ""; root.error = "AUTH ERROR"; root.failed(); }
    }
    // Bloq Mayús: se lee el LED del teclado (/sys/class/leds/inputN::capslock), solo con la pantalla bloqueada
    property string capsPath: ""
    property bool caps: false
    Process {
        running: true
        command: ["sh", "-c", "ls -d /sys/class/leds/*::capslock 2>/dev/null | head -n1"]
        stdout: StdioCollector { onStreamFinished: root.capsPath = text.trim() }
    }
    FileView {
        id: capsFile
        path: root.capsPath !== "" ? root.capsPath + "/brightness" : ""
        printErrors: false
        onLoaded: root.caps = capsFile.text().trim() !== "0"
    }
    Timer { interval: 300; repeat: true; running: Ui.locked && root.capsPath !== ""; onTriggered: capsFile.reload() }

    // PAM nunca tarda tanto: devolver el campo si se queda colgado
    Timer { interval: 15000; running: root.busy; onTriggered: { pam.abort(); root.busy = false; root.error = "TIMEOUT"; } }

    WlSessionLock {
        id: lock
        locked: Ui.locked

        WlSessionLockSurface {
            id: surface
            color: Theme.bg

            SystemClock { id: clock; precision: SystemClock.Minutes }   // solo se ve HH:mm

            // todo entra con un fundido corto
            Item {
                id: content
                anchors.fill: parent
                opacity: 0
                Component.onCompleted: fadeIn.start()
                NumberAnimation { id: fadeIn; target: content; property: "opacity"; to: 1; duration: 250; easing.type: Easing.OutCubic }

                // fondo ASCII oscurecido
                Image {
                    anchors.fill: parent
                    source: "file://" + Config.wallpaperAlt
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    opacity: 0.35
                }
                Rectangle {       // recuadro central, más oscuro, donde va el texto
                    anchors.centerIn: parent
                    width: 620; height: 440
                    color: Qt.rgba(0, 0, 0, 0.75)
                    border.width: Theme.borderWidth
                    border.color: root.error !== "" ? Theme.accent : Theme.border
                    Behavior on border.color { ColorAnimation { duration: Theme.animNormal } }
                    Rectangle { width: 48; height: 2; color: Theme.accent }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 14

                    Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: "// LOCKED · " + Quickshell.env("USER").toUpperCase()
                        color: Theme.textDim
                        font.pixelSize: Theme.fontSmall
                        font.letterSpacing: 2
                    }
                    Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: Qt.formatDateTime(clock.date, "HH:mm")
                        font.family: Theme.fontDot
                        font.pixelSize: 120
                        font.weight: Font.Black
                    }
                    Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: Qt.formatDateTime(clock.date, "dddd dd MMMM").toUpperCase()
                        font.pixelSize: Theme.fontSize
                        font.letterSpacing: 2
                    }

                    Item { Layout.preferredHeight: 10 }

                    // campo de contraseña: un cuadrado por carácter
                    Rectangle {
                        id: field
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: 340
                        implicitHeight: 40
                        color: flash.running ? Qt.rgba(0.84, 0.1, 0.13, 0.25) : Theme.surface
                        border.width: Theme.borderWidth
                        border.color: root.error !== "" ? Theme.accent : (pw.activeFocus ? Theme.text : Theme.border)
                        transform: Translate { id: shakeX }

                        // contraseña mal: tiembla (sin rebotes raros: 4 sacudidas cortas)
                        SequentialAnimation {
                            id: shake
                            NumberAnimation { target: shakeX; property: "x"; to: -12; duration: 40 }
                            NumberAnimation { target: shakeX; property: "x"; to: 10;  duration: 60 }
                            NumberAnimation { target: shakeX; property: "x"; to: -6;  duration: 60 }
                            NumberAnimation { target: shakeX; property: "x"; to: 3;   duration: 50 }
                            NumberAnimation { target: shakeX; property: "x"; to: 0;   duration: 40 }
                        }
                        Timer { id: flash; interval: 400 }
                        Connections {
                            target: root
                            function onFailed() { shake.restart(); flash.restart(); }
                        }

                        Label { x: 12; anchors.verticalCenter: parent.verticalCenter; text: ">"; color: Theme.accent }
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            x: 32
                            spacing: 5
                            Repeater {
                                model: Math.min(pw.text.length, 24)
                                Rectangle { width: 8; height: 8; color: root.busy ? Theme.textDim : Theme.text }
                            }
                            Rectangle {       // cursor
                                width: 8; height: 14
                                anchors.verticalCenter: parent.verticalCenter
                                color: Theme.accent
                                visible: !root.busy
                                SequentialAnimation on opacity {
                                    running: Ui.locked
                                    loops: Animation.Infinite
                                    NumberAnimation { to: 0; duration: 500 }
                                    NumberAnimation { to: 1; duration: 500 }
                                }
                            }
                        }
                        // comprobando: una barra que recorre el borde de abajo
                        Rectangle {
                            visible: root.busy
                            anchors.bottom: parent.bottom
                            width: 60; height: 2
                            color: Theme.accent
                            SequentialAnimation on x {
                                running: root.busy
                                loops: Animation.Infinite
                                NumberAnimation { from: 0; to: field.width - 60; duration: 600; easing.type: Easing.InOutSine }
                                NumberAnimation { from: field.width - 60; to: 0; duration: 600; easing.type: Easing.InOutSine }
                            }
                        }
                        TextInput {
                            id: pw
                            anchors.fill: parent
                            opacity: 0                 // invisible: lo que se ve son los cuadrados
                            echoMode: TextInput.Password
                            focus: true
                            enabled: !root.busy
                            Component.onCompleted: forceActiveFocus()
                            onEnabledChanged: if (enabled) forceActiveFocus()   // tras un fallo, seguir escribiendo sin hacer clic
                            onTextChanged: { if (text !== "") { root.error = ""; idleClear.restart(); } }
                            Keys.onReturnPressed: { root.tryUnlock(text); text = ""; }
                            Keys.onEnterPressed: { root.tryUnlock(text); text = ""; }
                            Keys.onEscapePressed: text = ""
                            Timer { id: idleClear; interval: 30000; onTriggered: pw.text = "" }
                        }
                        MouseArea { anchors.fill: parent; onClicked: pw.forceActiveFocus() }
                    }

                    Label {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.maximumWidth: 560
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: root.busy ? "CHECKING…"
                            : root.error !== "" ? root.error + (root.fails > 1 ? "  ×" + root.fails : "")
                            : root.caps ? "CAPS LOCK IS ON"
                            : "TYPE PASSWORD · ENTER"
                        color: root.error !== "" ? Theme.accent : (root.caps ? Theme.warn : Theme.textDim)
                        font.pixelSize: Theme.fontSmall
                        font.letterSpacing: 1
                    }
                    Label {     // aviso de faillock antes de que pase (3 fallos = 10 min sin poder entrar)
                        Layout.alignment: Qt.AlignHCenter
                        visible: root.fails >= 2 && !root.busy
                        text: "CAREFUL · 3 WRONG TRIES LOCK THE ACCOUNT FOR 10 MIN"
                        color: Theme.warn
                        font.pixelSize: 9
                        font.letterSpacing: 1
                    }
                }

                // abajo: notificaciones nuevas y la canción con controles
                ColumnLayout {
                    anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 36 }
                    spacing: 12

                    Label {
                        Layout.alignment: Qt.AlignHCenter
                        visible: root.notifNew > 0
                        text: "󰂚  " + root.notifNew + (root.notifNew === 1 ? " NEW NOTIFICATION" : " NEW NOTIFICATIONS")
                        color: Theme.accent
                        font.pixelSize: Theme.fontSmall
                        font.letterSpacing: 1
                    }
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        visible: Media.player !== null && Media.title !== ""
                        spacing: 10
                        Vinyl {
                            size: 22
                            art: Media.art
                            rotation: (Media.frame * 360 * 1000 / (Media.barFps * Theme.vinylTurnMs)) % 360
                        }
                        Label {
                            Layout.maximumWidth: 420
                            text: (Media.artist ? Media.artist + " — " : "") + Media.title
                            color: Media.playing ? Theme.text : Theme.textDim
                            font.pixelSize: Theme.fontSmall
                        }
                        Btn { text: "⏮"; fontSize: 12; onClicked: Media.player.previous() }
                        Btn { text: Media.playing ? "❚❚" : "▶"; fontSize: 12; active: Media.playing; onClicked: Media.player.togglePlaying() }
                        Btn { text: "⏭"; fontSize: 12; onClicked: Media.player.next() }
                    }
                }
            }
        }
    }
}
