// Label — texto con la fuente y colores del tema.
import QtQuick
import qs

Text {
    color: Theme.text
    font.family: Theme.fontMono
    font.pixelSize: Theme.fontSize
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
}
