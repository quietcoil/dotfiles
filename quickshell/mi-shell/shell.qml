//@ pragma IconTheme YAMIS-Nothing
//@ pragma Env QS_NO_RELOAD_POPUP=1

// shell.qml — punto de entrada de mi-shell.  Arranca con: qs -c mi-shell
//
//   Theme.qml / Config.qml   apariencia y ajustes (edita estos dos)
//   modules/                 piezas de la pantalla (barra, dock, paneles…)
//   services/                datos (música, audio, sensores, chat…)
//   components/              bloques reutilizables (botones, textos, iconos)
//
// Atajos (ver ~/Projects/dotfiles/hypr/hyprland.lua):
//   Super+A chat IA · Super+N notas/portapapeles · Super+Tab ventanas · Super+D código
//   Super+R lanzador · Super+Escape centro de control · Super+F1 chuleta de atajos · Super+I ajustes 
import QtQuick
import Quickshell
import qs.modules
import qs.services

ShellRoot {
    Wallpaper {}    // Super+W: normal ⇄ puntos
    Bar {}
    Dock {}
    ChatPanel {}
    NotesPanel {}
    ControlCenter {}
    Overview {}
    CodeView {}
    Launcher {}
    CalendarPanel {}
    MusicPanel {}
    NowPlaying {}
    Notifications {}
    Osd {}
    Help {}
    SettingsPanel {}
    Lock {}
    Ipc {}

    // servicios que trabajan aunque no se vea nada: avisos de eventos
    readonly property var _events: Events
}
