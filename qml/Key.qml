import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// A single Gboard-style key: rounded, presses in on touch, shows a small
// hint character in the top-right corner (like the symbols on Gboard's
// letter keys in the demo screenshot) and supports long-press variants.
//
// Dark theme (matches the Gboard demo): charcoal key on a black window,
// white lettering, pale accent key with black lettering.
Button {
    id: control

    property string label: ""
    property string subLabel: ""
    property string iconName: ""
    property bool accent: false
    property bool emojiKey: false
    // Bare emoji cells (like Gboard's emoji panel): no key box at all,
    // just the glyph on the panel, with a subtle press highlight.
    // (Named "bare" because "flat" is a FINAL property on Button.)
    property bool bare: false
    property int labelPixelSize: 18
    property real weight: 1.0

    signal keyClicked
    signal keyLongPressed
    signal keyPressed
    signal keyReleased

    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.preferredWidth: weight
    Layout.preferredHeight: 1
    Layout.minimumWidth: 0

    padding: 0
    topPadding: 0
    bottomPadding: 0
    leftPadding: 2
    rightPadding: 2

    scale: down ? 0.93 : 1.0
    Behavior on scale {
        NumberAnimation {
            duration: 70
            easing.type: Easing.OutCubic
        }
    }

    background: Rectangle {
        radius: Math.min(14, control.height * 0.22)
        color: control.bare
            ? (control.down ? "#2a2a2a" : "transparent")
            : (control.down
                ? "#4a4a4a"
                : (control.accent ? "#d6dbff" : "#2a2a2a"))
    }

    contentItem: Item {
        Kirigami.Icon {
            anchors.centerIn: parent
            visible: control.iconName !== ""
            source: control.iconName
            width: Math.min(parent.width * 0.55, Kirigami.Units.gridUnit * 1.1)
            height: width
            color: control.accent ? "#000000" : "#ffffff"
        }

        Text {
            anchors.centerIn: parent
            visible: control.label !== ""
            text: control.label
            // Emoji must use the colour-emoji font explicitly, otherwise
            // the default font falls back to a monochrome outline glyph.
            font.family: control.emojiKey ? "Noto Color Emoji" : ""
            font.pixelSize: labelPixelSize
            font.weight: control.emojiKey ? Font.Normal : Font.Medium
            color: control.accent ? "#000000" : "#ffffff"
        }

        Text {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 3
            visible: control.subLabel !== ""
            text: control.subLabel
            font.pixelSize: Math.max(8, labelPixelSize * 0.45)
            color: control.accent ? "#555555" : "#a8a8a8"
        }
    }

    onClicked: control.keyClicked()
    onPressAndHold: control.keyLongPressed()
    onPressed: control.keyPressed()
    onReleased: control.keyReleased()
}
