import QtQuick

// Printed lettering on the board frame: small letterspaced caps.
Text {
    color: Theme.caption
    font.family: Theme.font
    font.weight: Font.Medium
    font.pixelSize: Theme.captionSize
    font.letterSpacing: Theme.tracking
    font.capitalization: Font.AllUppercase
}
