import QtQuick
import QtQuick.Layouts

Rectangle {
    id: card

    property string label: ""
    property string value: ""

    Layout.fillWidth: true
    Layout.preferredHeight: 54
    color: "#17171e"
    radius: Math.min(6, theme.radius + 6)
    border.color: "#252530"
    border.width: 1

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 9
        spacing: 1

        Text {
            text: card.label.toUpperCase()
            color: "#737b8b"
            font.pixelSize: 8
            font.letterSpacing: 0.8
            elide: Text.ElideRight
            Layout.fillWidth: true
        }

        Text {
            text: card.value
            color: "#edf0f6"
            font.pixelSize: 12
            font.bold: true
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
    }
}
