import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: root

    signal triggered

    implicitHeight: icon.height + Kirigami.Units.gridUnit * 2
    implicitWidth: implicitHeight * 3

    Rectangle {
        id: background

        radius: height / 4
        color: drawerTheme.colorWithAlpha(drawerTheme.textColor, .15)
        height: parent.height * 0.85

        anchors {
            verticalCenter: parent.verticalCenter
            left: parent.left
            right: parent.right
        }
        Kirigami.Icon {
            id: icon

            width: 22
            height: 22
            anchors.centerIn: parent
            source: "up-symbolic"
        }
        DragDwellTimer {
            id: dwellTimer

            anchors.fill: parent
            highlight.radius: parent.radius
            handleDragEvents: true

            Component.onCompleted: function () {
                dwellTimer.triggered.connect(root.triggered);
            }
        }
    }
}
