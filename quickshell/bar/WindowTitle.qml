import QtQuick
import qs.services

// Focused window, shown as "App"
Row {
    id: root

    property int maxWidth: 420

    spacing: 6
    visible: Niri.windowAppId !== "" || Niri.windowTitle !== ""

    // "org.gnome.Nautilus" reads better as "Nautilus".
    function prettyAppId(id) {
        if (!id)
            return "";
        const tail = id.split(".").pop();
        return tail.charAt(0).toUpperCase() + tail.slice(1);
    }

    Text {
        height: root.height
        verticalAlignment: Text.AlignVCenter
        text: root.prettyAppId(Niri.windowAppId)
        visible: text !== ""
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.weight: Font.Medium
    }
}
