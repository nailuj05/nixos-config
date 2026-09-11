import QtQuick
import Quickshell
import qs.services
import qs.ui

// Clock, calendar and now-playing in one popout.
//
// Two columns: the player on the left, and the clock stacked above the month
// grid on the right. With nothing playing the left column collapses and the
// card narrows to calendar width.
PanelCard {
    id: root

    readonly property int calWidth: 300
    readonly property int mediaWidth: 240
    readonly property int columnGap: 16

    implicitWidth: root.padding * 2 + root.calWidth
        + (Media.active ? root.mediaWidth + root.columnGap * 2 + 1 : 0)

    // Both columns share the height of the taller one, otherwise whichever
    // column is longer spills out past the bottom of the card.
    readonly property real bodyHeight: Media.active
        ? Math.max(rightColumn.implicitHeight, mediaBlock.implicitHeight)
        : rightColumn.implicitHeight

    // First of the month currently being displayed.
    property date viewDate: new Date()

    readonly property int viewYear: root.viewDate.getFullYear()
    readonly property int viewMonth: root.viewDate.getMonth()

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    function shiftMonth(delta) {
        root.viewDate = new Date(root.viewYear, root.viewMonth + delta, 1);
    }

    function isToday(day) {
        const now = clock.date;
        return day > 0
            && now.getDate() === day
            && now.getMonth() === root.viewMonth
            && now.getFullYear() === root.viewYear;
    }

    // 0 means "padding cell before/after the month".
    function buildCells() {
        const first = new Date(root.viewYear, root.viewMonth, 1);
        // JS weeks start Sunday; shift so Monday is column 0.
        const offset = (first.getDay() + 6) % 7;
        const count = new Date(root.viewYear, root.viewMonth + 1, 0).getDate();

        const cells = [];
        for (let i = 0; i < offset; i++)
            cells.push(0);
        for (let d = 1; d <= count; d++)
            cells.push(d);
        while (cells.length % 7 !== 0)
            cells.push(0);
        return cells;
    }

    Row {
        width: parent.width
        spacing: root.columnGap

        // ---- player ----------------------------------------------------
        // Row skips invisible children entirely, so with nothing playing
        // this and the divider collapse without leaving a gap.
        Item {
            width: Media.active ? root.mediaWidth : 0
            height: root.bodyHeight
            visible: Media.active

            MediaBlock {
                id: mediaBlock
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                coverSize: root.mediaWidth
            }
        }

        Rectangle {
            width: 1
            height: root.bodyHeight
            visible: Media.active
            color: Theme.border
        }

        // ---- clock over calendar ---------------------------------------
        Item {
            width: root.calWidth
            height: root.bodyHeight

        Column {
            id: rightColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Column {
                width: parent.width
                spacing: 2

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: Qt.formatDateTime(clock.date, "HH:mm")
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 34
                    font.weight: Font.Light
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: Qt.formatDateTime(clock.date, "dddd, d MMMM yyyy")
                    color: Theme.textDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.border
            }

            // month header
            Item {
                width: parent.width
                height: 24

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatDate(new Date(root.viewYear, root.viewMonth, 1), "MMMM yyyy")
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    font.weight: Font.DemiBold
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    NavButton {
                        glyph: "󰅁"
                        onClicked: root.shiftMonth(-1)
                    }

                    NavButton {
                        glyph: "󰃭"
                        onClicked: root.viewDate = new Date()
                    }

                    NavButton {
                        glyph: "󰅂"
                        onClicked: root.shiftMonth(1)
                    }
                }
            }

            // weekday labels
            Row {
                width: parent.width

                Repeater {
                    model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                    delegate: Text {
                        required property var modelData
                        required property int index

                        width: rightColumn.width / 7
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        color: index >= 5 ? Theme.textFaint : Theme.textDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSm
                        font.weight: Font.DemiBold
                    }
                }
            }

            // day grid
            Grid {
                width: parent.width
                columns: 7

                Repeater {
                    model: root.buildCells()

                    delegate: Item {
                        id: cell
                        required property var modelData

                        width: rightColumn.width / 7
                        height: 30

                        Rectangle {
                            anchors.centerIn: parent
                            width: 26
                            height: 26
                            radius: 13
                            visible: root.isToday(cell.modelData)
                            color: Theme.accent
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: cell.modelData > 0
                            text: cell.modelData
                            color: root.isToday(cell.modelData) ? Theme.base : Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize
                            font.weight: root.isToday(cell.modelData) ? Font.Bold : Font.Normal
                        }
                    }
                }
            }
        }
        }
    }

    component NavButton: Rectangle {
        id: nav

        property string glyph: ""
        signal clicked

        width: 24
        height: 24
        radius: Theme.radius
        color: navMouse.containsMouse ? Theme.panelHi : "transparent"

        Behavior on color { ColorAnimation { duration: Theme.animFast } }

        Icon {
            anchors.centerIn: parent
            text: nav.glyph
            size: 14
            color: Theme.textDim
        }

        MouseArea {
            id: navMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: nav.clicked()
        }
    }
}
