// Lock — pantalla de bloqueo propia (protocolo de bloqueo de Wayland + contraseña por PAM).
// Se activa con Super+L, el botón LOCK del centro de control, hypridle (inactividad / antes
// de suspender) o:  qs -c mi-shell ipc call ui lock
// Fondo: el EVA-01 en ASCII, oscurecido. Reloj en Doto. Enter = desbloquear, Esc = borrar.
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
    property int fails: 0

    function tryUnlock(pw) {
        if (busy || pw === "") return;
        pending = pw;
        busy = true;
        error = "";
        pam.start();
    }

    PamContext {
        id: pam
        config: "login"
        onPamMessage: {
            if (responseRequired) { respond(root.pending); root.pending = ""; }
        }
        onCompleted: result => {
            root.busy = false;
            if (result === PamResult.Success) {
                root.fails = 0; root.error = "";
                Ui.locked = false;
            } else {
                root.fails++;
                root.error = "WRONG PASSWORD";
            }
        }
        onError: () => { root.busy = false; root.error = "AUTH ERROR"; }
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
            color: Theme.bg

            SystemClock { id: clock; precision: SystemClock.Minutes }   // solo se ve HH:mm

            // fondo ASCII oscurecido
            Image {
                anchors.fill: parent
                source: "file://" + Config.wallpaperAlt
                fillMode: Image.PreserveAspectCrop
                opacity: 0.35
            }
            Rectangle {       // viñeta: más oscuro en el centro, donde va el texto
                anchors.centerIn: parent
                width: 620; height: 420
                color: Qt.rgba(0, 0, 0, 0.75)
                border.width: Theme.borderWidth
                border.color: Theme.border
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
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 340
                    implicitHeight: 40
                    color: Theme.surface
                    border.width: Theme.borderWidth
                    border.color: root.error !== "" ? Theme.accent : (pw.activeFocus ? Theme.text : Theme.border)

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
                                loops: Animation.Infinite
                                NumberAnimation { to: 0; duration: 500 }
                                NumberAnimation { to: 1; duration: 500 }
                            }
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
                        onTextChanged: if (text !== "") root.error = ""
                        Keys.onReturnPressed: { root.tryUnlock(text); text = ""; }
                        Keys.onEnterPressed: { root.tryUnlock(text); text = ""; }
                        Keys.onEscapePressed: text = ""
                    }
                }

                Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.busy ? "CHECKING…"
                        : root.error !== "" ? root.error + (root.fails > 1 ? "  ×" + root.fails : "")
                        : root.caps ? "CAPS LOCK IS ON"
                        : "TYPE PASSWORD · ENTER"
                    color: root.error !== "" ? Theme.accent : (root.caps ? Theme.warn : Theme.textDim)
                    font.pixelSize: Theme.fontSmall
                    font.letterSpacing: 1
                }
            }

            // abajo: canción que suena, si hay
            Label {
                anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 40 }
                visible: Media.playing
                text: "♪  " + Media.artist + " — " + Media.title
                color: Theme.textDim
                font.pixelSize: Theme.fontSmall
            }
        }
    }
}
