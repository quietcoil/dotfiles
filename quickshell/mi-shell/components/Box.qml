// Box — panel background: dark glass with a thin border and a red mark in the corner.
import QtQuick
import qs

Rectangle {
    color: Theme.glass
    border.width: Theme.borderWidth
    border.color: Theme.border

    Rectangle {          // accent mark (top-left corner)
        x: 0; y: 0
        width: 24; height: 2
        color: Theme.accent
    }
}
