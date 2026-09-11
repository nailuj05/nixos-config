import QtQuick
import qs.services

// Nerd Font glyph rendered as text. Using the font rather than IconImage
// keeps the bar crisp at any scale and needs no icon theme lookup.
Text {
    property int size: Theme.fontSizeLg

    font.family: Theme.fontFamily
    font.pixelSize: size
    color: Theme.text
    verticalAlignment: Text.AlignVCenter
    renderType: Text.NativeRendering
}
