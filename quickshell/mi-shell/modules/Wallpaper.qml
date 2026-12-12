// Wallpaper — fondo de pantalla con dos modos: normal y alternativo (arte ASCII).
// Super+W  (qs -c mi-shell ipc call wallpaper toggle) cambia de uno a otro "imprimiéndolo",
// como una impresora 3D (shaders/print.frag):
//   1. la silueta: los contornos se trazan línea a línea
//   2. el relleno: crece desde esas líneas hacia fuera, en anillos y en el mismo orden
//   (en ASCII, carácter a carácter, como si lo tecleara una terminal; la boquilla = cursor rojo)
//   con la "boquilla" en rojo en el frente de dibujo
// El modo elegido se guarda y se recuerda al reiniciar.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs

Scope {
    id: root
    property bool dots: true          // modo actual: true = alternativo (ASCII)
    property bool loaded: false

    // modo guardado en ~/.local/state/quickshell/…/wallpaper-mode
    FileView {
        id: state
        path: Quickshell.statePath("wallpaper-mode")
        printErrors: false
        onLoaded: { root.dots = state.text().trim() !== "normal"; root.loaded = true; }
        onLoadFailed: root.loaded = true
    }

    // fondo nuevo elegido en Ajustes: se imprime su versión normal (la ASCII puede no estar aún).
    // Aquí y no en cada pantalla: con varios monitores, cada uno haría toggle() y se anularían
    signal redraw()
    Connections {
        target: Config
        // solo después de cargar el modo guardado: al arrancar, Ajustes "cambia" el fondo al leer su
        // archivo, y escribir el modo a mitad de la lectura la cancelaba (loaded no llegaba nunca: negro)
        function onWallpaperChanged() { if (!root.loaded || !Settings.ready) return; if (root.dots) root.toggle(); else root.redraw(); }
    }

    function toggle() {
        root.dots = !root.dots;
        state.setText(root.dots ? "alt" : "normal");
    }

    IpcHandler {
        target: "wallpaper"
        function toggle(): void { root.toggle(); }
        function ascii(): void { if (!root.dots) root.toggle(); }
        function normal(): void { if (root.dots) root.toggle(); }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "mi-shell-wallpaper"
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: Theme.bg

            function src(d) { return "file://" + (d ? Config.wallpaperAlt : Config.wallpaper); }

            // capa de abajo: lo que ya está dibujado
            Image {
                id: base
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: false        // ya está en caché (la cargó "next"): cambio instantáneo, sin parpadeo
                // se fija al arrancar y al terminar cada dibujado (mientras, sigue la imagen vieja)
                Component.onCompleted: if (root.loaded) source = win.src(root.dots)
                // sin versión ASCII (aún no hecha, o falta python-numpy/pillow): la normal
                onStatusChanged: if (status === Image.Error && root.dots) source = win.src(false)
            }

            // capa de arriba: la imagen nueva, "impresa" por el shader
            Image {
                id: next
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: false
                onStatusChanged: {
                    // la versión ASCII no existe: volver al fondo normal en vez de quedarse en negro
                    if (status === Image.Error && root.dots) { root.dots = false; return; }
                    win.tryStart();
                }
            }
            Image {
                id: orderImg                     // orden del contorno (wallpapers/tools/print_order.py)
                anchors.fill: parent
                fillMode: Image.Stretch
                smooth: false                    // ¡sin interpolar! cada píxel guarda un número
                cache: false                     // releer si se regeneran las texturas
                mipmap: false
                visible: false
                // el mapa de ESTE fondo; si aún no está hecho, el genérico de assets/
                property bool fallback: false
                onStatusChanged: {
                    if (status === Image.Error && !fallback) {
                        fallback = true;
                        source = "file://" + Quickshell.shellDir + "/assets/wallpaper/" + (root.dots ? "order-ascii.png" : "order-lines.png");
                    } else win.tryStart();
                }
            }
            ShaderEffect {
                id: printer
                anchors.fill: parent
                visible: drawAnim.running
                property var source: next
                property var order: orderImg
                property real progress: 0
                property real outlineShare: 0.35
                property color accent: Theme.accent
                fragmentShader: Qt.resolvedUrl("../shaders/print.qsb")
            }

            NumberAnimation {
                id: drawAnim
                target: printer
                property: "progress"
                from: 0
                to: 1
                duration: Config.wallpaperDrawMs
                easing.type: Easing.Linear       // velocidad constante, como una máquina
                onFinished: base.source = next.source
            }

            // empezar a dibujar cuando la imagen nueva y la máscara estén cargadas
            property bool pending: false
            function tryStart() {
                if (pending && next.status === Image.Ready && orderImg.status === Image.Ready) {
                    pending = false;
                    printer.progress = 0;
                    drawAnim.restart();
                }
            }

            // dibujar ("imprimir") la versión que toca del fondo actual
            function draw() {
                if (!root.loaded) return;
                if (drawAnim.running) { drawAnim.stop(); base.source = next.source; }   // cambio a mitad: terminar el anterior
                pending = true;
                next.source = src(root.dots);
                orderImg.fallback = false;
                orderImg.source = "";
                orderImg.source = "file://" + Config.wallpaperOrder(root.dots);
                tryStart();
            }
            Connections {
                target: root
                function onLoadedChanged() { if (root.loaded) base.source = win.src(root.dots); }
                function onDotsChanged() { win.draw(); }
                function onRedraw() { win.draw(); }
            }

        }
    }
}
