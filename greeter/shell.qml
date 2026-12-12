// mi-shell greeter — pantalla de inicio de sesión (greetd + Quickshell), gemela del bloqueo (Super+L).
//
// La lanza greetd como usuario "greeter" dentro de un Hyprland mínimo (greeter/hyprland.lua).
// Instalada en /etc/greetd/mi-shell/ por greeter/instalar.sh (el usuario greeter no puede leer tu $HOME:
// el fondo va copiado al lado como wallpaper.png y la fuente Doto en /usr/share/fonts).
//
// Probar sin instalar (sale en una ventana normal, no inicia nada):
//     qs -p greeter/shell.qml                      (fondo opcional: GREETER_WALLPAPER=/ruta/imagen.png)
//
// Enter = entrar · Esc = borrar · F1 apagar · F2 reiniciar · F3 suspender (F1/F2: pulsar dos veces)
// Contraseña mal: el campo tiembla; los mensajes de PAM salen tal cual (faillock: "account locked…").
// Lo escrito se borra solo tras 30 s sin teclear.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Greetd

ShellRoot {
    id: root

    // ── ajustes ──
    readonly property string user: "user"
    readonly property var session: ["/usr/bin/start-hyprland"]
    readonly property var sessionEnv: ["XDG_SESSION_TYPE=wayland", "XDG_CURRENT_DESKTOP=Hyprland", "XDG_SESSION_DESKTOP=Hyprland"]
    readonly property string dir: Qt.resolvedUrl(".").toString().replace("file://", "")
    // instalado: el que copió instalar.sh al lado (si no hay, fondo negro); probando: $GREETER_WALLPAPER
    readonly property string wallpaper: testing ? (Quickshell.env("GREETER_WALLPAPER") || "") : dir + "wallpaper.png"

    // paleta EVA Nothing (copia de quickshell/mi-shell/Theme.qml)
    readonly property color cBg: "#000000"
    readonly property color cSurface: "#0e0e0e"
    readonly property color cBorder: "#2a2a2a"
    readonly property color cText: "#f0f0f0"
    readonly property color cDim: "#808080"
    readonly property color cAccent: "#d71921"
    readonly property string fontMono: "JetBrainsMono Nerd Font"

    // ── estado ──
    readonly property bool testing: !Greetd.available
    property string pending: ""       // la contraseña, solo mientras greetd la pide
    property bool busy: false
    property bool launching: false
    property string error: ""
    property string pamInfo: ""       // último mensaje de PAM que no es la pregunta (p. ej. faillock)
    property int fails: 0
    signal failed()                   // para el temblor del campo

    function login(pw) {
        if (busy || launching || pw === "") return;
        error = ""; pamInfo = "";
        if (testing) { error = "TEST MODE · NOTHING HAPPENS"; failed(); return; }
        pending = pw;
        busy = true;
        Greetd.createSession(user);
    }

    Connections {
        target: Greetd
        function onAuthMessage(message, isError, responseRequired, echoResponse) {
            if (responseRequired) { Greetd.respond(root.pending); root.pending = ""; }
            else if (message.trim() !== "") root.pamInfo = message.trim();   // informativos (faillock…)
        }
        function onReadyToLaunch() {
            root.launching = true;
            Greetd.launch(root.session, root.sessionEnv, true);   // true = Quickshell sale; Hyprland greeter se cierra detrás
        }
        function onAuthFailure(message) {
            root.busy = false; root.pending = ""; root.fails++;
            root.error = root.pamInfo !== "" ? root.pamInfo.toUpperCase() : "WRONG PASSWORD";
            root.failed();
        }
        function onError(err) {
            root.busy = false; root.pending = "";
            root.error = "ERROR · " + err;
            root.failed();
            Greetd.cancelSession();
        }
    }
    Timer { interval: 20000; running: root.busy && !root.launching; onTriggered: { Greetd.cancelSession(); root.busy = false; root.error = "TIMEOUT"; } }

    // Bloq Mayús: se lee el LED del teclado (/sys/class/leds/inputN::capslock)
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
    Timer { interval: 300; repeat: true; running: root.capsPath !== "" && !root.launching; onTriggered: capsFile.reload() }

    // apagar / reiniciar: la primera pulsación arma, la segunda (en 3 s) lo hace — sin sustos por un clic suelto
    Process { id: power }
    property string armed: ""
    Timer { id: disarm; interval: 3000; onTriggered: root.armed = "" }
    function act(what) {
        if (what !== "suspend" && armed !== what) { armed = what; disarm.restart(); return; }
        armed = "";
        if (testing) { error = "TEST MODE · WOULD " + what.toUpperCase(); return; }
        power.command = ["systemctl", what]; power.running = true;
    }
    function poweroff() { act("poweroff"); }
    function reboot()   { act("reboot"); }
    function suspend()  { act("suspend"); }

    // ── pantalla ──
    Component {
        id: face

        Rectangle {
            id: page
            color: root.cBg
            focus: true
            opacity: 0
            Component.onCompleted: fadeIn.start()
            NumberAnimation { id: fadeIn; target: page; property: "opacity"; to: 1; duration: 300; easing.type: Easing.OutCubic }

            SystemClock { id: clock; precision: SystemClock.Minutes }   // solo se ve HH:mm

            Image {
                anchors.fill: parent
                source: root.wallpaper ? "file://" + root.wallpaper : ""
                fillMode: Image.PreserveAspectCrop
                opacity: 0.35
            }
            Rectangle {
                anchors.centerIn: parent
                width: 620; height: 440
                color: Qt.rgba(0, 0, 0, 0.75)
                border.width: 1
                border.color: root.error !== "" ? root.cAccent : root.cBorder
                Behavior on border.color { ColorAnimation { duration: 180 } }
                Rectangle { width: 48; height: 2; color: root.cAccent }
            }

            component L: Text {
                color: root.cText
                font.family: root.fontMono
                font.pixelSize: 12
                Layout.alignment: Qt.AlignHCenter
            }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 14

                L {
                    text: "// LOGIN · " + root.user.toUpperCase() + (root.testing ? " · TEST" : "")
                    color: root.cDim
                    font.pixelSize: 10
                    font.letterSpacing: 2
                }
                L {
                    text: Qt.formatDateTime(clock.date, "HH:mm")
                    font.family: "Doto"          // instalada en /usr/share/fonts (instalar.sh), como en la barra
                    font.pixelSize: 120
                    font.weight: Font.Black
                }
                L {
                    text: Qt.formatDateTime(clock.date, "dddd dd MMMM").toUpperCase()
                    font.letterSpacing: 2
                }

                Item { Layout.preferredHeight: 10 }

                Rectangle {
                    id: field
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 340
                    implicitHeight: 40
                    color: flash.running ? Qt.rgba(0.84, 0.1, 0.13, 0.25) : root.cSurface
                    transform: Translate { id: shakeX }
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
                    // comprobando / arrancando: una barra que recorre el borde de abajo
                    Rectangle {
                        visible: root.busy
                        anchors.bottom: parent.bottom
                        width: 60; height: 2
                        color: root.cAccent
                        SequentialAnimation on x {
                            running: root.busy
                            loops: Animation.Infinite
                            NumberAnimation { from: 0; to: field.width - 60; duration: 600; easing.type: Easing.InOutSine }
                            NumberAnimation { from: field.width - 60; to: 0; duration: 600; easing.type: Easing.InOutSine }
                        }
                    }
                    border.width: 1
                    border.color: root.error !== "" ? root.cAccent : (pw.activeFocus ? root.cText : root.cBorder)

                    L { x: 12; anchors.verticalCenter: parent.verticalCenter; text: ">"; color: root.cAccent }
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 32
                        spacing: 5
                        Repeater {
                            model: Math.min(pw.text.length, 24)
                            Rectangle { width: 8; height: 8; color: root.busy ? root.cDim : root.cText }
                        }
                        Rectangle {
                            width: 8; height: 14
                            anchors.verticalCenter: parent.verticalCenter
                            color: root.cAccent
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
                        opacity: 0
                        echoMode: TextInput.Password
                        focus: true
                        enabled: !root.busy
                        Component.onCompleted: forceActiveFocus()
                        onEnabledChanged: if (enabled) forceActiveFocus()
                        onTextChanged: { if (text !== "") { root.error = ""; idleClear.restart(); } }
                        Keys.onReturnPressed: { root.login(text); text = ""; }
                        Keys.onEnterPressed: { root.login(text); text = ""; }
                        Keys.onEscapePressed: text = ""
                        Keys.onPressed: e => {
                            if (e.key === Qt.Key_F1) root.poweroff();
                            else if (e.key === Qt.Key_F2) root.reboot();
                            else if (e.key === Qt.Key_F3) root.suspend();
                        }
                        Timer { id: idleClear; interval: 30000; onTriggered: pw.text = "" }
                    }
                    MouseArea { anchors.fill: parent; onClicked: pw.forceActiveFocus() }
                }

                L {
                    Layout.maximumWidth: 560
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: root.armed !== "" ? "PRESS AGAIN TO " + (root.armed === "poweroff" ? "POWER OFF" : "REBOOT")
                        : root.launching ? "STARTING HYPRLAND…"
                        : root.busy ? "CHECKING…"
                        : root.error !== "" ? root.error + (root.fails > 1 ? "  ×" + root.fails : "")
                        : root.caps ? "CAPS LOCK IS ON"
                        : "TYPE PASSWORD · ENTER"
                    color: root.armed !== "" || root.error !== "" ? root.cAccent : (root.caps ? "#e28c2f" : root.cDim)
                    font.pixelSize: 10
                    font.letterSpacing: 1
                }
                L {     // aviso de faillock antes de que pase
                    visible: root.fails >= 2 && !root.busy
                    text: "CAREFUL · 3 WRONG TRIES LOCK THE ACCOUNT FOR 10 MIN"
                    color: "#e28c2f"
                    font.pixelSize: 9
                    font.letterSpacing: 1
                }
            }

            // abajo: apagar / reiniciar
            Row {
                anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 40 }
                spacing: 24
                Repeater {
                    model: [{ k: "F1", a: "poweroff", t: "POWER OFF", f: root.poweroff },
                            { k: "F2", a: "reboot",   t: "REBOOT",    f: root.reboot },
                            { k: "F3", a: "suspend",  t: "SUSPEND",   f: root.suspend }]
                    Text {
                        required property var modelData
                        text: "[" + modelData.k + "] " + (root.armed === modelData.a ? "SURE?" : modelData.t)
                        color: root.armed === modelData.a ? root.cAccent : (hover.hovered ? root.cText : root.cDim)
                        font.family: root.fontMono
                        font.pixelSize: 10
                        font.letterSpacing: 1
                        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: modelData.f() }
                    }
                }
            }
        }
    }

    // De verdad: a pantalla completa en cada monitor, con el teclado para ella.
    Variants {
        model: root.testing ? [] : Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "mi-shell-greeter"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: root.cBg
            Loader { anchors.fill: parent; sourceComponent: face; focus: true }
        }
    }

    // Prueba: una ventana normal que puedes cerrar.
    LazyLoader {
        active: root.testing
        FloatingWindow {
            implicitWidth: 1280; implicitHeight: 720
            title: "mi-shell greeter (test)"
            color: root.cBg
            Loader { anchors.fill: parent; sourceComponent: face; focus: true }
        }
    }
}
