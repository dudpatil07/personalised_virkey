import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// White icon-only header button that stays readable on the black theme
// (a stock ToolButton would follow the light system theme).
Button {
    id: control

    property string iconName: ""

    Layout.preferredWidth: Kirigami.Units.gridUnit * 1.1
    Layout.preferredHeight: Kirigami.Units.gridUnit * 1.1
    padding: 0

    background: Rectangle {
        radius: Kirigami.Units.cornerRadius
        color: control.down ? "#4a4a4a" : (control.hovered ? "#2a2a2a" : "transparent")
    }

    contentItem: Kirigami.Icon {
        source: control.iconName
        width: Kirigami.Units.iconSizes.small
        height: Kirigami.Units.iconSizes.small
        anchors.centerIn: parent
        // Force monochrome rendering so every header icon is white on
        // black (some Breeze icons, e.g. edit-delete, ship with colour).
        isSymbolic: true
        color: "#ffffff"
    }

    ToolTip.visible: hovered
    ToolTip.delay: 600
}
