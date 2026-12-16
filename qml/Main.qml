import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// FloatKeys — a Gboard-style floating on-screen keyboard for touch laptops.
//
//  * Frameless, always-on-top floating window, anchored bottom-right.
//  * Resizable to any size: drag the right/bottom edges or the corner grip
//    (compositor-driven via startSystemResize), or drag the header to move.
//  * Collapses down to a small pill in the corner when not needed.
//  * Letter / symbol / emoji pages, shift + caps, long-press variants,
//    hold-to-repeat backspace, and a Gboard-like suggestion strip.
//  * Typing goes into the preview field; "Copy" puts it on the clipboard
//    (true global injection on Wayland needs the virtual-keyboard protocol,
//    see README.md).
Kirigami.ApplicationWindow {
    id: root

    width: 620
    height: 300
    minimumWidth: 300
    minimumHeight: 52
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    // Gboard dark theme (see demo screenshot): pure black window,
    // charcoal keys, white lettering — independent of the system theme.
    color: "#000000"
    title: i18n("FloatKeys")

    // --- state -------------------------------------------------------------
    property bool collapsed: false
    property int expandedHeight: 300
    property string page: "abc" // "abc" | "sym" | "emoji"
    property bool shift: false
    property bool capsLock: false
    property int emojiCat: 0
    property int langIdx: 0
    property string statusMsg: ""
    property var suggestions: []
    property var variantChars: []

    readonly property int letterPixel: Math.max(12, Math.min(24, root.width / 36))
    readonly property var languages: [i18n("English"), "हिन्दी", "Español", "Français"]

    readonly property var row1: ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"]
    readonly property var row2: ["a", "s", "d", "f", "g", "h", "j", "k", "l"]
    readonly property var row3: ["z", "x", "c", "v", "b", "n", "m"]
    readonly property var symRows: [
        ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
        ["!", "@", "#", "$", "%", "^", "&", "*", "(", ")"],
        ["-", "_", "=", "+", "\\", "|", "~", "<", ">", "/"],
        [";", ":", "'", "\"", ".", ",", "?", "!", "`", "€"]
    ]
    readonly property var emojiCats: [
        ["😀", "😂", "😍", "🤣", "😊", "🙏", "💕", "🔥", "😎", "🤔", "😴", "👍", "👏", "🎉", "❤️", "😢", "😡", "🤷", "💯", "✨"],
        ["🐶", "🐱", "🦁", "🐼", "🦊", "🐸", "🐵", "🦄", "🐢", "🦋"],
        ["🍎", "🍕", "🍔", "🍫", "☕", "🍩", "🌮", "🍦"],
        ["⚽", "🚗", "✈️", "🏠", "📱", "💻", "🎸", "🚲", "🏖️", "🌙"]
    ]
    readonly property var emojiCatIcons: ["😀", "🐶", "🍎", "⚽"]
    readonly property var variantMap: ({
        "a": "àáâãäåæ",
        "e": "èéêë",
        "i": "ìíîï",
        "o": "òóôõöø",
        "u": "ùúûü",
        "c": "ç",
        "n": "ñ",
        "s": "ß$",
        "y": "ÿý",
        ",": ",.!?;",
        ".": ".…",
        "1": "1!@#₹%",
        "2": "2[]{}",
        "3": "3()<>",
        "4": "4₹$€£",
        "5": "5%‰"
    })
    readonly property var dictionary: [
        "the", "be", "to", "of", "and", "in", "that", "have", "it", "for",
        "not", "on", "with", "he", "as", "you", "do", "at", "this", "but",
        "his", "by", "from", "they", "we", "say", "her", "she", "or", "will",
        "my", "one", "all", "would", "there", "their", "what", "so", "up",
        "out", "if", "about", "who", "get", "which", "go", "me", "when",
        "make", "can", "like", "time", "no", "just", "him", "know", "take",
        "people", "into", "year", "your", "good", "some", "could", "them",
        "see", "other", "than", "then", "now", "look", "only", "come", "its",
        "over", "think", "also", "back", "after", "use", "two", "how", "our",
        "work", "first", "well", "way", "even", "new", "want", "because",
        "any", "these", "give", "day", "most", "us", "hello", "thanks",
        "thank", "please", "welcome", "today", "tomorrow", "email", "phone",
        "project", "keyboard", "school", "college", "india", "laptop",
        "touch", "screen", "linux", "kde", "happy", "birthday"
    ]

    onHeightChanged: {
        if (!collapsed)
            expandedHeight = height;
    }

    // --- typing logic --------------------------------------------------------

    function insertText(t) {
        if (!t)
            return;
        const s = preview.selectionStart;
        const e = preview.selectionEnd;
        preview.text = preview.text.substring(0, s) + t + preview.text.substring(e);
        preview.cursorPosition = s + t.length;
        preview.forceActiveFocus();
        refreshSuggestions();
    }

    function typeLetter(ch) {
        insertText((shift || capsLock) ? ch.toUpperCase() : ch);
        if (shift && !capsLock)
            shift = false;
    }

    function backspace() {
        if (preview.selectionStart !== preview.selectionEnd) {
            const s = preview.selectionStart;
            preview.text = preview.text.substring(0, s) + preview.text.substring(preview.selectionEnd);
            preview.cursorPosition = s;
        } else if (preview.cursorPosition > 0) {
            let pos = preview.cursorPosition;
            // Don't split a surrogate pair (most emoji) in half.
            if (pos >= 2) {
                const lo = preview.text.charCodeAt(pos - 1);
                const hi = preview.text.charCodeAt(pos - 2);
                if (lo >= 0xDC00 && lo <= 0xDFFF && hi >= 0xD800 && hi <= 0xDBFF)
                    pos -= 1;
            }
            preview.text = preview.text.substring(0, pos - 1) + preview.text.substring(preview.cursorPosition);
            preview.cursorPosition = pos - 1;
        }
        preview.forceActiveFocus();
        refreshSuggestions();
    }

    function currentWord() {
        const before = preview.text.substring(0, preview.cursorPosition);
        const m = before.match(/[A-Za-z']+$/);
        return m ? m[0] : "";
    }

    function refreshSuggestions() {
        const word = currentWord().toLowerCase();
        if (word.length === 0) {
            suggestions = [];
            return;
        }
        suggestions = dictionary.filter(w => w.startsWith(word) && w !== word).slice(0, 4);
    }

    function applySuggestion(word) {
        const cur = currentWord();
        const start = preview.cursorPosition - cur.length;
        preview.text = preview.text.substring(0, start) + word + " " + preview.text.substring(preview.cursorPosition);
        preview.cursorPosition = start + word.length + 1;
        shift = false;
        preview.forceActiveFocus();
        refreshSuggestions();
    }

    function cycleShift() {
        if (capsLock) {
            capsLock = false;
            shift = false;
        } else if (shift) {
            capsLock = true;
        } else {
            shift = true;
        }
    }

    function showVariants(ch) {
        const v = variantMap[ch.toLowerCase()] || "";
        variantChars = v ? v.split("") : [];
    }

    function flashStatus(msg) {
        statusMsg = msg;
        toastTimer.restart();
    }

    Timer {
        id: toastTimer
        interval: 1600
        onTriggered: root.statusMsg = ""
    }

    Timer {
        id: repeatTimer
        interval: 450
        repeat: true
        onTriggered: {
            root.backspace();
            interval = 70;
        }
    }

    // --- layout --------------------------------------------------------------

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing
        anchors.rightMargin: Kirigami.Units.smallSpacing + 14
        anchors.bottomMargin: Kirigami.Units.smallSpacing + 14
        spacing: Kirigami.Units.smallSpacing

        // Header: drag handle + actions. Dragging anywhere on the header
        // (except the buttons) moves the window via the compositor.
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Kirigami.Units.gridUnit * 1.15
            radius: Kirigami.Units.cornerRadius
            color: "transparent"

            MouseArea {
                anchors.fill: parent
                onPressed: root.startSystemMove()
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Kirigami.Units.smallSpacing
                anchors.rightMargin: Kirigami.Units.smallSpacing
                spacing: Kirigami.Units.smallSpacing

                Kirigami.Icon {
                    Layout.preferredWidth: Kirigami.Units.iconSizes.small
                    Layout.preferredHeight: Kirigami.Units.iconSizes.small
                    source: "input-keyboard"
                    color: "#ffffff"
                }

                Label {
                    text: i18n("FloatKeys")
                    font.weight: Font.Bold
                    color: "#ffffff"
                }

                Label {
                    visible: root.statusMsg !== ""
                    text: root.statusMsg
                    color: "#7ee787"
                }

                Item {
                    Layout.fillWidth: true
                }

                HeaderButton {
                    iconName: "edit-copy"
                    onClicked: {
                        preview.selectAll();
                        preview.copy();
                        preview.deselect();
                        root.flashStatus(i18n("Copied to clipboard"));
                    }
                    ToolTip.text: i18n("Copy text")
                }
                HeaderButton {
                    // -symbolic variant so Kirigami tints it white instead
                    // of keeping Breeze's built-in red trash colour.
                    iconName: "edit-delete-symbolic"
                    onClicked: {
                        preview.clear();
                        root.refreshSuggestions();
                    }
                    ToolTip.text: i18n("Clear text")
                }
                HeaderButton {
                    iconName: root.collapsed ? "go-up" : "go-down"
                    onClicked: {
                        root.collapsed = !root.collapsed;
                        root.height = root.collapsed ? 52 : root.expandedHeight;
                    }
                    ToolTip.text: root.collapsed ? i18n("Expand keyboard") : i18n("Collapse keyboard")
                }
                HeaderButton {
                    iconName: "window-close"
                    onClicked: Qt.quit()
                    ToolTip.text: i18n("Close FloatKeys")
                }
            }
        }

        // Preview / typed text
        TextArea {
            id: preview
            visible: !root.collapsed
            Layout.fillWidth: true
            Layout.preferredHeight: Kirigami.Units.gridUnit * 1.6
            placeholderText: i18n("Type here, then press Copy…")
            placeholderTextColor: "#888888"
            color: "#ffffff"
            selectionColor: "#d6dbff"
            selectedTextColor: "#000000"
            wrapMode: TextEdit.Wrap
            font.pixelSize: Math.max(13, root.letterPixel)
            background: Rectangle {
                radius: Kirigami.Units.cornerRadius
                color: "#1a1a1a"
                border.color: preview.activeFocus ? "#888888" : "#333333"
                border.width: 1
            }
            Component.onCompleted: forceActiveFocus()
            onCursorPositionChanged: root.refreshSuggestions()
        }

        // Suggestion strip (Gboard-style, above the keys)
        RowLayout {
            visible: !root.collapsed && root.page === "abc"
            Layout.fillWidth: true
            Layout.preferredHeight: Kirigami.Units.gridUnit * 0.9
            spacing: Kirigami.Units.smallSpacing

            Label {
                visible: root.suggestions.length === 0
                text: i18n("Start typing for suggestions")
                color: "#999999"
                font.pixelSize: Math.max(11, root.letterPixel * 0.7)
            }

            Repeater {
                model: root.suggestions
                delegate: Rectangle {
                    required property string modelData
                    Layout.preferredWidth: chipText.implicitWidth + Kirigami.Units.largeSpacing * 2
                    Layout.fillHeight: true
                    radius: height / 2
                    color: "#2a2a2a"
                    border.color: "#4a4a4a"
                    border.width: 1

                    Text {
                        id: chipText
                        anchors.centerIn: parent
                        text: parent.modelData
                        color: "#ffffff"
                        font.pixelSize: Math.max(12, root.letterPixel * 0.85)
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.applySuggestion(parent.modelData)
                    }
                }
            }
        }

        // Long-press variant strip
        RowLayout {
            visible: !root.collapsed && root.variantChars.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Kirigami.Units.gridUnit * 0.9
            spacing: Kirigami.Units.smallSpacing

            Repeater {
                model: root.variantChars
                delegate: Rectangle {
                    required property string modelData
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Kirigami.Units.cornerRadius
                    color: "#d6dbff"

                    Text {
                        anchors.centerIn: parent
                        text: parent.modelData
                        color: "#000000"
                        font.pixelSize: Math.max(13, root.letterPixel)
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            root.insertText(parent.modelData);
                            root.variantChars = [];
                        }
                    }
                }
            }

            HeaderButton {
                iconName: "window-close"
                Layout.fillHeight: true
                onClicked: root.variantChars = []
            }
        }

        // Pages
        StackLayout {
            visible: !root.collapsed
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: root.page === "abc" ? 0 : (root.page === "sym" ? 1 : 2)

            // --- Letters page -------------------------------------------------
            ColumnLayout {
                spacing: Kirigami.Units.smallSpacing

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Kirigami.Units.smallSpacing * 0.8
                    Repeater {
                        model: root.row1
                        delegate: Key {
                            required property string modelData
                            required property int index
                            label: (root.shift || root.capsLock) ? modelData.toUpperCase() : modelData
                            subLabel: "1234567890".charAt(index)
                            labelPixelSize: root.letterPixel
                            onKeyClicked: root.typeLetter(modelData)
                            onKeyLongPressed: root.showVariants(modelData)
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Kirigami.Units.smallSpacing * 0.8
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 0.5
                    }
                    Repeater {
                        model: root.row2
                        delegate: Key {
                            required property string modelData
                            label: (root.shift || root.capsLock) ? modelData.toUpperCase() : modelData
                            labelPixelSize: root.letterPixel
                            onKeyClicked: root.typeLetter(modelData)
                            onKeyLongPressed: root.showVariants(modelData)
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 0.5
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Kirigami.Units.smallSpacing * 0.8

                    Key {
                        label: root.capsLock ? "⇪" : "⇧"
                        weight: 1.5
                        accent: root.shift || root.capsLock
                        labelPixelSize: root.letterPixel
                        onKeyClicked: root.cycleShift()
                    }
                    Repeater {
                        model: root.row3
                        delegate: Key {
                            required property string modelData
                            label: (root.shift || root.capsLock) ? modelData.toUpperCase() : modelData
                            labelPixelSize: root.letterPixel
                            onKeyClicked: root.typeLetter(modelData)
                            onKeyLongPressed: root.showVariants(modelData)
                        }
                    }
                    Key {
                        label: "⌫"
                        weight: 1.5
                        labelPixelSize: root.letterPixel
                        onKeyClicked: root.backspace()
                        onKeyPressed: {
                            root.backspace();
                            repeatTimer.interval = 450;
                            repeatTimer.start();
                        }
                        onKeyReleased: repeatTimer.stop()
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Kirigami.Units.smallSpacing * 0.8

                    Key {
                        label: "😊"
                        emojiKey: true
                        weight: 1.1
                        labelPixelSize: root.letterPixel
                        onKeyClicked: root.page = "emoji"
                    }
                    Key {
                        label: "?123"
                        weight: 1.3
                        accent: true
                        labelPixelSize: root.letterPixel * 0.8
                        onKeyClicked: root.page = "sym"
                    }
                    Key {
                        label: ","
                        weight: 0.8
                        labelPixelSize: root.letterPixel
                        onKeyClicked: root.insertText(",")
                        onKeyLongPressed: root.showVariants(",")
                    }
                    Key {
                        label: root.languages[root.langIdx]
                        weight: 4.6
                        labelPixelSize: root.letterPixel * 0.75
                        onKeyClicked: root.insertText(" ")
                        // Long-press the space bar to switch language,
                        // just like on Gboard.
                        onKeyLongPressed: {
                            root.langIdx = (root.langIdx + 1) % root.languages.length;
                            root.flashStatus(root.languages[root.langIdx]);
                        }
                    }
                    Key {
                        label: "."
                        weight: 0.8
                        labelPixelSize: root.letterPixel
                        onKeyClicked: root.insertText(".")
                        onKeyLongPressed: root.showVariants(".")
                    }
                    Key {
                        label: "⏎"
                        weight: 1.3
                        accent: true
                        labelPixelSize: root.letterPixel
                        onKeyClicked: root.insertText("\n")
                    }
                }
            }

            // --- Symbols page -------------------------------------------------
            ColumnLayout {
                spacing: Kirigami.Units.smallSpacing

                Repeater {
                    model: root.symRows
                    delegate: RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: Kirigami.Units.smallSpacing * 0.8
                        Repeater {
                            model: parent.modelData
                            delegate: Key {
                                required property string modelData
                                label: modelData
                                labelPixelSize: root.letterPixel * 0.9
                                onKeyClicked: root.insertText(modelData)
                                onKeyLongPressed: root.showVariants(modelData)
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Kirigami.Units.smallSpacing * 0.8
                    Key {
                        label: "ABC"
                        weight: 1.4
                        accent: true
                        labelPixelSize: root.letterPixel * 0.85
                        onKeyClicked: root.page = "abc"
                    }
                    Key {
                        label: "😊"
                        emojiKey: true
                        weight: 1.1
                        labelPixelSize: root.letterPixel
                        onKeyClicked: root.page = "emoji"
                    }
                    Key {
                        label: root.languages[root.langIdx]
                        weight: 4.2
                        labelPixelSize: root.letterPixel * 0.75
                        onKeyClicked: root.insertText(" ")
                    }
                    Key {
                        label: "⌫"
                        weight: 1.4
                        labelPixelSize: root.letterPixel
                        onKeyClicked: root.backspace()
                        onKeyPressed: {
                            root.backspace();
                            repeatTimer.interval = 450;
                            repeatTimer.start();
                        }
                        onKeyReleased: repeatTimer.stop()
                    }
                    Key {
                        label: "⏎"
                        weight: 1.3
                        accent: true
                        labelPixelSize: root.letterPixel
                        onKeyClicked: root.insertText("\n")
                    }
                }
            }

            // --- Emoji page ---------------------------------------------------
            ColumnLayout {
                spacing: Kirigami.Units.smallSpacing

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing
                    Repeater {
                        model: root.emojiCatIcons
                        delegate: Key {
                            required property string modelData
                            required property int index
                            label: modelData
                            emojiKey: true
                            accent: root.emojiCat === index
                            labelPixelSize: root.letterPixel * 1.1
                            Layout.preferredHeight: Kirigami.Units.gridUnit * 1.1
                            onKeyClicked: root.emojiCat = index
                        }
                    }
                }

                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: emojiFlow.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Flow {
                        id: emojiFlow
                        width: parent.width
                        spacing: Kirigami.Units.smallSpacing

                        Repeater {
                            model: root.emojiCats[root.emojiCat]
                            delegate: Key {
                                required property string modelData
                                label: modelData
                                emojiKey: true
                                labelPixelSize: Math.max(22, root.letterPixel * 1.3)
                                width: Kirigami.Units.gridUnit * 1.6
                                height: Kirigami.Units.gridUnit * 1.5
                                Layout.fillWidth: false
                                onKeyClicked: root.insertText(modelData)
                            }
                        }
                    }
                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Kirigami.Units.gridUnit * 1.2
                    spacing: Kirigami.Units.smallSpacing * 0.8
                    Key {
                        label: "ABC"
                        weight: 1.4
                        accent: true
                        labelPixelSize: root.letterPixel * 0.85
                        onKeyClicked: root.page = "abc"
                    }
                    Key {
                        label: "?123"
                        weight: 1.3
                        labelPixelSize: root.letterPixel * 0.8
                        onKeyClicked: root.page = "sym"
                    }
                    Key {
                        label: "⌫"
                        weight: 1.4
                        labelPixelSize: root.letterPixel
                        onKeyClicked: root.backspace()
                        onKeyPressed: {
                            root.backspace();
                            repeatTimer.interval = 450;
                            repeatTimer.start();
                        }
                        onKeyReleased: repeatTimer.stop()
                    }
                }
            }
        }
    }

    // --- resize grab zones (frameless window has no edges) -------------------
    // Right edge
    MouseArea {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 14
        cursorShape: Qt.SizeHorCursor
        onPressed: root.startSystemResize(Qt.RightEdge)
        Column {
            anchors.centerIn: parent
            spacing: 4
            Repeater {
                model: 3
                delegate: Rectangle {
                    width: 4
                    height: 4
                    radius: 2
                    anchors.horizontalCenter: parent.horizontalCenter
                    color: "#777777"
                }
            }
        }
    }

    // Bottom edge
    MouseArea {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: 14
        cursorShape: Qt.SizeVerCursor
        onPressed: root.startSystemResize(Qt.BottomEdge)
        Row {
            anchors.centerIn: parent
            spacing: 4
            Repeater {
                model: 3
                delegate: Rectangle {
                    width: 4
                    height: 4
                    radius: 2
                    anchors.verticalCenter: parent.verticalCenter
                    color: "#777777"
                }
            }
        }
    }

    // Diagonal corner grip
    MouseArea {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: 26
        height: 26
        cursorShape: Qt.SizeFDiagCursor
        onPressed: root.startSystemResize(Qt.RightEdge | Qt.BottomEdge)
        Text {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 3
            text: "⋱"
            color: "#777777"
            font.pixelSize: 12
        }
    }
}
