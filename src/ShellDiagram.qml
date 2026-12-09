import QtQuick

// A small Bohr-style diagram: one ring per electron shell, one dot per
// electron. The outermost shell is highlighted so valence electrons stand out.
Item {
    id: diagram

    property var shells: []
    property color tint: "#ffd60a"
    property color highlight: "#ffd60a"
    property real ringWidth: 1

    readonly property real maxRadius: Math.max(1, Math.min(width, height) / 2 - 8)
    readonly property real minRadius: Math.min(18, maxRadius)

    Repeater {
        model: diagram.shells.length

        delegate: Item {
            id: ring

            property int shellIndex: index
            property int electronCount: diagram.shells[shellIndex] || 0
            property real ringRadius: diagram.shells.length <= 1
                ? diagram.maxRadius * 0.62
                : diagram.minRadius + (diagram.maxRadius - diagram.minRadius)
                  * shellIndex / (diagram.shells.length - 1)

            width: ringRadius * 2
            height: ringRadius * 2
            anchors.centerIn: parent

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border.width: diagram.ringWidth
                border.color: {
                    const outer = ring.shellIndex === diagram.shells.length - 1;
                    const color = outer ? diagram.highlight : diagram.tint;
                    return Qt.rgba(color.r, color.g, color.b, outer ? 0.62 : 0.20);
                }
            }

            Repeater {
                model: ring.electronCount

                delegate: Rectangle {
                    property real angle: (index / Math.max(1, ring.electronCount)) * Math.PI * 2 - Math.PI / 2
                    property real dotSize: Math.max(2.2, Math.min(4.2, ring.ringRadius * 0.085))

                    width: dotSize
                    height: dotSize
                    radius: dotSize / 2
                    x: ring.width / 2 + Math.cos(angle) * ring.ringRadius - dotSize / 2
                    y: ring.height / 2 + Math.sin(angle) * ring.ringRadius - dotSize / 2
                    color: ring.shellIndex === diagram.shells.length - 1 ? diagram.highlight : diagram.tint
                    opacity: ring.shellIndex === diagram.shells.length - 1 ? 1.0 : 0.72
                }
            }
        }
    }

    Rectangle {
        width: 10
        height: 10
        radius: 5
        anchors.centerIn: parent
        color: diagram.highlight
        opacity: 0.9
    }
}
