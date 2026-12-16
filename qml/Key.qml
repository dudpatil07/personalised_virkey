import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// A single Gboard-style key: rounded, presses in on touch, shows a small
// hint character in the top-right corner (like the numbers on Gboard's
// top letter row) and supports long-press for variants.
Button {
    id: control

    property string label: ""
    property string subLabel: ""
    property string iconName: ""
    property bool accent: false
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
        radius: Kirigami.Units.cornerRadius * 1.6
        color: control.down
            ? Kirigami.Theme.highlightColor
            : (control.accent
                ? Kirigami.Theme.complementaryBackgroundColor
                : Kirigami.Theme.viewBackgroundColor)
        border.color: Kirigami.Theme.focusColor
        border.width: control.down ? 1 : 0
        opacity: 0.92
    }

    contentItem: Item {
        Kirigami.Icon {
            anchors.centerIn: parent
            visible: control.iconName !== ""
            source: control.iconName
            width: Math.min(parent.width * 0.55, Kirigami.Units.gridUnit * 1.1)
            height: width
            color: control.accent ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
        }

        Text {
            anchors.centerIn: parent
            visible: control.label !== ""
            text: control.label
            font.pixelSize: labelPixelSize
            font.weight: Font.Medium
            color: control.accent ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
        }

        Text {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 3
            visible: control.subLabel !== ""
            text: control.subLabel
            font.pixelSize: Math.max(8, labelPixelSize * 0.45)
            color: Kirigami.Theme.disabledTextColor
        }
    }

    onClicked: control.keyClicked()
    onPressAndHold: control.keyLongPressed()
    onPressed: control.keyPressed()
    onReleased: control.keyReleased()
}
