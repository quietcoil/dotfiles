//@ pragma IconTheme YAMIS-Nothing
//@ pragma Env QS_NO_RELOAD_POPUP=1

// shell.qml — mi-shell's entry point.  Start it with: qs -c mi-shell
//
//   Theme.qml / Config.qml   look and settings (edit these two)
//   modules/                 pieces of the screen (bar, dock, panels…)
//   services/                data (music, audio, sensors, chat…)
//   components/              reusable blocks (buttons, labels, icons)
//
// Shortcuts (see hypr/hyprland.lua in the repo):
//   Super+A AI chat · Super+N notes/clipboard · Super+Tab windows · Super+D code
//   Super+R launcher · Super+Escape control center · Super+H shortcut cheat sheet · Super+I settings
import QtQuick
import Quickshell
import qs.modules
import qs.services

ShellRoot {
    Wallpaper {}    // Super+W: normal ⇄ ASCII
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

    // services that work even when nothing is shown: event notifications
    readonly property var _events: Events
}
