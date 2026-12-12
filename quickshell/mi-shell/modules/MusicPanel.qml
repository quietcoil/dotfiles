// MusicPanel — opens when you click the music in the bar.
// Retro turntable: a spinning vinyl with the cover art, a tonearm that drops when playing,
// controls, progress and Spotify search.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.components
import qs.services

PanelWindow {
    id: win
    WlrLayershell.namespace: "mi-shell-music"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Ui.music ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; right: true }
    margins { top: Theme.barHeight; right: 8 }
    implicitWidth: 460
    implicitHeight: 300
    color: "transparent"
    visible: Ui.music

    HyprlandFocusGrab {
        active: Ui.music
        windows: [win]
        onCleared: Ui.music = false
    }

    Box {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Ui.music = false

        // ── turntable ──
        Rectangle {
            id: deck
            x: Theme.pad; y: Theme.pad
            width: 200; height: 200
            color: Theme.surface
            border.width: Theme.borderWidth
            border.color: Theme.border

            Vinyl {
                id: vinyl
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: -10
                size: 170
                art: Media.art
                spinning: Media.playing && Ui.music    // hidden: no spinning
            }
            // tonearm: pivots in the corner; drops onto the record when playing
            Item {
                x: parent.width - 30; y: 14
                width: 12; height: 12
                Rectangle { anchors.centerIn: parent; width: 14; height: 14; radius: 7; color: Theme.surfaceHi; border.width: 1; border.color: Theme.textDim }
                Item {
                    anchors.centerIn: parent
                    rotation: Media.playing ? 28 : 6
                    Behavior on rotation { NumberAnimation { duration: 600; easing.type: Easing.InOutQuad } }
                    Rectangle { x: -1; y: 0; width: 2; height: 120; color: Theme.textDim }
                    Rectangle { x: -4; y: 116; width: 8; height: 14; color: Theme.accent }   // cartridge
                }
            }
            Label {
                anchors { left: parent.left; bottom: parent.bottom; margins: 6 }
                text: "33⅓"
                color: Theme.textDim
                font.pixelSize: 9
            }
        }

        // ── info and controls ──
        ColumnLayout {
            anchors { left: deck.right; right: parent.right; top: parent.top; margins: Theme.pad }
            spacing: 6

            Label {
                text: Media.playing ? "NOW PLAYING" : (Media.player ? "PAUSED" : "NOTHING PLAYING")
                color: Media.playing ? Theme.accent : Theme.textDim
                font.pixelSize: Theme.fontSmall
                font.letterSpacing: 1
            }
            Label {
                Layout.fillWidth: true
                // nothing playing: a sentence instead of a lone dash
                text: Media.title || (Media.player ? "—" : "Play something, or search Spotify below")
                color: Media.title || Media.player ? Theme.text : Theme.textDim
                font.pixelSize: Media.title || Media.player ? 15 : Theme.fontSize
                font.bold: Media.title !== "" || Media.player !== null
                wrapMode: Text.Wrap
                maximumLineCount: 2
            }
            Label {
                Layout.fillWidth: true
                text: Media.artist
                color: Theme.text
            }
            Label {
                Layout.fillWidth: true
                text: Media.album
                color: Theme.textDim
                font.pixelSize: Theme.fontSmall
            }

            Item { Layout.preferredHeight: 4 }

            // progress
            Slider {
                Layout.fillWidth: true
                visible: Media.length > 0
                value: Media.length > 0 ? Media.position / Media.length : 0
                onMoved: v => Media.seek(v)
            }
            RowLayout {
                Layout.fillWidth: true
                visible: Media.length > 0
                Label { text: Media.fmt(Media.position); color: Theme.textDim; font.pixelSize: Theme.fontSmall }
                Item { Layout.fillWidth: true }
                Label { text: "-" + Media.fmt(Media.length - Media.position); color: Theme.textDim; font.pixelSize: Theme.fontSmall }
            }
            Label {                     // live or unknown length: no progress bar
                visible: Media.player !== null && Media.length === 0
                text: Media.playing ? "● LIVE · " + (Media.player?.identity || "").toUpperCase() : (Media.player?.identity || "").toUpperCase()
                color: Media.playing ? Theme.accent : Theme.textDim
                font.pixelSize: Theme.fontSmall
                font.letterSpacing: 1
            }

            // controls (without a player they do nothing: hidden)
            RowLayout {
                Layout.fillWidth: true
                visible: Media.player !== null
                spacing: 6
                Btn { Layout.fillWidth: true; text: "⏮"; fontSize: 13; onClicked: Media.player && Media.player.previous() }
                Btn { Layout.fillWidth: true; text: Media.playing ? "❚❚" : "▶"; fontSize: 13; active: Media.playing; onClicked: Media.player && Media.player.togglePlaying() }
                Btn { Layout.fillWidth: true; text: "⏭"; fontSize: 13; onClicked: Media.player && Media.player.next() }
                Btn {
                    text: "⤮"; fontSize: 13
                    visible: Media.player !== null && Media.player.shuffleSupported
                    active: Media.player !== null && Media.player.shuffle
                    onClicked: Media.player.shuffle = !Media.player.shuffle
                }
            }
        }

        // ── Spotify search ──
        RowLayout {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Theme.pad }
            spacing: 6
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 28
                color: Theme.surface
                border.width: Theme.borderWidth
                border.color: search.activeFocus ? Theme.accent : Theme.border
                Label { x: 8; anchors.verticalCenter: parent.verticalCenter; text: "⌕"; color: Theme.accent }
                TextInput {
                    id: search
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 26; rightMargin: 8 }
                    color: Theme.text
                    selectionColor: Theme.accent
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSize
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: search.text === "" && !search.activeFocus
                        text: "Search Spotify…"
                        color: Theme.textDim
                    }
                    Keys.onReturnPressed: { Media.search(text); text = ""; Ui.music = false; }
                    Keys.onEscapePressed: Ui.music = false
                }
            }
            Btn { text: "OPEN SPOTIFY"; onClicked: { Media.openApp(); Ui.music = false; } }
        }
    }
}
