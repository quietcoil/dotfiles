// Box — fondo de panel: cristal oscuro con borde fino y una marca roja en la esquina.
import QtQuick
import qs

Rectangle {
    color: Theme.glass
    border.width: Theme.borderWidth
    border.color: Theme.border

    Rectangle {          // marca de acento (esquina superior izquierda)
        x: 0; y: 0
        width: 24; height: 2
        color: Theme.accent
    }
}
