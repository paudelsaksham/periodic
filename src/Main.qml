import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

ApplicationWindow {
    id: win

    width: 1400
    height: 800
    minimumWidth: 1080
    minimumHeight: 640
    visible: true
    title: qsTr("Periodic Table")
    color: "#0b0b0e"

    Material.theme: Material.Dark
    Material.accent: theme.accent
    Material.roundedScale: theme.radius

    property string query: ""
    property string activeCategory: ""
    property real cellSize: 44
    property int hoveredIndex: -1
    property bool helpVisible: false
    property int matchCount: win.countMatches()

    readonly property var categoryDefs: [
        { "id": "alkali", "color": "#ff7a85" },
        { "id": "alkaline", "color": "#ffb067" },
        { "id": "transition", "color": "#ffd166" },
        { "id": "post", "color": "#a7e07a" },
        { "id": "metalloid", "color": "#5fe0b0" },
        { "id": "nonmetal", "color": "#62c7ff" },
        { "id": "noble", "color": "#b79cff" },
        { "id": "lanthanide", "color": "#ff9bd2" },
        { "id": "actinide", "color": "#d49bff" }
    ]

    readonly property var quizTarget: backend.quizTargetIndex >= 0
                                           && backend.quizTargetIndex < backend.elements.length
                                         ? backend.elements[backend.quizTargetIndex] : null

    // ---------------------------------------------------------------- helpers

    function rgba(hex, alpha) {
        if (!hex || hex.length < 7)
            return Qt.rgba(1, 1, 1, alpha);
        return Qt.rgba(parseInt(hex.substr(1, 2), 16) / 255,
                       parseInt(hex.substr(3, 2), 16) / 255,
                       parseInt(hex.substr(5, 2), 16) / 255,
                       alpha);
    }

    function categoryKey(cat) {
        var c = String(cat || "").toLowerCase();
        if (c.indexOf("alkali metal") === 0)
            return "alkali";
        if (c.indexOf("alkaline earth") === 0)
            return "alkaline";
        if (c.indexOf("post-transition") >= 0)
            return "post";
        if (c.indexOf("transition metal") >= 0)
            return "transition";
        if (c.indexOf("metalloid") >= 0)
            return "metalloid";
        if (c.indexOf("nonmetal") >= 0)
            return "nonmetal";
        if (c.indexOf("noble gas") >= 0)
            return "noble";
        if (c.indexOf("lanthanide") >= 0)
            return "lanthanide";
        if (c.indexOf("actinide") >= 0)
            return "actinide";
        return "other";
    }

    function categoryColorFor(key) {
        switch (key) {
        case "alkali": return "#ff7a85";
        case "alkaline": return "#ffb067";
        case "transition": return "#ffd166";
        case "post": return "#a7e07a";
        case "metalloid": return "#5fe0b0";
        case "nonmetal": return "#62c7ff";
        case "noble": return "#b79cff";
        case "lanthanide": return "#ff9bd2";
        case "actinide": return "#d49bff";
        default: return "#9aa3af";
        }
    }

    function categoryColor(cat) {
        return categoryColorFor(categoryKey(cat));
    }

    function categoryLabel(cat) {
        switch (categoryKey(cat)) {
        case "alkali": return qsTr("Alkali metal");
        case "alkaline": return qsTr("Alkaline earth metal");
        case "transition": return qsTr("Transition metal");
        case "post": return qsTr("Post-transition metal");
        case "metalloid": return qsTr("Metalloid");
        case "nonmetal": return qsTr("Nonmetal");
        case "noble": return qsTr("Noble gas");
        case "lanthanide": return qsTr("Lanthanide");
        case "actinide": return qsTr("Actinide");
        default: return qsTr("Unknown");
        }
    }

    function legendLabel(id) {
        switch (id) {
        case "alkali": return qsTr("Alkali metals");
        case "alkaline": return qsTr("Alkaline earth");
        case "transition": return qsTr("Transition metals");
        case "post": return qsTr("Post-transition");
        case "metalloid": return qsTr("Metalloids");
        case "nonmetal": return qsTr("Nonmetals");
        case "noble": return qsTr("Noble gases");
        case "lanthanide": return qsTr("Lanthanides");
        case "actinide": return qsTr("Actinides");
        default: return qsTr("Other");
        }
    }

    function matches(el) {
        if (win.activeCategory.length > 0 && win.categoryKey(el.cat) !== win.activeCategory)
            return false;
        var q = win.query.trim().toLowerCase();
        if (q.length === 0)
            return true;
        var fields = [el.sym, el.name, el.n, el.cat, el.phase, el.block,
                      el.discovered];
        return fields.join(" ").toLowerCase().indexOf(q) >= 0;
    }

    function countMatches() {
        var count = 0;
        for (var i = 0; i < backend.elements.length; ++i)
            if (win.matches(backend.elements[i]))
                count++;
        return count;
    }

    function fmt(value, decimals) {
        if (value === undefined || value === null || isNaN(value))
            return "—";
        return Number(value).toLocaleString(Qt.locale(translator.language), "f", decimals);
    }

    function temperature(kelvin) {
        if (!(kelvin > 0))
            return "—";
        return fmt(kelvin - 273.15, 0) + " °C";
    }

    function statCards(el) {
        var gas = String(el.phase) === "Gas";
        return [
            { "label": qsTr("Atomic mass"), "value": fmt(el.mass, 3) + " u" },
            { "label": qsTr("Density"), "value": el.density > 0
                  ? (gas ? fmt(el.density * 1000, 3) + " g/L" : fmt(el.density, 2) + " g/cm³")
                  : "—" },
            { "label": qsTr("Melting point"), "value": temperature(el.melt) },
            { "label": qsTr("Boiling point"), "value": temperature(el.boil) },
            { "label": qsTr("Electronegativity"), "value": el.electronegativity > 0
                  ? fmt(el.electronegativity, 2) : "—" },
            { "label": qsTr("Atomic radius"), "value": el.radius > 0
                  ? fmt(el.radius, 0) + " pm" : "—" },
            { "label": qsTr("Electron affinity"), "value": el.affinity > -1000
                  ? fmt(el.affinity, 1) + " kJ/mol" : "—" },
            { "label": qsTr("Molar heat"), "value": el.molarHeat > 0
                  ? fmt(el.molarHeat, 2) + " J/(mol·K)" : "—" }
        ];
    }

    function quizPrompt() {
        return backend.quizKind === "symbol"
                ? qsTr("Which element has this symbol?")
                : qsTr("What is the symbol for this element?");
    }

    function quizDetailText() {
        if (!win.quizTarget)
            return "";
        var text = win.categoryLabel(win.quizTarget.cat)
                + " · " + qsTr("Period %1").arg(win.quizTarget.period);
        if (win.quizTarget.group > 0)
            text += " · " + qsTr("Group %1").arg(win.quizTarget.group);
        return text;
    }

    function quizMessage() {
        if (backend.quizScore === backend.quizRounds)
            return qsTr("Perfect run — every element correct.");
        if (backend.quizScore >= 8)
            return qsTr("Excellent recall. You know your elements.");
        if (backend.quizScore >= 5)
            return qsTr("Good progress — a little more practice will make it stick.");
        return qsTr("Every chemist starts here. Try another round.");
    }

    function recomputeCell() {
        if (tableArea.width <= 0 || tableArea.height <= 0)
            return;
        var gutter = 28;
        var header = 20;
        var rows = 9.36;
        var byWidth = (tableArea.width - gutter) / 18;
        var byHeight = (tableArea.height - header) / rows;
        win.cellSize = Math.max(16, Math.floor(Math.min(byWidth, byHeight)));
    }

    function cellX(column) {
        return 28 + (column - 1) * win.cellSize;
    }

    function cellY(row) {
        if (row <= 8)
            return 20 + (row - 1) * win.cellSize;
        return 20 + 7 * win.cellSize + win.cellSize * 0.36 + (row - 9) * win.cellSize;
    }

    // ------------------------------------------------------------- shortcuts

    Shortcut {
        sequence: "?"
        context: Qt.ApplicationShortcut
        enabled: !searchField.activeFocus && !backend.quizActive
        onActivated: win.helpVisible = !win.helpVisible
    }
    Shortcut {
        sequence: "E"
        context: Qt.ApplicationShortcut
        enabled: !searchField.activeFocus && !backend.quizActive
        onActivated: win.helpVisible = !win.helpVisible
    }
    Shortcut {
        sequence: "Q"
        context: Qt.ApplicationShortcut
        enabled: !searchField.activeFocus
        onActivated: Qt.quit()
    }
    Shortcut {
        sequence: "Escape"
        context: Qt.ApplicationShortcut
        enabled: !searchField.activeFocus
        onActivated: {
            if (backend.quizActive)
                backend.stopQuiz();
            else if (win.helpVisible)
                win.helpVisible = false;
            else
                backend.selectedIndex = -1;
        }
    }
    Shortcut {
        sequence: "Ctrl+F"
        context: Qt.ApplicationShortcut
        enabled: !backend.quizActive && !win.helpVisible
        onActivated: {
            searchField.forceActiveFocus();
            searchField.selectAll();
        }
    }
    Shortcut {
        sequence: "/"
        context: Qt.ApplicationShortcut
        enabled: !searchField.activeFocus && !backend.quizActive && !win.helpVisible
        onActivated: searchField.forceActiveFocus()
    }
    Shortcut {
        sequence: "L"
        context: Qt.ApplicationShortcut
        enabled: !searchField.activeFocus && !win.helpVisible
        onActivated: backend.quizActive ? backend.stopQuiz() : backend.startQuiz()
    }
    Shortcut {
        sequence: "R"
        context: Qt.ApplicationShortcut
        enabled: !searchField.activeFocus && !backend.quizActive && !win.helpVisible
        onActivated: backend.randomElement()
    }
    Shortcut {
        sequence: "Left"
        context: Qt.ApplicationShortcut
        enabled: !searchField.activeFocus && !backend.quizActive && !win.helpVisible
        onActivated: backend.moveSelection(-1, 0)
    }
    Shortcut {
        sequence: "Right"
        context: Qt.ApplicationShortcut
        enabled: !searchField.activeFocus && !backend.quizActive && !win.helpVisible
        onActivated: backend.moveSelection(1, 0)
    }
    Shortcut {
        sequence: "Up"
        context: Qt.ApplicationShortcut
        enabled: !searchField.activeFocus && !backend.quizActive && !win.helpVisible
        onActivated: backend.moveSelection(0, -1)
    }
    Shortcut {
        sequence: "Down"
        context: Qt.ApplicationShortcut
        enabled: !searchField.activeFocus && !backend.quizActive && !win.helpVisible
        onActivated: backend.moveSelection(0, 1)
    }
    Shortcut {
        sequence: "1"
        context: Qt.ApplicationShortcut
        enabled: backend.quizActive && !backend.quizFinished && !backend.quizAnswered
        onActivated: backend.answerQuiz(0)
    }
    Shortcut {
        sequence: "2"
        context: Qt.ApplicationShortcut
        enabled: backend.quizActive && !backend.quizFinished && !backend.quizAnswered
        onActivated: backend.answerQuiz(1)
    }
    Shortcut {
        sequence: "3"
        context: Qt.ApplicationShortcut
        enabled: backend.quizActive && !backend.quizFinished && !backend.quizAnswered
        onActivated: backend.answerQuiz(2)
    }
    Shortcut {
        sequence: "4"
        context: Qt.ApplicationShortcut
        enabled: backend.quizActive && !backend.quizFinished && !backend.quizAnswered
        onActivated: backend.answerQuiz(3)
    }
    Shortcut {
        sequence: "Return"
        context: Qt.ApplicationShortcut
        enabled: backend.quizActive
        onActivated: {
            if (backend.quizFinished)
                backend.startQuiz();
            else if (backend.quizAnswered)
                backend.nextQuizQuestion();
        }
    }
    Shortcut {
        sequence: "Enter"
        context: Qt.ApplicationShortcut
        enabled: backend.quizActive
        onActivated: {
            if (backend.quizFinished)
                backend.startQuiz();
            else if (backend.quizAnswered)
                backend.nextQuizQuestion();
        }
    }

    Connections {
        target: backend
        function onQuizActiveChanged() {
            if (backend.quizActive) {
                win.helpVisible = false;
                searchField.focus = false;
                rootItem.forceActiveFocus();
            }
        }
    }

    // -------------------------------------------------------------- painting

    background: Rectangle {
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#121219" }
            GradientStop { position: 0.45; color: "#0d0d12" }
            GradientStop { position: 1.0; color: "#09090c" }
        }
    }

    Item {
        id: rootItem
        anchors.fill: parent
        focus: true

        LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
        LayoutMirroring.childrenInherit: true

        Component.onCompleted: {
            forceActiveFocus();
            win.recomputeCell();
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 14

            // ------------------------------------------------------- header
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Rectangle {
                    width: 4
                    height: 46
                    radius: 2
                    color: theme.accent
                }

                ColumnLayout {
                    spacing: 1

                    Text {
                        text: qsTr("Periodic Table")
                        color: "#f5f7fb"
                        font.pixelSize: 27
                        font.bold: true
                        font.letterSpacing: -0.3
                    }

                    Text {
                        text: qsTr("%1 elements · click a tile to explore").arg(backend.elements.length)
                        color: "#7f8695"
                        font.pixelSize: 12
                    }
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    id: searchBox
                    Layout.preferredWidth: 310
                    height: 40
                    radius: Math.min(10, theme.radius + 6)
                    color: "#14141b"
                    border.width: 1
                    border.color: searchField.activeFocus ? theme.accent : "#292933"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 8
                        spacing: 8

                        Text {
                            text: "⌕"
                            color: searchField.activeFocus ? theme.accent : "#666e7e"
                            font.pixelSize: 18
                        }

                        TextField {
                            id: searchField
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            placeholderText: qsTr("Search name, symbol, number…")
                            placeholderTextColor: "#636b7b"
                            color: "#f2f4f9"
                            font.pixelSize: 13
                            padding: 0
                            leftPadding: 0
                            rightPadding: 0
                            topPadding: 0
                            bottomPadding: 0
                            verticalAlignment: TextInput.AlignVCenter
                            selectByMouse: true
                            background: Item {}
                            onTextChanged: win.query = text

                            Keys.onEscapePressed: {
                                if (text.length > 0) {
                                    text = "";
                                    win.query = "";
                                } else {
                                    focus = false;
                                    backend.selectedIndex = -1;
                                }
                                event.accepted = true;
                            }
                        }

                        Rectangle {
                            visible: win.query.length > 0
                            width: 18
                            height: 18
                            radius: 9
                            color: "#2a2a35"

                            Text {
                                anchors.centerIn: parent
                                text: "×"
                                color: "#b9c0cd"
                                font.pixelSize: 13
                                font.bold: true
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    searchField.text = "";
                                    win.query = "";
                                    searchField.forceActiveFocus();
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    id: studyButton
                    width: 118
                    height: 40
                    radius: Math.min(10, theme.radius + 6)
                    color: studyMouse.containsMouse ? Qt.lighter(theme.accent, 1.12) : theme.accent

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 8

                        Text {
                            text: qsTr("Study")
                            color: theme.accentForeground
                            font.pixelSize: 13
                            font.bold: true
                        }

                        Rectangle {
                            width: 18
                            height: 18
                            radius: Math.min(4, theme.radius + 4)
                            color: win.rgba(theme.accentForeground === "black" ? "#000000" : "#ffffff", 0.16)

                            Text {
                                anchors.centerIn: parent
                                text: "L"
                                color: theme.accentForeground
                                font.pixelSize: 9
                                font.bold: true
                            }
                        }
                    }

                    MouseArea {
                        id: studyMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: backend.quizActive ? backend.stopQuiz() : backend.startQuiz()
                    }
                }

                Rectangle {
                    id: helpButton
                    width: 40
                    height: 40
                    radius: 20
                    color: helpMouse.containsMouse ? "#24242e" : "#181820"
                    border.color: helpMouse.containsMouse ? "#3a3a47" : "#2a2a35"
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "?"
                        color: theme.accent
                        font.pixelSize: 17
                        font.bold: true
                    }

                    MouseArea {
                        id: helpMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.helpVisible = !win.helpVisible
                    }
                }
            }

            // --------------------------------------------------- table + panel
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 16

                Item {
                    id: tableArea
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    onWidthChanged: win.recomputeCell()
                    onHeightChanged: win.recomputeCell()

                    Item {
                        id: tableRoot
                        width: 28 + 18 * win.cellSize
                        height: 20 + 9.36 * win.cellSize
                        anchors.centerIn: parent

                        // Group numbers.
                        Repeater {
                            model: 18

                            delegate: Text {
                                text: index + 1
                                x: 28 + (index + 0.5) * win.cellSize - width / 2
                                y: 3
                                color: "#737b8a"
                                font.pixelSize: 9
                            }
                        }

                        // Period numbers.
                        Repeater {
                            model: 7

                            delegate: Text {
                                text: index + 1
                                x: 7
                                y: 20 + (index + 0.5) * win.cellSize - height / 2
                                width: 14
                                horizontalAlignment: Text.AlignHCenter
                                color: "#737b8a"
                                font.pixelSize: 9
                            }
                        }

                        // Element tiles.
                        Repeater {
                            model: backend.elements

                            delegate: Rectangle {
                                id: cell

                                property var el: modelData
                                property bool selected: backend.selectedIndex === index
                                property bool hovered: win.hoveredIndex === index

                                x: win.cellX(el.x) + 1.5
                                y: win.cellY(el.y) + 1.5
                                width: Math.max(10, win.cellSize - 3)
                                height: Math.max(10, win.cellSize - 3)
                                radius: Math.min(4, theme.radius + 4)
                                color: win.rgba(win.categoryColor(el.cat),
                                                selected ? 0.38 : hovered ? 0.30 : 0.18)
                                border.width: selected ? 2 : 1
                                border.color: selected ? theme.accent
                                                       : win.rgba(win.categoryColor(el.cat),
                                                                  hovered ? 0.90 : 0.50)
                                opacity: win.matches(el) ? 1.0 : 0.12
                                scale: hovered && !selected ? 1.06 : 1.0
                                z: selected ? 6 : hovered ? 5 : 1
                                transformOrigin: Item.Center

                                Behavior on opacity { NumberAnimation { duration: 130 } }
                                Behavior on color { ColorAnimation { duration: 110 } }
                                Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    radius: Math.min(7, theme.radius + 7)
                                    color: "transparent"
                                    border.width: 1
                                    border.color: win.rgba(theme.accent, 0.34)
                                    visible: cell.selected
                                    z: -1
                                }

                                Text {
                                    anchors.top: parent.top
                                    anchors.left: parent.left
                                    anchors.margins: 4
                                    text: el.n
                                    color: win.categoryColor(el.cat)
                                    font.pixelSize: Math.max(7, win.cellSize * 0.15)
                                    font.bold: true
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: el.sym
                                    color: "#f7f8fc"
                                    font.pixelSize: Math.max(11, win.cellSize * 0.37)
                                    font.bold: true
                                }

                                Text {
                                    anchors.bottom: parent.bottom
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottomMargin: 3
                                    width: parent.width - 6
                                    text: el.name
                                    visible: win.cellSize >= 34
                                    color: "#d5d9e2"
                                    opacity: 0.88
                                    font.pixelSize: Math.max(6, win.cellSize * 0.15)
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: win.hoveredIndex = index
                                    onExited: {
                                        if (win.hoveredIndex === index)
                                            win.hoveredIndex = -1;
                                    }
                                    onClicked: backend.selectedIndex = index
                                }
                            }
                        }

                        // Group-3 placeholders show where the f-block belongs.
                        Repeater {
                            model: [
                                { "x": 3, "y": 6, "range": "57–71", "label": qsTr("Lanthanides"), "cat": "lanthanide" },
                                { "x": 3, "y": 7, "range": "89–103", "label": qsTr("Actinides"), "cat": "actinide" }
                            ]

                            delegate: Rectangle {
                                x: win.cellX(modelData.x) + 1.5
                                y: win.cellY(modelData.y) + 1.5
                                width: Math.max(10, win.cellSize - 3)
                                height: Math.max(10, win.cellSize - 3)
                                radius: Math.min(4, theme.radius + 4)
                                color: win.rgba(win.categoryColor(modelData.cat), 0.05)
                                border.width: 1
                                border.color: win.rgba(win.categoryColor(modelData.cat), 0.34)

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 1

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: modelData.range
                                        color: win.categoryColor(modelData.cat)
                                        font.pixelSize: Math.max(6, win.cellSize * 0.14)
                                        font.bold: true
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: modelData.label
                                        visible: win.cellSize >= 36
                                        color: "#9aa1b0"
                                        font.pixelSize: Math.max(5, win.cellSize * 0.11)
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.activeCategory =
                                        win.activeCategory === modelData.cat ? "" : modelData.cat
                                }
                            }
                        }

                        // Labels at the start of the two f-block rows.
                        Repeater {
                            model: [
                                { "y": 9, "range": "57–71", "label": qsTr("Lanthanides"), "cat": "lanthanide" },
                                { "y": 10, "range": "89–103", "label": qsTr("Actinides"), "cat": "actinide" }
                            ]

                            delegate: Rectangle {
                                x: win.cellX(1) + 1.5
                                y: win.cellY(modelData.y) + 1.5
                                width: Math.max(10, 2 * win.cellSize - 3)
                                height: Math.max(10, win.cellSize - 3)
                                radius: Math.min(4, theme.radius + 4)
                                color: "transparent"
                                border.width: 1
                                border.color: "#22222c"

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 1

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: modelData.label
                                        color: win.categoryColor(modelData.cat)
                                        font.pixelSize: Math.max(6, win.cellSize * 0.13)
                                        font.bold: true
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: modelData.range
                                        color: "#7c8392"
                                        font.pixelSize: Math.max(5, win.cellSize * 0.11)
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.activeCategory =
                                        win.activeCategory === modelData.cat ? "" : modelData.cat
                                }
                            }
                        }
                    }
                }

                // ------------------------------------------------- detail panel
                Rectangle {
                    Layout.preferredWidth: 356
                    Layout.fillHeight: true
                    color: "#111117"
                    radius: theme.radius
                    border.width: 1
                    border.color: "#24242e"
                    clip: true

                    Rectangle {
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 3
                        color: theme.accent
                        opacity: 0.9
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        anchors.topMargin: 19
                        spacing: 12

                        ScrollView {
                            id: detailScroll
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            contentWidth: availableWidth
                            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

                            ColumnLayout {
                                width: detailScroll.availableWidth
                                spacing: 12

                                // Empty state.
                                ColumnLayout {
                                    visible: backend.selected.n === undefined
                                    Layout.fillWidth: true
                                    Layout.topMargin: 26
                                    spacing: 12

                                    ShellDiagram {
                                        Layout.alignment: Qt.AlignHCenter
                                        Layout.preferredWidth: 190
                                        Layout.preferredHeight: 150
                                        shells: [2, 8, 8, 2]
                                        tint: theme.accent
                                        highlight: "#62c7ff"
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: qsTr("Pick an element")
                                        horizontalAlignment: Text.AlignHCenter
                                        color: "#f0f2f8"
                                        font.pixelSize: 20
                                        font.bold: true
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: qsTr("Click any tile, or use the arrow keys to travel across the table.")
                                        horizontalAlignment: Text.AlignHCenter
                                        color: "#8e95a4"
                                        font.pixelSize: 12
                                        wrapMode: Text.WordWrap
                                    }

                                    RowLayout {
                                        Layout.alignment: Qt.AlignHCenter
                                        Layout.topMargin: 8
                                        spacing: 8
                                        Rectangle {
                                            height: 28
                                            width: hintOne.implicitWidth + 20
                                            radius: Math.min(6, theme.radius + 6)
                                            color: "#191920"
                                            border.color: "#2a2a35"
                                            Text {
                                                id: hintOne
                                                anchors.centerIn: parent
                                                text: qsTr("L  Study")
                                                color: theme.accent
                                                font.pixelSize: 10
                                                font.bold: true
                                            }
                                        }
                                        Rectangle {
                                            height: 28
                                            width: hintTwo.implicitWidth + 20
                                            radius: Math.min(6, theme.radius + 6)
                                            color: "#191920"
                                            border.color: "#2a2a35"
                                            Text {
                                                id: hintTwo
                                                anchors.centerIn: parent
                                                text: qsTr("R  Random")
                                                color: theme.accent
                                                font.pixelSize: 10
                                                font.bold: true
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Layout.topMargin: 24
                                        spacing: 14

                                        Rectangle {
                                            width: 82
                                            height: 82
                                            radius: Math.min(6, theme.radius + 6)
                                            color: win.rgba("#ffd166", 0.18)
                                            border.width: 1
                                            border.color: win.rgba("#ffd166", 0.50)

                                            Text {
                                                anchors.top: parent.top
                                                anchors.left: parent.left
                                                anchors.margins: 5
                                                text: "26"
                                                color: "#ffd166"
                                                font.pixelSize: 8
                                                font.bold: true
                                            }

                                            Text {
                                                anchors.centerIn: parent
                                                text: "Fe"
                                                color: "#ffffff"
                                                font.pixelSize: 22
                                                font.bold: true
                                            }

                                            Text {
                                                anchors.bottom: parent.bottom
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                anchors.bottomMargin: 4
                                                text: "Iron"
                                                color: "#d5d9e2"
                                                font.pixelSize: 7
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 5

                                            Text {
                                                text: qsTr("HOW TO READ A TILE")
                                                color: "#727a8a"
                                                font.pixelSize: 9
                                                font.bold: true
                                                font.letterSpacing: 1.2
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: qsTr("Atomic number, top left")
                                                color: "#b8bfcc"
                                                font.pixelSize: 10
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: qsTr("Symbol, centre")
                                                color: "#b8bfcc"
                                                font.pixelSize: 10
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: qsTr("Element name, bottom")
                                                color: "#b8bfcc"
                                                font.pixelSize: 10
                                                elide: Text.ElideRight
                                            }
                                        }
                                    }
                                }

                                // Hero card.
                                Rectangle {
                                    visible: backend.selected.n !== undefined
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 104
                                    radius: Math.min(8, theme.radius + 8)
                                    color: win.rgba(win.categoryColor(backend.selected.cat), 0.10)
                                    border.width: 1
                                    border.color: win.rgba(win.categoryColor(backend.selected.cat), 0.36)

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.margins: 12
                                        spacing: 12

                                        Rectangle {
                                            width: 76
                                            height: 76
                                            radius: Math.min(6, theme.radius + 6)
                                            color: win.rgba(win.categoryColor(backend.selected.cat), 0.22)
                                            border.width: 1
                                            border.color: win.rgba(win.categoryColor(backend.selected.cat), 0.55)

                                            Text {
                                                anchors.top: parent.top
                                                anchors.left: parent.left
                                                anchors.margins: 5
                                                text: backend.selected.n || ""
                                                color: win.categoryColor(backend.selected.cat)
                                                font.pixelSize: 9
                                                font.bold: true
                                            }

                                            Text {
                                                anchors.centerIn: parent
                                                text: backend.selected.sym || ""
                                                color: "#ffffff"
                                                font.pixelSize: 30
                                                font.bold: true
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 2

                                            Text {
                                                Layout.fillWidth: true
                                                text: backend.selected.name || ""
                                                color: "#ffffff"
                                                font.pixelSize: 19
                                                font.bold: true
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: win.categoryLabel(backend.selected.cat)
                                                color: win.categoryColor(backend.selected.cat)
                                                font.pixelSize: 11
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: qsTr("Period %1").arg(backend.selected.period || "—")
                                                      + (backend.selected.group > 0
                                                         ? " · " + qsTr("Group %1").arg(backend.selected.group)
                                                         : "")
                                                color: "#8d94a3"
                                                font.pixelSize: 10
                                            }
                                        }
                                    }
                                }

                                // Shell diagram.
                                ColumnLayout {
                                    visible: backend.selected.n !== undefined
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Text {
                                        text: qsTr("ELECTRON SHELLS")
                                        color: "#727a8a"
                                        font.pixelSize: 9
                                        font.bold: true
                                        font.letterSpacing: 1.2
                                        Layout.topMargin: 2
                                    }

                                    ShellDiagram {
                                        Layout.alignment: Qt.AlignHCenter
                                        Layout.preferredWidth: 250
                                        Layout.preferredHeight: 176
                                        shells: backend.selected.shells || []
                                        tint: win.categoryColor(backend.selected.cat)
                                        highlight: theme.accent
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: (backend.selected.shells || []).join("  ·  ")
                                        horizontalAlignment: Text.AlignHCenter
                                        color: "#c3c9d5"
                                        font.pixelSize: 11
                                        font.family: "monospace"
                                    }
                                }

                                // Atomic data.
                                Text {
                                    visible: backend.selected.n !== undefined
                                    text: qsTr("ATOMIC DATA")
                                    color: "#727a8a"
                                    font.pixelSize: 9
                                    font.bold: true
                                    font.letterSpacing: 1.2
                                    Layout.topMargin: 2
                                }

                                GridLayout {
                                    visible: backend.selected.n !== undefined
                                    Layout.fillWidth: true
                                    columns: 2
                                    columnSpacing: 8
                                    rowSpacing: 8

                                    Repeater {
                                        model: backend.selected.n !== undefined
                                               ? win.statCards(backend.selected) : []

                                        delegate: StatCard {
                                            label: modelData.label
                                            value: modelData.value
                                        }
                                    }
                                }

                                // Electron configuration.
                                ColumnLayout {
                                    visible: backend.selected.n !== undefined
                                    Layout.fillWidth: true
                                    spacing: 5

                                    Text {
                                        text: qsTr("ELECTRON CONFIGURATION")
                                        color: "#727a8a"
                                        font.pixelSize: 9
                                        font.bold: true
                                        font.letterSpacing: 1.2
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        height: 36
                                        radius: Math.min(6, theme.radius + 6)
                                        color: "#17171e"
                                        border.width: 1
                                        border.color: "#252530"

                                        Text {
                                            anchors.fill: parent
                                            anchors.leftMargin: 10
                                            anchors.rightMargin: 10
                                            text: backend.selected.cfg || "—"
                                            color: "#e8ebf3"
                                            font.pixelSize: 12
                                            font.family: "monospace"
                                            verticalAlignment: Text.AlignVCenter
                                            elide: Text.ElideRight
                                        }
                                    }
                                }

                                Text {
                                    visible: backend.selected.n !== undefined && backend.selected.appearance
                                    Layout.fillWidth: true
                                    text: backend.selected.appearance || ""
                                    color: "#9198a7"
                                    font.pixelSize: 11
                                    font.italic: true
                                    wrapMode: Text.WordWrap
                                }

                                // Description.
                                ColumnLayout {
                                    visible: backend.selected.n !== undefined
                                    Layout.fillWidth: true
                                    spacing: 5

                                    Text {
                                        text: qsTr("ABOUT")
                                        color: "#727a8a"
                                        font.pixelSize: 9
                                        font.bold: true
                                        font.letterSpacing: 1.2
                                        Layout.topMargin: 2
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: backend.selected.summary || ""
                                        color: "#b8bfcc"
                                        font.pixelSize: 12
                                        lineHeight: 1.18
                                        wrapMode: Text.WordWrap
                                    }
                                }

                                // Discovery.
                                ColumnLayout {
                                    visible: backend.selected.n !== undefined
                                    Layout.fillWidth: true
                                    spacing: 3

                                    Text {
                                        text: qsTr("DISCOVERED BY")
                                        color: "#727a8a"
                                        font.pixelSize: 9
                                        font.bold: true
                                        font.letterSpacing: 1.2
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: backend.selected.discovered || "—"
                                        color: "#dfe3ec"
                                        font.pixelSize: 12
                                        wrapMode: Text.WordWrap
                                    }

                                    Text {
                                        visible: backend.selected.namedBy !== undefined
                                                 && backend.selected.namedBy.length > 0
                                        Layout.fillWidth: true
                                        text: qsTr("Named by %1").arg(backend.selected.namedBy || "")
                                        color: "#8d94a3"
                                        font.pixelSize: 11
                                        wrapMode: Text.WordWrap
                                    }
                                }

                                Rectangle {
                                    visible: backend.selected.n !== undefined
                                             && backend.selected.source !== undefined
                                             && backend.selected.source.length > 0
                                    Layout.fillWidth: true
                                    height: 34
                                    radius: Math.min(6, theme.radius + 6)
                                    color: wikiMouse.containsMouse ? "#1d1d26" : "transparent"
                                    border.width: 1
                                    border.color: "#2a2a35"

                                    Text {
                                        anchors.centerIn: parent
                                        text: qsTr("Read on Wikipedia ↗")
                                        color: theme.accent
                                        font.pixelSize: 11
                                        font.bold: true
                                    }

                                    MouseArea {
                                        id: wikiMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Qt.openUrlExternally(backend.selected.source)
                                    }
                                }

                                Item { height: 4 }
                            }
                        }

                        // Previous / next element.
                        RowLayout {
                            visible: backend.selected.n !== undefined
                            Layout.fillWidth: true
                            spacing: 8

                            Rectangle {
                                Layout.fillWidth: true
                                height: 36
                                radius: Math.min(6, theme.radius + 6)
                                color: prevMouse.containsMouse && backend.selectedIndex > 0
                                       ? "#1d1d26" : "#17171e"
                                border.width: 1
                                border.color: "#292934"
                                opacity: backend.selectedIndex > 0 ? 1.0 : 0.42

                                Text {
                                    anchors.centerIn: parent
                                    text: qsTr("← Previous")
                                    color: "#dfe3ec"
                                    font.pixelSize: 11
                                    font.bold: true
                                }

                                MouseArea {
                                    id: prevMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    enabled: backend.selectedIndex > 0
                                    onClicked: backend.selectedIndex = backend.selectedIndex - 1
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                height: 36
                                radius: Math.min(6, theme.radius + 6)
                                color: nextMouse.containsMouse
                                       && backend.selectedIndex < backend.elements.length - 1
                                       ? "#1d1d26" : "#17171e"
                                border.width: 1
                                border.color: "#292934"
                                opacity: backend.selectedIndex < backend.elements.length - 1 ? 1.0 : 0.42

                                Text {
                                    anchors.centerIn: parent
                                    text: qsTr("Next →")
                                    color: "#dfe3ec"
                                    font.pixelSize: 11
                                    font.bold: true
                                }

                                MouseArea {
                                    id: nextMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    enabled: backend.selectedIndex < backend.elements.length - 1
                                    onClicked: backend.selectedIndex = backend.selectedIndex + 1
                                }
                            }
                        }
                    }
                }
            }

            // ------------------------------------------------------- footer
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Flow {
                    id: legendFlow
                    Layout.fillWidth: true
                    Layout.preferredHeight: implicitHeight
                    spacing: 5

                    LegendChip {
                        label: qsTr("All")
                        swatch: theme.accent
                        active: win.activeCategory === ""
                        onClicked: win.activeCategory = ""
                    }

                    Repeater {
                        model: win.categoryDefs

                        delegate: LegendChip {
                            label: win.legendLabel(modelData.id)
                            swatch: modelData.color
                            active: win.activeCategory === modelData.id
                            onClicked: win.activeCategory =
                                win.activeCategory === modelData.id ? "" : modelData.id
                        }
                    }
                }

                Text {
                    text: win.query.length > 0 || win.activeCategory.length > 0
                          ? qsTr("%1 of %2 shown").arg(win.matchCount).arg(backend.elements.length)
                          : qsTr("%1 elements").arg(backend.elements.length)
                    color: "#6d7483"
                    font.pixelSize: 10
                }

                Rectangle {
                    width: 1
                    height: 15
                    color: "#24242e"
                }

                Text {
                    text: qsTr("L Study · R Random · ? Help")
                    color: "#6d7483"
                    font.pixelSize: 10
                }
            }
        }
    }

    // ------------------------------------------------------------ help overlay
    Rectangle {
        id: helpOverlay
        anchors.fill: parent
        color: "#cc000000"
        visible: win.helpVisible

        MouseArea {
            anchors.fill: parent
            onClicked: win.helpVisible = false
        }

        Rectangle {
            id: helpCard
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 680)
            height: Math.min(parent.height - 60, 660)
            color: "#15151b"
            radius: Math.max(8, theme.radius + 4)
            border.width: 1
            border.color: "#32323f"
            scale: win.helpVisible ? 1 : 0.96
            opacity: win.helpVisible ? 1 : 0

            Behavior on opacity { NumberAnimation { duration: 160 } }
            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

            MouseArea { anchors.fill: parent }

            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 4
                radius: parent.radius
                color: theme.accent
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 26
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    ColumnLayout {
                        spacing: 2

                        Text {
                            text: qsTr("Keyboard shortcuts")
                            color: "#ffffff"
                            font.pixelSize: 24
                            font.bold: true
                        }

                        Text {
                            text: qsTr("A quick reference for exploring and studying")
                            color: "#8d94a3"
                            font.pixelSize: 12
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        width: 34
                        height: 34
                        radius: 17
                        color: closeHelpMouse.containsMouse ? "#2a2a35" : "#1f1f28"
                        border.color: "#373745"
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: "×"
                            color: "#e7eaf2"
                            font.pixelSize: 20
                            font.bold: true
                        }

                        MouseArea {
                            id: closeHelpMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.helpVisible = false
                        }
                    }
                }

                ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentWidth: availableWidth
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

                    ColumnLayout {
                        width: parent.width
                        spacing: 7

                        Text {
                            text: qsTr("NAVIGATE")
                            color: theme.accent
                            font.pixelSize: 10
                            font.bold: true
                            font.letterSpacing: 1.3
                            Layout.topMargin: 4
                        }

                        ShortcutRow { key: "← ↑ ↓ →"; description: qsTr("Move across the table") }
                        ShortcutRow { key: qsTr("Click"); description: qsTr("Select an element and see its details") }
                        ShortcutRow { key: "Ctrl+F  /"; description: qsTr("Focus the search box") }
                        ShortcutRow { key: "R"; description: qsTr("Jump to a random element") }
                        ShortcutRow { key: "Esc"; description: qsTr("Clear selection or close a panel") }

                        Text {
                            text: qsTr("STUDY")
                            color: theme.accent
                            font.pixelSize: 10
                            font.bold: true
                            font.letterSpacing: 1.3
                            Layout.topMargin: 8
                        }

                        ShortcutRow { key: "L"; description: qsTr("Start or stop Study mode") }
                        ShortcutRow { key: "1 – 4"; description: qsTr("Answer a study question") }
                        ShortcutRow { key: "Enter"; description: qsTr("Move to the next question") }

                        Text {
                            text: qsTr("SYSTEM")
                            color: theme.accent
                            font.pixelSize: 10
                            font.bold: true
                            font.letterSpacing: 1.3
                            Layout.topMargin: 8
                        }

                        ShortcutRow { key: "SUPER + P"; description: qsTr("Open the periodic table from anywhere") }
                        ShortcutRow { key: "E  /  ?"; description: qsTr("Toggle this shortcuts panel") }
                        ShortcutRow { key: "Q"; description: qsTr("Quit the application") }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: "#2a2a35"
                }

                Text {
                    Layout.fillWidth: true
                    text: qsTr("Press E or ? to toggle · Esc to close")
                    horizontalAlignment: Text.AlignHCenter
                    color: "#6d7483"
                    font.pixelSize: 10
                }
            }
        }
    }

    // ------------------------------------------------------------ study overlay
    Rectangle {
        id: studyOverlay
        anchors.fill: parent
        color: "#d9000000"
        visible: backend.quizActive

        MouseArea { anchors.fill: parent }

        Rectangle {
            id: studyCard
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 700)
            height: Math.min(parent.height - 60, 640)
            color: "#14141a"
            radius: Math.max(8, theme.radius + 4)
            border.width: 1
            border.color: "#32323f"
            scale: backend.quizActive ? 1 : 0.96
            opacity: backend.quizActive ? 1 : 0

            Behavior on opacity { NumberAnimation { duration: 160 } }
            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

            MouseArea { anchors.fill: parent }

            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 4
                radius: parent.radius
                color: theme.accent
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 26
                spacing: 12

                // Study header.
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    ColumnLayout {
                        spacing: 1

                        Text {
                            text: qsTr("Study mode")
                            color: "#ffffff"
                            font.pixelSize: 23
                            font.bold: true
                        }

                        Text {
                            text: qsTr("Question %1 of %2 · symbol ↔ name")
                                  .arg(Math.min(backend.quizNumber, backend.quizRounds))
                                  .arg(backend.quizRounds)
                            color: "#8d94a3"
                            font.pixelSize: 11
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        width: scoreLabel.implicitWidth + 18
                        height: 27
                        radius: Math.min(6, theme.radius + 6)
                        color: "#1c1c24"
                        border.color: "#2e2e39"

                        Text {
                            id: scoreLabel
                            anchors.centerIn: parent
                            text: qsTr("Score %1").arg(backend.quizScore)
                            color: "#e9ecf4"
                            font.pixelSize: 11
                            font.bold: true
                        }
                    }

                    Rectangle {
                        width: streakLabel.implicitWidth + 18
                        height: 27
                        radius: Math.min(6, theme.radius + 6)
                        color: win.rgba(theme.accent, 0.14)
                        border.color: win.rgba(theme.accent, 0.45)

                        Text {
                            id: streakLabel
                            anchors.centerIn: parent
                            text: qsTr("Streak %1").arg(backend.quizStreak)
                            color: theme.accent
                            font.pixelSize: 11
                            font.bold: true
                        }
                    }

                    Rectangle {
                        width: 32
                        height: 32
                        radius: 16
                        color: closeStudyMouse.containsMouse ? "#2a2a35" : "#1f1f28"
                        border.color: "#373745"
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: "×"
                            color: "#e7eaf2"
                            font.pixelSize: 19
                            font.bold: true
                        }

                        MouseArea {
                            id: closeStudyMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: backend.stopQuiz()
                        }
                    }
                }

                // Progress.
                Rectangle {
                    Layout.fillWidth: true
                    height: 4
                    radius: 2
                    color: "#25252f"

                    Rectangle {
                        height: parent.height
                        radius: 2
                        color: theme.accent
                        width: parent.width
                               * (backend.quizNumber - (backend.quizAnswered ? 0 : 1))
                               / backend.quizRounds
                        Behavior on width { NumberAnimation { duration: 180 } }
                    }
                }

                // Question view.
                ColumnLayout {
                    visible: !backend.quizFinished
                    Layout.fillWidth: true
                    spacing: 12

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            Layout.fillWidth: true
                            text: win.quizPrompt()
                            horizontalAlignment: Text.AlignHCenter
                            color: "#8d94a3"
                            font.pixelSize: 12
                        }

                        Text {
                            Layout.fillWidth: true
                            text: backend.quizSubject
                            horizontalAlignment: Text.AlignHCenter
                            color: theme.accent
                            font.pixelSize: backend.quizKind === "symbol" ? 54 : 34
                            font.bold: true
                            elide: Text.ElideRight
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        columns: 2
                        columnSpacing: 10
                        rowSpacing: 10

                        Repeater {
                            model: backend.quizOptions

                            delegate: Rectangle {
                                id: optionCard

                                property bool correct: backend.quizAnswered
                                                        && index === backend.quizCorrectIndex
                                property bool wrong: backend.quizAnswered
                                                      && index === backend.quizChosenIndex
                                                      && index !== backend.quizCorrectIndex

                                Layout.fillWidth: true
                                Layout.preferredWidth: 200
                                Layout.preferredHeight: 56
                                radius: Math.min(8, theme.radius + 8)
                                color: correct ? win.rgba("#69db7c", 0.14)
                                               : wrong ? win.rgba("#ff6b6b", 0.13)
                                               : optionHover.hovered && !backend.quizAnswered
                                                 ? "#1f1f29" : "#181820"
                                border.width: 1
                                border.color: correct ? "#69db7c"
                                                      : wrong ? "#ff6b6b"
                                                      : optionHover.hovered && !backend.quizAnswered
                                                        ? "#3a3a48" : "#292934"

                                Behavior on color { ColorAnimation { duration: 110 } }

                                HoverHandler {
                                    id: optionHover
                                    enabled: !backend.quizAnswered
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: !backend.quizAnswered
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: backend.answerQuiz(index)
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 11
                                    spacing: 11

                                    Rectangle {
                                        width: 26
                                        height: 26
                                        radius: Math.min(5, theme.radius + 5)
                                        color: correct ? win.rgba("#69db7c", 0.22)
                                                       : wrong ? win.rgba("#ff6b6b", 0.22)
                                                       : "#22222c"

                                        Text {
                                            anchors.centerIn: parent
                                            text: index + 1
                                            color: correct ? "#69db7c"
                                                           : wrong ? "#ff6b6b"
                                                           : "#9aa1b0"
                                            font.pixelSize: 11
                                            font.bold: true
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData
                                        color: "#f1f3f8"
                                        font.pixelSize: 14
                                        font.bold: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        visible: correct
                                        text: "✓"
                                        color: "#69db7c"
                                        font.pixelSize: 16
                                        font.bold: true
                                    }
                                }
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 44

                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 2

                            Text {
                                visible: backend.quizAnswered
                                Layout.fillWidth: true
                                text: {
                                    if (!win.quizTarget)
                                        return "";
                                    if (backend.quizChosenIndex === backend.quizCorrectIndex)
                                        return qsTr("Correct — %1 is %2.")
                                                 .arg(win.quizTarget.sym).arg(win.quizTarget.name);
                                    return qsTr("Not quite — %1 is %2 (%3).")
                                             .arg(win.quizTarget.sym)
                                             .arg(win.quizTarget.name)
                                             .arg(win.quizTarget.n);
                                }
                                color: backend.quizChosenIndex === backend.quizCorrectIndex
                                       ? "#69db7c" : "#ff8c8c"
                                font.pixelSize: 13
                                font.bold: true
                                elide: Text.ElideRight
                            }

                            Text {
                                visible: backend.quizAnswered
                                Layout.fillWidth: true
                                text: win.quizDetailText()
                                color: "#858c9b"
                                font.pixelSize: 10
                                elide: Text.ElideRight
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 46
                        radius: Math.min(9, theme.radius + 9)
                        color: backend.quizAnswered
                               ? (nextQuizMouse.containsMouse ? Qt.lighter(theme.accent, 1.12) : theme.accent)
                               : "#22222b"
                        opacity: backend.quizAnswered ? 1.0 : 0.55

                        Text {
                            anchors.centerIn: parent
                            text: backend.quizNumber >= backend.quizRounds
                                  ? qsTr("See results") : qsTr("Next question")
                            color: backend.quizAnswered ? theme.accentForeground : "#8f96a5"
                            font.pixelSize: 13
                            font.bold: true
                        }

                        MouseArea {
                            id: nextQuizMouse
                            anchors.fill: parent
                            enabled: backend.quizAnswered
                            hoverEnabled: backend.quizAnswered
                            cursorShape: Qt.PointingHandCursor
                            onClicked: backend.nextQuizQuestion()
                        }
                    }
                }

                // Results view.
                ColumnLayout {
                    visible: backend.quizFinished
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 8

                    Item { Layout.fillHeight: true }

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("ROUND COMPLETE")
                        horizontalAlignment: Text.AlignHCenter
                        color: theme.accent
                        font.pixelSize: 10
                        font.bold: true
                        font.letterSpacing: 1.6
                    }

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("%1 / %2").arg(backend.quizScore).arg(backend.quizRounds)
                        horizontalAlignment: Text.AlignHCenter
                        color: "#ffffff"
                        font.pixelSize: 56
                        font.bold: true
                    }

                    Text {
                        Layout.fillWidth: true
                        text: win.quizMessage()
                        horizontalAlignment: Text.AlignHCenter
                        color: "#c1c7d3"
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Best streak: %1").arg(backend.quizBestStreak)
                        horizontalAlignment: Text.AlignHCenter
                        color: "#7f8695"
                        font.pixelSize: 11
                    }

                    Item { Layout.fillHeight: true }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Rectangle {
                            Layout.fillWidth: true
                            height: 46
                            radius: Math.min(9, theme.radius + 9)
                            color: againMouse.containsMouse ? Qt.lighter(theme.accent, 1.12) : theme.accent

                            Text {
                                anchors.centerIn: parent
                                text: qsTr("Play again")
                                color: theme.accentForeground
                                font.pixelSize: 13
                                font.bold: true
                            }

                            MouseArea {
                                id: againMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: backend.startQuiz()
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 46
                            radius: Math.min(9, theme.radius + 9)
                            color: exploreMouse.containsMouse ? "#20202a" : "#181820"
                            border.width: 1
                            border.color: "#30303c"

                            Text {
                                anchors.centerIn: parent
                                text: qsTr("Explore the table")
                                color: "#e5e8ef"
                                font.pixelSize: 13
                                font.bold: true
                            }

                            MouseArea {
                                id: exploreMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: backend.stopQuiz()
                            }
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: qsTr("1–4 answer · Enter next · Esc exit")
                    horizontalAlignment: Text.AlignHCenter
                    color: "#666e7d"
                    font.pixelSize: 10
                }
            }
        }
    }
}
