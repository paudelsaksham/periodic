import QtQuick
import QtQuick.Layouts

RowLayout {
    id: row

    property string key: ""
    property string description: ""

    Layout.fillWidth: true
    spacing: 14

    Rectangle {
        Layout.preferredWidth: 122
        height: 30
        radius: Math.min(7, theme.radius + 7)
        color: "#1e1e27"
        border.color: "#343440"
        border.width: 1

        Text {
            anchors.centerIn: parent
            text: row.key
            color: theme.accent
            font.pixelSize: 12
            font.bold: true
            font.family: "monospace"
        }
    }

    Text {
        text: row.description
        color: "#d8dde7"
        font.pixelSize: 12
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        verticalAlignment: Text.AlignVCenter
    }
}
