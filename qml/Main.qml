import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.emoji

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
    height: 340
    minimumWidth: 300
    minimumHeight: 52
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    // Gboard dark theme (see demo screenshot): pure black window,
    // charcoal keys, white lettering — independent of the system theme.
    color: "#000000"
    title: i18n("FloatKeys")

    // --- state -------------------------------------------------------------
    property bool collapsed: false
    property int expandedHeight: 340
    // "abc" | "sym" | "emoji"; C++ sets this from --emoji/--symbols.
    property string page: startupPage
    property bool shift: false
    property bool capsLock: false
    // Emoji tab index: 0 = Recents, 1..9 = emojiModel.categories (default
    // 7 = "Smileys and Emotion", the tab selected in the Gboard demo).
    property int emojiCat: 7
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

    // Smart-keyboard suggestions: next-word (bigram) predictions, like
    // Gboard/Samsung Keyboard show after you finish a word.
    readonly property var nextWordMap: ({
        "i": ["am", "want", "love", "will", "have"],
        "you": ["are", "can", "will", "want", "have"],
        "we": ["are", "can", "will", "should"],
        "the": ["best", "first", "same", "other", "way"],
        "thank": ["you"], "thanks": ["you", "a", "so"],
        "good": ["morning", "night", "luck", "idea"],
        "happy": ["birthday", "to"],
        "how": ["are", "is", "many", "much"],
        "are": ["you", "we", "they"],
        "see": ["you", "it", "this"],
        "love": ["you", "it", "this"],
        "want": ["to", "a", "you"],
        "am": ["going", "happy", "not", "here"],
        "going": ["to", "home"],
        "have": ["a", "to", "you"],
        "let": ["me", "us", "know"],
        "please": ["help", "come", "do"],
        "sorry": ["about", "for"],
        "yes": ["i", "we", "please"],
        "no": ["thank", "thanks", "problem"],
        "well": ["done", "i"],
        "birthday": ["to", "cake"],
        "morning": ["everyone", "all", "friends"],
        "night": ["everyone", "all", "sleep"]
    })
    // Smart keyboards also suggest an emoji for words you type.
    readonly property var emojiWordMap: ({
        "happy": "😊", "birthday": "🎂", "love": "❤️", "laugh": "😂",
        "sad": "😢", "angry": "😡", "party": "🥳", "fire": "🔥",
        "cool": "😎", "wow": "🤩", "thanks": "🙏", "thank": "🙏",
        "hello": "👋", "hi": "👋", "morning": "☀️", "night": "🌙",
        "dog": "🐶", "cat": "🐱", "pizza": "🍕", "food": "🍔",
        "coffee": "☕", "money": "💰", "star": "⭐", "heart": "❤️",
        "school": "🎓", "car": "🚗", "home": "🏠", "phone": "📱",
        "laptop": "💻", "music": "🎵", "game": "🎮", "win": "🏆",
        "sleep": "😴", "tired": "😴", "proud": "🥹"
    })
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

    function previousWord() {
        let before = preview.text.substring(0, preview.cursorPosition);
        // Drop trailing space/punctuation first (cursor is usually just
        // after the space following the previous word).
        before = before.replace(/[^A-Za-z']+$/, "");
        const cur = currentWord();
        if (cur.length > 0)
            before = before.substring(0, before.length - cur.length);
        before = before.replace(/[^A-Za-z']+$/, "");
        const m = before.match(/[A-Za-z']+$/);
        return m ? m[0].toLowerCase() : "";
    }

    // Smart-keyboard style suggestions:
    //  * while typing a word: words you already used (learned, ranked by
    //    use in this text) first, then dictionary completions in
    //    frequency order;
    //  * right after a space: next-word predictions from a bigram table
    //    (the way Gboard predicts "you" after "thank");
    //  * a matching emoji, like modern keyboards suggest.
    // Entries are {t: text, e: isEmoji}.
    function refreshSuggestions() {
        var out = [];
        const word = currentWord().toLowerCase();
        const prev = previousWord();

        const emojiCh = (word && emojiWordMap[word]) || (prev && emojiWordMap[prev]) || "";
        if (emojiCh)
            out.push({"t": emojiCh, "e": true});

        if (word.length > 0) {
            // Learned words: frequency of each word already in the preview.
            const counts = {};
            const tokens = preview.text.toLowerCase().match(/[a-z']+/g) || [];
            for (let i = 0; i < tokens.length; i++)
                counts[tokens[i]] = (counts[tokens[i]] || 0) + 1;
            const learned = Object.keys(counts)
                .filter(w => w.startsWith(word) && w !== word)
                .sort((a, b) => counts[b] - counts[a]);
            for (let i = 0; i < learned.length && out.length < 5; i++)
                out.push({"t": learned[i], "e": false});
            for (let i = 0; i < dictionary.length && out.length < 5; i++) {
                const w = dictionary[i];
                if (w.startsWith(word) && w !== word && !out.some(s => s.t === w))
                    out.push({"t": w, "e": false});
            }
        } else {
            const preds = (prev && nextWordMap[prev]) || ["i", "you", "the", "thanks", "please"];
            for (let i = 0; i < preds.length && out.length < 5; i++)
                out.push({"t": preds[i], "e": false});
        }
        suggestions = out;
    }

    // Recents model, same `display` role as the built-in emoji model so
    // one grid delegate serves Recents, categories, and search results.
    function rememberEmoji(e) {
        for (let i = recentModel.count - 1; i >= 0; i--) {
            if (recentModel.get(i).display === e)
                recentModel.remove(i);
        }
        recentModel.insert(0, {"display": e});
        while (recentModel.count > 27)
            recentModel.remove(recentModel.count - 1);
    }

    function insertEmoji(e) {
        rememberEmoji(e);
        insertText(e);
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

    // --- built-in emoji data (Plasma's own emoji picker engine) ----------
    // EmojiModel holds the full Unicode emoji set (~1900) with a
    // `display` role containing the glyph; the two filters present it
    // by category or by search text, exactly as Plasma's emoji picker
    // does. Provided by the plasma-workspace runtime module
    // org.kde.plasma.emoji.
    EmojiModel {
        id: emojiModel
    }
    CategoryModelFilter {
        id: categoryFilter
        sourceModel: emojiModel
        category: root.emojiCat > 0 ? emojiModel.categories[root.emojiCat - 1] : ""
    }
    SearchModelFilter {
        id: searchFilter
        sourceModel: emojiModel
        search: emojiSearch.text.trim()
    }
    ListModel {
        id: recentModel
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
            // Big visible output area (about 3 lines) so you can read
            // what has been typed without scrolling.
            Layout.preferredHeight: Kirigami.Units.gridUnit * 3.4
            placeholderText: i18n("Type here, then press Copy…")
            placeholderTextColor: "#888888"
            color: "#ffffff"
            selectionColor: "#d6dbff"
            selectedTextColor: "#000000"
            wrapMode: TextEdit.Wrap
            font.pixelSize: Math.max(15, root.letterPixel * 1.15)
            background: Rectangle {
                radius: Kirigami.Units.cornerRadius
                color: "#1a1a1a"
                border.color: preview.activeFocus ? "#888888" : "#333333"
                border.width: 1
            }
            Component.onCompleted: {
                // Set imperatively (not via binding) so the text and
                // cursor are in place before suggestions are computed.
                text = startupText;
                cursorPosition = text.length;
                forceActiveFocus();
                root.refreshSuggestions();
            }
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
                    required property var modelData
                    Layout.preferredWidth: chipText.implicitWidth + Kirigami.Units.largeSpacing * 2
                    Layout.fillHeight: true
                    radius: height / 2
                    color: "#2a2a2a"
                    border.color: "#4a4a4a"
                    border.width: 1

                    Text {
                        id: chipText
                        anchors.centerIn: parent
                        text: parent.modelData.t
                        font.family: parent.modelData.e ? "Noto Color Emoji" : ""
                        color: "#ffffff"
                        font.pixelSize: parent.modelData.e
                            ? Math.max(16, root.letterPixel * 1.05)
                            : Math.max(12, root.letterPixel * 0.85)
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: parent.modelData.e
                            ? root.insertEmoji(parent.modelData.t)
                            : root.applySuggestion(parent.modelData.t)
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
            // Layout follows the Gboard emoji panel in the demo image:
            // a white "Search emoji" pill, category tabs with a blue
            // underline on the selected one, a grey section heading,
            // then bare colour emojis on the dark panel (no key boxes).
            ColumnLayout {
                spacing: Kirigami.Units.smallSpacing

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Kirigami.Units.gridUnit * 1.9
                    Layout.maximumHeight: Kirigami.Units.gridUnit * 1.9
                    spacing: Kirigami.Units.smallSpacing

                    TextField {
                        id: emojiSearch
                        Layout.fillWidth: true
                        Layout.preferredHeight: Kirigami.Units.gridUnit * 1.9
                        Layout.maximumHeight: Kirigami.Units.gridUnit * 1.9
                        leftPadding: Kirigami.Units.gridUnit * 1.8
                        placeholderText: i18n("Search emoji")
                        placeholderTextColor: "#777777"
                        color: "#000000"
                        selectionColor: "#d6dbff"
                        selectedTextColor: "#000000"
                        font.pixelSize: Math.max(13, root.letterPixel * 0.9)
                        background: Rectangle {
                            radius: height / 2
                            color: "#ffffff"
                        }
                        Kirigami.Icon {
                            anchors.left: parent.left
                            anchors.leftMargin: Kirigami.Units.smallSpacing * 1.5
                            anchors.verticalCenter: parent.verticalCenter
                            width: Kirigami.Units.iconSizes.small
                            height: Kirigami.Units.iconSizes.small
                            source: "search"
                            isMask: true
                            color: "#666666"
                        }
                    }

                    // Recents tab (emojiCat 0)
                    Item {
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 1.8
                        Layout.preferredHeight: Kirigami.Units.gridUnit * 1.9
                        Layout.maximumHeight: Kirigami.Units.gridUnit * 1.9

                        Text {
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: -2
                            text: "🕐"
                            font.family: "Noto Color Emoji"
                            font.pixelSize: Math.max(17, root.letterPixel * 1.05)
                            opacity: root.emojiCat === 0 ? 1.0 : 0.55
                        }
                        Rectangle {
                            visible: root.emojiCat === 0
                            anchors.bottom: parent.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Kirigami.Units.gridUnit * 1.3
                            height: 3
                            radius: 2
                            color: "#4da3ff"
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.emojiCat = 0;
                                emojiSearch.clear();
                            }
                        }
                    }

                    // Built-in categories from EmojiModel (emojiCat 1..9);
                    // each tab icon is that category's first emoji.
                    Repeater {
                        model: emojiModel.categories
                        delegate: Item {
                            required property string modelData
                            required property int index
                            Layout.preferredWidth: Kirigami.Units.gridUnit * 1.8
                            Layout.preferredHeight: Kirigami.Units.gridUnit * 1.9
                            Layout.maximumHeight: Kirigami.Units.gridUnit * 1.9

                            Text {
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: -2
                                text: emojiModel.findFirstEmojiForCategory(parent.modelData)
                                font.family: "Noto Color Emoji"
                                font.pixelSize: Math.max(17, root.letterPixel * 1.05)
                                opacity: root.emojiCat === parent.index + 1 ? 1.0 : 0.55
                            }
                            Rectangle {
                                visible: root.emojiCat === parent.index + 1
                                anchors.bottom: parent.bottom
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: Kirigami.Units.gridUnit * 1.3
                                height: 3
                                radius: 2
                                color: "#4da3ff"
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.emojiCat = parent.index + 1;
                                    emojiSearch.clear();
                                }
                            }
                        }
                    }
                }

                Label {
                    Layout.fillWidth: true
                    text: emojiSearch.text.trim() !== ""
                        ? i18n("SEARCH RESULTS")
                        : (root.emojiCat === 0
                            ? i18n("RECENTLY USED")
                            : emojiModel.categories[root.emojiCat - 1].toUpperCase())
                    color: "#9a9a9a"
                    font.pixelSize: Math.max(10, root.letterPixel * 0.62)
                    font.weight: Font.Medium
                }

                Label {
                    visible: (root.emojiCat === 0 && emojiSearch.text.trim() === "" && recentModel.count === 0)
                        || (emojiSearch.text.trim() !== "" && searchFilter.rowCount() === 0)
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: emojiSearch.text.trim() !== ""
                        ? i18n("No emoji matches your search")
                        : i18n("Emojis you use will show up here in Recents")
                    color: "#999999"
                    font.pixelSize: Math.max(11, root.letterPixel * 0.75)
                }

                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    // Take the leftover space only — do NOT let the full
                    // content height push the surrounding layout around
                    // (that turned the search pill into a giant oval and
                    // blew up the bottom keys at large window sizes).
                    Layout.minimumHeight: 0
                    Layout.preferredHeight: 0
                    contentHeight: emojiFlow.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Flow {
                        id: emojiFlow
                        width: parent.width
                        spacing: 2

                        Repeater {
                            // Built-in EmojiModel data: whichever source is
                            // active, every row exposes the glyph as the
                            // `display` role (Recents uses the same role).
                            model: emojiSearch.text.trim() !== ""
                                ? searchFilter
                                : (root.emojiCat === 0 ? recentModel : categoryFilter)
                            delegate: Item {
                                // Wrapper needed: `display` is a FINAL
                                // property on Button/Key, so the role
                                // lives on this delegate instead.
                                required property string display
                                width: Math.min(56, Math.max(36, emojiFlow.width / 9))
                                height: width * 1.08

                                Key {
                                    anchors.fill: parent
                                    label: parent.display
                                    emojiKey: true
                                    bare: true
                                    labelPixelSize: Math.max(24, root.letterPixel * 1.5)
                                    onKeyClicked: root.insertEmoji(parent.display)
                                }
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
                    Layout.maximumHeight: Kirigami.Units.gridUnit * 1.6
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
