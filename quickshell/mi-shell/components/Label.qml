// Label — text with the theme's font and colors.
import QtQuick
import qs

Text {
    color: Theme.text
    font.family: Theme.fontMono
    font.pixelSize: Theme.fontSize
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
}
