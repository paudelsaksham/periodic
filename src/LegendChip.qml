import QtQuick
import QtQuick.Layouts

Rectangle {
    id: chip

    property string label: ""
    property color swatch: "#ffffff"
    property bool active: false

    signal clicked()

    height: 26
    width: chipRow.implicitWidth + 22
    radius: Math.min(6, theme.radius + 6)
    color: active ? Qt.rgba(swatch.r, swatch.g, swatch.b, 0.18)
                  : chipMouse.containsMouse ? "#1a1a22" : "transparent"
    border.width: 1
    border.color: active ? swatch : "#24242e"

    Behavior on color { ColorAnimation { duration: 100 } }

    RowLayout {
        id: chipRow
        anchors.centerIn: parent
        spacing: 7

        Rectangle {
            width: 8
            height: 8
            radius: 2
            color: chip.swatch
        }

        Text {
            text: chip.label
            color: chip.active ? "#ffffff" : "#9299a8"
            font.pixelSize: 10
        }
    }

    MouseArea {
        id: chipMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.clicked()
    }
}
